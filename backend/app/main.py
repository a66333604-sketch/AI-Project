import sqlite3
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request, status
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from .config import settings
from .database import initialize_database
from .routes import assessments, auth, insights, prediction
from .services.prediction import load_artifacts


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncIterator[None]:
    model, metadata, explanation = load_artifacts(
        settings.model_path,
        settings.model_metadata_path,
        settings.explanation_metadata_path,
    )
    initialize_database(settings.database_path)
    app.state.database_path = settings.database_path
    app.state.model = model
    app.state.model_metadata = metadata
    app.state.explanation_metadata = explanation
    try:
        yield
    finally:
        del app.state.model
        del app.state.model_metadata
        del app.state.explanation_metadata
        del app.state.database_path


app = FastAPI(
    title=settings.app_name, version=settings.app_version, lifespan=lifespan
)

if settings.cors_origins:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origins,
        allow_methods=["GET", "POST"],
        allow_headers=["Authorization", "Content-Type"],
    )


@app.exception_handler(RequestValidationError)
async def handle_validation_error(
    _request: Request, exc: RequestValidationError
) -> JSONResponse:
    errors = [
        {
            "type": error["type"],
            # An unexpected field name can contain submitted data too.
            "loc": (
                error["loc"][:-1]
                if error["type"] == "extra_forbidden"
                else error["loc"]
            ),
            "msg": error["msg"],
        }
        for error in exc.errors()
    ]
    return JSONResponse(
        status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
        content={"detail": errors},
    )


@app.exception_handler(sqlite3.Error)
async def handle_database_error(
    _request: Request, exc: sqlite3.Error
) -> JSONResponse:
    if isinstance(exc, sqlite3.OperationalError):
        return JSONResponse(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            content={"detail": "Assessment database unavailable"},
        )
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={"detail": "Assessment database operation failed"},
    )


app.include_router(auth.router)
app.include_router(prediction.router)
app.include_router(assessments.router)
app.include_router(insights.router)
