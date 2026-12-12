# دستور المشروع — CardioLens API Integration Constitution

> **الإصدار:** `1.0.0` · **تاريخ الاعتماد:** `2026-12-07` · **النطاق:** جميع الميزات، المواصفات، الخطط، والأكواد داخل مستودع `cardiolens`.
>
> هذا الملف هو **القانون الأعلى (Supreme Law)** للمشروع وفق منهجية **GitHub Spec Kit**. أي مواصفة أو خطة أو مهمة أو كود يخالف أي مادة هنا يُعتبر مرفوضاً ويجب تصحيحه فوراً قبل التعليم كـ `DONE`.

---

## المادة 1 — أمان التوكن والبيانات الحساسة (Zero-Leak Token Security)

1. **`flutter_secure_storage` هو المكان الوحيد لتخزين الـ JWT `access_token`.** يُمنع تخزين التوكن في `SharedPreferences` أو ذاكرة ملف نصي أو متغيرات global غير محمية.
2. يُمنع تخزين كلمة مرور المستخدم في أي مكان محلياً.
3. يُمنع طباعة `Authorization` header أو `access_token` أو `password` في أي Log (حتى في `kDebugMode` يجب عمل Redact كامل لها).
4. عند استلام `401 Unauthorized` من أي endpoint محمي، يجب مسح التوكن فوراً من `SecureTokenStorage` وتفريغ بيانات الجلسة وإعادة توجيه المستخدم لصفحة `/login`.
5. عند تسجيل الخروج (`signOut`)، يجب مسح التوكن وكاش جميع الـ Repositories/Cubits لمنع تسريب أي بيانات بين جلسة `DOCTOR` وجلسة `AUDITOR`.

---

## المادة 2 — فصل الصلاحيات حسب الدور (Strict Role Separation: DOCTOR vs AUDITOR)

1. يتم تحديد الدور حصراً من استجابة السيرفر (`UserResponse.role`: `"DOCTOR"` ← `UserRole.clinician`، `"AUDITOR"` ← `UserRole.auditor`) — يُمنع تخمين الدور من البريد الإلكتروني.
2. **مسارات `DOCTOR` فقط:** `/clinician/*`, `/assessment/*`, `/case-detail` — و endpoints `/api/predict`, `/api/assessments`, `/api/assessments/{id}`.
3. **مسارات `AUDITOR` فقط:** `/auditor`, `/auditor/bias-check`, `/auditor/audit-report` — و endpoint `/api/audit-report`. لا تُعرض بيانات المرضى الفردية للـ Auditor أبداً.
4. **مسارات مشتركة:** `/api/model-info` و `/api/model-comparison` (مع إتاحة `audit_report` للـ Auditor فقط وفق OpenAPI schema).

---

## المادة 3 — التطابق الصارم مع عقد الـ OpenAPI 3.1.0 (Contract Fidelity)

1. `PredictionRequest` يرسل الـ 13 حقلاً المطلوبة بالضبط (`additionalProperties: false`) وبقيم الـ enum الصحيحة (`sex: 0|1`, `cp: 1..4`, `fbs: 0|1`, `restecg: 0..2`, `exang: 0|1`, `slope: 1..3`, `ca: 0..3`, `thal: 3|6|7`).
2. `GET /api/assessments` يرسل `patient_id` كأرقام فقط (`^[0-9]+$`) عند البحث برقم المريض، و`risk_level` بالقيم `LOW | MODERATE | HIGH`.
3. `POST /api/audit-report` يستقبل `application/pdf` كـ binary bytes مباشرة من السيرفر دون إعادة تصنيع التقرير محلياً.
4. تحليل أخطاء `422` يقرأ FastAPI `HTTPValidationError.detail` ويعيدها كرسائل واضحة للمستخدم أو لحقول النموذج.

---

## المادة 4 — المعمارية النظيفة وكود نظيف (Clean Architecture + MVVM/Cubit)

1. **فصل الطبقات:** `core/network` + `core/storage` ← `features/*/data` (DTOs + Mappers + Repositories) ← `features/*/view_model` (Cubits + Immutable States) ← `features/*/view`.
2. يُمنع استدعاء `Dio` أو `FlutterSecureStorage` مباشرة داخل أي `View` أو `Cubit`.
3. الاعتماد على Constructor Injection وواجهات مجردة (`TokenStorage`, `AuthRepository`, إلخ) لتسهيل الاختبارات الوحدوية (Unit Testing).
4. الحفاظ على تصميم الـ Figma الحالي ومعايير الوصولية (WCAG AA: `Semantics`, مناطق ضغط ≥ `48dp`, التباين، وتكبير الخط).

---

## المادة 5 — حوكمة التطوير المبني على المواصفات (Spec-Driven Governance)

1. العمل على **Spec واحد في المرة** وتحديث `memory.md` عند البدء (`TODO → DOING`) وعند الإغلاق (`DOING → DONE`).
2. **بوابة الجودة الإلزامية قبل إغلاق أي Spec:**
   - `flutter analyze` ← **0 issues**
   - `flutter test` ← **100% pass**
3. صفر كود ميت أو بيانات وهمية متبقية بعد ربط كل ميزة بالـ API.
