# API reference

Local base URL is `http://127.0.0.1:8000`. Application routes use the `/api` prefix. [Railway deployment health](https://ai-project-production-4dcb8963.up.railway.app/api/health)

## Endpoint overview

| Method | Path | Access | Success |
| --- | --- | --- | --- |
| GET | `/api/health` | Public | 200 JSON |
| POST | `/api/auth/login` | Public | 200 JSON |
| GET | `/api/auth/me` | Doctor, Auditor | 200 JSON |
| POST | `/api/predict` | Doctor | 200 JSON |
| GET | `/api/assessments` | Doctor | 200 JSON |
| GET | `/api/assessments/{id}` | Doctor, own case | 200 JSON |
| GET | `/api/model-info` | Doctor, Auditor | 200 JSON |
| GET | `/api/model-comparison` | Doctor, Auditor | 200 JSON |
| POST | `/api/audit-report` | Auditor | 200 PDF |

## Authentication and shared errors

Send the demo account's email and password to `POST /api/auth/login`. Send the returned JWT on protected requests as `Authorization: Bearer <access_token>`. The default token lifetime is 60 minutes. Doctors can create assessments and read their own history. Both roles can read aggregate evaluation data. Auditors can export the aggregate PDF.

Protected endpoints return **401** with a Bearer challenge for missing, invalid or expired credentials. Doctor- and Auditor-only endpoints return **403** for an authenticated user in the other role. **422** validation responses contain a `detail` array with `type`, `loc` and `msg`. Other route errors generally use a string-valued `detail`, as in `{"detail":"Assessment not found"}`. Database operations can return **503** when storage is unavailable or **500** for other database failures.

## GET /api/health

Public readiness probe. Send `GET /api/health` without parameters or a body. **200** means the model is loaded and both database tables are readable. **503** uses the same fields with `status` set to `unavailable` and the booleans showing which checks passed.

```json
{"status":"healthy","model_loaded":true,"database_ready":true}
```

## POST /api/auth/login

Public. Submit a JSON object with two required strings, `email` and `password`. The account lookup uses the exact email. **200** returns a token and user profile, **401** means invalid credentials and **422** means an invalid request body.

```http
POST /api/auth/login
Content-Type: application/json

{"email":"doctor@demo.com","password":"Doctor123!"}
```

```json
{
  "access_token": "<jwt>",
  "token_type": "bearer",
  "user": {"id":1,"name":"Dr. Ahmed","email":"doctor@demo.com","role":"DOCTOR"}
}
```

## GET /api/auth/me

Doctor or Auditor token. Send `GET /api/auth/me` with the Bearer header and no parameters or body. **200** returns the account profile with role `DOCTOR` or `AUDITOR`. **401** means the token could not be authenticated.

```json
{"id":2,"name":"Demo Auditor","email":"auditor@demo.com","role":"AUDITOR"}
```

## POST /api/predict

Doctor token. Send a JSON object containing all 13 fields below, without query parameters. All measurements must be finite JSON numbers. Category codes must be JSON integers from the listed sets. The schema rejects missing fields, extra fields, nulls and numeric strings. The five numeric measurements have no API minimum or maximum.

### Clinical inputs

| Field | Accepted values |
| --- | --- |
| `age` | Finite number in years |
| `sex` | `0` female, `1` male |
| `cp` | `1` typical angina, `2` atypical angina, `3` non-anginal pain, `4` asymptomatic |
| `trestbps` | Finite number in mm Hg, resting blood pressure |
| `chol` | Finite number in mg/dL, serum cholesterol |
| `fbs` | `0` false, `1` true for fasting blood sugar above 120 mg/dL |
| `restecg` | `0` normal, `1` ST-T abnormality, `2` left ventricular hypertrophy |
| `thalach` | Finite number in beats per minute, maximum heart rate achieved |
| `exang` | `0` no, `1` yes for exercise-induced angina |
| `oldpeak` | Finite number, ST depression induced by exercise relative to rest |
| `slope` | `1` upsloping, `2` flat, `3` downsloping |
| `ca` | `0`, `1`, `2` or `3` major vessels colored by fluoroscopy |
| `thal` | `3` normal, `6` fixed defect, `7` reversible defect on the thallium test |

```json
{
  "age": 52,
  "sex": 1,
  "cp": 2,
  "trestbps": 125,
  "chol": 220,
  "fbs": 0,
  "restecg": 0,
  "thalach": 160,
  "exang": 0,
  "oldpeak": 1.1,
  "slope": 2,
  "ca": 0,
  "thal": 3
}
```

**200** returns the saved prediction, **401** signals a missing or invalid token, **403** signals a role mismatch, **422** signals invalid input, **503** signals unavailable model or storage, and **500** signals an inference, explanation or database failure. The prediction uses class `0` for `no_disease` and `1` for `disease`. The generated IDs, UTC timestamp, probabilities, risk band and model hash identify the saved result. The full response has 13 grouped contributions sorted by absolute magnitude. This example shows the first contribution.

```json
{
  "id": 1,
  "patient_id": "1",
  "created_at": "2026-12-12T12:54:13.103291+00:00",
  "prediction": 0,
  "probabilities": {"no_disease":0.7814795734846715,"disease":0.21852042651532855},
  "risk_level": "LOW",
  "model": "Logistic Regression",
  "model_sha256": "747a4a1c5ef74085c0af19b3953bf1be4bb530a5072f22d697fae3c3997dd1c5",
  "disclaimer": "For educational use only. Probabilities are model outputs without clinical calibration or diagnostic confirmation.",
  "explanation": {
    "method": "independent_linear_shap_grouped",
    "units": "log_odds",
    "base_log_odds": -0.07087898679951787,
    "prediction_log_odds": -1.2743095165821547,
    "contributions": [{"feature":"ca","shap_value":-0.7692927539174153}]
  }
}
```

## GET /api/assessments

Doctor token. List your saved cases, newest first. The request has no body. Optional query filters combine using AND.

| Query | Validation and behavior |
| --- | --- |
| `patient_id` | One or more ASCII digits. Exact match against the string form of the case ID. |
| `risk_level` | `LOW`, `MODERATE` or `HIGH`. Omit for all bands. |
| `limit` | Integer from 1 to 100, default 20. |
| `offset` | Integer at least 0, default 0. |

Example request with a Doctor token is `GET /api/assessments?patient_id=1&risk_level=LOW&limit=3&offset=0`. **200** returns the page, including an empty list when no cases match. **401** and **403** cover access failures, **422** invalid query parameters, **503** unavailable storage and **500** other database failures.

Each item has `id`, `patient_id`, `created_at`, `risk_level`, `model`, disease-class `probability` and `explanation`. The explanation is the saved object and can be null on older records. The `total` counts all matches before pagination. An empty result looks like this.

```json
{"items":[],"total":0,"limit":3,"offset":0}
```

## GET /api/assessments/{id}

Doctor token. Send `GET /api/assessments/1` without a body. Replace `1` with the integer ID returned by prediction or history. The lookup supports positive SQLite signed 64-bit IDs.

**200** returns the saved detail, **404** means the ID is out of lookup range, absent or owned by another Doctor, and **422** means the path value fails integer validation. **401** and **403** cover access failures, **503** unavailable storage and **500** other database failures.

The response has the saved prediction fields shown above plus `input_data` with the original measurements. This excerpt shows the inputs and risk result. Older records can have `explanation: null` and omit `disclaimer`.

```json
{
  "id": 1,
  "patient_id": "1",
  "input_data": {
    "age": 52.0, "sex": 1, "cp": 2, "trestbps": 125.0, "chol": 220.0,
    "fbs": 0, "restecg": 0, "thalach": 160.0, "exang": 0, "oldpeak": 1.1,
    "slope": 2, "ca": 0, "thal": 3
  },
  "prediction": 0,
  "risk_level": "LOW"
}
```

## GET /api/model-info

Doctor or Auditor token. Send `GET /api/model-info` without parameters or a body. **200** returns the selected model's aggregate evaluation. **401** means the token could not be authenticated. **503** covers unavailable metadata or audit storage, and **500** covers other audit database errors.

The payload includes model name and hash, evaluation timestamp, schema version, selection metric, dataset and split details, features and class labels, cross-validation ROC-AUC, test metrics, confusion matrix, baseline, global SHAP, explanation stability, bias check, review checklist and limitations. The comparison list and demo score bands are internal to the artifact. The Auditor response also includes `audit_report` with `status` (`not_exported` or `exported`) and `last_exported_at` (UTC timestamp or null). This is an excerpt of the initial Auditor response. [Evaluation export](../backend/models/model_metadata.json)

```json
{
  "model_name": "Logistic Regression",
  "selection_metric": "training_cv_roc_auc",
  "testing_samples": 61,
  "cv_roc_auc": 0.9068573133790526,
  "test_metrics": {
    "accuracy": 0.8688524590163934,
    "precision": 0.8125,
    "recall": 0.9285714285714286,
    "f1": 0.8666666666666667,
    "roc_auc": 0.9577922077922079,
    "false_negatives": 2,
    "false_positives": 6
  },
  "audit_report": {"status":"not_exported","last_exported_at":null}
}
```

## GET /api/model-comparison

Doctor or Auditor token. Send `GET /api/model-comparison` without parameters or a body. **200** returns seven entries sorted by descending held-out recall, with ties ordered by model name. Each entry has the model name, selection flag, training CV ROC-AUC (null for the Majority baseline) and held-out metrics. **401** means the token could not be authenticated, and **503** means model metadata is unavailable. This example shows the selected entry from the full list.

```json
{
  "selected_model": "Logistic Regression",
  "selection_metric": "training_cv_roc_auc",
  "comparison_sort": "test_recall_desc",
  "models": [
    {
      "model": "Logistic Regression",
      "selected": true,
      "cv_roc_auc": 0.9068573133790526,
      "test_metrics": {
        "accuracy": 0.8688524590163934,
        "precision": 0.8125,
        "recall": 0.9285714285714286,
        "f1": 0.8666666666666667,
        "roc_auc": 0.9577922077922079,
        "false_negatives": 2,
        "false_positives": 6
      }
    }
  ]
}
```

## POST /api/audit-report

Auditor token. Send `POST /api/audit-report` without parameters or a body. **200** returns the generated aggregate PDF as binary bytes. **401** and **403** cover access failures, **503** means model metadata or audit storage is unavailable, and **500** means report generation or recording failed.

```bash
curl -f -X POST -H "Authorization: Bearer $TOKEN" \
  -o cardiolens-audit-report.pdf http://127.0.0.1:8000/api/audit-report
```

Set the shell variable `TOKEN` to the Auditor access token first. The response starts with the headers below, followed by the PDF bytes.

```http
HTTP/1.1 200 OK
Content-Type: application/pdf
Content-Disposition: attachment; filename="cardiolens-audit-report.pdf"
Cache-Control: no-store
```

## Swagger testing

1. Open [Swagger UI](http://127.0.0.1:8000/docs). FastAPI also serves public [OpenAPI JSON](http://127.0.0.1:8000/openapi.json) and [ReDoc](http://127.0.0.1:8000/redoc).
2. Use **Try it out** on the login route. Copy the returned token into **Authorize** by itself. Swagger adds the Bearer prefix.
3. With the Doctor demo account, submit the synthetic prediction example and use the returned ID to test detail and history.
4. Use either role for the aggregate endpoints. With the Auditor account, execute the PDF route and use Swagger's download link.
5. Clear authorization to test a protected route's 401 response. Authorize as the other role to test a role-restricted route's 403 response.
