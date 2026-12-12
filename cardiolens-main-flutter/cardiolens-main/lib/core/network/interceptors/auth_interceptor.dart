import 'dart:async';

import 'package:dio/dio.dart';

import '../../config/api_config.dart';
import '../../storage/secure_token_storage.dart';

/// Attaches `Authorization: Bearer <token>` to all protected endpoints and
/// triggers session cleanup when the server responds with `401 Unauthorized`.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._tokenStorage,
    this._onUnauthorized,
  });

  final TokenStorage _tokenStorage;
  void Function()? _onUnauthorized;

  /// Allows wiring the unauthorized callback after [AuthCubit] is constructed.
  set onUnauthorized(void Function()? callback) {
    _onUnauthorized = callback;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isPublicPath(options.path)) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;

    if (statusCode == 401 && !_isPublicPath(path)) {
      await _tokenStorage.clearSession();
      _onUnauthorized?.call();
    }

    handler.next(err);
  }

  bool _isPublicPath(String path) {
    final normalized = path.split('?').first;
    return ApiConfig.publicPaths.contains(normalized);
  }
}
