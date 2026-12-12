# الخطة التقنية المعتمدة — `001-backend-api-integration`

## تقسيم العمل (Spec-per-Spec)

- **SPEC-00 — التأسيس والحوكمة (Spec Kit Bootstrap):** إنشاء `constitution.md`, `rules.md`, `spec.md`, `plan.md`, `tasks.md`, `memory.md`.
- **SPEC-01 — طبقة الشبكة والأمان والمحوّلات (`core/`):**
  - إضافة `dio` و `flutter_secure_storage` إلى `pubspec.yaml`.
  - إنشاء `ApiConfig`, `TokenStorage`/`SecureTokenStorage`, `ApiException`, `AuthInterceptor`, `SafeLoggingInterceptor`, `ApiClient`, `HealthRepository`, `ClinicalFeatureMapper`, `DateFormatter`.
- **SPEC-02 — المصادقة وإدارة الجلسة وحماية المسارات (`auth/` + `router/`):**
  - إنشاء `UserModel`, `LoginResponseModel`.
  - إعادة بناء `AuthRepository` على `/api/auth/login` و `/api/auth/me`.
  - تحديث `AuthState`, `AuthCubit` (`restoreSession`, `signIn`, `signOut`, الاستماع لانتهاء الجلسة `401`).
  - تحديث `app_router.dart`, `LoginView`, `OnboardingView`, `UserMenuSheet`, `ServiceLocator`.
- **SPEC-03 — التنبؤ وسجل الحالات وتفاصيل الحالة (`assessment/`, `dashboard/`, `history/`):**
  - إنشاء DTOs (`PredictionRequestDto`, `SavedPredictionResponse`, `AssessmentPageDto`, `AssessmentSummaryDto`, `AssessmentDetailDto`, `LocalExplanationDto`, `ShapContributionDto`) + `AssessmentMapper`.
  - إعادة بناء `AssessmentRepository` للعمل مع `/api/predict`, `/api/assessments`, `/api/assessments/{id}`.
  - تحديث `AssessmentResult`, `AssessmentCubit`, `DashboardCubit`, `HistoryCubit` والواجهات المرتبطة.
- **SPEC-04 — رؤى الموديل والمقارنة وفحص التحيز وتقرير التدقيق PDF (`insights/`, `auditor/`):**
  - إنشاء DTOs (`ModelInfoResponseDto`, `ModelComparisonResponseDto`, إلخ).
  - إعادة بناء `InsightsRepository` للعمل مع `/api/model-info`, `/api/model-comparison`, `POST /api/audit-report`.
  - تحديث `InsightsCubit`, `AuditorCubit`, `PdfExportService`, وواجهات `ModelInsightsView`, `AuditorDashboardView`, `ModelComparisonView`, `BiasCheckView`, `AuditReportView`.
- **SPEC-05 — الاختبارات الشاملة والمراجعة النهائية:**
  - كتابة Unit Tests لـ `ClinicalFeatureMapper`, DTOs, `AuthInterceptor`, `AuthCubit`, `AssessmentCubit`.
  - اجتياز `flutter analyze` (0 issues) و `flutter test` (100% pass).
