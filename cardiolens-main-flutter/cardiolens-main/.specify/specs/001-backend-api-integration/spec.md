# المواصفات الوظيفية — CardioLens Backend API Integration (`001-backend-api-integration`)

- **الـ Base URL:** `https://ai-project-production-4dcb8963.up.railway.app`
- **عقد الـ API:** OpenAPI 3.1.0 (`CardioLens API v1.0.0`)
- **الأمان:** `HTTPBearer` (JWT) مخزن عبر `flutter_secure_storage`

---

## المتطلبات الوظيفية (Functional Requirements)

### FR-01: المصادقة وإدارة الجلسة الآمنة
- تسجيل الدخول عبر `POST /api/auth/login` بـ `{ email, password }`.
- حفظ `access_token` في `FlutterSecureStorage`.
- استعادة الجلسة عند تشغيل التطبيق عبر `GET /api/auth/me` إذا وُجد توكن محفوظ.
- توجيه المستخدم تلقائياً بناءً على `user.role` (`DOCTOR` ← `/clinician/home`، `AUDITOR` ← `/auditor`).
- عند `401 Unauthorized` أو الضغط على Sign Out: مسح التوكن وكاش الجلسة والعودة إلى `/login`.

### FR-02: التحقق من صحة الخدمة (Health Check)
- توفير `GET /api/health` للتحقق من جاهزية السيرفر وقاعدة البيانات والموديل (`200` / `503`).

### FR-03: تنفيذ التنبؤ الإكلينيكي (`POST /api/predict` — Doctor فقط)
- تحويل الـ 13 مدخل من `AssessmentInput` إلى `PredictionRequest` مطابق لـ OpenAPI.
- استقبال `SavedPredictionResponse` وعرض النتيجة والـ Local SHAP (`contributions`) و`disclaimer` في `AssessmentResultView`.
- التعامل مع أخطاء `422` (ربطها بحقول الفورم)، `403`، `503`، وانقطاع الشبكة.

### FR-04: سجل التقييمات وتفاصيل الحالة (`GET /api/assessments` و `GET /api/assessments/{id}` — Doctor فقط)
- `DashboardCubit`: جلب أحدث 3 حالات (`limit=3`) وعرض إجمالي الحالات من `AssessmentPage.total`.
- `HistoryCubit`: بحث بـ `patient_id` (أرقام فقط)، فلترة بـ `risk_level` (`LOW`, `MODERATE`, `HIGH`)، pagination (`limit`/`offset`)، وسحب للتحديث.
- `CaseDetailView`: جلب التفاصيل الكاملة عبر `GET /api/assessments/{id}` وعرض الـ 13 مدخل بعد عكس التحويل إلى نصوص مقروءة، مع عرض الـ SHAP الكامل.

### FR-05: رؤى الموديل ومقارنة الموديلات وفحص التحيز (`GET /api/model-info` و `GET /api/model-comparison`)
- جلب `ModelInfoResponse` / `AuditorModelInfoResponse` وعرض:
  - اسم الموديل الفعلي (`Logistic Regression`)، `test_metrics` مقابل `baseline.test_metrics`، `cv_roc_auc`.
  - `global_shap.top_5` مع تطبيع عرض الأشرطة.
  - `explanation_stability` (`stability_rate`, `trials`, `unchanged_trials`, `acceptance_status`).
  - `bias_check` (`sex`, `age`, `recall_gap`, `max_recall_gap`, `acceptance_status`, `small_support_warning`).
  - `review_checklist` و `limitations` و `audit_report` (للـ Auditor).
- جلب `ModelComparisonResponse` (7 موديلات) وعرضها في `ModelComparisonView` مع تمييز `selected_model`.

### FR-06: تصدير تقرير التدقيق PDF من السيرفر (`POST /api/audit-report` — Auditor فقط)
- استدعاء `POST /api/audit-report` واستلام `application/pdf` كـ `Uint8List`.
- حفظ الملف ومشاركته عبر `PdfExportService` وتحديث حالة `audit_report` إلى `exported`.
