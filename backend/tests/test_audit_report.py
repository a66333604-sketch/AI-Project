from datetime import UTC, datetime
from unittest.mock import Mock

import pytest

from app.database import database_connection
from app.main import app
from app.routes import insights


pytestmark = pytest.mark.anyio


async def test_auditor_downloads_pdf_and_updates_only_current_evaluation(
    client, auth_headers, database_path,
):
    auditor = auth_headers["AUDITOR"]
    metadata = app.state.model_metadata
    older_evaluation = "2026-12-05T09:00:00.000000+00:00"
    older_export = "2026-12-05T10:00:00.000000+00:00"
    with database_connection(database_path) as connection:
        connection.execute(
            "INSERT INTO audit_exports VALUES (?, ?, ?)",
            (metadata.model_sha256, older_evaluation, older_export),
        )

    for _ in range(2):
        response = await client.post("/api/audit-report", headers=auditor)
        assert response.status_code == 200
        assert response.headers["Content-Type"] == "application/pdf"
        assert response.headers["Content-Disposition"] == (
            'attachment; filename="cardiolens-audit-report.pdf"'
        )
        assert response.content.startswith(b"%PDF-")
        assert response.content.rstrip().endswith(b"%%EOF")

    info = await client.get("/api/model-info", headers=auditor)
    assert info.status_code == 200
    status = info.json()["audit_report"]
    assert status["status"] == "exported"
    assert datetime.fromisoformat(status["last_exported_at"]).tzinfo == UTC
    with database_connection(database_path) as connection:
        rows = connection.execute(
            "SELECT model_sha256, generated_at, last_exported_at FROM audit_exports"
        ).fetchall()
        assert {tuple(row) for row in rows} == {
            (metadata.model_sha256, older_evaluation, older_export),
            (metadata.model_sha256, metadata.generated_at, status["last_exported_at"]),
        }


async def test_report_generation_is_auditor_only(client, auth_headers, monkeypatch):
    build = Mock(side_effect=AssertionError("Unauthorized request rendered a report."))
    monkeypatch.setattr(insights, "build_audit_report", build)
    anonymous = await client.post("/api/audit-report")
    doctor = await client.post("/api/audit-report", headers=auth_headers["DOCTOR"])
    assert anonymous.status_code == 401
    assert doctor.status_code == 403
    build.assert_not_called()


async def test_rendering_failure_preserves_prior_export_status(
    client, auth_headers, monkeypatch,
):
    auditor = auth_headers["AUDITOR"]
    first = await client.post("/api/audit-report", headers=auditor)
    assert first.status_code == 200
    before = await client.get("/api/model-info", headers=auditor)

    monkeypatch.setattr(
        insights, "build_audit_report", Mock(side_effect=RuntimeError("private-test-marker"))
    )
    failed = await client.post("/api/audit-report", headers=auditor)
    assert failed.status_code == 500
    assert failed.json() == {"detail": "Audit report generation failed"}
    after = await client.get("/api/model-info", headers=auditor)
    assert before.status_code == after.status_code == 200
    assert after.json()["audit_report"] == before.json()["audit_report"]


async def test_recording_failure_rolls_back_and_returns_no_pdf(
    client, auth_headers, database_path,
):
    with database_connection(database_path) as connection:
        connection.execute("""
            CREATE TRIGGER reject_audit_record AFTER INSERT ON audit_exports
            BEGIN
                SELECT RAISE(ABORT, 'private-test-marker');
            END
        """)

    auditor = auth_headers["AUDITOR"]
    response = await client.post("/api/audit-report", headers=auditor)
    assert response.status_code == 500
    assert response.headers["Content-Type"] == "application/json"
    assert response.json() == {"detail": "Assessment database operation failed"}
    info = await client.get("/api/model-info", headers=auditor)
    assert info.status_code == 200
    assert info.json()["audit_report"] == {"status": "not_exported", "last_exported_at": None}
