# جدول المهام — `001-backend-api-integration`

## SPEC-00: التأسيس والحوكمة (Spec Kit Bootstrap)
- [x] T0.1 إنشاء `.specify/memory/constitution.md`
- [x] T0.2 إنشاء `.specify/memory/rules.md`
- [x] T0.3 إنشاء `.specify/specs/001-backend-api-integration/{spec.md, plan.md, tasks.md}`
- [x] T0.4 إنشاء `memory.md` في جذر المشروع

## SPEC-01: طبقة الشبكة والأمان والمحوّلات (`core/`)
- [x] T1.1 إضافة `dio` و `flutter_secure_storage` إلى `pubspec.yaml` وتشغيل `flutter pub get`
- [x] T1.2 إنشاء `lib/core/config/api_config.dart`
- [x] T1.3 إنشاء `lib/core/storage/secure_token_storage.dart`
- [x] T1.4 إنشاء `lib/core/network/api_exceptions.dart`
- [x] T1.5 إنشاء `lib/core/network/interceptors/auth_interceptor.dart` و `safe_logging_interceptor.dart`
- [x] T1.6 إنشاء `lib/core/network/api_client.dart` و `lib/core/network/health_repository.dart`
- [x] T1.7 إنشاء `lib/core/utils/clinical_feature_mapper.dart` و `lib/core/utils/date_formatter.dart`
- [x] T1.8 التحقق بـ `flutter analyze`

## SPEC-02: المصادقة وإدارة الجلسة وحماية المسارات (`auth/` + `router/`)
- [x] T2.1 إنشاء `UserModel` و `LoginResponseModel`
- [x] T2.2 تحديث `AuthRepository` للربط مع `POST /api/auth/login` و `GET /api/auth/me` + `SecureTokenStorage`
- [x] T2.3 تحديث `AuthState` و `AuthCubit` (`restoreSession`, `signIn`, `signOut`, session expiry listener)
- [x] T2.4 تحديث `ServiceLocator`, `CardioLensApp`, `app_router.dart` (auth + role guards), `LoginView`, `OnboardingView`, `UserMenuSheet`
- [x] T2.5 التحقق بـ `flutter analyze`

## SPEC-03: التنبؤ وسجل الحالات وتفاصيل الحالة (`assessment/`, `dashboard/`, `history/`)
- [x] T3.1 إنشاء DTOs التقييم والتنبؤ (`PredictionRequestDto`, `AssessmentDtos`) و `AssessmentMapper`
- [x] T3.2 تحديث `AssessmentResult` و `AssessmentRepository` للربط مع `/api/predict`, `/api/assessments`, `/api/assessments/{id}`
- [x] T3.3 تحديث `AssessmentCubit`, `DashboardCubit`, `HistoryCubit` وحالات التحميل والخطأ والـ Pagination
- [x] T3.4 تحديث `ClinicianDashboardView`, `HistoryView`, `CaseDetailView`, `AssessmentResultView`, `AssessmentErrorView`
- [x] T3.5 التحقق بـ `flutter analyze`

## SPEC-04: رؤى الموديل والمقارنة وفحص التحيز وتقرير التدقيق PDF (`insights/`, `auditor/`)
- [x] T4.1 إنشاء DTOs (`ModelInfoResponseDto`, `ModelComparisonResponseDto`, إلخ)
- [x] T4.2 تحديث `InsightsRepository` للربط مع `/api/model-info`, `/api/model-comparison`, `POST /api/audit-report`
- [x] T4.3 تحديث `PdfExportService` لدعم حفظ ومشاركة الـ PDF bytes القادمة من الباك اند
- [x] T4.4 تحديث `InsightsCubit`, `AuditorCubit` وواجهات `ModelInsightsView`, `AuditorDashboardView`, `ModelComparisonView`, `BiasCheckView`, `AuditReportView`
- [x] T4.5 التحقق بـ `flutter analyze`

## SPEC-05: الاختبارات الشاملة والمراجعة النهائية
- [x] T5.1 كتابة اختبارات `ClinicalFeatureMapper` و `DateFormatter`
- [x] T5.2 كتابة اختبارات JSON Parsing لجميع الـ DTOs + `ValidationApiException`
- [x] T5.3 كتابة اختبارات `AuthInterceptor` و `AuthCubit` و `AssessmentCubit`
- [x] T5.4 تشغيل `flutter analyze` و `flutter test` والتحقق من 0 issues و 100% pass
- [x] T5.5 تحديث `memory.md` وإغلاق جميع الـ Specs
