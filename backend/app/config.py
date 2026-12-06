from dataclasses import dataclass, field
from os import getenv
from pathlib import Path

from dotenv import load_dotenv


BACKEND_DIR = Path(__file__).resolve().parents[1]


@dataclass(frozen=True)
class Settings:
    app_name: str
    app_version: str
    jwt_secret: str = field(repr=False)
    access_token_expire_minutes: int
    model_path: Path
    model_metadata_path: Path
    explanation_metadata_path: Path
    database_path: Path
    cors_origins: tuple[str, ...]


def load_settings() -> Settings:
    load_dotenv(BACKEND_DIR / ".env")

    jwt_secret = getenv("JWT_SECRET", "").strip()
    if len(jwt_secret.encode("utf-8")) < 32:
        raise ValueError(
            "JWT_SECRET must be set to a random secret of at least 32 bytes."
        )

    expiration_error = "ACCESS_TOKEN_EXPIRE_MINUTES must be a positive integer."
    try:
        access_token_expire_minutes = int(getenv("ACCESS_TOKEN_EXPIRE_MINUTES", "60"))
    except ValueError:
        raise ValueError(expiration_error) from None
    if access_token_expire_minutes <= 0:
        raise ValueError(expiration_error)

    model_path = getenv("MODEL_PATH", "models/heart_model.joblib")
    metadata_path = getenv("MODEL_METADATA_PATH", "models/model_metadata.json")
    explanation_path = getenv(
        "EXPLANATION_METADATA_PATH", "models/explanation_metadata.json"
    )
    database_path = getenv("DATABASE_PATH", "data/cardiolens.db")
    origins = map(str.strip, getenv("CORS_ORIGINS", "").split(","))

    return Settings(
        app_name=getenv("APP_NAME", "CardioLens API"),
        app_version=getenv("APP_VERSION", "1.0.0"),
        jwt_secret=jwt_secret,
        access_token_expire_minutes=access_token_expire_minutes,
        model_path=(BACKEND_DIR / model_path).resolve(),
        model_metadata_path=(BACKEND_DIR / metadata_path).resolve(),
        explanation_metadata_path=(BACKEND_DIR / explanation_path).resolve(),
        database_path=(BACKEND_DIR / database_path).resolve(),
        cors_origins=tuple(origin for origin in origins if origin),
    )


settings = load_settings()
