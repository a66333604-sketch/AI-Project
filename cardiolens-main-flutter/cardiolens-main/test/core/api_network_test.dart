import 'package:cardiolens/core/config/api_config.dart';
import 'package:cardiolens/core/network/api_exceptions.dart';
import 'package:cardiolens/core/network/interceptors/auth_interceptor.dart';
import 'package:cardiolens/core/storage/secure_token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<void> clearSession() async => _token = null;

  @override
  Future<String?> getAccessToken() async => _token;

  @override
  Future<bool> hasAccessToken() async => _token != null && _token!.isNotEmpty;

  @override
  Future<void> saveAccessToken(String token) async => _token = token;
}

class _CapturingRequestHandler extends RequestInterceptorHandler {
  RequestOptions? forwarded;

  @override
  void next(RequestOptions requestOptions) {
    forwarded = requestOptions;
  }
}

class _CapturingErrorHandler extends ErrorInterceptorHandler {
  DioException? forwarded;

  @override
  void next(DioException err) {
    forwarded = err;
  }
}

void main() {
  group('AuthInterceptor', () {
    test('attaches Authorization Bearer header on protected endpoints',
        () async {
      final storage = _InMemoryTokenStorage();
      await storage.saveAccessToken('jwt-secret-123');
      final interceptor = AuthInterceptor(tokenStorage: storage);

      final options = RequestOptions(path: ApiConfig.assessmentsPath);
      final handler = _CapturingRequestHandler();
      await interceptor.onRequest(options, handler);

      expect(handler.forwarded?.headers['Authorization'], 'Bearer jwt-secret-123');
    });

    test('does not attach Authorization header on public endpoints', () async {
      final storage = _InMemoryTokenStorage();
      await storage.saveAccessToken('jwt-secret-123');
      final interceptor = AuthInterceptor(tokenStorage: storage);

      final loginOptions = RequestOptions(path: ApiConfig.loginPath);
      final handler = _CapturingRequestHandler();
      await interceptor.onRequest(loginOptions, handler);

      expect(handler.forwarded?.headers.containsKey('Authorization'), isFalse);
    });

    test('clears stored token and invokes onUnauthorized on 401 response',
        () async {
      final storage = _InMemoryTokenStorage();
      await storage.saveAccessToken('expired-token');
      var unauthorizedCalled = false;

      final interceptor = AuthInterceptor(
        tokenStorage: storage,
        onUnauthorized: () => unauthorizedCalled = true,
      );

      final requestOptions = RequestOptions(path: ApiConfig.mePath);
      final err = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 401,
        ),
      );
      final handler = _CapturingErrorHandler();
      await interceptor.onError(err, handler);

      expect(unauthorizedCalled, isTrue);
      expect(await storage.getAccessToken(), isNull);
    });
  });

  group('mapDioException', () {
    test('parses FastAPI 422 HTTPValidationError into fieldErrors map', () {
      final requestOptions = RequestOptions(path: ApiConfig.predictPath);
      final err = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 422,
          data: <String, dynamic>{
            'detail': [
              {
                'loc': ['body', 'trestbps'],
                'msg': 'Input should be greater than or equal to 80',
                'type': 'greater_than_equal',
              },
            ],
          },
        ),
      );

      final mapped = mapDioException(err);
      expect(mapped, isA<ValidationApiException>());
      final validation = mapped as ValidationApiException;
      expect(
        validation.fieldErrors['trestbps'],
        'Input should be greater than or equal to 80',
      );
    });

    test('maps 403 and 503 to ForbiddenException and ServiceUnavailableException',
        () {
      final requestOptions = RequestOptions(path: ApiConfig.predictPath);

      final err403 = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 403,
          data: <String, dynamic>{'detail': 'Doctor role required'},
        ),
      );
      expect(mapDioException(err403), isA<ForbiddenException>());
      expect(mapDioException(err403).message, 'Doctor role required');

      final err503 = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 503,
        ),
      );
      expect(mapDioException(err503), isA<ServiceUnavailableException>());
    });
  });
}
