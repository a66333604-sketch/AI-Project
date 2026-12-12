# CardioLens API

See the [project README](../README.md), [architecture](../docs/architecture.md),
[user guide](../docs/user-guide.md), and [API reference](../docs/api.md).

CardioLens is an educational demo. A Doctor can submit synthetic heart-disease assessments and review saved results. An Auditor can review aggregate model evidence and download a PDF audit report. Use synthetic inputs only.

## Local setup

Use Python 3.12. The setup commands reuse an existing `.venv`. For a fresh setup, make Python 3.12 available as `python` on Windows or `python3.12` on Linux. Run the commands from the project root, then stay in `backend/` for the rest of this guide.

**Windows PowerShell**

```powershell
cd backend
if (-not (Test-Path -LiteralPath .venv/Scripts/python.exe -PathType Leaf)) { python -m venv .venv }
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
if (-not (Test-Path -LiteralPath .env)) { Copy-Item -LiteralPath .env.example -Destination .env }
```

If PowerShell blocks activation, use `./.venv/Scripts/python.exe` in place of `python`. Start the server with `./.venv/Scripts/python.exe -m uvicorn app.main:app --reload` and run tests with `./.venv/Scripts/python.exe -m pytest`.

**Linux**

```bash
cd backend
test -x .venv/bin/python || python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
test -f .env || cp .env.example .env
```

If `JWT_SECRET` is empty, generate a local secret and paste the result into `.env` as the value of `JWT_SECRET`. Keep it private.

```bash
python -c "import secrets; print(secrets.token_hex(32))"
```

From the active virtual environment, start the API.

```bash
python -m uvicorn app.main:app --reload
```

With the Uvicorn console launcher installed, `uvicorn app.main:app --reload` runs the same command.

