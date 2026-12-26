class ApiEndpoints {
  static const register = '/auth/register';
  static const login = '/auth/login';
  
  static const forgotPassword = '/auth/forgot-password';

  // افتراض: المسار /auth/logout. تأكدي منه من طلب "03 - logout" في Postman
  static const logout = '/auth/logout';
  // قائمة الرحلات
  static const trips = '/trips';

  static String tripSeats(int tripId) => '/trips/$tripId/seats';
  static const reserve = '/bookings/reserve';

  // قائمة حجوزاتي (API 10): {{base_url}}/bookings
  static const bookings = '/bookings';
  // إلغاء الحجز (API 8): {{base_url}}/bookings/{{booking_id}}
  static String cancelBooking(int bookingId) => '/bookings/$bookingId';

  // بدء الدفع (API 10): {{base_url}}/bookings/{{booking_id}}/pay
  static String payBooking(int bookingId) => '/bookings/$bookingId/pay';

  // ───────── مسار السائق (staff) ─────────
  // رحلات السائق
  static const staffTrips = '/staff/trips';

  // مانيفست رحلة: ركابها وحالة صعود كل منهم
  static String staffManifest(int tripId) => '/staff/trips/$tripId/manifest';

// التحقق من تذكرة (مسح QR): POST
  static const staffVerifyTicket = '/staff/tickets/verify';

  // الملف الشخصي
  static const profile = '/profile';
  static const profileAvatar = '/profile/avatar';
  static const profilePassword = '/profile/password';

}
