import '../entities/auth_user.dart';

abstract class AuthRepository {
  Future<void> login(String email, String password);
  Future<void> logout();
  Future<void> forgotPassword(String email);
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  });

  // المستخدم المحفوظ من آخر دخول (null إن لم يوجد، مثل جلسة قديمة)
  Future<AuthUser?> getCurrentUser();
}