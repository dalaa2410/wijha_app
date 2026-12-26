import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  final _storage = const FlutterSecureStorage();
  static const _key = 'auth_token';
  static const _userKey = 'auth_user';

  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (e) {
      if (kDebugMode) debugPrint('TokenStorage.read failed: $e');
      // البيانات المشفّرة تالفة (غالبًا بعد إعادة تثبيت التطبيق):
      // نمسح التخزين ونتصرف كأنه لا يوجد Token
      await _wipe();
      return null;
    }
  }

  Future<void> save(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (e) {
      if (kDebugMode) debugPrint('TokenStorage.save failed: $e');
      // إن كان التخزين تالفًا نمسحه ونحاول مرة واحدة فقط
      await _wipe();
      await _storage.write(key: _key, value: token);
    }
  }

  // بيانات المستخدم (JSON نصي): الاسم والبريد والدور
  Future<String?> readUserJson() async {
    try {
      return await _storage.read(key: _userKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUserJson(String json) async {
    try {
      await _storage.write(key: _userKey, value: json);
    } catch (_) {}
  }

  Future<void> clearUser() async {
    try {
      await _storage.delete(key: _userKey);
    } catch (_) {}
  }

  // يمسح الـ Token وبيانات المستخدم معًا (تسجيل الخروج أو انتهاء الجلسة)
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (e) {
      if (kDebugMode) debugPrint('TokenStorage.clear failed: $e');
    }
    await clearUser();
  }

  Future<void> _wipe() async {
    try {
      await _storage.deleteAll();
    } catch (_) {}
  }
}