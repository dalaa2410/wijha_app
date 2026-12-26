import 'package:equatable/equatable.dart';

/// رحلة من قائمة رحلات السائق
class StaffTrip extends Equatable {
  final int id;
  final String origin;
  final String destination;
  final DateTime? departureTime;
  final String busNumber;
  final int capacity; // سعة الحافلة (مقاعد)
  final int confirmedSeats; // المقاعد المحجوزة والمؤكدة
  final int checkedInSeats; // المقاعد التي صعد أصحابها

  const StaffTrip({
    required this.id,
    required this.origin,
    required this.destination,
    required this.departureTime,
    required this.busNumber,
    required this.capacity,
    required this.confirmedSeats,
    required this.checkedInSeats,
  });

  // المقاعد المحجوزة التي لم يصعد أصحابها بعد
  int get waitingSeats {
    final n = confirmedSeats - checkedInSeats;
    return n < 0 ? 0 : n;
  }

  @override
  List<Object?> get props => [
    id,
    origin,
    destination,
    departureTime,
    busNumber,
    capacity,
    confirmedSeats,
    checkedInSeats,
  ];
}