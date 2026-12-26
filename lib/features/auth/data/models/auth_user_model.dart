import 'dart:convert';
import 'package:wijha_app/core/utils/json_parsing.dart';
import '../../domain/entities/auth_user.dart';

class AuthUserModel extends AuthUser {
  const AuthUserModel({
    super.id,
    required super.name,
    required super.email,
    required super.role,
  });

  // { id, name, email, role }
  // غياب role أو أي قيمة غير معروفة يُعامل كراكب، حتى لا ينكسر مسار الراكب
  static AuthUserModel? tryFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final role = raw['role']?.toString().trim().toLowerCase();
    return AuthUserModel(
      id: asInt(raw['id']),
      name: raw['name']?.toString() ?? '',
      email: raw['email']?.toString() ?? '',
      role: (role == null || role.isEmpty) ? 'passenger' : role,
    );
  }

  String toJsonString() =>
      jsonEncode({'id': id, 'name': name, 'email': email, 'role': role});

  static AuthUserModel? tryFromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return tryFromJson(jsonDecode(raw));
    } catch (_) {
      return null; // بيانات تالفة: كأن لا مستخدم محفوظ
    }
  }
}