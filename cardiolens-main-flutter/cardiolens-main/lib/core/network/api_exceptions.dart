import 'package:dio/dio.dart';

/// Typed hierarchy of backend & network failures mapped from [DioException].
sealed class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
  });

  /// Human-readable error message safe to show directly in the UI.
  final String message;

  /// HTTP status code when the server responded, otherwise `null`.
  final int? statusCode;

  @override
  String toString() => '$runtimeType(statusCode: $statusCode, message: $message)';
}

final class UnauthorizedException extends ApiException {
  const UnauthorizedException({
    super.message = 'Your session has expired. Please sign in again.',
    super.statusCode = 401,
  });
}

final class ForbiddenException extends ApiException {
  const ForbiddenException({
    super.message = 'You do not have permission to perform this action.',
    super.statusCode = 403,
  });
}

final class NotFoundException extends ApiException {
  const NotFoundException({
    super.message = 'The requested record could not be found.',
    super.statusCode = 404,
  });
}

/// FastAPI 422 `HTTPValidationError` with parsed field-level error map.
final class ValidationApiException extends ApiException {
  const ValidationApiException({
    super.message = 'Please check the highlighted inputs and try again.',
    super.statusCode = 422,
    this.fieldErrors = const <String, String>{},
  });

  /// Map of API field key (e.g. `trestbps`, `email`) -> validation message.
  final Map<String, String> fieldErrors;
}

final class ServiceUnavailableException extends ApiException {
  const ServiceUnavailableException({
    super.message =
        'The prediction model or assessment database is temporarily unavailable.',
    super.statusCode = 503,
  });
}

final class NetworkException extends ApiException {
  const NetworkException({
    super.message =
        'Could not reach the CardioLens server. Check your internet connection and try again.',
  });
}

final class ServerException extends ApiException {
  const ServerException({
    super.message = 'An unexpected server error occurred. Please try again.',
    super.statusCode,
  });
}

/// Maps any [DioException] into a clean, typed [ApiException].
ApiException mapDioException(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const NetworkException(
        message: 'The server took too long to respond. Please try again.',
      );
    case DioExceptionType.connectionError:
    case DioExceptionType.badCertificate:
      return const NetworkException();
    case DioExceptionType.cancel:
      return const NetworkException(message: 'Request was cancelled.');
    case DioExceptionType.badResponse:
      return _mapResponseStatus(error.response);
    case DioExceptionType.unknown:
      if (error.response != null) {
        return _mapResponseStatus(error.response);
      }
      return const NetworkException();
  }
}

ApiException _mapResponseStatus(Response<dynamic>? response) {
  final status = response?.statusCode;
  final data = response?.data;
  final detailMessage = _extractDetailMessage(data);

  return switch (status) {
    401 => UnauthorizedException(
        message: detailMessage ?? 'Invalid credentials or expired session.',
      ),
    403 => ForbiddenException(
        message: detailMessage ??
            'You do not have permission to access this resource.',
      ),
    404 => NotFoundException(
        message: detailMessage ?? 'The requested resource was not found.',
      ),
    422 => _parseValidationError(data),
    503 => ServiceUnavailableException(
        message: detailMessage ??
            'The model or assessment database is temporarily unavailable.',
      ),
    _ => ServerException(
        statusCode: status,
        message: detailMessage ??
            'Server returned an error${status != null ? ' ($status)' : ''}. Please try again.',
      ),
  };
}

String? _extractDetailMessage(dynamic data) {
  if (data is Map<String, dynamic>) {
    final detail = data['detail'];
    if (detail is String && detail.trim().isNotEmpty) {
      return detail.trim();
    }
    final message = data['message'];
    if (message is String && message.trim().isNotEmpty) {
      return message.trim();
    }
  }
  return null;
}

ValidationApiException _parseValidationError(dynamic data) {
  final fieldErrors = <String, String>{};
  final messages = <String>[];

  if (data is Map<String, dynamic>) {
    final detail = data['detail'];
    if (detail is List) {
      for (final item in detail) {
        if (item is! Map<String, dynamic>) continue;
        final msg = (item['msg'] as String?)?.trim() ?? 'Invalid value';
        final loc = item['loc'];
        String? fieldKey;
        if (loc is List && loc.isNotEmpty) {
          // FastAPI loc looks like ["body", "trestbps"] or ["query", "patient_id"]
          final last = loc.last;
          if (last is String) {
            fieldKey = last;
          }
        }
        if (fieldKey != null && fieldKey.isNotEmpty) {
          fieldErrors[fieldKey] = msg;
        }
        messages.add(msg);
      }
    } else if (detail is String && detail.trim().isNotEmpty) {
      messages.add(detail.trim());
    }
  }

  return ValidationApiException(
    message: messages.isNotEmpty
        ? messages.first
        : 'Please verify your input values and try again.',
    fieldErrors: fieldErrors,
  );
}
