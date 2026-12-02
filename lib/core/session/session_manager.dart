import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:wijha_app/core/network/token_storage.dart';

/// المسؤول عن حالة الجلسة: هل المستخدمة مسجّلة دخولها، ومسح كل بياناتها عند الخروج.
/// لا يعرف شيئًا عن الشاشات: يعلن فقط (عبر onExpired) أن الجلسة انتهت،
/// وتتولى الواجهة (main.dart) الانتقال لشاشة الترحيب.
class SessionManager {
  final TokenStorage _tokens;
  final List<Future<void> Function()> _cleanups;
  final _expiredController = StreamController<String?>.broadcast();

  SessionManager(
    this._tokens, {
    List<Future<void> Function()> cleanups = const [],
  }) : _cleanups = cleanups;

  /// يصدر رسالة (أو null) عند انتهاء الجلسة تلقائيًا (401)
  Stream<String?> get onExpired => _expiredController.stream;

  Future<bool> hasSession() async {
    final token = await _tokens.read();
    return token != null && token.isNotEmpty;
  }

  /// يمسح الـ Token وكل البيانات المحلية المرتبطة بالمستخدمة (مثل حجوزاتي)
  Future<void> clear() async {
    await _tokens.clear();
    for (final cleanup in _cleanups) {
      try {
        await cleanup();
      } catch (e) {
        if (kDebugMode) debugPrint('SessionManager cleanup failed: $e');
      }
    }
  }

  /// يُستدعى عند وصول 401 من الباك. إن لم يكن هناك Token أصلًا نتجاهله،
  /// فلا تتكرر المعالجة إن وصلت عدة ردود 401 معًا.
  Future<void> expire([String? message]) async {
    if (!await hasSession()) return;
    await clear();
    _expiredController.add(message);
  }
}