Open [Swagger UI](http://127.0.0.1:8000/docs) to try requests, or [check readiness](http://127.0.0.1:8000/api/health). Stop the local server with Ctrl+C.

### Configuration and files

| Setting | Default or expected value |
| --- | --- |
| `JWT_SECRET` | Random secret of at least 32 bytes |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | `60` |
| `MODEL_PATH` | `models/heart_model.joblib` |
| `MODEL_METADATA_PATH` | `models/model_metadata.json` |
| `EXPLANATION_METADATA_PATH` | `models/explanation_metadata.json` |
| `DATABASE_PATH` | `data/cardiolens.db` |
| `CORS_ORIGINS` | Empty by default. Set a comma-separated list of allowed origins when needed. |

Relative paths resolve against `backend/`. Startup creates the SQLite database at `backend/data/cardiolens.db` by default. It stores synthetic assessments and audit generation timestamps across restarts.

Keep the trusted `heart_model.joblib`, `model_metadata.json`, and `explanation_metadata.json` together in `backend/models/`. The formatted notebook in the project root produces the metadata exports. Both exports must reference the saved model's SHA-256. Startup checks the hashes and validates the artifact schemas before serving requests.

## Deploy on Railway

Connect this repository to a Railway service and configure the following settings.

| Service setting | Value |
| --- | --- |
| Root Directory | `/backend` |
| Builder | Railpack. It installs `requirements.txt` and reads Python 3.12 from `.python-version`. |
| Start Command | `python -m uvicorn app.main:app --host 0.0.0.0 --port $PORT` |
| Healthcheck Path | `/api/health` |
| Volume | Attach a new volume to this service and mount it at `/data`. |
| Public Networking | Generate a domain to make the API reachable over HTTPS. |

Set these variables in the Railway service.

| Variable | Value |
| --- | --- |
| `JWT_SECRET` | Required. Generate a private random value of at least 32 bytes using the command in [Local setup](#local-setup). |
| `DATABASE_PATH` | `/data/cardio.db` to persist SQLite on the mounted volume. |
| `PORT` | Supplied automatically by Railway. |
| `CORS_ORIGINS` | Optional. Set to the frontend's HTTPS origin if the frontend is hosted separately. Use a comma-separated list for multiple origins. |

Use the bundled model and metadata paths in the configuration table above. Uvicorn startup loads the artifacts and initializes SQLite on the mounted volume, preserving existing records on restart. After deployment, request `GET /api/health` on the public domain. It returns HTTP 200 without a token when the model and database are ready.

Start the deployed demo with an empty volume and submit only synthetic assessments, such as the example below. Keep local databases and real patient data out of the deployed demo.

[Railway build settings](https://docs.railway.com/builds/build-configuration) · [Railpack Python settings](https://railpack.com/languages/python) · [Start command](https://docs.railway.com/deployments/start-command) · [Healthchecks](https://docs.railway.com/deployments/healthchecks) · [Volumes](https://docs.railway.com/volumes) · [Public networking](https://docs.railway.com/networking/public-networking)

## Demo accounts and routes

| Role | Email | Password |
| --- | --- | --- |
| Doctor | `doctor@demo.com` | `Doctor123!` |
| Auditor | `auditor@demo.com` | `Auditor123!` |

In Swagger, run `POST /api/auth/login` with the selected account's email and password. Copy the returned `access_token` into **Authorize**. In an HTTP client, send it as `Authorization: Bearer <access_token>`.

| Method and path | Access | Use |
| --- | --- | --- |
| `POST /api/auth/login` | Public | Get a bearer access token |
| `GET /api/auth/me` | Doctor and Auditor | Read the current profile |
| `GET /api/health` | Public | Check model and database readiness |
| `POST /api/predict` | Doctor | Predict, explain, and save a new case |
| `GET /api/assessments` | Doctor | Search and paginate saved cases |
| `GET /api/assessments/{id}` | Doctor | Read a saved case and its explanation |
| `GET /api/model-info` | Doctor and Auditor | Read aggregate model results and review checklist. Auditors also receive report generation status. |
| `GET /api/model-comparison` | Doctor and Auditor | Compare six classifiers and the Majority baseline |
| `POST /api/audit-report` | Auditor | Generate and download the aggregate PDF |

Protected routes return `401` for missing or invalid tokens and `403` for a valid account without access. The Doctor's case history supports exact `patient_id` matching, `risk_level` filtering, and `limit` and `offset` pagination. Results are newest first. Use `GET /api/assessments?limit=3` for recent cases. A case ID is generated by the API and returned as both integer `id` and digit-string `patient_id`.

### Synthetic prediction example

Send all 13 fields as JSON to `POST /api/predict` with a Doctor token. The same example is available in Swagger.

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

Swagger documents the units and Cleveland category codes. The five numeric measurements must be finite, and categorical fields use integer codes. For example, `cp` is 1–4 and `thal` is the thallium test result with codes 3, 6, and 7.

### Reading results

- The saved Logistic Regression pipeline produces the binary prediction and the class probabilities. The disease probability is an educational model output without clinical calibration or diagnostic confirmation.
- The demo score bands use the full-precision disease probability. `LOW` is below 1/3, `MODERATE` is from 1/3 up to 2/3, and `HIGH` starts at 2/3. These display labels are separate from the binary prediction.
- Local SHAP reports 13 signed contributions in log-odds relative to the training reference. Positive values raise the model score and negative values lower it. Global SHAP summarizes mean absolute contributions across the held-out split.
- The notebook export records a small, single-center Cleveland dataset with a 61-record held-out split. External validation is unavailable, subgroup estimates have small support, and stability and bias acceptance remain unassessed. Model selection used training CV ROC-AUC. Test recall orders the comparison for display.

### Download the audit PDF

In Swagger, authorize as the Auditor and execute `POST /api/audit-report`. Download the response as `cardiolens-audit-report.pdf`. It contains the evaluation's aggregate metrics, model comparison, global SHAP, stability and subgroup summaries, review checklist, and limitations. The Auditor's `GET /api/model-info` shows whether the backend has generated a report for that exact model and evaluation and when it last did so.

## Tests

Run the test suite from `backend/` with the virtual environment active.

```bash
python -m pytest
```

The suite uses synthetic inputs, temporary SQLite databases, and the saved model for integration tests. Tests that force an error or check isolated class mapping identify their mocks explicitly.
