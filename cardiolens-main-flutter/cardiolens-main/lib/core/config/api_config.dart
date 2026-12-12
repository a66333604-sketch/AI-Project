/// Centralized API configuration, timeouts, and endpoint paths.
///
/// Override [baseUrl] at build/run time using:
/// `flutter run --dart-define=API_BASE_URL=https://your-host`
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://ai-project-production-4dcb8963.up.railway.app',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 15);

  // Authentication
  static const String loginPath = '/api/auth/login';
  static const String mePath = '/api/auth/me';

  // Health
  static const String healthPath = '/api/health';

  // Prediction & Assessments (DOCTOR)
  static const String predictPath = '/api/predict';
  static const String assessmentsPath = '/api/assessments';
  static String assessmentDetailPath(int id) => '/api/assessments/$id';

  // Model Insights (DOCTOR & AUDITOR)
  static const String modelInfoPath = '/api/model-info';
  static const String modelComparisonPath = '/api/model-comparison';

  // Audit Report PDF (AUDITOR)
  static const String auditReportPath = '/api/audit-report';

  /// Endpoints that do not require an `Authorization: Bearer` header.
  static const Set<String> publicPaths = <String>{
    loginPath,
    healthPath,
  };
}
