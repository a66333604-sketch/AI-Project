# CardioLens — Backend Implementation Progress

Plan: `backend_plan.md` (Revision 2)

Read this file first, then the shared rules and the selected index in the plan. Execute one index per request. Record actual results and stop. Never mark unverified work complete.

## Current state

- Plan revision: 2
- Overall status: COMPLETED
- Current index: NONE
- Last completed index: INDEX-08 — README and final verification
- Next Index: NONE — IMPLEMENTATION COMPLETE
- Scheduled last at user request: INDEX-08 — README and final verification
- Blockers: None
- Legacy reconciliation: COMPLETED

## Index status

| Index | Title | Status |
| --- | --- | --- |
| INDEX-01 | Project inspection and setup | COMPLETED |
| INDEX-02 | Application configuration and bootstrap | COMPLETED |
| INDEX-03 | Demo accounts, JWT and authorization | COMPLETED |
| INDEX-04 | Existing model integration and health check | COMPLETED |
| INDEX-05 | Prediction endpoint and input validation | COMPLETED |
| INDEX-06 | Model information endpoint | COMPLETED |
| INDEX-07 | API testing and Swagger verification | COMPLETED |
| INDEX-09 | Existing backend reconciliation | COMPLETED |
| INDEX-10 | SQLite and assessment history | COMPLETED |
| INDEX-11 | Prediction risk bands and saved cases | COMPLETED |
| INDEX-12 | Local SHAP integration | COMPLETED |
| INDEX-13 | Model insights and comparison | COMPLETED |
| INDEX-14 | Stability, bias and review checklist | COMPLETED |
| INDEX-15 | Audit report PDF export | COMPLETED |
| INDEX-16 | Final testing and documentation | COMPLETED |
| INDEX-08 | README and final verification | COMPLETED |

Allowed statuses: PENDING, IN_PROGRESS, COMPLETED, BLOCKED.

## Verified project facts and decisions

Record verified Python/library versions, artifact paths/hashes and matching metadata, feature encoding, class mapping, role changes, DB schema, API changes, previous-index reconciliation and remaining issues. Do not include secrets or raw clinical data.

- Revision 2 requirements: Doctor and Auditor only; existing model + matching notebook-exported model_metadata.json and explanation_metadata.json; SQLite for demo assessments; local SHAP using notebook helper; aggregate insights and auditor PDF. No retraining, frontend or deployment.
- Existing FastAPI backend had five implemented routes and 38 passing legacy tests. The incoming progress file was a template with no execution log. Baseline statuses above reflect the INDEX-09 checks, with no separate baseline executions recorded.
- Backend virtual environment verified with Python 3.12.14, scikit-learn 1.8.0, NumPy 2.4.4, pandas 3.0.5, Joblib 1.5.3, and SciPy 1.17.1. The notebook export records Python 3.11.9. SciPy 1.17.1 replaced the legacy SciPy pin to support the exported NumPy version.
- Inspected Parts 5–8 and the saved preprocessing. The fitted Logistic Regression pipeline uses training CV ROC-AUC for selection. The binary target is 0 for no disease and 1 for any positive Cleveland target code. The transformed feature order and 22-column explanation reference match the fitted model.
- Verified required input order: `age`, `sex`, `cp`, `trestbps`, `chol`, `fbs`, `restecg`, `thalach`, `exang`, `oldpeak`, `slope`, `ca`, `thal`. Verified categorical codes: `sex/fbs/exang` 0–1, `cp` 1–4, `restecg` 0–2, `slope` 1–3, `ca` 0–3, and thallium test `thal` 3/6/7. Fasting sugar uses a 120 mg/dL threshold. All 13 API inputs are required and non-null.
- `backend/models/` contains byte-for-byte copies of the three root artifacts. Both schema 1.0 exports point to the same model SHA-256.
  - `heart_model.joblib` — `747a4a1c5ef74085c0af19b3953bf1be4bb530a5072f22d697fae3c3997dd1c5`
  - `model_metadata.json` — `e470d340bab7bb504880c881c566250c769cf202d2af8c3c5123f47ac1c52d0b`
  - `explanation_metadata.json` — `c6ee705dc0a56cc4ee8330b7e7a87c293e2373b6fff98d94a6aba6d5eff089c8`
