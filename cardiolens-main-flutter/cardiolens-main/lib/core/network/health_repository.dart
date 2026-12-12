import '../config/api_config.dart';
import 'api_client.dart';
import 'api_exceptions.dart';

class HealthStatus {
  const HealthStatus({
    required this.isHealthy,
    required this.details,
  });

  final bool isHealthy;
  final Map<String, dynamic> details;
}

/// Public health check client for `GET /api/health`.
class HealthRepository {
  const HealthRepository({required this._apiClient});

  final ApiClient _apiClient;

  Future<HealthStatus> checkHealth() async {
    try {
      final json = await _apiClient.getJson(ApiConfig.healthPath);
      return HealthStatus(isHealthy: true, details: json);
    } on ApiException catch (e) {
      return HealthStatus(
        isHealthy: false,
        details: <String, dynamic>{'error': e.message},
      );
    }
  }
}
