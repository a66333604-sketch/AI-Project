import json

import pytest

from app.database import database_connection
from app.schemas.prediction import PredictionRequest


pytestmark = pytest.mark.anyio

SYNTHETIC_INPUT = PredictionRequest.model_json_schema()["examples"][0]
FIXTURE_MODEL = "Synthetic fixture model"
FIXTURE_MODEL_HASH = "a" * 64
PROBABILITIES = {
    "LOW": 0.12345678901234566,
    "MODERATE": 0.5,
    "HIGH": 0.9123456789012345,
}


@pytest.fixture
def insert_assessment(database_path):
    def insert(
        *,
        risk_level="HIGH",
        created_at="2026-01-01T00:00:00+00:00",
        doctor_id=1,
        explanation=None,
    ):
        with database_connection(database_path) as connection:
            return connection.execute(
                """
                INSERT INTO assessments (
                    doctor_id, input_data, prediction, probability, risk_level,
                    explanation, model_name, model_sha256, created_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    doctor_id, json.dumps(SYNTHETIC_INPUT), int(risk_level == "HIGH"),
                    PROBABILITIES[risk_level], risk_level,
                    json.dumps(explanation) if explanation is not None else None,
                    FIXTURE_MODEL, FIXTURE_MODEL_HASH, created_at,
                ),
            ).lastrowid

    return insert


async def test_new_history_is_empty(client, auth_headers, database_path):
    response = await client.get("/api/assessments", headers=auth_headers["DOCTOR"])
    assert response.status_code == 200
    assert response.json() == {"items": [], "total": 0, "limit": 20, "offset": 0}

    with database_connection(database_path) as connection:
        columns = connection.execute("PRAGMA table_info(audit_exports)").fetchall()
        assert {row["name"]: row["pk"] for row in columns} == {
            "model_sha256": 1,
            "generated_at": 2,
            "last_exported_at": 0,
        }
        assert connection.execute("SELECT COUNT(*) FROM audit_exports").fetchone()[0] == 0


async def test_history_order_filters_and_pagination(
    client, auth_headers, insert_assessment
):
    older = insert_assessment()
    tied_first = insert_assessment(created_at="2026-01-02T00:00:00+00:00")
    tied_second = insert_assessment(
        risk_level="LOW", created_at="2026-01-02T00:00:00+00:00"
    )
    newest = insert_assessment(
        risk_level="MODERATE", created_at="2026-01-03T00:00:00+00:00"
    )
    insert_assessment(doctor_id=99, created_at="2026-01-04T00:00:00+00:00")

    async def page(**params):
        response = await client.get(
            "/api/assessments", params=params, headers=auth_headers["DOCTOR"]
        )
        assert response.status_code == 200
        return response.json()

    recent = await page(limit=3)
    assert (recent["total"], recent["limit"], recent["offset"]) == (4, 3, 0)
    assert [item["id"] for item in recent["items"]] == [newest, tied_second, tied_first]
    assert recent["items"][0] == {
        "id": newest,
        "patient_id": str(newest),
        "created_at": "2026-01-03T00:00:00+00:00",
        "probability": PROBABILITIES["MODERATE"],
        "risk_level": "MODERATE",
        "model": FIXTURE_MODEL,
        "explanation": None,
    }

    filtered = await page(risk_level="HIGH", limit=1, offset=1)
    assert (filtered["total"], filtered["limit"], filtered["offset"]) == (2, 1, 1)
    assert [item["id"] for item in filtered["items"]] == [older]

    matching = await page(patient_id=str(tied_first), risk_level="HIGH")
    assert matching["total"] == 1
    assert [item["id"] for item in matching["items"]] == [tied_first]
    assert (await page(patient_id=str(tied_first), risk_level="LOW"))["total"] == 0
    assert (await page(patient_id=f"0{tied_first}"))["total"] == 0
    assert (await page(offset=10**20))["items"] == []


@pytest.mark.parametrize(
    "params",
    [
        {"limit": 0}, {"limit": 101}, {"offset": -1},
        {"patient_id": "case-1"}, {"risk_level": "ALL"},
    ],
)
async def test_history_rejects_invalid_filters(client, auth_headers, params):
    response = await client.get(
        "/api/assessments", params=params, headers=auth_headers["DOCTOR"]
    )
    assert response.status_code == 422


async def test_detail_preserves_legacy_snapshots_through_schema_upgrade(
    running_client, demo_credentials, database_path, insert_assessment,
):
    explanation = {
        "method": "fixture",
        "units": "log_odds",
        "base_log_odds": 0.0,
        "prediction_log_odds": 0.25,
        "contributions": [{"feature": "age", "shap_value": 0.25}],
    }
    async with running_client() as client:
        login = await client.post("/api/auth/login", json=demo_credentials["DOCTOR"])
        assert login.status_code == 200
        headers = {"Authorization": f"Bearer {login.json()['access_token']}"}
        saved_id = insert_assessment(explanation=explanation)
        legacy_id = insert_assessment()
        # Re-create the INDEX-10 table shape after writing legacy rows.
        with database_connection(database_path) as connection:
            connection.execute("ALTER TABLE assessments DROP COLUMN no_disease_probability")
            connection.execute("ALTER TABLE assessments DROP COLUMN disclaimer")

    async with running_client() as client:
        response = await client.get(f"/api/assessments/{saved_id}", headers=headers)
        assert response.status_code == 200
        assert response.json() == {
            "id": saved_id,
            "patient_id": str(saved_id),
            "input_data": SYNTHETIC_INPUT,
            "created_at": "2026-01-01T00:00:00+00:00",
            "prediction": 1,
            "probabilities": {
                "disease": PROBABILITIES["HIGH"],
                "no_disease": 1 - PROBABILITIES["HIGH"],
            },
            "risk_level": "HIGH",
            "model": FIXTURE_MODEL,
            "model_sha256": FIXTURE_MODEL_HASH,
            "explanation": explanation,
        }
        legacy = await client.get(f"/api/assessments/{legacy_id}", headers=headers)
        assert legacy.status_code == 200
        assert legacy.json()["explanation"] is None
        history = await client.get("/api/assessments", headers=headers)
        assert history.status_code == 200
        assert history.json()["total"] == 2
        assert {
            case["id"]: case["explanation"] for case in history.json()["items"]
        } == {saved_id: explanation, legacy_id: None}


async def test_detail_hides_missing_and_other_doctors_cases(
    client, auth_headers, insert_assessment
):
    other_id = insert_assessment(doctor_id=99)
    for assessment_id in (other_id, other_id + 1, 2**63):
        response = await client.get(
            f"/api/assessments/{assessment_id}", headers=auth_headers["DOCTOR"]
        )
        assert response.status_code == 404
        assert response.json() == {"detail": "Assessment not found"}


async def test_history_requires_doctor(client, auth_headers, insert_assessment):
    saved_id = insert_assessment()
    for endpoint in ("/api/assessments", f"/api/assessments/{saved_id}"):
        no_token = await client.get(endpoint)
        assert no_token.status_code == 401
        auditor = await client.get(endpoint, headers=auth_headers["AUDITOR"])
        assert auditor.status_code == 403


async def test_assessment_endpoints_report_unavailable_database(
    client, auth_headers, database_path
):
    database_path.rename(database_path.with_suffix(".moved"))
    health = await client.get("/api/health")
    assert health.status_code == 503
    assert health.json() == {
        "status": "unavailable",
        "model_loaded": True,
        "database_ready": False,
    }
    history = await client.get("/api/assessments", headers=auth_headers["DOCTOR"])
    assert history.status_code == 503
    assert history.json() == {"detail": "Assessment database unavailable"}
    prediction = await client.post(
        "/api/predict", json=SYNTHETIC_INPUT, headers=auth_headers["DOCTOR"]
    )
    assert prediction.status_code == 503
    assert prediction.json() == {"detail": "Assessment database unavailable"}
    assert not database_path.exists()
