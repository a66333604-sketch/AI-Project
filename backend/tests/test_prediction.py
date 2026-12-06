import json
from datetime import UTC, datetime
from math import inf, nextafter
from unittest.mock import Mock

import joblib
import numpy as np
import pandas as pd
import pytest
from sklearn.pipeline import Pipeline

from app.config import settings
from app.database import database_connection
from app.main import app
from app.schemas.prediction import DemoScoreBands, PredictionRequest
from app.services.prediction import classify_risk, load_artifacts, predict


pytestmark = pytest.mark.anyio

SYNTHETIC_INPUT = {
    "age": 52,
    "sex": 1,
    "cp": 2,
    "trestbps": 127,
    "chol": 222,
    "fbs": 0,
    "restecg": 0,
    "thalach": 160,
    "exang": 0,
    "oldpeak": 1.1,
    "slope": 2,
    "ca": 0,
    "thal": 3,
}


def assert_matches_pipeline(body, features):
    pipeline = app.state.model
    row = pd.DataFrame(
        [features], columns=pipeline.feature_names_in_, dtype=float
    )
    expected_class = int(pipeline.predict(row)[0])
    probabilities = dict(
        zip(pipeline.classes_, pipeline.predict_proba(row)[0], strict=True)
    )
    assert body["prediction"] == expected_class
    assert body["probabilities"] == {
        "no_disease": float(probabilities[0]),
        "disease": float(probabilities[1]),
    }
    assert body["model"] == "Logistic Regression"
    assert body["disclaimer"] == (
        "For educational use only. Probabilities are model outputs "
        "without clinical calibration or diagnostic confirmation."
    )


async def test_prediction_matches_fitted_pipeline(client, auth_headers):
    response = await client.post(
        "/api/predict", json=SYNTHETIC_INPUT, headers=auth_headers["DOCTOR"]
    )
    assert response.status_code == 200
    result = response.json()
    assert_matches_pipeline(result, SYNTHETIC_INPUT)
    assert result["model_sha256"] == app.state.model_metadata.model_sha256
    explanation = result["explanation"]
    assert explanation["method"] == "independent_linear_shap_grouped"
    assert explanation["units"] == "log_odds"
    assert explanation["base_log_odds"] == app.state.explanation_metadata.base_log_odds
    contributions = explanation["contributions"]
    assert len(contributions) == 13
    assert {item["feature"] for item in contributions} == SYNTHETIC_INPUT.keys()
    magnitudes = [abs(item["shap_value"]) for item in contributions]
    assert magnitudes == sorted(magnitudes, reverse=True)
    model = app.state.model
    frame = pd.DataFrame([SYNTHETIC_INPUT], columns=model.feature_names_in_, dtype=float)
    decision = float(model.decision_function(frame)[0])
    assert explanation["prediction_log_odds"] == decision
    np.testing.assert_allclose(
        explanation["base_log_odds"] + sum(item["shap_value"] for item in contributions),
        decision,
        rtol=1e-7,
        atol=1e-8,
    )
    probability = result["probabilities"]["disease"]
    bands = app.state.model_metadata.demo_score_bands
    if probability < bands.low_below:
        assert result["risk_level"] == "LOW"
    elif probability < bands.high_from:
        assert result["risk_level"] == "MODERATE"
    else:
        assert result["risk_level"] == "HIGH"


@pytest.mark.parametrize(
    "probability,expected",
    [
        (0.0, "LOW"),
        (nextafter(1 / 3, -inf), "LOW"),
        (1 / 3, "MODERATE"),
        (nextafter(2 / 3, -inf), "MODERATE"),
        (2 / 3, "HIGH"),
        (1.0, "HIGH"),
    ],
)
def test_risk_band_boundaries_use_exported_full_precision(probability, expected):
    metadata = json.loads(settings.model_metadata_path.read_bytes())
    bands = DemoScoreBands.model_validate(metadata["demo_score_bands"])
    assert classify_risk(probability, bands) == expected