- Doctor and Auditor can sign in and read aggregate model information. Prediction is Doctor-only. The verified token role must match the current static user. Subject-only legacy tokens require a new login. Existing `backend/.env` settings and secret were preserved.
- SQLite 3.53.1 was verified in the backend environment. Startup initializes `assessments` and `audit_exports` at the configured `DATABASE_PATH` (default `backend/data/cardiolens.db`). The audit table keys export status by model SHA-256 and evaluation timestamp.
- Assessment history is scoped to the authenticated Doctor. List responses return the exact saved disease probability and filter by case ID and risk level. Detail responses return the saved inputs as `input_data`, model identity, UTC timestamp, prediction probabilities, and stored explanation. A missing saved explanation is returned as null. Health includes `database_ready`.
- Each successful Doctor prediction creates one SQLite case with its ID as a digit-only `patient_id`. The saved snapshot includes UTC creation time, both exact class probabilities, model identity and the educational disclaimer. Startup adds the two nullable snapshot columns to older databases while preserving their rows. Legacy details still derive class-0 probability as `1 - disease` when it was never stored.
- Demo bands use the exported thresholds at full precision. LOW is below 1/3, MODERATE starts at 1/3, and HIGH starts at 2/3. Swagger labels these bands as unvalidated. The binary prediction remains the pipeline's own output.
- New Doctor predictions include 13 signed SHAP contributions in log-odds relative to the stored training reference, ordered by absolute magnitude. The 22 transformed features are grouped into the original 13 inputs. An additivity check against the fitted pipeline must pass before SQLite saves the assessment and its explanation together. Doctor history and detail return the stored explanations, with null for older rows that lack one.
- Doctors and Auditors can read exported aggregate metrics, dataset and split information, the baseline, global SHAP with its top five features, and limitations through `GET /api/model-info`. `GET /api/model-comparison` returns all seven exported entries sorted by descending test recall and then model name. Logistic Regression remains the model selected by training CV ROC-AUC. The Majority baseline's CV ROC-AUC is null.
- Model info includes the notebook's stability results, age and sex subgroup recall, and review checklist. It preserves fractional rates, confidence intervals, counts, warnings, nulls, and the source statuses and acceptance statuses. Auditors also receive `audit_report` generation status for the exact model SHA-256 and evaluation timestamp. A missing matching export yields `not_exported` and a null timestamp.
- `POST /api/audit-report` lets Auditors download a ReportLab PDF built in memory from cached aggregate metadata. The backend records the latest successfully generated report for the exact model and evaluation after rendering. ReportLab 4.4.9 is pinned and verified.
- `backend/README.md` documents Windows and Linux setup, the nine API routes, both demo roles, the matching model artifacts, temporary test storage, the Swagger synthetic example, model limitations, and PDF export.

## Execution log

### INDEX-09 — Existing backend reconciliation

- Status: COMPLETED
- Date: 2026-12-06
- Summary: Migrated the existing demo roles and JWT checks. Replaced the stale backend artifacts with the matching notebook exports and added startup validation and caching. Reconciled existing prediction, aggregate model info, and Swagger with revision 2.
- Files changed:
  - `implementaion.md`
  - `backend/.env.example`, `backend/.gitignore`, `backend/requirements.txt`
  - `backend/app/config.py`, `backend/app/main.py`, `backend/app/data/users.py`, `backend/app/utils/security.py`
  - `backend/app/routes/auth.py`, `backend/app/routes/prediction.py`, `backend/app/schemas/auth.py`, `backend/app/schemas/prediction.py`, `backend/app/services/auth.py`, `backend/app/services/prediction.py`
  - `backend/models/heart_model.joblib`, `backend/models/model_metadata.json`, `backend/models/explanation_metadata.json`
  - `backend/tests/conftest.py`, `backend/tests/test_auth.py`, `backend/tests/test_prediction.py`
- Verification commands and actual results:
  - From `backend/`, `./.venv/Scripts/python.exe -m pytest -q` passed 38 legacy tests before changes and 60 revised tests after changes. Coverage includes role permissions, legacy credentials and JWTs, all required input fields, direct pipeline parity, aggregate metadata parity, and startup artifact validation.
  - `./.venv/Scripts/python.exe -m pip check` found no broken requirements. `./.venv/Scripts/python.exe -m pip install --dry-run --disable-pip-version-check -r requirements.txt` found all pins satisfied.
  - A FastAPI TestClient smoke check with `./.venv/Scripts/python.exe -` verified startup, one artifact load per lifespan, health, five Swagger routes, cleanup, and startup failure with a mismatched explanation SHA-256. Starlette emitted a deprecation warning for its TestClient HTTPX integration. The existing pytest suite uses HTTPX ASGITransport and passed.
  - PowerShell `Get-FileHash` confirmed the three backend artifact copies match the exports and that both notebooks, the dataset, all root artifacts, and the local `.env` are unchanged. The notebooks' training and export cells were not executed.
