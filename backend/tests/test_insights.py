import json
from dataclasses import replace

import pytest

from app import main
from app.config import settings
from app.database import database_connection
from app.services.prediction import load_artifacts


pytestmark = pytest.mark.anyio


@pytest.fixture
def exported_metadata():
    return json.loads(settings.model_metadata_path.read_bytes())


@pytest.mark.parametrize("role", ["DOCTOR", "AUDITOR"])
async def test_model_info_matches_export(client, auth_headers, exported_metadata, role):
    response = await client.get("/api/model-info", headers=auth_headers[role])
    assert response.status_code == 200
    public_fields = {
        "schema_version", "generated_at", "model_sha256", "model_name",
        "dataset_name", "dataset_size", "training_samples", "testing_samples",
        "split_seed", "input_features", "class_labels", "selection_metric",
        "baseline", "test_metrics", "cv_roc_auc", "confusion_matrix", "limitations",
        "global_shap", "explanation_stability", "bias_check", "review_checklist",
    }
    expected = {field: exported_metadata[field] for field in public_fields}
    if role == "AUDITOR":
        expected["audit_report"] = {"status": "not_exported", "last_exported_at": None}
    assert response.json() == expected


async def test_audit_status_matches_exact_model_and_evaluation(
    client, auth_headers, database_path, exported_metadata,
):
    sha256 = exported_metadata["model_sha256"]
    generated_at = exported_metadata["generated_at"]
    insert = """
        INSERT INTO audit_exports (model_sha256, generated_at, last_exported_at)
        VALUES (?, ?, ?)
    """
    with database_connection(database_path) as connection:
        connection.executemany(
            insert,
            [
                (sha256, "2026-12-05T08:00:00+00:00", "2026-12-06T21:00:00+00:00"),
                ("f" * 64, generated_at, "2026-12-06T21:15:00+00:00"),
            ],
        )

    auditor = auth_headers["AUDITOR"]
    missing = await client.get("/api/model-info", headers=auditor)
    assert missing.status_code == 200
    assert missing.json()["audit_report"] == {"status": "not_exported", "last_exported_at": None}

    last_exported_at = "2026-12-06T20:00:00+00:00"
    with database_connection(database_path) as connection:
        connection.execute(insert, (sha256, generated_at, last_exported_at))
    exported = await client.get("/api/model-info", headers=auditor)
    assert exported.status_code == 200
    assert exported.json()["audit_report"] == {
        "status": "exported",
        "last_exported_at": last_exported_at,
    }
    assert exported.json()["generated_at"] == generated_at
    assert exported.json()["model_sha256"] == sha256

    doctor_view = await client.get("/api/model-info", headers=auth_headers["DOCTOR"])
    assert doctor_view.status_code == 200
    assert "audit_report" not in doctor_view.json()
    with database_connection(database_path) as connection:
        assert connection.execute("SELECT COUNT(*) FROM audit_exports").fetchone()[0] == 3


async def test_doctor_insights_remain_available_without_audit_storage(
    client, auth_headers, database_path,
):
    database_path.rename(database_path.with_suffix(".moved"))
    doctor_view = await client.get("/api/model-info", headers=auth_headers["DOCTOR"])
    assert doctor_view.status_code == 200
    assert "audit_report" not in doctor_view.json()
    auditor_view = await client.get("/api/model-info", headers=auth_headers["AUDITOR"])
    assert auditor_view.status_code == 503
    assert not database_path.exists()


