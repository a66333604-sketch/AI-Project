# قواعد الهندسة والتطوير — CardioLens Engineering Rules

> هذا الملف يترجم مواد [constitution.md](constitution.md) إلى قواعد تنفيذية ملزمة أثناء ربط الـ Backend API.

---

## 1. بروتوكول Spec Kit وملف `memory.md`
1. قبل بدء أي Spec، انقله في `memory.md` من `TODO` إلى `DOING`.
2. حدّث المهام الفرعية `[x]` داخل `.specify/specs/001-backend-api-integration/tasks.md` فور إنجازها.
3. قبل نقل أي Spec إلى `DONE` في `memory.md`، شغّل `flutter analyze` و`flutter test` وتأكد من نجاحهما بالكامل.

## 2. قواعد الشبكة والأمان (`Dio` + `flutter_secure_storage`)
1. جميع الطلبات تمر عبر `ApiClient` فقط.
2. `ApiConfig.baseUrl` يقرأ `--dart-define=API_BASE_URL` مع القيمة الافتراضية `https://ai-project-production-4dcb8963.up.railway.app`.
3. `AuthInterceptor` يضيف `Authorization: Bearer <token>` لكل الطلبات عدا `/api/auth/login` و`/api/health`.
4. `SafeLoggingInterceptor` يعمل في `kDebugMode` فقط ويعمل Redact لكل من `Authorization` و`password` و`access_token`.
5. جميع الأخطاء تُحوَّل إلى `ApiException` (sealed class) برسالة واضحة للمستخدم (`userMessage`).

## 3. قواعد البيانات والنماذج (DTOs & Mappers)
1. جميع نماذج الاستجابة والطلب Immutable (`final` fields + `const` constructors حيثما أمكن).
2. الـ Parsing الآمن: التعامل مع `int`/`double` عبر `(json['x'] as num).toDouble()` وتفادي الـ casts غير الآمنة للحقول الـ nullable (`explanation`, `disclaimer`, `last_exported_at`, `recall`, `max_recall_gap`).
3. عدم تعديل أسماء مفاتيح الـ JSON عن عقد OpenAPI 3.1.0.

## 4. قواعد إدارة الحالة والواجهة (Cubit & Views)
1. التحقق دائماً من `if (isClosed) return;` بعد كل `await` داخل أي `Cubit`.
2. الحفاظ على حالات `loading` / `loaded` / `error` واضحة مع إمكانية `retry` و `RefreshIndicator` في الشاشات المعتمدة على الشبكة.
3. عدم كسر أي شاشة Figma حالية أو اختبارات الوصولية القائمة.
