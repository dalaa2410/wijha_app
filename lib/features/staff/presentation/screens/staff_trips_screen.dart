import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wijha_app/core/constants/app_colors.dart';
import 'package:wijha_app/core/di/injection.dart';
import 'package:wijha_app/core/utils/date_formatter.dart';
import 'package:wijha_app/features/account/presentation/screens/account_screen.dart';
import '../../domain/entities/staff_trip.dart';
import '../../domain/repositories/staff_repository.dart';
import '../cubit/staff_trips_cubit.dart';
import 'manifest_screen.dart';

/// الشاشة الرئيسية للسائق: رحلاته وعدد المقاعد التي صعدت في كل منها
class StaffTripsScreen extends StatelessWidget {
  const StaffTripsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StaffTripsCubit(sl<StaffRepository>())..load(),
      child: const _StaffTripsView(),
    );
  }
}

class _StaffTripsView extends StatelessWidget {
  const _StaffTripsView();

  Future<void> _openManifest(BuildContext context, StaffTrip trip) async {
    final cubit = context.read<StaffTripsCubit>();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManifestScreen(
          tripId: trip.id,
          title: '${trip.origin} ← ${trip.destination}',
        ),
      ),
    );
    // قد تتغير أعداد الصعود أثناء وجودنا في المانيفست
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
        title: const Text(
          'رحلات السائق',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<StaffTripsCubit>().load(),
          ),
          IconButton(
            tooltip: 'الحساب',
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AccountScreen(showNav: false),
              ),
            ),
          ),
        ],
      ),
      body: BlocBuilder<StaffTripsCubit, StaffTripsState>(
        builder: (context, state) {
          switch (state.status) {
            case StaffTripsStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case StaffTripsStatus.failure:
              return _ErrorView(
                message: state.errorMessage ?? 'تعذّر تحميل الرحلات',
                onRetry: () => context.read<StaffTripsCubit>().load(),
              );
            case StaffTripsStatus.loaded:
              return RefreshIndicator(
                onRefresh: () =>
                    context.read<StaffTripsCubit>().load(silent: true),
                child: state.trips.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [_EmptyView()],
                      )
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        children: [
                          for (final t in state.trips)
                            _TripCard(
                              trip: t,
                              onTap: () => _openManifest(context, t),
                            ),
                        ],
                      ),
              );
          }
        },
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  final StaffTrip trip;
  final VoidCallback onTap;
  const _TripCard({required this.trip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dep = trip.departureTime;
    final confirmed = trip.confirmedSeats;
    final progress = confirmed == 0
        ? 0.0
        : (trip.checkedInSeats / confirmed).clamp(0.0, 1.0);

    final label = confirmed == 0
        ? 'لا توجد حجوزات مؤكدة بعد'
        : 'صعد ${trip.checkedInSeats} من $confirmed مقعد · السعة ${trip.capacity}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusChip(trip: trip),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${trip.origin} ← ${trip.destination}',
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: AppColors.primaryNavy,
                        ),
                      ),
                      if (trip.busNumber.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'حافلة ${trip.busNumber}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  dep == null ? '--' : formatDeparture(dep),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.schedule,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                color: AppColors.successGreen,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final StaffTrip trip;
  const _StatusChip({required this.trip});

  @override
  Widget build(BuildContext context) {
    final (String text, Color color) = trip.confirmedSeats == 0
        ? ('بلا حجوزات', AppColors.textSecondary)
        : trip.waitingSeats == 0
        ? ('اكتمل الصعود', AppColors.successGreen)
        : ('ينتظر ${trip.waitingSeats}', AppColors.warningOrange);

    return Container(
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
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 24),
      child: Column(
        children: [
          Icon(
            Icons.directions_bus_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          const Text(
            'لا توجد رحلات مسندة إليك',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'اسحبي للأسفل للتحديث.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey.shade500),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}