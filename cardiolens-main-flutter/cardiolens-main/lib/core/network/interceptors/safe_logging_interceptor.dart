import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Debug-only HTTP logger that redacts Authorization headers, tokens, and
/// passwords to comply with Constitution Article 1 (Zero-Leak Token Security).
class SafeLoggingInterceptor extends Interceptor {
  static const Set<String> _redactedKeys = <String>{
    'authorization',
    'password',
    'access_token',
    'token',
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '[API ->] ${options.method} ${options.uri} '
        'body=${_sanitize(options.data)}',
      );
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (kDebugMode) {
      final isBinary = response.requestOptions.responseType == ResponseType.bytes;
      final summary = isBinary
          ? '<binary ${(response.data as List<int>?)?.length ?? 0} bytes>'
          : _sanitize(response.data);
      debugPrint(
        '[API <-] ${response.statusCode} ${response.requestOptions.path} '
        'data=$summary',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '[API !!] ${err.response?.statusCode ?? err.type.name} '
        '${err.requestOptions.path}: ${err.message}',
      );
    }
    handler.next(err);
  }

  dynamic _sanitize(dynamic value) {
    if (value is Map) {
      return value.map((key, v) {
        final lowerKey = key.toString().toLowerCase();
        if (_redactedKeys.contains(lowerKey)) {
          return MapEntry(key, '***REDACTED***');
        }
        return MapEntry(key, _sanitize(v));
      });
    }
    if (value is List) {
      return value.map(_sanitize).toList(growable: false);
    }
    return value;
  }
}
