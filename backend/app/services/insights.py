from pathlib import Path

from ..database import database_connection
from ..schemas.prediction import AuditReportStatus, ModelComparisonEntry, ModelMetadata


def comparison_entries(metadata: ModelMetadata) -> list[ModelComparisonEntry]:
    return sorted(
        metadata.model_comparison,
        key=lambda entry: (-entry.test_metrics.recall, entry.model),
    )


def get_audit_report_status(
    database_path: Path, model_sha256: str, generated_at: str
) -> AuditReportStatus:
    with database_connection(database_path) as connection:
        row = connection.execute(
            """
            SELECT last_exported_at
            FROM audit_exports
            WHERE model_sha256 = ? AND generated_at = ?
            """,
            (model_sha256, generated_at),
        ).fetchone()

    if row is None:
        return AuditReportStatus(status="not_exported", last_exported_at=None)
    return AuditReportStatus(status="exported", last_exported_at=row["last_exported_at"])


def record_audit_report_export(
    database_path: Path, model_sha256: str, generated_at: str, last_exported_at: str
) -> None:
    with database_connection(database_path) as connection:
        connection.execute(
            """
            INSERT INTO audit_exports (model_sha256, generated_at, last_exported_at)
            VALUES (?, ?, ?)
            ON CONFLICT (model_sha256, generated_at) DO UPDATE
            SET last_exported_at = excluded.last_exported_at
            WHERE excluded.last_exported_at > audit_exports.last_exported_at
            """,
            (model_sha256, generated_at, last_exported_at),
        )
