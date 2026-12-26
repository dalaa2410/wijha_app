import 'package:wijha_app/core/utils/json_parsing.dart';
import '../../domain/entities/staff_trip.dart';

class StaffTripModel extends StaffTrip {
  const StaffTripModel({
    required super.id,
    required super.origin,
    required super.destination,
    required super.departureTime,
    required super.busNumber,
    required super.capacity,
    required super.confirmedSeats,
    required super.checkedInSeats,
  });

  // عنصر: { id, origin, destination, departure_time, bus_number,
  //         capacity, confirmed_seats, checked_in_seats }
  factory StaffTripModel.fromJson(Map<String, dynamic> json) {
    final id = asInt(json['id']);
    if (id == null) {
      throw const FormatException('رحلة بلا رقم');
    }
    return StaffTripModel(
      id: id,
      origin: json['origin']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      departureTime: asDate(json['departure_time']),
      busNumber: json['bus_number']?.toString() ?? '',
      capacity: asInt(json['capacity']) ?? 0,
      confirmedSeats: asInt(json['confirmed_seats']) ?? 0,
      checkedInSeats: asInt(json['checked_in_seats']) ?? 0,
    );
  }

  // الرد: { success, data: [ ...رحلات ] } (ونقبل أيضًا data.data إن أضاف الباك ترقيمًا)
  static List<StaffTrip> parseList(Map<String, dynamic> json) {
    final raw = json['data'];
    final List items = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);

    final trips = <StaffTrip>[];
    for (final item in items) {
      if (item is! Map<String, dynamic>) continue;
      try {
        trips.add(StaffTripModel.fromJson(item));
      } catch (_) {
        // نتجاهل أي سجل تالف بدل أن تنهار القائمة كلها
      }
    }
    return trips;
  }
}