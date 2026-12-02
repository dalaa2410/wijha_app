import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'token_storage.dart';

// يمر عليه كل طلب قبل خروجه ويضيف الـ Token إن وُجد،
// وإن عاد الرد 401 لطلب كان يحمل Token فالجلسة انتهت: نستدعي onUnauthorized
class AuthInterceptor extends Interceptor {
  final TokenStorage storage;
  final Future<void> Function()? onUnauthorized;

  AuthInterceptor(this.storage, {this.onUnauthorized});

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await storage.read();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final path = err.requestOptions.path;

    // مسارات /auth/ ترد 401 عند خطأ كلمة المرور، وليس معناها انتهاء جلسة
    final isAuthPath = path.contains('/auth/');
    final hadToken = err.requestOptions.headers.containsKey('Authorization');

    if (err.response?.statusCode == 401 && hadToken && !isAuthPath) {
      if (kDebugMode) debugPrint('401 على $path: انتهت الجلسة');
      unawaited(onUnauthorized?.call() ?? Future<void>.value());
    }

    // نكمل الخطأ كما كان: ApiClient يحوّله إلى UnauthorizedException
    handler.next(err);
  }
}