async def test_model_info_preserves_unavailable_evaluation_values(
    running_client, demo_credentials, exported_metadata, monkeypatch, tmp_path,
):
    # Exercise the unavailable values supported by the notebook export format.
    exported_metadata["explanation_stability"].update(
        status="not_available",
        samples_with_valid_trials=0,
        trials=0,
        unchanged_trials=0,
        stability_rate=None,
    )
    bias = exported_metadata["bias_check"]
    bias["max_recall_gap"] = None
    bias["sex"].update(status="not_available", recall_gap=None, small_support_warning=True)
    bias["sex"]["groups"][0].update(
        positive_count=0, true_positives=0, recall=None, recall_ci95=None,
        small_positive_support=True,
    )
    for check in ("explanation_stability", "bias_by_age_and_sex"):
        exported_metadata["review_checklist"][check]["status"] = "not_available"

    artifact = tmp_path / "model_metadata.json"
    artifact.write_text(json.dumps(exported_metadata), encoding="utf-8")
    monkeypatch.setattr(main, "settings", replace(main.settings, model_metadata_path=artifact))
    async with running_client() as client:
        login = await client.post("/api/auth/login", json=demo_credentials["DOCTOR"])
        assert login.status_code == 200
        headers = {"Authorization": f"Bearer {login.json()['access_token']}"}
        response = await client.get("/api/model-info", headers=headers)

    assert response.status_code == 200
    payload = response.json()
    for field in ("explanation_stability", "bias_check", "review_checklist"):
        assert payload[field] == exported_metadata[field]


@pytest.mark.parametrize("role", ["DOCTOR", "AUDITOR"])
async def test_comparison_matches_all_exported_entries(
    client, auth_headers, exported_metadata, role,
):
    response = await client.get("/api/model-comparison", headers=auth_headers[role])
    assert response.status_code == 200
    payload = response.json()
    assert payload == {
        "selected_model": exported_metadata["model_name"],
        "selection_metric": exported_metadata["selection_metric"],
        "comparison_sort": exported_metadata["comparison_sort"],
        "models": exported_metadata["model_comparison"],
    }
    assert len(payload["models"]) == 7
    selected = [entry for entry in payload["models"] if entry["selected"]]
    assert len(selected) == 1
    assert selected[0]["model"] == payload["selected_model"]
    assert selected[0]["cv_roc_auc"] == exported_metadata["cv_roc_auc"]
    assert selected[0]["cv_roc_auc"] == max(
        entry["cv_roc_auc"] for entry in payload["models"] if entry["cv_roc_auc"] is not None
    )
    baseline = next(
        entry for entry in payload["models"] if entry["model"] == "Majority baseline"
    )
    assert baseline["cv_roc_auc"] is None
    assert baseline["test_metrics"] == exported_metadata["baseline"]["test_metrics"]


@pytest.mark.parametrize("path", ["/api/model-info", "/api/model-comparison"])
async def test_model_insights_require_authentication(client, path):
    response = await client.get(path)
    assert response.status_code == 401
    assert response.headers["WWW-Authenticate"] == "Bearer"


async def test_comparison_sorts_unordered_entries_by_recall_then_name(
    client, auth_headers, exported_metadata,
):
    metadata = main.app.state.model_metadata
    reversed_entries = list(reversed(metadata.model_comparison))
    metadata.model_comparison[:] = reversed_entries
    response = await client.get("/api/model-comparison", headers=auth_headers["DOCTOR"])
    assert response.status_code == 200
    assert main.app.state.model_metadata.model_comparison == reversed_entries

    payload = response.json()
    assert payload["models"] == exported_metadata["model_comparison"]
    assert payload["models"][0]["model"] == "KNN"
    assert payload["selected_model"] == "Logistic Regression"


@pytest.mark.parametrize(
    "field",
    ["global_shap", "model_comparison", "explanation_stability", "bias_check", "review_checklist"],
)
def test_missing_insights_data_rejects_artifact(tmp_path, exported_metadata, field):
    del exported_metadata[field]
    incomplete = tmp_path / "model_metadata.json"
    incomplete.write_text(json.dumps(exported_metadata), encoding="utf-8")

    with pytest.raises(RuntimeError, match="Invalid model artifact schema: ModelMetadata"):
        load_artifacts(settings.model_path, incomplete, settings.explanation_metadata_path)
