import 'package:wijha_app/core/utils/json_parsing.dart';
import '../../domain/entities/booking.dart';

// يحوّل الحجز إلى JSON للتخزين المحلي وبالعكس، ويقرأ شكل الحجز القادم من الباك
class BookingModel extends Booking {
  const BookingModel({
    required super.id,
    required super.tripId,
    required super.seatNumbers,
    required super.pricePerSeat,
    required super.totalPrice,
    required super.currency,
    required super.busNumber,
    required super.origin,
    required super.destination,
    required super.departureTime,
    required super.expiresAt,
    required super.createdAt,
    required super.status,
    required super.paymentUrl,
    super.ticketCode,
    super.paymentReference,
    super.paymentGateway,
    super.confirmedAt,
  });

  factory BookingModel.fromEntity(Booking b) => BookingModel(
    id: b.id,
    tripId: b.tripId,
    seatNumbers: b.seatNumbers,
    pricePerSeat: b.pricePerSeat,
    totalPrice: b.totalPrice,
    currency: b.currency,
    busNumber: b.busNumber,
    origin: b.origin,
    destination: b.destination,
    departureTime: b.departureTime,
    expiresAt: b.expiresAt,
    createdAt: b.createdAt,
    status: b.status,
    paymentUrl: b.paymentUrl,
    ticketCode: b.ticketCode,
    paymentReference: b.paymentReference,
    paymentGateway: b.paymentGateway,
    confirmedAt: b.confirmedAt,
  );

  // ───────────── من التخزين المحلي ─────────────
  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: (json['id'] as num).toInt(),
      tripId: (json['trip_id'] as num).toInt(),
      seatNumbers: (json['seat_numbers'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      pricePerSeat: (json['price_per_seat'] as num).toInt(),
      totalPrice: (json['total_price'] as num).toInt(),
      currency: json['currency']?.toString() ?? 'SYP',
      busNumber: json['bus_number']?.toString() ?? '',
      origin: json['origin']?.toString(),
      destination: json['destination']?.toString(),
      departureTime: DateTime.tryParse(
        json['departure_time']?.toString() ?? '',
      ),
      expiresAt: DateTime.parse(json['expires_at'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      status: BookingStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => BookingStatus.pending,
      ),
      paymentUrl: json['payment_url']?.toString(),
      ticketCode: json['ticket_code']?.toString(),
      paymentReference: json['payment_reference']?.toString(),
      paymentGateway: json['payment_gateway']?.toString(),
      confirmedAt: DateTime.tryParse(json['confirmed_at']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'trip_id': tripId,
    'seat_numbers': seatNumbers,
    'price_per_seat': pricePerSeat,
    'total_price': totalPrice,
    'currency': currency,
    'bus_number': busNumber,
    'origin': origin,
    'destination': destination,
    'departure_time': departureTime?.toIso8601String(),
    'expires_at': expiresAt.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'status': status.name,
    'payment_url': paymentUrl,
    'ticket_code': ticketCode,
    'payment_reference': paymentReference,
    'payment_gateway': paymentGateway,
    'confirmed_at': confirmedAt?.toIso8601String(),
  };

  // ───────────── من الباك: عنصر في GET /bookings ─────────────
  // الشكل: { id, ticket_code, status, total_price, payment_gateway,
  //          payment_reference, expires_at, confirmed_at,
  //          trip: { id, origin, destination, departure_time, bus_number },
  //          seats: [ { id, seat_number, row, column } ], created_at }
  factory BookingModel.fromApi(Map<String, dynamic> json) {
    final tripRaw = json['trip'];
    final trip = tripRaw is Map<String, dynamic>
        ? tripRaw
        : const <String, dynamic>{};

    final id = asInt(json['id']);
    final tripId = asInt(trip['id']);
    if (id == null || tripId == null) {
      throw const FormatException('حجز بلا رقم');
    }

    final seatNumbers = <String>[
      for (final s in (json['seats'] as List? ?? const []))
        if (s is Map && s['seat_number'] != null) s['seat_number'].toString(),
    ];

    final total = asInt(json['total_price']) ?? 0;
    // الباك لا يرسل سعر المقعد: نحسبه من المجموع
    final perSeat = seatNumbers.isEmpty ? total : total ~/ seatNumbers.length;

    final createdAt = asDate(json['created_at']) ?? DateTime.now();
    final status = _parseStatus(json['status']?.toString());

    // الحجز المدفوع يرسل expires_at = null: نستخدم وقت الإنشاء كقيمة بديلة
    // (لا تُستخدم إلا للمعلّق). وللمعلّق بلا وقت نفترض 10 دقائق
    final expiresAt =
        asDate(json['expires_at']) ??
        (status == BookingStatus.pending
            ? createdAt.add(const Duration(minutes: 10))
            : createdAt);

    return BookingModel(
      id: id,
      tripId: tripId,
      seatNumbers: seatNumbers,
      pricePerSeat: perSeat,
      totalPrice: total,
      currency: 'SYP', // الباك لا يرسل العملة
      busNumber: trip['bus_number']?.toString() ?? '',
      origin: trip['origin']?.toString(),
      destination: trip['destination']?.toString(),
      departureTime: asDate(trip['departure_time']),
      expiresAt: expiresAt,
      createdAt: createdAt,
      status: status,
      paymentUrl: null, // يُدمج لاحقًا من النسخة المحلية إن وُجدت
      ticketCode: json['ticket_code']?.toString(),
      paymentReference: json['payment_reference']?.toString(),
      paymentGateway: json['payment_gateway']?.toString(),
      confirmedAt: asDate(json['confirmed_at']),
    );
  }

  // رأينا من الباك حتى الآن confirmed فقط. أي حالة غير معروفة تُعامل pending
  static BookingStatus _parseStatus(String? raw) => switch (raw?.toLowerCase()) {
    'confirmed' => BookingStatus.confirmed,
    'cancelled' || 'canceled' => BookingStatus.cancelled,
    'expired' => BookingStatus.expired,
    _ => BookingStatus.pending,
  };
}