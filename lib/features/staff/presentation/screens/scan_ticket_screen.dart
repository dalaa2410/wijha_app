import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:wijha_app/core/constants/app_colors.dart';
import 'package:wijha_app/core/di/injection.dart';
import 'package:wijha_app/core/utils/date_formatter.dart';
import '../../domain/repositories/staff_repository.dart';
import '../cubit/scan_ticket_cubit.dart';

/// مسح تذكرة داخل رحلة محددة (الباك يتحقق أن التذكرة لهذه الرحلة)
class ScanTicketScreen extends StatelessWidget {
  final int tripId;
  final String? title;
  const ScanTicketScreen({super.key, required this.tripId, this.title});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ScanTicketCubit(sl<StaffRepository>(), tripId),
      child: _ScanView(title: title),
    );
  }
}

class _ScanView extends StatefulWidget {
  final String? title;
  const _ScanView({this.title});

  @override
  State<_ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends State<_ScanView> {
  final _controller = MobileScannerController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BuildContext context, BarcodeCapture capture) {
    for (final b in capture.barcodes) {
      final value = b.rawValue;
      if (value != null && value.isNotEmpty) {
        context.read<ScanTicketCubit>().verify(value);
        break;
      }
    }
  }

  Future<void> _manualEntry(BuildContext context) async {
    final cubit = context.read<ScanTicketCubit>();
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _ManualCodeDialog(),
    );
    if (code != null && code.trim().isNotEmpty) cubit.verify(code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          widget.title ?? 'مسح تذكرة',
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'الفلاش',
            icon: const Icon(Icons.flashlight_on_outlined),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: MobileScanner(
              controller: _controller,
              onDetect: (capture) => _onDetect(context, capture),
            ),
          ),
          // إطار إرشادي لموضع الرمز
          Center(
            child: IgnorePointer(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: _Panel(onManual: () => _manualEntry(context)),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────── لوحة النتيجة أسفل الشاشة ─────────────
class _Panel extends StatelessWidget {
  final VoidCallback onManual;
  const _Panel({required this.onManual});

  Widget _box(Color color, Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );

  Widget _nextButton(BuildContext context, Color color) => ElevatedButton(
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: color,
      minimumSize: const Size.fromHeight(46),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    onPressed: () => context.read<ScanTicketCubit>().next(),
    child: const Text(
      'مسح التالي',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ScanTicketCubit, ScanState>(
      listenWhen: (p, c) => p.status != c.status,
      listener: (context, state) {
        if (state.status == ScanStatus.success) HapticFeedback.mediumImpact();
        if (state.status == ScanStatus.failure) HapticFeedback.heavyImpact();
      },
      builder: (context, state) {
        switch (state.status) {
          case ScanStatus.idle:
            return _box(
              Colors.black.withValues(alpha: 0.75),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'وجّهي الكاميرا نحو رمز QR الخاص بالراكب',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'إن لم تظهر الكاميرا فاسمحي بصلاحيتها من إعدادات الهاتف، أو أدخلي الرمز يدويًا.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    onPressed: onManual,
                    icon: const Icon(Icons.keyboard_outlined, size: 18),
                    label: const Text('إدخال الرمز يدويًا'),
                  ),
                ],
              ),
            );

          case ScanStatus.verifying:
            return _box(
              Colors.black.withValues(alpha: 0.75),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'جارٍ التحقق من التذكرة...',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            );

          case ScanStatus.success:
            final r = state.result;
            final at = r?.checkedInAt;
            return _box(
              AppColors.successGreen,
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: Colors.white,
                    size: 40,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'تم تأكيد الصعود',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (r != null && r.passengerName.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      r.passengerName,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                  if (r != null && r.seats.isNotEmpty)
                    Text(
                      'المقاعد: ${r.seats.join('، ')}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  if (at != null)
                    Text(
                      'وقت الصعود: ${formatTime12(at)}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  const SizedBox(height: 12),
                  _nextButton(context, AppColors.successGreen),
                ],
              ),
            );

          case ScanStatus.failure:
            return _box(
              AppColors.errorRed,
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cancel_outlined, color: Colors.white, size: 40),
                  const SizedBox(height: 6),
                  Text(
                    state.message ?? 'تعذّر التحقق من التذكرة',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _nextButton(context, AppColors.errorRed),
                ],
              ),
            );
        }
      },
    );
  }
}

// ───────────── إدخال الرمز يدويًا ─────────────
class _ManualCodeDialog extends StatefulWidget {
  const _ManualCodeDialog();

  @override
  State<_ManualCodeDialog> createState() => _ManualCodeDialogState();
}

class _ManualCodeDialogState extends State<_ManualCodeDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إدخال رمز التذكرة'),
      content: TextField(
        controller: _c,
        autofocus: true,
        textDirection: TextDirection.ltr,
        decoration: const InputDecoration(
          hintText: 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _c.text),
          child: const Text('تحقق'),
        ),
      ],
    );
  }
}