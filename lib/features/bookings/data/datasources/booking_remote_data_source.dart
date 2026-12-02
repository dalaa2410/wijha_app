import 'package:wijha_app/core/network/api_client.dart';
import 'package:wijha_app/core/network/api_endpoints.dart';
import 'package:wijha_app/core/network/api_exception.dart';
import '../../domain/entities/booking.dart';
import '../models/payment_session_model.dart';

abstract class BookingRemoteDataSource {
  Future<PaymentSessionModel> startPayment(int bookingId);
  Future<void> cancelBooking(int bookingId);
  Future<BookingStatus?> fetchBookingStatus(int bookingId);
}

class BookingApiDataSource implements BookingRemoteDataSource {
  final ApiClient client;
  BookingApiDataSource(this.client);

  @override
  Future<PaymentSessionModel> startPayment(int bookingId) async {
    final json = await client.post(ApiEndpoints.payBooking(bookingId));
    return PaymentSessionModel.fromJson(json);
  }

  @override
  Future<void> cancelBooking(int bookingId) async {
    final json = await client.delete(ApiEndpoints.cancelBooking(bookingId));
    if (json['success'] == false) {
      throw UnknownException(json['message']?.toString());
    }
  }

  @override
  Future<BookingStatus?> fetchBookingStatus(int bookingId) async {
    final json = await client.get('/bookings');
    final rawList = json['results'] ?? json['data'] ?? json['bookings'];
    if (rawList is! List) return null;

    for (final item in rawList) {
      if (item is Map && (item['id'] as num?)?.toInt() == bookingId) {
        final rawStatus = item['status']?.toString().toLowerCase();
        return switch (rawStatus) {
          'confirmed' || 'paid' => BookingStatus.confirmed,
          'cancelled' || 'canceled' => BookingStatus.cancelled,
          'expired' => BookingStatus.expired,
          _ => BookingStatus.pending,
        };
      }
    }
    return null;
  }
}

class BookingMockDataSource implements BookingRemoteDataSource {
  @override
  Future<PaymentSessionModel> startPayment(int bookingId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return const PaymentSessionModel(
      gateway: 'sandbox',
      sessionId: 'MOCK-SESSION',
      amount: 0,
      currency: 'SYP',
      checkoutUrl: 'mock://sandbox',
    );
  }

  @override
  Future<void> cancelBooking(int bookingId) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<BookingStatus?> fetchBookingStatus(int bookingId) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return BookingStatus.confirmed;
  }
}