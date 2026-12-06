# CardioLens — Backend Implementation Plan (Revision 2)

## Instructions for Codex

Implement or update the existing local FastAPI backend, not a new application. The developer knows NestJS and Express but is new to Python. Keep the code readable and small: routes, services, schemas, static demo users, and a single SQLite helper. Reuse working files and avoid unnecessary abstractions. No frontend or deployment work.

### Execution and resume protocol (mandatory)

- This revision supersedes earlier requirements. Keep the exact progress filename `implementaion.md` in the project root. Do not replace a real progress file with an empty template or erase previous execution logs.
- At the beginning of each session read `implementaion.md`, these shared rules, and only the relevant index. Inspect only files needed for that index. Work on exactly **one index per request**, then stop; never automatically continue.
- Stable INDEX-01 through INDEX-08 retain their original titles, with updated requirements. INDEX-09 through INDEX-16 cover the revised scope. If an older plan was already used, run INDEX-09 first as a one-time reconciliation checkpoint (even if the old Next Index was NONE). Preserve the old log, add the new index rows, and mark the plan revision as 2. INDEX-09 tells you where to resume. If no earlier work exists, start INDEX-01 and follow the normal order.
- A completed old index is not proof of compliance with new requirements. INDEX-09 verifies existing work, makes only necessary compatibility changes and records any still-unmet criteria. Keep historical completion records; if an index needs additional work set its current status to PENDING with a reason, not a fabricated completion. Do not redo verified code. A fresh progress template is only for a project with no recorded work.
- Before work mark the selected index IN_PROGRESS. After implementation run its relevant checks, fix scoped defects, and record changed files, actual commands/results, decisions, blockers and the exact Next Index title in the progress file. Do not record secrets or raw clinical inputs.
- If blocked, mark BLOCKED and keep Next Index at the same index. If interrupted, leave IN_PROGRESS and resume there. No fake test results or guessed metrics. Stop after recording progress and report a short result.
- INDEX-08 is the closing checkpoint, after INDEX-16. Set Next Index to `NONE — IMPLEMENTATION COMPLETE` only after INDEX-08 and all required current criteria pass. An unavailable scientific metric explicitly exported as unavailable is not a software blocker; missing or incompatible required artifacts are blockers.

## Shared requirements

### Existing ML files and integration boundary

The project root contains the updated `heart_disease_ml_clean_formatted.ipynb`, `processed.cleveland.data`, and `heart_model.joblib`. The updated notebook's Parts 5–8 export `model_metadata.json` and `explanation_metadata.json` alongside the model. Inspect these specific cells and actual generated artifacts. The original notebook training/selection logic is unchanged; never modify, fit, retrain, regenerate, or overwrite the notebook, dataset, or saved model as part of backend work. Do not execute the original training or export cells. If the two JSON exports are not yet present or do not match the model hash, record the exact blocker and ask the developer to supply the matching notebook exports. Do not reconstruct or fabricate metrics. Do not load the dataset at API runtime.

Use the existing Logistic Regression pipeline, whose selection criterion is training CV ROC-AUC, not test Recall. Use actual metadata from the matching artifact rather than the illustrative XGBoost UI figures. Compare all seven entries (six classifiers plus Majority baseline), using test recall for display order only. Do not choose a different model based on test results.

### Technology and structure

Python, FastAPI, Uvicorn, Pydantic, PyJWT, pwdlib[argon2], python-dotenv, scikit-learn, Pandas, NumPy, Joblib, Python's built-in sqlite3, ReportLab for PDF generation, Pytest and HTTPX/TestClient. Pin compatible versions using the exported `runtime_versions` and verified environment; no extra SHAP dependency is required for the supplied linear explanation method. No ORM, migration framework, generic repositories or complex architecture. Add only dependencies actually used by the backend, not all notebook training libraries automatically.

