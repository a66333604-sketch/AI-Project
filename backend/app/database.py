import sqlite3
from collections.abc import Iterator
from contextlib import closing, contextmanager
from pathlib import Path


@contextmanager
def database_connection(
    path: Path, *, create: bool = False
) -> Iterator[sqlite3.Connection]:
    mode = "rwc" if create else "rw"
    with closing(
        sqlite3.connect(f"{path.as_uri()}?mode={mode}", uri=True, isolation_level=None)
    ) as connection:
        connection.row_factory = sqlite3.Row
        with connection:
            connection.execute("BEGIN IMMEDIATE" if create else "BEGIN")
            yield connection


def initialize_database(path: Path) -> None:
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        with database_connection(path, create=True) as connection:
            connection.execute("""
                CREATE TABLE IF NOT EXISTS assessments (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    doctor_id INTEGER NOT NULL,
                    input_data TEXT NOT NULL,
                    prediction INTEGER NOT NULL CHECK (prediction IN (0, 1)),
                    probability REAL NOT NULL CHECK (probability BETWEEN 0 AND 1),
                    risk_level TEXT NOT NULL CHECK (risk_level IN ('LOW', 'MODERATE', 'HIGH')),
                    explanation TEXT,
                    model_name TEXT NOT NULL,
                    model_sha256 TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    no_disease_probability REAL CHECK (no_disease_probability BETWEEN 0 AND 1),
                    disclaimer TEXT
                )
            """)
            columns = {
                row["name"]
                for row in connection.execute("PRAGMA table_info(assessments)")
            }
            if "no_disease_probability" not in columns:
                connection.execute("""
                    ALTER TABLE assessments ADD COLUMN no_disease_probability REAL
                    CHECK (no_disease_probability BETWEEN 0 AND 1)
                """)
            if "disclaimer" not in columns:
                connection.execute("ALTER TABLE assessments ADD COLUMN disclaimer TEXT")
            connection.execute("""
                CREATE INDEX IF NOT EXISTS assessments_by_doctor_and_date
                ON assessments (doctor_id, created_at DESC, id DESC)
            """)
            connection.execute("""
                CREATE TABLE IF NOT EXISTS audit_exports (
                    model_sha256 TEXT NOT NULL,
                    generated_at TEXT NOT NULL,
                    last_exported_at TEXT NOT NULL,
                    PRIMARY KEY (model_sha256, generated_at)
                )
            """)
    except (OSError, sqlite3.Error):
        raise RuntimeError("Could not initialize the assessment database.") from None


def database_is_ready(path: Path) -> bool:
    try:
        with database_connection(path) as connection:
            connection.execute("SELECT 1 FROM assessments LIMIT 1").fetchone()
            connection.execute("SELECT 1 FROM audit_exports LIMIT 1").fetchone()
    except sqlite3.Error:
        return False
    return True