- Remaining work / blockers: The baseline README and reload-mode verification are pending in INDEX-08. No blocker for INDEX-09.
- Next Index: INDEX-08 — README and final verification

### INDEX-10 — SQLite and assessment history

- Status: COMPLETED
- Date: 2026-12-06
- Summary: Added SQLite startup initialization and database readiness. Implemented Doctor-only assessment listing and detail with exact case search, risk filtering, pagination, and stored-snapshot reads. Moved INDEX-08 after INDEX-16 in the plan and progress table at the user's request.
- Files changed:
  - `backend_plan.md`, `implementaion.md`
  - `backend/app/database.py`, `backend/app/main.py`, `backend/app/routes/prediction.py`
  - `backend/app/routes/assessments.py`, `backend/app/schemas/assessments.py`, `backend/app/services/assessments.py`
  - `backend/tests/conftest.py`, `backend/tests/test_assessments.py`, `backend/tests/test_auth.py`, `backend/tests/test_prediction.py`
- Verification commands and actual results:
  - From `backend/`, `./.venv/Scripts/python.exe -m pytest -q` passed all 71 tests. Temporary SQLite fixtures verified empty history, persistence across FastAPI restarts, exact filters, ordering with tied timestamps, pagination and recent cases, ownership, Auditor and unauthenticated denials, saved model and explanation fidelity, and 503 readiness when the database is unavailable. Swagger lists both history routes with Bearer authentication.
  - A smoke check via `./.venv/Scripts/python.exe -` verified database directory creation, readiness queries, transaction rollback and startup failure against an invalid existing database.
  - A Python check verified the plan headings, index map, progress rows and next-index references put INDEX-08 last. SHA-256 checks matched both notebooks, the source dataset, all six artifact files and the local `.env` to their original hashes. Tests and smoke checks used temporary databases.
- Remaining work / blockers: Prediction persistence starts in INDEX-11. No blocker for INDEX-10.
- Next Index: INDEX-11 — Prediction risk bands and saved cases

### INDEX-11 — Prediction risk bands and saved cases

- Status: COMPLETED
- Date: 2026-12-06
- Summary: Validated and cached the exported demo thresholds, classified the full-precision disease probability, and saved each successful Doctor prediction in one SQLite transaction. Saved details preserve the exact prediction response fields.
- Files changed:
  - `implementaion.md`
  - `backend/app/database.py`, `backend/app/routes/__init__.py`, `backend/app/routes/assessments.py`, `backend/app/routes/prediction.py`
  - `backend/app/schemas/assessments.py`, `backend/app/schemas/prediction.py`, `backend/app/services/assessments.py`, `backend/app/services/prediction.py`
  - `backend/tests/test_assessments.py`, `backend/tests/test_prediction.py`
- Verification commands and actual results:
  - From `backend/`, `./.venv/Scripts/python.exe -m pytest -q` passed all 81 tests. Checks covered real pipeline parity, exact 1/3 and 2/3 boundaries and the adjacent lower values, case IDs, UTC timestamps, exact probability storage, filters and recent cases, legacy schema upgrades, and failure paths without saved rows.
  - A smoke check via `./.venv/Scripts/python.exe -` sent six concurrent predictions to a temporary database. All six received unique IDs, and their details matched the original responses after a FastAPI restart. Swagger described the risk labels as unvalidated.
  - SHA-256 checks confirmed matching root and backend artifacts and preserved dataset and `.env` contents. The formatted notebook already differed from the INDEX-10 version when INDEX-11 began. Its observed SHA-256 was `cd351e0600f15351be398662681764a1408b203efe64e713d46457256ee34df4`, and its score-band export definition matched the saved metadata. No notebook, model, or metadata export was edited or regenerated during INDEX-11.
- Remaining work / blockers: Local SHAP integration is INDEX-12. No blocker for INDEX-11.
- Next Index: INDEX-12 — Local SHAP integration

### INDEX-12 — Local SHAP integration

