import 'package:wijha_app/core/network/api_exception.dart';
import 'package:wijha_app/core/utils/json_parsing.dart';
import '../../domain/entities/trip_manifest.dart';

class ManifestPassengerModel extends ManifestPassenger {
  const ManifestPassengerModel({
    required super.bookingId,
    required super.ticketCode,
    required super.name,
    required super.email,
    required super.seats,
    required super.checkedIn,
    required super.checkedInAt,
  });

  factory ManifestPassengerModel.fromJson(Map<String, dynamic> json) {
    final id = asInt(json['booking_id']);
    if (id == null) {
      throw const FormatException('راكب بلا رقم حجز');
    }
    return ManifestPassengerModel(
      bookingId: id,
      ticketCode: json['ticket_code']?.toString() ?? '',
      name: json['passenger']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      seats: (json['seats'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      checkedIn: json['checked_in'] == true,
      checkedInAt: asDate(json['checked_in_at']),
    );
  }
}

class TripManifestModel extends TripManifest {
  const TripManifestModel({
    required super.tripId,
    required super.route,
    required super.departureTime,
    required super.busNumber,
    required super.capacity,
    required super.bookedSeats,
    required super.checkedInSeats,
    required super.passengers,
  });

  // { success, data: { trip_id, route, departure_time, bus_number, capacity,
  //   total_booked, total_checked_in, passengers: [ ... ] } }
  factory TripManifestModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is! Map<String, dynamic>) {
      throw const UnknownException('رد غير متوقع من الخادم');
    }

    final passengers = <ManifestPassenger>[];
    for (final item in (data['passengers'] as List? ?? const [])) {
      if (item is! Map<String, dynamic>) continue;
      try {
        passengers.add(ManifestPassengerModel.fromJson(item));
      } catch (_) {
        // نتجاهل أي سجل تالف بدل أن تنهار القائمة كلها
      }
    }

    return TripManifestModel(
      tripId: asInt(data['trip_id']) ?? 0,
      route: data['route']?.toString() ?? '',
      departureTime: asDate(data['departure_time']),
      busNumber: data['bus_number']?.toString() ?? '',
      capacity: asInt(data['capacity']) ?? 0,
      // total_booked و total_checked_in يحسبان المقاعد لا الحجوزات
      bookedSeats: asInt(data['total_booked']) ?? 0,
      checkedInSeats: asInt(data['total_checked_in']) ?? 0,
      passengers: passengers,
    );
  }
}