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
}