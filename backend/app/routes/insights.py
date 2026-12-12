from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Request, Response, status

from ..schemas.prediction import (
    AuditorModelInfoResponse,
    ModelComparisonResponse,
    ModelInfoResponse,
    ModelMetadata,
)
from ..services.audit_report import build_audit_report
from ..services.auth import AuditorUser, CurrentUser
from ..services.insights import (
    comparison_entries,
    get_audit_report_status,
    record_audit_report_export,
)
from . import DatabasePath, get_database_path


router = APIRouter(prefix="/api")


def get_model_metadata(request: Request) -> ModelMetadata:
    metadata = getattr(request.app.state, "model_metadata", None)
    if metadata is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Model information unavailable",
        )
    return metadata


LoadedModelMetadata = Annotated[ModelMetadata, Depends(get_model_metadata)]


@router.get(
    "/model-info",
    tags=["Model Insights"],
    description=(
        "Read aggregate model results and the review checklist. "
        "Auditors also receive report generation status for this evaluation."
    ),
    responses={503: {"description": "Model information or audit status unavailable"}},
)
def model_info(
    user: CurrentUser, metadata: LoadedModelMetadata, request: Request
) -> AuditorModelInfoResponse | ModelInfoResponse:
    if user.role == "AUDITOR":
        audit_report = get_audit_report_status(
            get_database_path(request), metadata.model_sha256, metadata.generated_at
        )
        return AuditorModelInfoResponse(
            **metadata.model_dump(), audit_report=audit_report
        )
    return metadata


@router.get(
    "/model-comparison",
    tags=["Model Insights"],
    description=(
        "Read all seven exported evaluation entries as a Doctor or Auditor. "
        "Test recall determines display order, with model name breaking ties. "
        "Training CV ROC-AUC determines the selected model."
    ),
    responses={503: {"description": "Model information unavailable"}},
)
def model_comparison(
    _user: CurrentUser, metadata: LoadedModelMetadata
) -> ModelComparisonResponse:
    return ModelComparisonResponse(
        selected_model=metadata.model_name,
        selection_metric=metadata.selection_metric,
        comparison_sort=metadata.comparison_sort,
        models=comparison_entries(metadata),
    )


@router.post(
    "/audit-report",
    tags=["Audit"],
    description="Generate a downloadable PDF of the current aggregate model evaluation.",
    response_class=Response,
    responses={
        200: {
            "description": "Audit report attachment",
            "content": {
                "application/pdf": {
                    "schema": {"type": "string", "format": "binary"}
                }
            },
        },
        403: {"description": "Auditor role required"},
        500: {"description": "Report generation or recording failed"},
        503: {"description": "Model information or audit storage unavailable"},
    },
)
def audit_report(
    _auditor: AuditorUser,
    metadata: LoadedModelMetadata,
    database_path: DatabasePath,
) -> Response:
    generated_at = datetime.now(UTC).isoformat(timespec="microseconds")
    try:
        pdf = build_audit_report(metadata, generated_at)
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Audit report generation failed",
        ) from None

    record_audit_report_export(
        database_path, metadata.model_sha256, metadata.generated_at, generated_at
    )
    return Response(
        content=pdf,
        media_type="application/pdf",
        headers={
            "Content-Disposition": 'attachment; filename="cardiolens-audit-report.pdf"',
            "Cache-Control": "no-store",
        },
    )
