from typing import Annotated

from fastapi import APIRouter, HTTPException, Query, status

from ..schemas.assessments import AssessmentDetail, AssessmentPage, RiskLevel
from ..services import assessments
from ..services.auth import DoctorUser
from . import DatabasePath


router = APIRouter(prefix="/api/assessments", tags=["Assessments"])


@router.get(
    "",
    description="List the current Doctor's saved cases. Use limit=3 for recent cases.",
    responses={
        403: {"description": "Doctor role required"},
        503: {"description": "Assessment database unavailable"},
    },
)
def list_assessments(
    doctor: DoctorUser,
    database_path: DatabasePath,
    patient_id: Annotated[str | None, Query(pattern=r"^[0-9]+$")] = None,
    risk_level: RiskLevel | None = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 20,
    offset: Annotated[int, Query(ge=0)] = 0,
) -> AssessmentPage:
    return assessments.list_assessments(
        database_path,
        doctor.id,
        patient_id=patient_id,
        risk_level=risk_level,
        limit=limit,
        offset=offset,
    )


@router.get(
    "/{id}",
    description=(
        "Read the saved inputs and prediction for a case owned by the current Doctor."
    ),
    responses={
        403: {"description": "Doctor role required"},
        404: {"description": "Assessment not found"},
        503: {"description": "Assessment database unavailable"},
    },
)
def get_assessment(
    id: int, doctor: DoctorUser, database_path: DatabasePath
) -> AssessmentDetail:
    assessment = assessments.get_assessment(database_path, doctor.id, id)
    if assessment is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Assessment not found"
        )
    return assessment