- Status: COMPLETED
- Date: 2026-12-06
- Summary: Adapted the notebook's `explain_for_backend` helper using the fitted pipeline and cached explanation metadata. Checks use the notebook's `rtol=1e-7` and `atol=1e-8`. Successful predictions return the explanation that SQLite stores in the same transaction as the assessment. Both history endpoints read that snapshot.
- Files changed:
  - `implementaion.md`
  - `backend/app/routes/prediction.py`
  - `backend/app/schemas/prediction.py`, `backend/app/schemas/assessments.py`
  - `backend/app/services/explanation.py`, `backend/app/services/prediction.py`, `backend/app/services/assessments.py`
  - `backend/tests/test_prediction.py`, `backend/tests/test_assessments.py`
- Verification commands and actual results:
  - From `backend/`, `./.venv/Scripts/python.exe -m pytest -q` passed all 82 tests. Checks covered prediction parity, 13 grouped contributions, ordering and additivity, a failed additivity check with no saved case, snapshot fidelity, legacy nulls, and Auditor denials.
  - A smoke check via `./.venv/Scripts/python.exe -` extracted and ran only the notebook's helper definition. All three synthetic API explanations matched it exactly. Saved list and detail explanations matched after a FastAPI restart with computation disabled. OpenAPI describes the log-odds unit and 13 contributions.
  - SHA-256 checks matched both notebooks, the dataset, all six artifact files and the local `.env` to their existing hashes. Both exports match the model. Verification used temporary SQLite databases and existing dependencies.
- Remaining work / blockers: None for INDEX-12.
- Next Index: INDEX-13 — Model insights and comparison

### INDEX-13 — Model insights and comparison

- Status: COMPLETED
- Date: 2026-12-06
- Summary: Added the exported global SHAP data to model info and registered the comparison endpoint for both demo roles. Both endpoints use metadata validated and cached at startup. The comparison preserves the exported selection and uses test recall only for display order.
- Files changed:
  - `implementaion.md`
  - `backend/app/main.py`, `backend/app/routes/insights.py`, `backend/app/routes/prediction.py`, `backend/app/schemas/prediction.py`
  - `backend/tests/test_auth.py`, `backend/tests/test_insights.py`
- Verification commands and actual results:
  - From `backend/`, `./.venv/Scripts/python.exe -m pytest -q` passed all 88 tests. Checks covered exact export parity for both roles, 401 without authentication, all seven entries and the baseline's null CV score, recall and name sorting from reversed input, startup rejection for missing insights fields, and Swagger Bearer authentication.
  - A smoke check via `./.venv/Scripts/python.exe -` moved a temporary metadata export after startup. Both endpoints still returned the cached aggregate data, with the internal reference and individual case fields excluded.
  - SHA-256 checks matched both notebooks, the dataset, all six artifact files, and the local `.env` to their existing hashes. Both exports match the model. Verification used temporary SQLite databases.
- Remaining work / blockers: None for INDEX-13.
- Next Index: INDEX-14 — Stability, bias and review checklist

### INDEX-14 — Stability, bias and review checklist

- Status: COMPLETED
- Date: 2026-12-06
- Summary: Exposed stability, subgroup bias evaluation, and review checklist from the validated notebook metadata. Added a read-only SQLite lookup for Auditor report status using both parts of the evaluation key.
- Files changed:
  - `implementaion.md`
  - `backend/app/routes/insights.py`, `backend/app/schemas/prediction.py`, `backend/app/services/insights.py`
  - `backend/tests/test_insights.py`
- Verification commands and actual results:
  - From `backend/`, `./.venv/Scripts/python.exe -m pytest -q` passed all 94 tests. Checks covered export parity, unavailable metrics and nulls, source acceptance statuses, both parts of the audit lookup key, Doctor response privacy, and audit database unavailability.
  - A smoke check via `./.venv/Scripts/python.exe -` traced SQLite reads. The Doctor response used cached evaluation data. The Auditor response queried only `audit_exports` for the current evaluation. OpenAPI describes both response variants.
  - SHA-256 checks matched both notebooks, the dataset, all six artifact files, and the local `.env` to their existing hashes. Both exports match the model. Verification used temporary SQLite databases.
- Remaining work / blockers: None for INDEX-14.
- Next Index: INDEX-15 — Audit report PDF export

### INDEX-15 — Audit report PDF export

- Status: COMPLETED
- Date: 2026-12-06
- Summary: Added an Auditor-only PDF download with the evaluation identity and dates, baseline comparison, all seven model entries, global SHAP, stability, subgroup recall, review checklist and limitations. Shared the comparison sort with the preview API. Recorded backend generation status only after rendering succeeds.
- Files changed:
  - `implementaion.md`, `backend/requirements.txt`
  - `backend/app/routes/insights.py`
  - `backend/app/services/audit_report.py`, `backend/app/services/auth.py`, `backend/app/services/insights.py`
  - `backend/tests/test_audit_report.py`, `backend/tests/test_auth.py`
