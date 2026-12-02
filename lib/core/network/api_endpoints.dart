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

  // إلغاء الحجز (API 8): {{base_url}}/bookings/{{booking_id}}
  static String cancelBooking(int bookingId) => '/bookings/$bookingId';

  // بدء الدفع (API 10): {{base_url}}/bookings/{{booking_id}}/pay
  static String payBooking(int bookingId) => '/bookings/$bookingId/pay';
}