```text
project-root/
├── backend_plan.md
├── implementaion.md
├── heart_disease_ml_clean_formatted.ipynb
├── processed.cleveland.data
├── heart_model.joblib
├── model_metadata.json
├── explanation_metadata.json
└── backend/
    ├── app/
    │   ├── main.py
    │   ├── config.py
    │   ├── database.py
    │   ├── routes/
    │   │   ├── auth.py
    │   │   ├── prediction.py
    │   │   ├── assessments.py
    │   │   └── insights.py
    │   ├── services/
    │   │   ├── auth.py
    │   │   ├── prediction.py
    │   │   ├── assessments.py
    │   │   ├── explanation.py
    │   │   ├── insights.py
    │   │   └── audit_report.py
    │   ├── schemas/
    │   │   ├── auth.py
    │   │   ├── prediction.py
    │   │   └── assessments.py
    │   ├── data/
    │   │   └── users.py
    │   └── utils/
    │       └── security.py
    ├── models/
    │   ├── heart_model.joblib
    │   ├── model_metadata.json
    │   └── explanation_metadata.json
    ├── tests/
    │   ├── test_auth.py
    │   ├── test_prediction.py
    │   ├── test_assessments.py
    │   └── test_insights.py
    ├── .env.example
    ├── .gitignore
    ├── requirements.txt
    └── README.md
```

Add necessary `__init__.py` files. Reuse equivalent existing file names if that avoids unnecessary renaming; keep the responsibilities and API contract. Create files only when needed. Keep the SQLite database in `backend/data/` (created at runtime, ignored by Git). No notebook/dataset copies in the runtime backend. Model and both JSON files are copied unchanged, as a matching set, into `backend/models/`.

### Roles and permissions

Only two static demo users exist. There is no PATIENT role, patient login, registration or user database.

| Field | Doctor | Auditor |
| --- | --- | --- |
| ID | 1 | 2 |
| Name | Dr. Ahmed | Demo Auditor |
| Email | doctor@demo.com | auditor@demo.com |
| Password | Doctor123! | Auditor123! |
| Role | DOCTOR | AUDITOR |

Hash passwords with Argon2. JWT HS256 access tokens only, expiration 60 minutes by default, secret from .env. Resolve the current user from the verified token subject and current static user record; reject stale role claims/legacy patient tokens (e.g. require signed role to match current user and invalidate old patient tokens after role migration). Use FastAPI Bearer dependencies. Never return hashes. Use 401 for missing/invalid/expired token and 403 for valid user without required permission.

### Final API contract (nine business endpoints)

| Method | Path | Access | Purpose |
| --- | --- | --- | --- |
| POST | /api/auth/login | Public | Email/password login |
| GET | /api/auth/me | Both | Current user |
| GET | /api/health | Public | Readiness |
| POST | /api/predict | DOCTOR | Predict, explain and save an assessment |
| GET | /api/assessments | DOCTOR | History, recent cases, search/filter |
| GET | /api/assessments/{id} | DOCTOR | One case and its saved explanation |
| GET | /api/model-info | Both | Model insights and audit preview/checklist |
| GET | /api/model-comparison | Both | All seven evaluation entries |
| POST | /api/audit-report | AUDITOR | Generate and download audit PDF |

POST is intentional for report export because it records successful generation status. Preview is read-only using the two insights endpoints; no separate preview or dashboard endpoints. Swagger `/docs` and `/openapi.json` are allowed. No extra business endpoints. Recent cases use `GET /api/assessments?limit=3`. The Sample button uses a documented synthetic example in Swagger; no sample endpoint or frontend code.

### ML artifact contract (from updated notebook Parts 5–8)

`model_metadata.json` schema_version `1.0` contains `generated_at`, `model_name`, `model_sha256`, `selection_metric`, `dataset_name`, `dataset_size`, `training_samples`, `testing_samples`, `split_seed`, `input_features`, `class_labels`, `cv_roc_auc`, `test_metrics`, `confusion_matrix`, `baseline`, `model_comparison`, `comparison_sort`, `global_shap`, `explanation_stability`, `bias_check`, `review_checklist`, `demo_score_bands`, `limitations`, `runtime_versions`.

