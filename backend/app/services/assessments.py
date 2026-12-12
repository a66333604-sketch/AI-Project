import json
import sqlite3
from datetime import UTC, datetime
from pathlib import Path

from ..database import database_connection
from ..schemas.assessments import (
    AssessmentDetail,
    AssessmentPage,
    AssessmentSummary,
    RiskLevel,
    SavedPredictionResponse,
)
from ..schemas.prediction import LocalExplanation, PredictionRequest, PredictionResponse


def save_assessment(
    path: Path,
    doctor_id: int,
    features: PredictionRequest,
    result: PredictionResponse,
    *,
    risk_level: RiskLevel,
    model_sha256: str,
    explanation: LocalExplanation,
) -> SavedPredictionResponse:
    created_at = datetime.now(UTC).isoformat(timespec="microseconds")
    with database_connection(path) as connection:
        assessment_id = connection.execute(
            """
            INSERT INTO assessments (
                doctor_id, input_data, prediction, probability, no_disease_probability,
                risk_level, model_name, model_sha256, created_at, disclaimer, explanation
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                doctor_id,
                features.model_dump_json(),
                result.prediction,
                result.probabilities.disease,
                result.probabilities.no_disease,
                risk_level,
                result.model,
                model_sha256,
                created_at,
                result.disclaimer,
                explanation.model_dump_json(),
            ),
        ).lastrowid
        saved = SavedPredictionResponse(
            **result.model_dump(),
            id=assessment_id,
            created_at=created_at,
            risk_level=risk_level,
            model_sha256=model_sha256,
            explanation=explanation,
        )
    return saved


def list_assessments(
    path: Path,
    doctor_id: int,
    *,
    patient_id: str | None,
    risk_level: RiskLevel | None,
    limit: int,
    offset: int,
) -> AssessmentPage:
    # Scope every history query to the authenticated Doctor before adding filters.
    filters = ["doctor_id = ?"]
    parameters: list[int | str] = [doctor_id]
    if patient_id is not None:
        filters.append("CAST(id AS TEXT) = ?")
        parameters.append(patient_id)
    if risk_level is not None:
        filters.append("risk_level = ?")
        parameters.append(risk_level)
    where = " AND ".join(filters)

    with database_connection(path) as connection:
        total = connection.execute(
            f"SELECT COUNT(*) FROM assessments WHERE {where}", parameters
        ).fetchone()[0]
        rows = []
        if offset < total:
            rows = connection.execute(
                f"""
                SELECT id, created_at, probability, risk_level, model_name AS model,
                       explanation
                FROM assessments
                WHERE {where}
                ORDER BY created_at DESC, id DESC
                LIMIT ? OFFSET ?
                """,
                [*parameters, limit, offset],
            ).fetchall()

    try:
        items = [AssessmentSummary.model_validate(_read_snapshot(row)) for row in rows]
    except (TypeError, ValueError):
        raise sqlite3.DataError("Invalid stored assessment.") from None

    return AssessmentPage(
        items=items,
        total=total,
        limit=limit,
        offset=offset,
    )


def get_assessment(
    path: Path, doctor_id: int, assessment_id: int
) -> AssessmentDetail | None:
    if not 1 <= assessment_id <= 2**63 - 1:
        return None
    with database_connection(path) as connection:
        row = connection.execute(
            """
            SELECT id, created_at, probability, risk_level, model_name AS model,
                   input_data, prediction, model_sha256, explanation,
                   no_disease_probability, disclaimer
            FROM assessments
            WHERE id = ? AND doctor_id = ?
            """,
            (assessment_id, doctor_id),
        ).fetchone()
    if row is None:
        return None

    try:
        probability = row["probability"]
        no_disease = row["no_disease_probability"]
        if no_disease is None:
            no_disease = 1 - probability
        return AssessmentDetail.model_validate({
            **_read_snapshot(row),
            "input_data": json.loads(row["input_data"]),
            "probabilities": {"no_disease": no_disease, "disease": probability},
        })
    except (TypeError, ValueError):
        raise sqlite3.DataError("Invalid stored assessment.") from None


def _read_snapshot(row: sqlite3.Row) -> dict:
    data = dict(row)
    if data["explanation"] is not None:
        data["explanation"] = json.loads(data["explanation"])
    return data