- Verification commands and actual results:
  - From `backend/`, `./.venv/Scripts/python.exe -m pytest -q` passed all 98 tests. Checks covered PDF download headers, Auditor permissions, preview status, repeat exports, separate evaluation records, generation and recording failures, and the binary PDF media type in OpenAPI.
  - A temporary API export was verified with pypdf and Poppler. Text checks matched all seven model entries, the exported metrics and dates, and the unavailable values fixture. Synthetic case and local explanation markers were absent. Both report pages and the unavailable-metric layout were rendered and inspected. Poppler emitted local font lookup warnings for fonts outside the PDF's Helvetica resources. All inspected pages were legible and complete.
  - `./.venv/Scripts/python.exe -m pip check` found no broken dependencies. SHA-256 checks matched both notebooks, the dataset, all six artifact files, and the local `.env` to their existing hashes. Verification used temporary SQLite databases and removed the temporary PDF files.
- Remaining work / blockers: None for INDEX-15.
- Next Index: INDEX-16 — Final testing and documentation

### INDEX-16 — Final testing and documentation

- Status: COMPLETED
- Date: 2026-12-06
- Summary: Added the local backend README and checked the nine business routes, role and token permissions, Swagger, SQLite persistence, artifact integrity, and the generated PDF.
- Files changed: `backend/README.md`, `implementaion.md`.
- Verification commands and actual results:
  - From `backend/`, `./.venv/Scripts/python.exe -m pytest -q` passed all 98 tests with synthetic inputs and temporary databases. The Windows environment lacked a standalone pytest entry point, so the README uses `python -m pytest`.
  - Windows PowerShell activation found Python 3.12.14 and Uvicorn 0.55.0. The requirements dry run found the pins satisfied, and `python -m pip check` found no broken dependencies.
  - A live Windows smoke test started Uvicorn with `python -m uvicorn app.main:app` and temporary storage. It checked all nine routes and 32 combinations of role or token and protected or public endpoint, confirmed the README example matched Swagger, and verified that a real saved prediction, its explanation, and audit export status survived a restart. Both server processes were stopped.
  - Reopened the two-page API export with pypdf, checked report content and the absence of synthetic case markers, then rendered and inspected both pages with Poppler. Poppler issued local font lookup warnings and rendered both pages legibly. Removed all temporary PDF verification files.
  - SHA-256 checks matched both notebooks, the dataset, all six artifact files, and the local `.env` to their existing hashes. Both exports match the model. No project database was created.
- Remaining work / blockers: No blocker for INDEX-16. Linux setup is documented. Live verification ran on Windows. The closing README and reload-mode checkpoint remains INDEX-08.
- Next Index: INDEX-08 — README and final verification

### INDEX-08 — README and final verification

- Status: COMPLETED
- Date: 2026-12-07
- Summary: Verified the README's local setup, configuration, artifacts, demo roles, nine routes, Swagger example, and test instructions. Updated the setup commands to reuse an existing virtual environment and invoke Uvicorn through Python on hosts where the console launcher is absent.
- Files changed: `backend/README.md`, `implementaion.md`.
- Verification commands and actual results:
  - From `backend/`, PowerShell activation used Python 3.12.14. `python -m pip install --disable-pip-version-check -r requirements.txt` found the pinned dependencies satisfied. `python -m pip check` found no broken dependencies.
  - `python -m pytest -q` passed all 98 tests.
  - `python -m uvicorn app.main:app --reload` started a StatReload supervisor and a server worker on a temporary loopback port with temporary SQLite storage. Health reported both the model and database ready. Swagger and OpenAPI matched all nine documented routes. The README's synthetic prediction completed with a generated case ID and 13 explanation contributions.
  - Windows rejected process-tree termination through `taskkill`. PowerShell `Stop-Process` stopped the verified supervisor and worker. Their port closed and the temporary log and database were removed.
  - SHA-256 checks matched the original notebooks, dataset, root and backend artifacts, and local `.env`. Both metadata exports still match the model. The live checks ran on Windows. Linux setup was reviewed in the README.
- Remaining work / blockers: None.
- Next Index: NONE — IMPLEMENTATION COMPLETE
