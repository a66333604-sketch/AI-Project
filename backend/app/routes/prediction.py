import sqlite3

from fastapi import (
    APIRouter,
    HTTPException,
    Request,
    Response,
    status,
)

from ..database import database_is_ready
from ..schemas.assessments import SavedPredictionResponse
from ..schemas.prediction import PredictionRequest
from ..services import assessments, explanation, prediction
from ..services.auth import DoctorUser
from . import DatabasePath


router = APIRouter(prefix="/api")


@router.get(
    "/health",
    tags=["Health"],
    responses={503: {"description": "Model or assessment database unavailable"}},
)
def health(request: Request, response: Response) -> dict[str, str | bool]:
    model_loaded = getattr(request.app.state, "model", None) is not None
    path = getattr(request.app.state, "database_path", None)
    database_ready = path is not None and database_is_ready(path)
    healthy = model_loaded and database_ready
    if not healthy:
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
    return {
        "status": "healthy" if healthy else "unavailable",
        "model_loaded": model_loaded,
        "database_ready": database_ready,
    }


@router.post(
    "/predict",
    tags=["Prediction"],
    description="Run, explain and save a synthetic assessment as a Doctor.",
    responses={
        403: {"description": "Doctor role required"},
        503: {"description": "Model or assessment database unavailable"},
    },
)
def predict(
    features: PredictionRequest,
    request: Request,
    doctor: DoctorUser,
    database_path: DatabasePath,
) -> SavedPredictionResponse:
    model = getattr(request.app.state, "model", None)
    metadata = getattr(request.app.state, "model_metadata", None)
    reference = getattr(request.app.state, "explanation_metadata", None)
    if model is None or metadata is None or reference is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Prediction model unavailable",
        )

    try:
        result = prediction.predict(model, features, metadata.model_name)
        risk_level = prediction.classify_risk(
            result.probabilities.disease, metadata.demo_score_bands
        )
        frame = prediction.prediction_frame(features.model_dump())
        local_explanation = explanation.explain_for_backend(model, reference, frame)
        return assessments.save_assessment(
            database_path,
            doctor.id,
            features,
            result,
            risk_level=risk_level,
            model_sha256=metadata.model_sha256,
            explanation=local_explanation,
        )
    except sqlite3.Error:
        raise
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Prediction failed",
        ) from None
