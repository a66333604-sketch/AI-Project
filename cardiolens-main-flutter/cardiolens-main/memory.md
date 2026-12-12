# Project Memory — CardioLens Backend API Integration (`TODO / DOING / DONE`)

> **بروتوكول التحديث (Spec-per-Spec Protocol):**
> - يُحدَّث هذا الملف عند بداية كل Spec (نقل من `TODO` ← `DOING`) وعند اكتماله واجتياز `flutter analyze` و`flutter test` (نقل من `DOING` ← `DONE`).
> - المرجع الدستوري: [.specify/memory/constitution.md](.specify/memory/constitution.md)
> - قواعد التنفيذ: [.specify/memory/rules.md](.specify/memory/rules.md)
> - المواصفات: [.specify/specs/001-backend-api-integration/spec.md](.specify/specs/001-backend-api-integration/spec.md)
> - الخطة التقنية: [.specify/specs/001-backend-api-integration/plan.md](.specify/specs/001-backend-api-integration/plan.md)
> - تفصيل المهام: [.specify/specs/001-backend-api-integration/tasks.md](.specify/specs/001-backend-api-integration/tasks.md)

---

## الحالة الحالية (Current Status)
- **المرحلة النشطة:** اكتملت جميع الـ 6 Specs بنجاح (`SPEC-00` ← `SPEC-05`) — **0 أخطاء تحليل (`dart analyze`)** · **19/19 اختباراً ناجحاً (`flutter test`)** · 0 مخالفات دستورية.
- **القرارات المعتمدة:**
  1. استخدام `dio` + `flutter_secure_storage` لتخزين الـ JWT Token وإرسال `Authorization: Bearer <token>`.
  2. Base URL الافتراضي: `https://ai-project-production-4dcb8963.up.railway.app` (قابل للتخصيص عبر `--dart-define=API_BASE_URL`).
  3. ربط جميع الـ 9 endpoints في OpenAPI 3.1.0 (`login`, `me`, `health`, `predict`, `assessments`, `assessments/{id}`, `model-info`, `model-comparison`, `audit-report`).
  4. فصل كامل بين صلاحيات `DOCTOR` و `AUDITOR` مع مسح فوري للجلسة عند `401` أو `signOut`.

---

## DOING (قيد التنفيذ حالياً)

> *(لا توجد Specs قيد التنفيذ — اكتملت الخطة بالكامل)*

---

## TODO (مخطط للتنفيذ — Spec per Spec)

> *(لا توجد Specs متبقية في TODO)*

---

## DONE (مكتمل ومُتحقق منه)

- [x] **SPEC-05 — الاختبارات الشاملة والمراجعة النهائية** · *2026-12-07*
  - إضافة دعم Dependency Injection في `CardioLensApp` لاختبارات الواجهة المعزولة بدون شبكة.
  - كتابة وتشغيل:
    - `test/core/clinical_feature_mapper_test.dart` (اختبارات التحويل ثنائي الاتجاه للـ 13 مدخل إكلينيكي و `DateFormatter`).
    - `test/core/api_network_test.dart` (اختبارات `AuthInterceptor` للـ Bearer token وتنظيف الجلسة عند `401` + تحليل أخطاء FastAPI `422` و `403` و `503`).
    - `test/features/dtos_and_cubits_test.dart` (اختبارات JSON Parsing لـ `LoginResponse`, `SavedPredictionResponse`, `AuditorModelInfoResponse`, `ModelComparisonResponse`, و `AuthCubit`).
    - تحديث `test/widget_test.dart` (اختبارات Onboarding/Login/Doctor/Auditor مع فحص WCAG الآلي `androidTapTargetGuideline` و `labeledTapTargetGuideline`).
  - التحقق النهائي: `dart analyze` (**No issues found!**) + `flutter test` (**19/19 passed**).