async def test_prediction_saves_one_case_per_request(
    client, auth_headers, database_path, monkeypatch
):
    headers = auth_headers["DOCTOR"]
    first = await client.post("/api/predict", json=SYNTHETIC_INPUT, headers=headers)
    second = await client.post("/api/predict", json=SYNTHETIC_INPUT, headers=headers)
    assert first.status_code == second.status_code == 200
    earlier, later = first.json(), second.json()
    for case in (earlier, later):
        assert case["patient_id"] == str(case["id"])
        assert datetime.fromisoformat(case["created_at"]).tzinfo == UTC
        assert len(case["explanation"]["contributions"]) == 13
    assert later["id"] > earlier["id"]

    recompute = Mock(side_effect=AssertionError("History must use stored explanations."))
    monkeypatch.setattr(app.state.model, "decision_function", recompute)
    recent = await client.get("/api/assessments", params={"limit": 3}, headers=headers)
    assert recent.status_code == 200
    summary_fields = ("id", "patient_id", "created_at", "risk_level", "model", "explanation")
    assert recent.json() == {
        "items": [
            {
                **{field: case[field] for field in summary_fields},
                "probability": case["probabilities"]["disease"],
            }
            for case in (later, earlier)
        ],
        "total": 2,
        "limit": 3,
        "offset": 0,
    }
    match = await client.get(
        "/api/assessments",
        params={"patient_id": earlier["patient_id"], "risk_level": earlier["risk_level"]},
        headers=headers,
    )
    assert match.status_code == 200
    assert match.json()["total"] == 1
    assert match.json()["items"][0]["id"] == earlier["id"]

    detail = await client.get(f"/api/assessments/{earlier['id']}", headers=headers)
    assert detail.status_code == 200
    assert detail.json() == {**earlier, "input_data": SYNTHETIC_INPUT}
    recompute.assert_not_called()
    with database_connection(database_path) as connection:
        owners = connection.execute(
            "SELECT doctor_id, explanation FROM assessments ORDER BY id"
        ).fetchall()
        assert [row["doctor_id"] for row in owners] == [1, 1]
        assert [json.loads(row["explanation"]) for row in owners] == [
            earlier["explanation"], later["explanation"]
        ]

    for path in ("/api/assessments", f"/api/assessments/{earlier['id']}"):
        denied = await client.get(path, headers=auth_headers["AUDITOR"])
        assert denied.status_code == 403
        assert "explanation" not in denied.json()


async def test_saved_snapshot_keeps_both_exact_class_probabilities(
    client, auth_headers, monkeypatch
):
    """Mock pipeline outputs to distinguish the returned class-0 value from 1 - p."""
    monkeypatch.setattr(app.state.model, "predict", Mock(return_value=[1]))
    monkeypatch.setattr(app.state.model, "predict_proba", Mock(return_value=[[0.2, 0.8]]))
    headers = auth_headers["DOCTOR"]
    saved = await client.post("/api/predict", json=SYNTHETIC_INPUT, headers=headers)
    assert saved.status_code == 200
    body = saved.json()
    assert body["probabilities"] == {"no_disease": 0.2, "disease": 0.8}
    detail = await client.get(f"/api/assessments/{body['id']}", headers=headers)
    assert detail.status_code == 200
    assert detail.json()["probabilities"] == body["probabilities"]


async def test_prediction_failures_leave_history_empty(client, auth_headers, monkeypatch):
    headers = auth_headers["DOCTOR"]
    unauthenticated = await client.post("/api/predict", json=SYNTHETIC_INPUT)
    assert unauthenticated.status_code == 401
    forbidden = await client.post(
        "/api/predict", json=SYNTHETIC_INPUT, headers=auth_headers["AUDITOR"]
    )
    assert forbidden.status_code == 403
    invalid = await client.post("/api/predict", json={}, headers=headers)
    assert invalid.status_code == 422
    monkeypatch.setattr(
        app.state.model, "predict", Mock(side_effect=RuntimeError("private-test-marker"))
    )
    failed = await client.post("/api/predict", json=SYNTHETIC_INPUT, headers=headers)
    assert failed.status_code == 500
    assert failed.json() == {"detail": "Prediction failed"}
    history = await client.get("/api/assessments", headers=headers)
    assert history.status_code == 200
    assert history.json()["total"] == 0


async def test_explanation_additivity_failure_does_not_save_case(
    client, auth_headers, monkeypatch,
):
    decision = Mock(return_value=[1e6])
    monkeypatch.setattr(app.state.model, "decision_function", decision)
    headers = auth_headers["DOCTOR"]
    failed = await client.post("/api/predict", json=SYNTHETIC_INPUT, headers=headers)
    assert failed.status_code == 500
    assert failed.json() == {"detail": "Prediction failed"}
    decision.assert_called_once()
    history = await client.get("/api/assessments", headers=headers)
    assert history.status_code == 200
    assert history.json()["total"] == 0


async def test_failed_assessment_insert_returns_error_without_case(
    client, auth_headers, database_path
):
    with database_connection(database_path) as connection:
        connection.execute("""
            CREATE TRIGGER reject_test_write AFTER INSERT ON assessments
            BEGIN
                SELECT RAISE(ABORT, 'private-test-marker');
            END
        """)
    headers = auth_headers["DOCTOR"]
    failed = await client.post("/api/predict", json=SYNTHETIC_INPUT, headers=headers)
    assert failed.status_code == 500
    assert failed.json() == {"detail": "Assessment database operation failed"}
    history = await client.get("/api/assessments", headers=headers)
    assert history.status_code == 200
    assert history.json()["total"] == 0


