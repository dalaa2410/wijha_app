import 'package:wijha_app/core/utils/json_parsing.dart';
import '../../domain/entities/ticket_check_in.dart';

class TicketCheckInModel extends TicketCheckIn {
  const TicketCheckInModel({
    required super.bookingId,
    required super.passengerName,
    required super.seats,
    required super.checkedInAt,
    required super.message,
  });

  // { success: true, message, data: { booking_id, passenger_name, seats, checked_in_at } }
  factory TicketCheckInModel.fromJson(Map<String, dynamic> json) {
    final dataRaw = json['data'];
    final data = dataRaw is Map<String, dynamic>
        ? dataRaw
        : const <String, dynamic>{};

    return TicketCheckInModel(
      bookingId: asInt(data['booking_id']),
      passengerName: data['passenger_name']?.toString() ?? '',
      seats: (data['seats'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      checkedInAt: asDate(data['checked_in_at']),
      message:
          json['message']?.toString() ?? 'تذكرة صالحة، تم تسجيل الصعود',
    );
  }
}