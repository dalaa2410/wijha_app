import 'package:wijha_app/core/network/token_storage.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/auth_user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remote;
  final TokenStorage storage;
  AuthRepositoryImpl(this.remote, this.storage);

  @override
  Future<void> login(String email, String password) async {
    final result = await remote.login(email, password);
    await storage.save(result.token);
    await _saveUser(result.user);
  }

  @override
  Future<void> forgotPassword(String email) => remote.forgotPassword(email);

  @override
  Future<void> logout() async {
    try {
      await remote.logout().timeout(const Duration(seconds: 5));
    } catch (_) {
      // نكمل مسح الجلسة المحلية حتى لو تعذّر الوصول للخادم
    } finally {
      await storage.clear();
    }
  }

  @override
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final result = await remote.register(
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
    if (result == null || result.token.isEmpty) return false;
    await storage.save(result.token);
    await _saveUser(result.user);
    return true;
  }

  @override
  Future<AuthUser?> getCurrentUser() async =>
      AuthUserModel.tryFromJsonString(await storage.readUserJson());

  // إن لم يرسل الباك مستخدمًا نمسح القديم، فلا يبقى دور قديم من حساب سابق
  Future<void> _saveUser(AuthUserModel? user) async {
    if (user == null) {
      await storage.clearUser();
      return;
    }
    await storage.saveUserJson(user.toJsonString());
  }
}