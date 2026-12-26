import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wijha_app/core/constants/app_colors.dart';
import 'package:wijha_app/core/di/injection.dart';
import 'package:wijha_app/core/utils/date_formatter.dart';
import '../../domain/entities/trip_manifest.dart';
import '../../domain/repositories/staff_repository.dart';
import '../cubit/manifest_cubit.dart';
import 'scan_ticket_screen.dart';
/// مانيفست رحلة: ملخص الصعود وقائمة الحجوزات وحالة صعود كل منها
class ManifestScreen extends StatelessWidget {
  final int tripId;
  final String? title;
  const ManifestScreen({super.key, required this.tripId, this.title});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ManifestCubit(sl<StaffRepository>(), tripId)..load(),
      child: _ManifestView(tripId: tripId, title: title),
          );
  }
}

class _ManifestView extends StatelessWidget {
  final int tripId;
  final String? title;
  const _ManifestView({required this.tripId, this.title});

  // بعد العودة من المسح نحدّث القائمة لتظهر حالات الصعود الجديدة
  Future<void> _scan(BuildContext context) async {
    final cubit = context.read<ManifestCubit>();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScanTicketScreen(tripId: tripId, title: title),
      ),
    );
    if (!cubit.isClosed) cubit.load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primaryNavy,
        centerTitle: true,
        title: Text(
          title ?? 'قائمة الركاب',
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<ManifestCubit>().load(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        onPressed: () => _scan(context),
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text(
          'مسح تذكرة',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: BlocBuilder<ManifestCubit, ManifestState>(        builder: (context, state) {
          switch (state.status) {
            case ManifestStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case ManifestStatus.failure:
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.wifi_off_rounded,
                        size: 48,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        state.errorMessage ?? 'تعذّر تحميل القائمة',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => context.read<ManifestCubit>().load(),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
              );
            case ManifestStatus.loaded:
              return _Loaded(manifest: state.manifest!);
          }
        },
      ),
    );
  }
}

class _Loaded extends StatelessWidget {
  final TripManifest manifest;
  const _Loaded({required this.manifest});

  @override
  Widget build(BuildContext context) {
    // من لم يصعدوا أولًا (هم المطلوب متابعتهم)، ثم من صعدوا
    final passengers = [...manifest.passengers]
      ..sort((a, b) {
        if (a.checkedIn != b.checkedIn) return a.checkedIn ? 1 : -1;
        return a.bookingId.compareTo(b.bookingId);
      });

    return RefreshIndicator(
      onRefresh: () => context.read<ManifestCubit>().load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),        children: [
          _Summary(manifest: manifest),
          const SizedBox(height: 16),
          if (passengers.isEmpty)
            const _EmptyPassengers()
          else
            for (final p in passengers) _PassengerCard(passenger: p),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final TripManifest manifest;
  const _Summary({required this.manifest});

  @override
  Widget build(BuildContext context) {
    final dep = manifest.departureTime;
    final waiting = manifest.remainingSeats < 0 ? 0 : manifest.remainingSeats;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            manifest.route,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 17,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (dep != null) formatDeparture(dep),
              if (manifest.busNumber.isNotEmpty) 'حافلة ${manifest.busNumber}',
            ].join(' · '),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Stat(
                label: 'ينتظر',
                value: '$waiting',
                color: AppColors.warningOrange,
              ),
              _Stat(
                label: 'صعد',
                value: '${manifest.checkedInSeats}',
                color: AppColors.successGreen,
              ),
              _Stat(
                label: 'محجوز',
                value: '${manifest.bookedSeats}',
                color: AppColors.primaryBlue,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'الأعداد بالمقاعد · سعة الحافلة ${manifest.capacity}',
            style: const TextStyle(color: AppColors.textLight, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Stat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _PassengerCard extends StatelessWidget {
  final ManifestPassenger passenger;
  const _PassengerCard({required this.passenger});

  @override
  Widget build(BuildContext context) {
    final p = passenger;
    final at = p.checkedInAt;

    final (String text, Color color) = p.checkedIn
        ? (
            at == null ? 'صعد' : 'صعد · ${formatTime12(at)}',
            AppColors.successGreen,
          )
        : ('لم يصعد', AppColors.warningOrange);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: p.checkedIn
              ? AppColors.successGreen.withValues(alpha: 0.35)
              : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  p.name.isEmpty ? 'حجز #${p.bookingId}' : p.name,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.primaryNavy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'المقاعد: ${p.seats.join('، ')}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPassengers extends StatelessWidget {
  const _EmptyPassengers();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(Icons.people_outline, size: 56, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          const Text(
            'لا توجد حجوزات مؤكدة لهذه الرحلة بعد',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
        ],
      ),
    );
  }
}