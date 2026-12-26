import 'package:equatable/equatable.dart';

/// حجز واحد في مانيفست الرحلة (قد يضم أكثر من مقعد)
class ManifestPassenger extends Equatable {
  final int bookingId;
  final String ticketCode;
  final String name;
  final String email;
  final List<String> seats;
  final bool checkedIn;
  final DateTime? checkedInAt;

  const ManifestPassenger({
    required this.bookingId,
    required this.ticketCode,
    required this.name,
    required this.email,
    required this.seats,
    required this.checkedIn,
    required this.checkedInAt,
  });

  @override
  List<Object?> get props => [
    bookingId,
    ticketCode,
    name,
    email,
    seats,
    checkedIn,
    checkedInAt,
  ];
}

/// مانيفست رحلة: ملخص الرحلة وقائمة الحجوزات
class TripManifest extends Equatable {
  final int tripId;
  final String route; // مثل: حماة - دمشق
  final DateTime? departureTime;
  final String busNumber;
  final int capacity; // سعة الحافلة (مقاعد)
  final int bookedSeats; // المقاعد المحجوزة (وليس عدد الحجوزات)
  final int checkedInSeats; // المقاعد التي صعد أصحابها
  final List<ManifestPassenger> passengers;

  const TripManifest({
    required this.tripId,
    required this.route,
    required this.departureTime,
    required this.busNumber,
    required this.capacity,
    required this.bookedSeats,
    required this.checkedInSeats,
    required this.passengers,
  });

  int get remainingSeats => bookedSeats - checkedInSeats;

  @override
  List<Object?> get props => [
    tripId,
    route,
    departureTime,
    busNumber,
    capacity,
    bookedSeats,
    checkedInSeats,
    passengers,
  ];
}