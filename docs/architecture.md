# Architecture

CardioLens pairs an Android client with a FastAPI backend. The backend loads a saved classifier and evaluation artifacts at startup, serves role-protected requests, and persists assessment snapshots and audit generation timestamps in SQLite.

```mermaid
flowchart LR
    Flutter["Flutter Android app"] --> API["FastAPI routes and Pydantic schemas"]
    Swagger["Swagger UI or HTTP client"] --> API
    API --> Auth["JWT and role dependencies"]
    Auth --> Accounts["In-memory demo accounts"]
    API --> Services["Prediction, history, insights and audit services"]
    Services --> Artifacts["Saved pipeline and JSON metadata"]
    Services --> DB["SQLite assessments and audit exports"]
    Services --> PDF["ReportLab PDF"]
```

| Path | Responsibility |
| --- | --- |
| `backend/app/main.py`, `config.py` | Application startup, configuration, router registration and exception handlers |
| `backend/app/routes/`, `schemas/` | HTTP endpoints, dependencies and request and response validation |
| `backend/app/services/` | Authentication, inference, explanations, persistence queries, evaluation views and PDF generation |
| `backend/app/data/`, `utils/security.py` | Demo account records, password verification and JWT helpers |
| `backend/app/database.py` | SQLite connection, schema initialization and readiness probe |
| `backend/models/` | Trained pipeline, model evaluation export and explanation reference export |
| `cardiolens-main-flutter/cardiolens-main/lib/` | Feature screens, Cubits and repositories, navigation, Dio networking and secure token storage |

## Authentication and authorization

`POST /api/auth/login` looks up a demo account by email and verifies its Argon2 password hash. It signs an HS256 JWT with the user ID in `sub`, the role in `role` and expiration in `exp`. The default lifetime is 60 minutes. The Flutter client stores the token in secure storage and attaches it to protected requests.

```mermaid
flowchart TD
    Login["Submit email and password"] --> Verify{"Demo account and password match?"}
    Verify -- No --> Invalid["401 Unauthorized"]
    Verify -- Yes --> Token["Issue signed JWT"]
    Token --> Request["Send Bearer token with protected request"]
    Request --> Check{"JWT valid and role matches account?"}
    Check -- No --> Invalid
    Check -- Yes --> Role{"Account allowed on route?"}
    Role -- No --> Forbidden["403 Forbidden"]
    Role -- Yes --> Handler["Run route handler"]
```

The backend checks the signed identity against the in-memory account on every protected request. Role dependencies gate assessment and audit endpoints. Assessment queries also include the Doctor ID. The Flutter router controls screen access, and the backend enforces API access independently.

## Prediction and SHAP

The app validates both JSON exports and checks that they reference the saved model's SHA-256. It checks pipeline feature order and class labels, scikit-learn version compatibility, transformed feature groups and the SHAP reference score. The model artifact is the trusted bundled joblib file.

```mermaid
flowchart TD
    Request["Doctor submits 13 features"] --> Validate["Validate body, Doctor token and database dependency"]
    Validate --> Frame["Build one feature row in pipeline order"]
    Frame --> Model["Preprocess and run Logistic Regression"]
    Model --> Score["Get class, probabilities and demo risk band"]
    Model --> SHAP["Compute 13 grouped local SHAP values"]
    Score --> Save["Save an owned assessment snapshot in SQLite"]
    SHAP --> Save
    Save --> Response["Return result, ID and explanation"]
```

The pipeline predicts class `0` or `1` and maps probability columns using the saved class labels. The demo band uses the full disease-class probability. Below 1/3 is `LOW`, from 1/3 to below 2/3 is `MODERATE`, and 2/3 and above is `HIGH`.

Local SHAP subtracts the transformed training mean from the transformed input, multiplies each difference by its Logistic Regression coefficient and adds the terms belonging to the same input feature. The 13 signed values are in log-odds and are sorted by absolute magnitude. The implementation checks that their sum plus the baseline reconstructs the pipeline decision score. The reference mean, feature mapping and baseline come from `explanation_metadata.json`.

Global SHAP is precomputed in the evaluation export. It averages absolute grouped contributions over the 61 held-out records. The API serves the full feature list and the top five, led by `ca`, `cp`, `thal`, `sex` and `slope`. [Model metadata](../backend/models/model_metadata.json)

## SQLite and assessment history

```mermaid
erDiagram
    ASSESSMENTS {
        integer id PK
        integer doctor_id
        text input_data
        integer prediction
        real probability
        real no_disease_probability
        text risk_level
        text explanation
        text model_name
        text model_sha256
        text created_at
        text disclaimer
    }
    AUDIT_EXPORTS {
        text model_sha256 PK
        text generated_at PK
        text last_exported_at
    }
```

The two tables are independent. `doctor_id` refers to an in-memory account ID. Startup creates the tables, adds missing probability and disclaimer columns for older records and creates an index on Doctor ID, creation time and case ID. Each new assessment saves JSON inputs and the local explanation along with the original probabilities, class, risk band, model identity and UTC creation time.

History reads the saved snapshot. It uses exact digit-string `patient_id` matching, an optional risk filter and limit/offset pagination, ordered by newest timestamp then largest ID. Existing records without a saved no-disease probability return its complement. An older snapshot can have a null explanation and omit the disclaimer.

## Evaluation metadata

`model_metadata.json` identifies the model and evaluation by file hash and generation time. It also records the split, features, classes, test metrics, confusion matrix, baseline, global SHAP, model comparison, demo score bands, stability, subgroup recall and review checklist. The data is exported from the formatted notebook and served from memory.

- **Model comparison.** Six classifiers and the Majority baseline are evaluated on the same held-out split. Training cross-validation ROC-AUC selected Logistic Regression. The API sorts the seven results by descending test recall and then model name.
- **Explanation stability.** The export measures whether the top three features stay the same when one numeric feature is perturbed at a time by 5% of its training interquartile range. The top three were unchanged in 582 of 587 trials (99.15%).
- **Bias evaluation.** The export compares positive-class recall by sex code and by age below 55 versus 55 and over. It includes group counts, 95% recall intervals and flags for fewer than 10 positive examples. The largest observed gap is 9.52 percentage points. Stability and bias acceptance are both `not_assessed`.

## Audit PDF

The Auditor's Android screen previews the aggregate data. On export, `POST /api/audit-report` renders that evaluation with ReportLab and returns an in-memory PDF attachment. The PDF covers the selected model, held-out performance, comparison, global SHAP, stability, subgroup evaluation, review checklist and limitations.

After the PDF is built, the backend records generation in `audit_exports`, keyed by the model hash and the evaluation timestamp. It keeps the latest report timestamp for that pair. The Auditor's model-info response uses it to show export status. The app can save and share the downloaded PDF.

## Errors

Invalid configuration or artifacts prevent startup. The health route returns 503 if the model or database is unavailable. Request validation returns 422 with error type, location and message. Submitted values are omitted from the payload. Authentication failure returns 401, insufficient role permissions return 403, and an absent or inaccessible case returns 404. SQLite operational errors return 503. Other database errors, prediction failures and PDF generation failures return 500 with a generic message.