- [x] **SPEC-04 — رؤى الموديل والمقارنة وفحص التحيز وتقرير التدقيق PDF (`insights/`, `auditor/`)** · *2026-12-07*
  - بناء `model_insights_dtos.dart` المتطابق مع OpenAPI 3.1.0 (`ModelInfoResponseDto`, `AuditorModelInfoResponse`, `ModelComparisonResponseDto`, `BiasCheckDto`, `ExplanationStabilityDto`, `ReviewChecklistDto`, `AuditReportStatusDto`).
  - إعادة بناء `InsightsRepository` (`RemoteInsightsRepository`) للربط الفعلي مع `GET /api/model-info`, `GET /api/model-comparison`, و `POST /api/audit-report` (تنزيل PDF bytes) + دعم `PdfExportService.saveAuditReportBytes`.
  - تحديث `InsightsCubit`, `AuditorCubit` وواجهات `ModelInsightsView`, `AuditorDashboardView`, `ModelComparisonView`, `BiasCheckView`, `AuditReportView` بالبيانات الحية مع حالات التحميل والخطأ و Pull-to-Refresh.
  - التحقق: `dart analyze` (**No issues found!**).

- [x] **SPEC-03 — التنبؤ وسجل الحالات وتفاصيل الحالة (`assessment/`, `dashboard/`, `history/`)** · *2026-12-07*
  - بناء `assessment_dtos.dart` (`SavedPredictionResponseDto`, `AssessmentPageDto`, `AssessmentSummaryDto`, `AssessmentDetailDto`, `LocalExplanationDto`, `ShapContributionDto`) و `AssessmentMapper`.
  - إعادة بناء `AssessmentRepository` (`RemoteAssessmentRepository`) للربط الفعلي مع `POST /api/predict`، `GET /api/assessments`، و `GET /api/assessments/{id}` مع كاش تفاعلي (`casesStream`) وتفريغ عند `signOut`.
  - تحديث `AssessmentCubit`, `DashboardCubit`, `HistoryCubit` والواجهات (`ClinicianDashboardView`, `HistoryView`, `CaseDetailView`, `AssessmentErrorView`) بدعم التحميل، الخطأ، Retry، الـ Pagination، و Pull-to-Refresh.
  - التحقق: `dart analyze` (**No issues found!**).

- [x] **SPEC-02 — المصادقة وإدارة الجلسة وحماية المسارات (`auth/` + `router/`)** · *2026-12-07*
  - إنشاء `UserModel` و `LoginResponseModel` وإعادة بناء `AuthRepository` (`RemoteAuthRepository`) للربط مع `POST /api/auth/login` و `GET /api/auth/me` وتخزين الـ JWT عبر `SecureTokenStorage`.
  - تحديث `AuthState` و `AuthCubit` (`restoreSession`, `signIn`, `signOut`, `handleUnauthorized`) وحماية المسارات في `app_router.dart` مع الفصل الصارم بين `DOCTOR` و `AUDITOR`.
  - التحقق: `dart analyze` (**No issues found!**).

- [x] **SPEC-01 — طبقة الشبكة والأمان والمحوّلات (`core/`)** · *2026-12-07*
  - إضافة `dio 5.11.1` و `flutter_secure_storage 11.2.0` إلى `pubspec.yaml`.
  - بناء `ApiConfig`, `TokenStorage`/`SecureTokenStorage`, `ApiException` (sealed class + FastAPI `422` parser), `AuthInterceptor`, `SafeLoggingInterceptor` (Redacted), `ApiClient`, `HealthRepository`, `ClinicalFeatureMapper`, و `DateFormatter`.
  - التحقق: `dart analyze` (**No issues found!**).

- [x] **SPEC-00 — التأسيس والحوكمة (Spec Kit Bootstrap)** · *2026-12-07*
  - اعتماد خطة الربط الكاملة للـ 9 endpoints مع `dio` و `flutter_secure_storage`.
  - إنشاء الدستور [.specify/memory/constitution.md](.specify/memory/constitution.md)، القواعد [.specify/memory/rules.md](.specify/memory/rules.md)، المواصفات `spec.md`، الخطة `plan.md`، جدول المهام `tasks.md`، وملف الذاكرة `memory.md`.