- Test metrics: `accuracy`, `precision`, `recall`, `f1`, `roc_auc`, `false_negatives`, `false_positives`. Comparison entries: `model`, `selected`, `cv_roc_auc`, `test_metrics`. Baseline: `model`, `test_metrics`. Test metrics and CV ROC-AUC must stay separate.
- Global SHAP: `method`, `units` (`log_odds`), `reference`, `evaluation_samples`, `features`, `top_5`; each importance entry has `feature` and `mean_abs_shap`.
- Stability: `status`, `method`, `top_k`, `perturbation_fraction_of_training_iqr`, `perturbed_features`, `test_samples`, `samples_with_valid_trials`, `trials`, `unchanged_trials`, `stability_rate`, `acceptance_status`.
- Bias: `metric`, `sex`, `age`, `age_cutoff`, `small_positive_support_threshold`, `max_recall_gap`, `acceptance_status`, `limitation`. Sex/age each provide groups with `group`, `sample_count`, `positive_count`, `true_positives`, `recall`, `recall_ci95`, `small_positive_support`, plus `recall_gap`, `status`, `small_support_warning`. Use actual exported values; null means unavailable. No invented low/high gap or acceptance thresholds.
- `review_checklist` has `performance_vs_baseline`, `explanation_stability`, `bias_by_age_and_sex`. Preserve source statuses and acceptance_status. `above_baseline` does not establish clinical safety; `computed` is not `passed`. Audit report generated state is separate application data.
- `demo_score_bands`: `low_below` = 1/3; `high_from` = 2/3; `clinically_validated` = false. Use the full-precision model probability, LOW if p < low_below, MODERATE if low_below <= p < high_from, HIGH otherwise. These are illustrative display bands only, not clinical risk thresholds, and do not change the binary model prediction.

`explanation_metadata.json` schema_version `1.0`: `model_name`, `model_sha256`, `method` (`independent_linear_shap_grouped`), `units` (`log_odds`), `positive_class` (1), `feature_names`, `transformed_feature_names`, `transformed_feature_groups`, `reference_mean`, `base_log_odds`. The notebook's `explain_for_backend` helper is the source for local explanations. Reuse its method exactly; do not run the notebook on requests. Validate both JSON hashes against actual model bytes before loading; ensure matching feature order, class mapping, schema/version, linear model type, transformed feature dimensions and reference data. Fail clearly on inconsistent required artifacts. The model's `prep` and `clf` are the pipeline steps. No runtime SHAP package or full-dataset analysis is required.

### Assessment contract and privacy

