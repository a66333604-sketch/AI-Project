import '../../core/network/api_client.dart';
import '../../core/network/health_repository.dart';
import '../../core/network/interceptors/auth_interceptor.dart';
import '../../core/pdf/pdf_export_service.dart';
import '../../core/permissions/permission_service.dart';
import '../../core/storage/secure_token_storage.dart';
import '../../features/assessment/data/assessment_repository.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/insights/data/insights_repository.dart';

/// Lightweight, zero-overhead dependency container for repositories & services.
class ServiceLocator {
  ServiceLocator._();

  static final ServiceLocator instance = ServiceLocator._();

  // Security & Network
  late final TokenStorage tokenStorage = SecureTokenStorage();
  late final AuthInterceptor authInterceptor = AuthInterceptor(
    tokenStorage: tokenStorage,
  );
  late final ApiClient apiClient = ApiClient(authInterceptor: authInterceptor);
  late final HealthRepository healthRepository = HealthRepository(
    apiClient: apiClient,
  );

  // Device & Export Services
  late final PermissionService permissionService = PermissionService();
  late final PdfExportService pdfExportService = PdfExportService(
    permissionService: permissionService,
  );

  // Feature Repositories
  late final AuthRepository authRepository = RemoteAuthRepository(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
  );
  late final AssessmentRepository assessmentRepository =
      RemoteAssessmentRepository(apiClient: apiClient);
  late final InsightsRepository insightsRepository = RemoteInsightsRepository(
    apiClient: apiClient,
  );

  void clearSessionCaches() {
    assessmentRepository.clearCache();
    insightsRepository.clearCache();
  }

  void dispose() {
    assessmentRepository.dispose();
  }
}
