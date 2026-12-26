import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:wijha_app/core/constants/app_colors.dart';
import 'package:wijha_app/core/utils/date_formatter.dart';
import '../../domain/entities/booking.dart';

/// تذكرة الحجز المؤكد: رمز QR مولَّد داخل التطبيق من ticket_code القادم من الباك.
class TicketScreen extends StatelessWidget {
  final Booking booking;
  const TicketScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final code = b.ticketCode ?? '';
    final hasRoute = b.origin != null && b.destination != null;
    final dep = b.departureTime;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primaryNavy,
        centerTitle: true,
        title: const Text(
          'تذكرة السفر',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                if (hasRoute)
                  Text(
                    '${b.origin} ← ${b.destination}',
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                if (dep != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    formatDeparture(dep),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                // رمز الـ QR (خلفية بيضاء ليسهل مسحه)
                if (code.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: QrImageView(
                      data: code,
                      version: QrVersions.auto,
                      size: 240,
                      backgroundColor: Colors.white,
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'رمز التذكرة غير متوفر بعد. حدّثي حجوزاتك ثم افتحي التذكرة مجددًا.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),

                if (code.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'أبرزي هذا الرمز عند الصعود إلى الحافلة',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    code,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                const Divider(),
                _row('رقم الحجز', '#${b.id}'),
                if (b.busNumber.isNotEmpty) _row('الحافلة', b.busNumber),
                _row('المقاعد', b.seatNumbers.join('، ')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(color: Colors.grey.shade600)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}