All 13 clinical inputs are required and non-null for the assessment screen. Use the actual Cleveland encoding and model feature names/order: `age`, `sex`, `cp`, `trestbps`, `chol`, `fbs`, `restecg`, `thalach`, `exang`, `oldpeak`, `slope`, `ca`, `thal`. Verify categorical values from the notebook/dataset; do not assume zero-based values. `thal` is the thallium test result (not a thalassemia diagnosis). Fasting sugar threshold is 120 mg/dL. Reject missing/extra fields, invalid categorical values and non-finite numbers. Do not invent medical ranges. The saved preprocessing handles conversion/encoding/imputation; never duplicate it. Synthetic cases only, no names or identifying records. Automatically assign a unique case ID and expose it as `patient_id` (string of digits for the mockup's search/display; one demo case per ID, not a separate patient entity). Do not require the UI to send a patient identifier. Do not prepopulate history with screenshot numbers or real dataset rows; use synthetic test fixtures only.

Final prediction response: `id`, `patient_id`, `created_at` (UTC ISO-8601), `prediction` (0/1), `probabilities` (`no_disease`, `disease`, each 0–1), `risk_level` (LOW/MODERATE/HIGH), `model` (actual model name), `model_sha256`, `explanation` (local SHAP object), `disclaimer`. Use classifier `classes_` for probabilities. Add a clear educational disclaimer and describe probability as model output, not confirmed diagnosis or calibrated clinical risk. Save input and exact output snapshot for doctor history, with doctor ID; no log of inputs/passwords/tokens. Do not return raw inputs or local explanations to auditors. A failed prediction, explanation or DB write must not return a successful saved assessment. Historical results retain the original model identity and explanation, not recomputed with another model.

### Errors and scope

Use HTTPException/Pydantic and a minimal validation-error handler if needed to avoid echoing submitted clinical values. 401/403 as above, 404 unknown assessment, 422 invalid request, 500 unexpected error, 503 unavailable runtime service. Fail startup for incompatible/missing required artifacts. No stack trace or secret leakage. Local educational demo only; not for real patient data.

Out of scope: frontend/UI, deployment/AWS, Docker, Nginx, CI/CD, Redis, external database servers, ORM, user/patient management, third role, refresh tokens, registration, extra ML models, changing/retraining the model, separate ML training scripts, and extra business endpoints.

## Index map

| Index | Title | Depends on |
| --- | --- | --- |
| INDEX-01 | Project inspection and setup | None |
| INDEX-02 | Application configuration and bootstrap | 01 |
| INDEX-03 | Demo accounts, JWT and authorization | 02 |
| INDEX-04 | Existing model integration and health check | 02 |
| INDEX-05 | Prediction endpoint and input validation | 03, 04 |
| INDEX-06 | Model information endpoint | 03, 04 |
| INDEX-07 | API testing and Swagger verification | 03–06 |
| INDEX-09 | Existing backend reconciliation | Before resuming legacy work; otherwise 07 |
| INDEX-10 | SQLite and assessment history | 01–07, 09 |
| INDEX-11 | Prediction risk bands and saved cases | 05, 10 |
| INDEX-12 | Local SHAP integration | 04, 11 |
| INDEX-13 | Model insights and comparison | 06, 09 |
| INDEX-14 | Stability, bias and review checklist | 13 |
| INDEX-15 | Audit report PDF export | 10, 13, 14 |
| INDEX-16 | Final testing and documentation | 01–07, 09–15 |
| INDEX-08 | README and final verification | 16 |

## INDEX-01 — Project inspection and setup

- Inspect the repository, existing backend and updated notebook (especially Parts 5–8). Confirm feature encoding, target mapping, actual artifact paths, versions and metadata contract. Check the trusted artifact hash and JSON linkage before deserializing it. Record findings, not raw data.
- Set up/reuse a virtual environment, requirements and .gitignore; install compatible dependencies for current work. Copy the trusted model and both matching JSONs into backend/models without modifying originals. Replace any obsolete backend-derived metadata with the notebook export; do not overwrite source files.
- If matching JSON exports are absent, record which files must be supplied. Do not retrain or edit the notebook.

Acceptance: verified compatible dependencies and model load, both JSON exports match the copied model, original files unchanged, facts recorded. Next: INDEX-02.

## INDEX-02 — Application configuration and bootstrap

- Reuse simple dotenv config, optional restricted CORS and FastAPI router registration. Resolve paths relative to backend root, not machine-specific paths. Use an existing .env if present; generate a strong random JWT secret only if needed and never overwrite unrelated settings.
- Update .env.example with APP_NAME="CardioLens API", APP_VERSION=1.0.0, JWT_SECRET=, ACCESS_TOKEN_EXPIRE_MINUTES=60, MODEL_PATH=models/heart_model.joblib, MODEL_METADATA_PATH=models/model_metadata.json, EXPLANATION_METADATA_PATH=models/explanation_metadata.json, DATABASE_PATH=data/cardiolens.db, CORS_ORIGINS=. Ignore .env, .venv, Python caches, SQLite files and sidecars.
- Keep existing bootstrap usable and verify Swagger/OpenAPI. Register routers only as implemented.

Acceptance: local settings load, no secrets in repo/logs, docs work. Next: INDEX-03.

## INDEX-03 — Demo accounts, JWT and authorization

- Implement or update static Doctor and Auditor users, Argon2 password verification, JWT login/me and simple role dependencies. Remove PATIENT role, old credentials and access. Reject stale patient tokens even if old user ID matches the new auditor. Require exp/sub and verify signed role against current user. Return 401 for invalid login/token and 403 for insufficient role.
- Login request: {"email":"doctor@demo.com","password":"Doctor123!"}. Response: access_token, token_type="bearer", user={id,name,email,role}. Me returns the same safe user object. Use JSON body and HTTP Bearer in Swagger.

Acceptance: both logins/me work, old patient and invalid/expired tokens rejected, no hashes returned. Next: INDEX-04.

## INDEX-04 — Existing model integration and health check

- Use FastAPI lifespan and a small service to load the model and both JSON files once, validate the artifact contract and cache them in app state or an equivalent simple runtime holder. Compare hashes before deserialization and validate metadata shape/features and explanation dimensions against the saved fitted pipeline. Do not run training or the dataset.
- GET /api/health returns {"status":"healthy","model_loaded":true} only if required initialization succeeded. Include database readiness once INDEX-10 is added. On required artifact mismatch fail startup with a useful message (no secrets).

Acceptance: real saved model ready; deliberate hash/schema mismatch rejected; no per-request loading. Next: INDEX-05.

## INDEX-05 — Prediction endpoint and input validation

- Implement/reuse Pydantic schemas and the 13-field required input contract. Document exact categorical values, units and valid synthetic example. Use actual notebook encoding; reject extra/missing/null or invalid values.
- Restrict POST /api/predict to Doctor. Pass one correctly ordered DataFrame to existing pipeline predict/predict_proba; map class labels with classes_. Return actual model and disclaimer. Keep inference isolated as a reusable service; persistence/risk/local SHAP are added later in 11–12.
- Remove any old patient prediction permission. Do not introduce fake explanations or manually preprocess data.

Acceptance: Doctor prediction matches direct pipeline inference; Auditor 403; missing auth 401; invalid input 422. Next: INDEX-06.

## INDEX-06 — Model information endpoint

- GET /api/model-info accessible to Doctor and Auditor. Return aggregate matching metadata (dataset, features, selection criterion, baseline and real test/CV metrics, confusion matrix and limitations). Do not extract/recompute metrics at runtime or use screenshot data. Reuse loaded metadata. Full insights/checklist completed in 13–14.

Acceptance: both roles can read actual results, 401 unauthenticated, no patient-specific data. Next: INDEX-07.

## INDEX-07 — API testing and Swagger verification

- Reuse existing tests; update obsolete Patient assertions to Auditor. Cover both login/me, invalid/expired token, role restrictions, health, validation and direct-pipeline parity. Use TestClient lifespan and synthetic inputs. Use separate temp storage when DB tests are introduced. Add useful Swagger tags/descriptions and Bearer auth.
- Run tests relevant to the base functionality. Record actual counts; final extended suite is INDEX-16.

Acceptance: implemented baseline endpoints pass; docs reflect current roles; no obsolete public access. Next: INDEX-09 if not completed; otherwise INDEX-10.

## INDEX-09 — Existing backend reconciliation

- For a legacy project, inspect its real `implementaion.md`, implemented code and tests. Preserve logs and verified work. Add revision 2 index rows and record actual state. Do not erase or replace the backend. For a fresh revision-2 project this index is a short consistency check.
- If legacy auth exists, migrate Patient to Auditor, reject stale patient JWTs and fix authorization and existing tests. If old model artifacts/config exist, reconcile them with the current matching three-artifact set, preserve existing .env secrets, and update relevant settings. If old prediction/model-info endpoints exist, correct roles and remove fake/old metadata. Reuse existing implementation rather than rewrite it. Update stale README/Swagger references as needed.
- Check previously completed baseline indexes against revised requirements. Reopen only indexes whose remaining work cannot be resolved in this checkpoint; log the reason. Do not implement missing baseline modules here just to mark them complete. If required source artifacts are missing or mismatched, record the blocker. If a baseline index was not previously completed, leave it pending unless its acceptance criteria are actually verified.

Acceptance: no active old Patient access; existing model integration (if present) is aligned with the source artifacts; actual baseline status preserved/reconciled and next step recorded. Next: earliest unfinished INDEX-01 through INDEX-07, or INDEX-10 if those indexes are verified.

## INDEX-10 — SQLite and assessment history

- Use sqlite3 with parameterized SQL, simple connection-per-operation/context manager, explicit transactions and idempotent CREATE TABLE IF NOT EXISTS. Initialize at startup, create parent directory and use UTC timestamps. No ORM. Do not delete existing assessment rows or recreate the DB on every startup. Use a temporary DB for tests.
- Create `assessments`: id INTEGER PRIMARY KEY AUTOINCREMENT, doctor_id INTEGER NOT NULL, input_data TEXT NOT NULL (JSON), prediction INTEGER NOT NULL, probability REAL NOT NULL, risk_level TEXT NOT NULL, explanation TEXT (JSON; nullable only for interim/legacy rows), model_name TEXT NOT NULL, model_sha256 TEXT NOT NULL, created_at TEXT NOT NULL. Derive patient_id from id; no separate patient table. Store only synthetic/demo cases. Persist exact class-1 probability; derive class-0 from 1-p or store both if needed to preserve exact model output. Add only useful indexes if necessary.
- Create a small `audit_exports` table keyed by model SHA-256 and evaluation generated_at, with last_exported_at UTC; needed in INDEX-15. No PDF blob storage.
- GET /api/assessments?patient_id=1038&risk_level=HIGH&limit=20&offset=0. All filters optional; default limit=20, range 1–100, offset>=0. Exact patient ID match, risk enum LOW/MODERATE/HIGH; omit risk_level for All. Sort newest first (created_at DESC, id DESC). Return {items, total, limit, offset}; list summaries include id, patient_id, created_at, probability, risk_level, model. Filter by authenticated doctor ID; total reflects filters. GET /api/assessments/{id} returns full saved clinical inputs and prediction snapshot including explanation; 404 for absent or non-owned case. Missing legacy explanation is null, never fabricated.
- Recent cases use same endpoint with limit=3. Empty history is valid. Do not seed with mockup figures or actual dataset cases.

Acceptance: synthetic rows survive app restart; search/filter/pagination/ordering/detail correct; Auditor denied; no real input data logs. Next: INDEX-11.

## INDEX-11 — Prediction risk bands and saved cases

- Use demo_score_bands from the exported metadata for LOW/MODERATE/HIGH. Keep binary prediction unchanged. Do not round before categorizing; use p(class=1). Document score bands as unvalidated demo labels. Add boundary tests exactly at 1/3 and 2/3.
- Integrate prediction service with SQLite so each successful doctor request produces one new case, unique patient_id, UTC time and stored input/prediction/model identity. Return final response fields except local explanation until INDEX-12. No new endpoint. Do not save unsuccessful requests. Return failure on DB errors rather than fake success.
- Verify new case appears in history and recent list, detail matches original result. No clinical risk claim.

Acceptance: actual prediction and classification correct, persistence and filtering work. Next: INDEX-12.

## INDEX-12 — Local SHAP integration

- Implement a small `services/explanation.py` by adapting the notebook's existing `explain_for_backend` function, not by choosing a different method or adding shap as a dependency. Use the stored training-reference mean with the fitted `prep` and `clf` steps. Match transformed feature names and groups, calculate (transformed - reference_mean) * coefficients, sum by original feature, sort by absolute contribution, and verify base_log_odds + sum(contributions) equals `pipeline.decision_function` within notebook tolerance (rtol=1e-7, atol=1e-8).
- Return `{method, units, base_log_odds, prediction_log_odds, contributions:[{feature,shap_value}]}`. Units are log-odds, not probability percent. Positive/negative describes model contribution relative to training reference, not causation.
- Integrate local explanation into POST /api/predict before saving; save full assessment in one transaction. Return saved explanation from detail/history, not recalculated. If explanation fails, do not insert or claim success. Earlier demo rows with missing explanations may display unavailable; never fabricate them. Only doctors can access local explanations.

Acceptance: local explanation matches notebook helper for synthetic input; 13 grouped contributions, additivity passes, prediction unchanged, stored snapshot matches response. Next: INDEX-13.

## INDEX-13 — Model insights and comparison

- Finish GET /api/model-info using the cached metadata: actual selected model, selection metric, test_metrics, baseline, global_shap (including top_5), dataset/split, CV metric, confusion matrix and limitations. Keep field names consistent with the JSON. May return the aggregate metadata object minus internal reference vectors; never expose explanation_metadata or individual cases.
- Add GET /api/model-comparison for both roles. Return {selected_model, selection_metric, comparison_sort, models} with all seven entries sorted by actual test recall descending, using model name as deterministic tie breaker. Keep selected flag based on training CV ROC-AUC. UI may highlight selected model without claiming it won test Recall. Do not substitute screenshot numbers or train models.

Acceptance: exact aggregate data from exports; seven comparison entries, separate CV and test fields, stable sort and both roles authorized. Next: INDEX-14.

## INDEX-14 — Stability, bias and review checklist

- Extend model-info to include exported explanation_stability, bias_check and review_checklist. These are already computed by the notebook; do not perform perturbation, subgroup evaluation or global SHAP at API runtime.
- Keep stability_rate as fraction 0–1 or null, with trial counts and method; UI can format percentage. Keep actual sex/age subgroup support, recall gaps, CIs, warnings and limitations. Do not label a gap Low or a check Passed when acceptance_status is not_assessed. Show unavailable/insufficient support as such. Keep the original evaluation timestamp and model identity. Include an audit_report field for Auditor only with generation status (not_exported/exported) and last_exported_at, read from SQLite for the exact model/evaluation pair; if none, not_exported. Do not imply download receipt.
- Keep dashboard data aggregated; no patient IDs or inputs even for auditor preview. Doctor receives insights but no report export access.

Acceptance: fields match JSON including nulls and unassessed statuses; no invented thresholds or metrics; audit status read correctly. Next: INDEX-15.

## INDEX-15 — Audit report PDF export

- Implement POST /api/audit-report, Auditor only, using ReportLab and BytesIO. Return application/pdf with attachment Content-Disposition and a safe filename such as cardiolens-audit-report.pdf. Preview uses model-info and model-comparison; do not create a separate endpoint.
- Include CardioLens title, actual selected model, model hash/version and evaluation date, report generation date, test performance vs baseline, comparison of all seven models sorted by test recall (selection criterion clearly noted), global top 5 SHAP features/units, explanation stability with actual counts, bias by age and sex with group support and warnings, checklist and limitations. Handle null values explicitly. Use a simple readable layout with repeated table headers/page breaks if needed. No fake checkmarks or invented pass status. No clinical diagnosis or fairness claim.
- Use only aggregate metadata; never query assessments for the PDF or include case IDs, medical inputs, local SHAP or secrets. No PDF files stored permanently. After successful in-memory generation, record/update last_exported_at for the model hash and evaluation generated_at. If recording fails, do not report successful export. Status means generated by backend, not guaranteed received by user. A new evaluation has separate state.

Acceptance: Auditor receives valid readable PDF with actual aggregate data; Doctor 403, no token 401; no case data in PDF; generation status updates only after success. Next: INDEX-16.

## INDEX-16 — Final testing and documentation

- Run all tests with synthetic inputs and temporary DB. Cover login/me, stale patient token, permissions matrix for every route, health, all 13 required fields/encodings/non-finite data, class mapping/direct inference, score band boundaries, local SHAP additivity and snapshot persistence, recent/history search/filter/pagination/detail/404, restart persistence, artifact hash mismatch, model-info/comparison parity and null/unchecked audit statuses, PDF content/headers/access and export status. Test failed prediction/explanation/export paths; avoid storing data on failure. Use real model for integration tests and clearly label mocks. Never fake metrics or tests.
- Verify Swagger lists nine business endpoints with Bearer authentication, tags Authentication, Prediction, Assessments, Model Insights, Audit, Health; useful examples and field documentation. No extra business endpoints. Verify the PDF layout by opening a generated demo report when possible; record any limitations in verification.
- Update README with exact local commands (Windows/Linux venv, pip install, .env, `uvicorn app.main:app --reload`, `pytest`), demo accounts, roles, API contract, artifact matching, SQLite location, sample inputs, risk-band/SHAP definitions, data limitations and PDF export. Mention that the notebook produces metadata but do not run training or add training/deployment instructions to backend workflow.
- Run final local checks, stop temporary servers, verify the original notebook/dataset/model were not modified by backend work. Report actual tests/results and unresolved blockers in implementaion.md. Do not claim finished if required criteria fail.

Acceptance: all nine APIs work, authorization matches contract, real artifact outputs preserved, all required tests pass and README works. Next: INDEX-08.

## INDEX-08 — README and final verification

- Verify the beginner-friendly README covers local Windows/Linux venv, dependency setup, configuration, existing artifact locations, demo credentials, current endpoints, Swagger and tests. Correct any discrepancies found while following the README.
- Verify `uvicorn app.main:app --reload` and `pytest` from `backend/`. Stop any temporary server. Keep deployment and model training instructions out of the README.

Acceptance: the documented setup runs locally, current tests pass, and original ML files are preserved. Next: NONE — IMPLEMENTATION COMPLETE.
