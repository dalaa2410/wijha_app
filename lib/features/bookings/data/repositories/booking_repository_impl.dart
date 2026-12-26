import '../../domain/entities/booking.dart';
import '../../domain/entities/payment_session.dart';
import '../../domain/repositories/booking_repository.dart';
import '../datasources/booking_local_data_source.dart';
import '../datasources/booking_remote_data_source.dart';
import '../models/booking_model.dart';

class BookingRepositoryImpl implements BookingRepository {
  final BookingRemoteDataSource remote;
  final BookingLocalDataSource local;
  BookingRepositoryImpl(this.remote, this.local);

    // الباك هو مصدر الحقيقة: نجلب حجوزاتك منه وندمجها مع النسخة المحفوظة على الجهاز.
  // إن تعذّر الاتصال نعرض النسخة المحفوظة بدل أن تفرغ الشاشة.
  @override
  Future<List<Booking>> getMyBookings() async {
    final cached = await local.readAll();

    List<BookingModel> remoteList;
    try {
      remoteList = await remote.fetchMyBookings();
    } catch (_) {
      cached.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return cached;
    }

    final merged = _merge(cached, remoteList);
    try {
      await local.writeAll(merged);
    } catch (_) {
      // فشل الحفظ المحلي لا يمنع العرض
    }
    merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return merged;
  }

  @override
  Future<Booking?> getActiveHold({required int tripId}) async {
    final all = await getMyBookings();
    for (final b in all) {
      if (b.tripId == tripId && b.effectiveStatus == BookingStatus.pending) {
        return b;
      }
    }
    return null;
  }

  @override
  Future<Booking?> getBooking(int bookingId) async {
    final all = await local.readAll();
    for (final b in all) {
      if (b.id == bookingId) return b;
    }
    return null;
  }

    // بخلاف getMyBookings: لا نخفي فشل الاتصال، لأن المطلوب هنا حالة حقيقية
  // من الباك (مثلًا للتحقق من الدفع)، وليس نسخة قديمة من الجهاز
  @override
  Future<Booking?> refreshBooking(int bookingId) async {
    final cached = await local.readAll();
    final remoteList = await remote.fetchMyBookings();
    final merged = _merge(cached, remoteList);
    try {
      await local.writeAll(merged);
    } catch (_) {}
    for (final b in merged) {
      if (b.id == bookingId) return b;
    }
    return null;
  }

  @override
  Future<void> saveBooking(Booking booking) async {
    final all = await local.readAll();
    all.removeWhere((b) => b.id == booking.id);
    all.add(BookingModel.fromEntity(booking));
    await local.writeAll(all);
  }

  @override
  Future<PaymentSession> startPayment(int bookingId) async {
    final session = await remote.startPayment(bookingId);
    await _update(bookingId, (b) => b.copyWith(paymentUrl: session.checkoutUrl));
    return session;
  }

  @override
  Future<Booking?> syncBookingStatus(int bookingId) async {
    final serverStatus = await remote.fetchBookingStatus(bookingId);
    if (serverStatus != null) {
      await _update(bookingId, (b) => b.copyWith(status: serverStatus));
    }
    return getBooking(bookingId);
  }

  @override
  Future<void> cancelBooking(int bookingId) async {
    await remote.cancelBooking(bookingId);
    await _update(
      bookingId,
      (b) => b.copyWith(status: BookingStatus.cancelled),
    );
  }

  // الباك يغلب عند تطابق الرقم. والباك لا يرسل رابط الدفع،
  // فنُبقي الرابط المحفوظ عندنا (لعرض التذكرة لاحقًا) إن وُجد.
  // ما كان محليًا فقط (مثل ملغى محليًا) يبقى كما هو.
  List<BookingModel> _merge(
    List<BookingModel> cached,
    List<BookingModel> remoteList,
  ) {
    final byId = {for (final b in cached) b.id: b};
    for (final r in remoteList) {
      final oldUrl = byId[r.id]?.paymentUrl;
      final fresh = oldUrl != null ? r.copyWith(paymentUrl: oldUrl) : r;
      byId[r.id] = BookingModel.fromEntity(fresh);
    }
    return byId.values.toList();
  }

  Future<void> _update(int bookingId, Booking Function(Booking) change) async {    final all = await local.readAll();
    final updated = all
        .map((b) => b.id == bookingId ? BookingModel.fromEntity(change(b)) : b)
        .toList();
    await local.writeAll(updated);
  }
}