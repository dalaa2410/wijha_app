import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// يطبع الطلبات والردود في سجل التشغيل (للتطوير فقط)،
/// لكنه لا يطبع أجسام مسارات /auth/ لأنها تحوي كلمة المرور والـ Token.
class SafeLogInterceptor extends Interceptor {
  // مسارات فيها كلمات مرور أو رموز تذاكر أو بريد ركاب: لا نطبع أجسامها
  bool _isSensitive(RequestOptions o) =>
      o.path.contains('/auth/') ||
      o.path.contains('/staff/') ||
      o.path.contains('/bookings');
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('--> ${options.method} ${options.uri}');
    if (!_isSensitive(options) && options.data != null) {
      debugPrint('    body: ${options.data}');
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final o = response.requestOptions;
    debugPrint('<-- ${response.statusCode} ${o.method} ${o.uri}');
    if (!_isSensitive(o)) {
      debugPrint('    ${response.data}');
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final o = err.requestOptions;
    debugPrint(
      '<-- ERROR ${err.response?.statusCode ?? err.type.name} '
      '${o.method} ${o.uri}',
    );
    if (!_isSensitive(o) && err.response?.data != null) {
      debugPrint('    ${err.response?.data}');
    }
    handler.next(err);
  }
}