import 'package:wijha_app/core/network/api_client.dart';
import 'package:wijha_app/core/network/api_endpoints.dart';
import 'package:wijha_app/core/network/api_exception.dart';
import '../../domain/entities/staff_trip.dart';
import '../models/staff_trip_model.dart';
import '../models/ticket_check_in_model.dart';
import '../models/trip_manifest_model.dart';

/// طلبات مسار السائق إلى الباك
class StaffRemoteDataSource {
  final ApiClient client;
  StaffRemoteDataSource(this.client);

  // GET /staff/trips
  Future<List<StaffTrip>> fetchTrips() async {
    final json = await client.get(ApiEndpoints.staffTrips);
    return StaffTripModel.parseList(json);
  }

  // GET /staff/trips/{id}/manifest
  Future<TripManifestModel> fetchManifest(int tripId) async {
    final json = await client.get(ApiEndpoints.staffManifest(tripId));
    return TripManifestModel.fromJson(json);
  }

  // POST /staff/tickets/verify  { ticket_code, trip_id }
  Future<TicketCheckInModel> verifyTicket(String ticketCode, int tripId) async {
    final json = await client.post(
      ApiEndpoints.staffVerifyTicket,
      body: {'ticket_code': ticketCode, 'trip_id': tripId},
    );
    if (json['success'] == false) {
      throw UnknownException(json['message']?.toString());
    }
    return TicketCheckInModel.fromJson(json);
  }
}