import '../entities/staff_trip.dart';
import '../entities/ticket_check_in.dart';
import '../entities/trip_manifest.dart';

abstract class StaffRepository {
  // رحلات السائق
  Future<List<StaffTrip>> getTrips();

  // مانيفست رحلة: ركابها وحالة صعود كل منهم
  Future<TripManifest> getManifest(int tripId);

  // التحقق من تذكرة وتسجيل صعود صاحبها (يرمي ApiException عند الرفض)
  Future<TicketCheckIn> verifyTicket({
    required String ticketCode,
    required int tripId,
  });
}