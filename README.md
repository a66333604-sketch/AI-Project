# CardioLens

CardioLens is an academic project that demonstrates how a heart-disease classifier makes predictions and how its evaluation can be reviewed. The Doctor workflow uses synthetic assessments to demonstrate individual predictions and SHAP explanations. The Auditor workflow reviews aggregate model performance, feature importance, explanation stability and subgroup recall, and exports a PDF.

## Features and permissions

| Role | What the account can do | Email | Demo password |
| --- | --- | --- | --- |
| Doctor | Submit assessments, search and filter its own history, and review aggregate model insights and comparison | `doctor@demo.com` | `Doctor123!` |
| Auditor | Review aggregate model insights and comparison, and generate the audit PDF | `auditor@demo.com` | `Auditor123!` |

Health and login are public. Both roles can view their own account profile. Assessment records are accessible only to the Doctor who created them. The aggregate PDF is restricted to Auditors.

## Stack and layout

The backend uses Python 3.12, FastAPI, Pydantic, Uvicorn, SQLite, PyJWT and Argon2. The saved scikit-learn pipeline uses Logistic Regression, pandas, NumPy and joblib. ReportLab builds the audit PDF. The Android client uses Flutter, Dart, Dio, Cubit and GoRouter.

```text
AI_Project/
├── README.md
├── backend/
│   ├── app/                    # FastAPI routes, schemas, services and storage
│   ├── models/                 # Saved pipeline and its two metadata exports
│   ├── tests/                  # Backend integration tests
│   ├── .env.example
│   └── requirements.txt
├── cardiolens-main-flutter/
│   └── cardiolens-main/        # Android app, tests and ARM64 release APK
├── docs/
│   ├── architecture.md
│   ├── user-guide.md
│   ├── api.md
│   └── screenshots/            # Doctor and Auditor demo images
└── Project-root ML notebooks, data and exports
```

## Run the backend locally

Install Python 3.12 with pip and virtual environment support. Run the setup commands from the project root. The saved model and metadata are already in `backend/models/`.

### Windows PowerShell

```powershell
cd backend
if (-not (Test-Path .venv/Scripts/python.exe)) { python -m venv .venv }
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
```

If PowerShell blocks activation, use `./.venv/Scripts/python.exe` in place of `python` for the remaining commands.

### Linux

```bash
cd backend
test -x .venv/bin/python || python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
test -f .env || cp .env.example .env
```

### Configure and start

Generate a private value for `JWT_SECRET` and set it in `backend/.env`. Keep the file local. The other default values work with the bundled files.

```bash
python -c "import secrets; print(secrets.token_hex(32))"
```

| Variable | Default or requirement |
| --- | --- |
| `JWT_SECRET` | Required, at least 32 bytes |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | `60`, positive integer |
| `DATABASE_PATH` | `data/cardiolens.db`, created at startup |
| `MODEL_PATH` | `models/heart_model.joblib` |
| `MODEL_METADATA_PATH` | `models/model_metadata.json` |
| `EXPLANATION_METADATA_PATH` | `models/explanation_metadata.json` |
| `CORS_ORIGINS` | Empty by default. Use a comma-separated list for browser clients. |
| `APP_NAME`, `APP_VERSION` | `CardioLens API`, `1.0.0` |

Relative paths resolve from `backend/`. Start the server from that directory.

```bash
python -m uvicorn app.main:app --reload
```

Open [local Swagger UI](http://127.0.0.1:8000/docs) or check [local API health](http://127.0.0.1:8000/api/health). Log in through `POST /api/auth/login`, then paste the returned token into **Authorize**.

The Android client defaults to the [Railway API](https://ai-project-production-4dcb8963.up.railway.app/api/health). The deployment also exposes [Swagger UI](https://ai-project-production-4dcb8963.up.railway.app/docs). See the [Railway deployment settings](backend/README.md#deploy-on-railway) for hosting your own backend.

## Run the Android app

With Flutter, Android SDK tools and an Android emulator or device ready, run these commands from the project root. The Flutter SDK must bundle Dart compatible with the app's `^3.13.4` constraint.

```bash
cd cardiolens-main-flutter/cardiolens-main
flutter pub get
flutter run
```

For an alternative HTTPS backend, add `--dart-define=API_BASE_URL=https://your-api-host` to `flutter run`. An [ARM64 Android release APK](cardiolens-main-flutter/cardiolens-main/releases/CardioLens-arm64-v8a-release.apk) is also available in the project workspace.

## Demo screenshots

| Doctor dashboard | Auditor dashboard |
| --- | --- |
| ![Doctor dashboard and recent cases](docs/screenshots/doctor/WhatsApp%20Image%202026-12-12%20at%202.47.27%20PM.jpeg) | ![Auditor dashboard and review checklist](docs/screenshots/auditor/2.jpeg) |

See the [user guide](docs/user-guide.md#demo-screenshots) for the other supplied screenshots and placeholders for missing screens.

## Tests

From `backend/` with the virtual environment active and `JWT_SECRET` configured, run `python -m pytest`. The tests use temporary SQLite databases, synthetic requests and the saved pipeline. From the Flutter app directory with its dependencies installed, run `flutter test`.

## Model evaluation and limitations

The UCI Cleveland export uses 303 records, with 242 for training and 61 for held-out testing. Training cross-validation selected Logistic Regression with ROC-AUC **0.9069**. Held-out results were **86.89%** accuracy, **81.25%** precision, **92.86%** recall, **86.67%** F1 and **0.9578** ROC-AUC, with 2 false negatives and 6 false positives. The majority baseline had **0%** recall and **0.5000** ROC-AUC. [Exported metrics](backend/models/model_metadata.json)

CardioLens is for educational use only. Use synthetic assessments. The model comes from a small single-center dataset and lacks external validation and clinical calibration. SHAP explains model behavior. The stability and subgroup checks are descriptive, with limited subgroup support and unassessed acceptance thresholds.

## Documentation

- [Architecture](docs/architecture.md)
- [Doctor and Auditor user guide](docs/user-guide.md)
- [API reference](docs/api.md)
