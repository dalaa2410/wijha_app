import 'package:wijha_app/core/network/api_client.dart';
import 'package:wijha_app/core/network/api_endpoints.dart';
import 'package:wijha_app/core/network/api_exception.dart';
import '../models/auth_user_model.dart';

/// نتيجة دخول ناجح: الـ Token والمستخدم (إن أرسله الباك)
class AuthResult {
  final String token;
  final AuthUserModel? user;
  const AuthResult(this.token, this.user);
}

class AuthRemoteDataSource {
  final ApiClient client;
  AuthRemoteDataSource(this.client);

  // { success, data: { user: { id, name, email, role }, token } }
  Future<AuthResult> login(String email, String password) async {
    final json = await client.post(
      ApiEndpoints.login,
      body: {'email': email, 'password': password},
    );
    final data = json['data'];
    final token = (data is Map ? data['token'] : null) ?? json['token'];
    if (token == null) {
      throw const UnknownException('لم يصل رمز الدخول من الخادم');
    }
    return AuthResult(
      token.toString(),
      AuthUserModel.tryFromJson(data is Map ? data['user'] : null),
    );
  }

  Future<void> logout() async {
    final json = await client.post(ApiEndpoints.logout);
    if (json['success'] == false) {
      throw UnknownException(json['message']?.toString());
    }
  }

  Future<void> forgotPassword(String email) async {
    final json = await client.post(
      ApiEndpoints.forgotPassword,
      body: {'email': email},
    );
    if (json['success'] == false) {
      throw UnknownException(json['message']?.toString());
    }
  }

  // يرجع null إن لم يرسل الباك Token (التسجيل بلا دخول تلقائي)
  Future<AuthResult?> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final json = await client.post(
      ApiEndpoints.register,
      body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    if (json['success'] == false) {
      throw UnknownException(json['message']?.toString());
    }
    final data = json['data'];
    final token = (data is Map ? data['token'] : null) ?? json['token'];
    if (token == null) return null;
    return AuthResult(
      token.toString(),
      AuthUserModel.tryFromJson(data is Map ? data['user'] : null),
    );
  }
}