import 'package:wijha_app/core/network/api_client.dart';
import 'package:wijha_app/core/network/api_endpoints.dart';
import '../../domain/entities/booking.dart';
import 'package:wijha_app/core/network/api_exception.dart';
import 'package:wijha_app/core/utils/json_parsing.dart';
import '../models/booking_model.dart';
import '../models/payment_session_model.dart';

abstract class BookingRemoteDataSource {
  Future<List<BookingModel>> fetchMyBookings();
  Future<PaymentSessionModel> startPayment(int bookingId);
  Future<void> cancelBooking(int bookingId);
  Future<BookingStatus?> fetchBookingStatus(int bookingId);
}

class BookingApiDataSource implements BookingRemoteDataSource {
  final ApiClient client;
  BookingApiDataSource(this.client);

  // GET /bookings: نمر على كل الصفحات (الباك يرسل 15 حجزًا في الصفحة)
  @override
  Future<List<BookingModel>> fetchMyBookings() async {
    final result = <BookingModel>[];
    var page = 1;
    var lastPage = 1;
    do {
      final json = await client.get(
        ApiEndpoints.bookings,
        query: {'page': page},
      );
      final raw = json['data'];
      if (raw is List) {
        for (final item in raw) {
          if (item is! Map<String, dynamic>) continue;
          try {
            result.add(BookingModel.fromApi(item));
          } catch (_) {
            // نتجاهل أي سجل تالف بدل أن تنهار القائمة كلها
          }
        }
      }
      final meta = json['meta'];
      lastPage = meta is Map ? (asInt(meta['last_page']) ?? 1) : 1;
      page++;
    } while (page <= lastPage && page <= 10); // سقف 10 صفحات للأمان
    return result;
  }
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
  Future<List<BookingModel>> fetchMyBookings() async => const [];  @override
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