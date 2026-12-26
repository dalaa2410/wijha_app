import 'package:equatable/equatable.dart';

/// نتيجة تحقق ناجح من تذكرة (تسجيل صعود راكب)
class TicketCheckIn extends Equatable {
  final int? bookingId;
  final String passengerName;
  final List<String> seats;
  final DateTime? checkedInAt;
  final String message; // رسالة الباك للعرض

  const TicketCheckIn({
    required this.bookingId,
    required this.passengerName,
    required this.seats,
    required this.checkedInAt,
    required this.message,
  });

  @override
  List<Object?> get props => [
    bookingId,
    passengerName,
    seats,
    checkedInAt,
    message,
  ];
}