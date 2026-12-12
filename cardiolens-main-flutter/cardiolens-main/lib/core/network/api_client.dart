import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../config/api_config.dart';
import 'api_exceptions.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/safe_logging_interceptor.dart';

/// Centralized HTTP client built on [Dio] with automatic Bearer injection,
/// redacted debug logging, and unified [ApiException] mapping.
class ApiClient {
  ApiClient({
    required AuthInterceptor authInterceptor,
    String? baseUrl,
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? ApiConfig.baseUrl,
                connectTimeout: ApiConfig.connectTimeout,
                receiveTimeout: ApiConfig.receiveTimeout,
                sendTimeout: ApiConfig.sendTimeout,
                headers: const <String, dynamic>{
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            ) {
    if (dio == null) {
      _dio.interceptors.addAll(<Interceptor>[
        authInterceptor,
        SafeLoggingInterceptor(),
      ]);
    }
  }

  final Dio _dio;

  Dio get rawDio => _dio;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      return _expectJsonMap(response.data);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? data,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: data,
        cancelToken: cancelToken,
      );
      return _expectJsonMap(response.data);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Sends a `POST` request expecting a binary payload (e.g. `application/pdf`).
  Future<Uint8List> postBytes(
    String path, {
    Map<String, dynamic>? data,
    String accept = 'application/pdf',
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<List<int>>(
        path,
        data: data,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.bytes,
          headers: <String, dynamic>{
            'Accept': accept,
          },
        ),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw const ServerException(
          message: 'Server returned an empty PDF document.',
        );
      }
      return Uint8List.fromList(bytes);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Map<String, dynamic> _expectJsonMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw const ServerException(
      message: 'Unexpected response format received from the server.',
    );
  }
}
