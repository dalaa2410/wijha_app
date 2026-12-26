import 'package:wijha_app/core/network/api_exception.dart';
import '../../domain/entities/staff_trip.dart';
import '../../domain/entities/ticket_check_in.dart';
import '../../domain/entities/trip_manifest.dart';
import '../../domain/repositories/staff_repository.dart';
import '../datasources/staff_remote_data_source.dart';

class StaffRepositoryImpl implements StaffRepository {
  final StaffRemoteDataSource remote;
  StaffRepositoryImpl(this.remote);

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static const _invalidCodeMessage =
      'رمز التذكرة غير صالح. امسحي رمز QR صحيحًا أو أعيدي كتابته';

  // لا نلتقط الأخطاء هنا: تصل كما هي (ApiException) إلى الـ Cubit
  @override
  Future<List<StaffTrip>> getTrips() => remote.fetchTrips();

  @override
  Future<TripManifest> getManifest(int tripId) => remote.fetchManifest(tripId);

  @override
  Future<TicketCheckIn> verifyTicket({
    required String ticketCode,
    required int tripId,
  }) async {
    final code = ticketCode.trim();

    // رمز ليس بصيغة UUID: لا نرسل طلبًا أصلًا
    if (!_uuid.hasMatch(code)) {
      throw const ValidationException(_invalidCodeMessage, {});
    }

    try {
      return await remote.verifyTicket(code, tripId);
    } on ValidationException catch (e) {
      // رسالة الباك عن صيغة الرمز إنجليزية: نستبدلها برسالة عربية.
      // أما رفض التذكرة (مستخدمة، غير مدفوعة، رحلة أخرى) فرسالته عربية فنتركها
      if (e.errors.containsKey('ticket_code')) {
        throw ValidationException(_invalidCodeMessage, e.errors);
      }
      rethrow;
    }
  }
}