async def test_prediction_rejects_auditor(client, auth_headers):
    response = await client.post(
        "/api/predict", json=SYNTHETIC_INPUT, headers=auth_headers["AUDITOR"]
    )
    assert response.status_code == 403


@pytest.mark.parametrize("field", SYNTHETIC_INPUT)
async def test_prediction_requires_each_feature(client, auth_headers, field):
    features = SYNTHETIC_INPUT.copy()
    del features[field]
    response = await client.post(
        "/api/predict", json=features, headers=auth_headers["DOCTOR"]
    )
    assert response.status_code == 422
    assert response.json()["detail"][0]["loc"] == ["body", field]


async def test_prediction_requires_authentication(client):
    response = await client.post("/api/predict", json=SYNTHETIC_INPUT)
    assert response.status_code == 401
    assert response.headers["WWW-Authenticate"] == "Bearer"


@pytest.mark.parametrize(
    "invalid_feature",
    [
        {"sex": 2}, {"cp": 0}, {"fbs": 2}, {"restecg": 3}, {"exang": 2},
        {"slope": 0}, {"ca": 4}, {"thal": 1}, {"cp": "1"}, {"ca": 1.0},
        {"sex": True}, {"age": "52"}, {"chol": "private-test-marker"},
        {"age": False}, {"oldpeak": []}, {"private-test-marker": 12},
        {"oldpeak": None}, {"ca": None},
    ],
)
async def test_prediction_rejects_invalid_features(
    client, auth_headers, invalid_feature
):
    response = await client.post(
        "/api/predict",
        json={**SYNTHETIC_INPUT, **invalid_feature},
        headers=auth_headers["DOCTOR"],
    )
    assert response.status_code == 422
    assert "private-test-marker" not in response.text


@pytest.mark.parametrize("number", ["NaN", "Infinity", "-Infinity", "1e999"])
async def test_prediction_rejects_non_finite_input(
    client, auth_headers, number
):
    features = json.dumps(SYNTHETIC_INPUT)
    response = await client.post(
        "/api/predict",
        content=features.replace('"oldpeak": 1.1', f'"oldpeak": {number}'),
        headers={**auth_headers["DOCTOR"], "Content-Type": "application/json"},
    )
    assert response.status_code == 422
    assert response.json()["detail"][0]["loc"] == ["body", "oldpeak"]


async def test_health_reports_model_and_database_readiness(client):
    response = await client.get("/api/health")
    assert response.status_code == 200
    assert response.json() == {
        "status": "healthy",
        "model_loaded": True,
        "database_ready": True,
    }


def test_probability_mapping_with_reversed_classes():
    """Isolated unit test using a mocked pipeline with reversed class order."""
    model = Mock(spec=Pipeline)
    model.classes_ = [1, 0]
    model.predict.return_value = [1]
    model.predict_proba.return_value = [[0.8, 0.2]]

    result = predict(model, PredictionRequest(**SYNTHETIC_INPUT), "Logistic Regression")

    assert result.prediction == 1
    assert result.probabilities.model_dump() == {
        "no_disease": 0.2,
        "disease": 0.8,
    }


@pytest.mark.parametrize("artifact", ["metadata_path", "explanation_path"])
@pytest.mark.parametrize("field,value,error", [
    ("model_sha256", "0" * 64, "SHA-256 mismatch"),
    ("schema_version", "2.0", "Invalid model artifact schema"),
])
def test_invalid_metadata_rejected_before_model_load(
    tmp_path, monkeypatch, artifact, field, value, error
):
    paths = {
        "model_path": settings.model_path,
        "metadata_path": settings.model_metadata_path,
        "explanation_path": settings.explanation_metadata_path,
    }
    source = paths[artifact]
    metadata = json.loads(source.read_text(encoding="utf-8"))
    metadata[field] = value
    mismatched = tmp_path / source.name
    mismatched.write_text(json.dumps(metadata), encoding="utf-8")
    paths[artifact] = mismatched
    deserialize = Mock()
    monkeypatch.setattr(joblib, "load", deserialize)

    with pytest.raises(RuntimeError, match=error):
        load_artifacts(**paths)

    deserialize.assert_not_called()


def test_incompatible_explanation_reference_rejected(tmp_path):
    source = settings.explanation_metadata_path
    metadata = json.loads(source.read_text(encoding="utf-8"))
    metadata["reference_mean"].pop()
    mismatched = tmp_path / source.name
    mismatched.write_text(json.dumps(metadata), encoding="utf-8")

    with pytest.raises(RuntimeError, match="Explanation reference dimensions"):
        load_artifacts(settings.model_path, settings.model_metadata_path, mismatched)
