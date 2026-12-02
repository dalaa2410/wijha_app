import '../entities/booking.dart';
import '../entities/payment_session.dart';

abstract class BookingRepository {
  Future<List<Booking>> getMyBookings();
  Future<Booking?> getActiveHold({required int tripId});
  Future<Booking?> getBooking(int bookingId);
  Future<void> saveBooking(Booking booking);
  Future<PaymentSession> startPayment(int bookingId);

  // التحقق الآمن من السيرفر ومزامنة الحالة
  Future<Booking?> syncBookingStatus(int bookingId);

  Future<void> cancelBooking(int bookingId);
}