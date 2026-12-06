from typing import Any, Literal

from pydantic import BaseModel, Field, computed_field

from .prediction import LocalExplanation, PredictionProbabilities, PredictionResponse


RiskLevel = Literal["LOW", "MODERATE", "HIGH"]


class Assessment(BaseModel):
    id: int
    created_at: str
    risk_level: RiskLevel = Field(
        description="Unvalidated demo label based on the model's disease probability."
    )
    model: str

    @computed_field
    @property
    def patient_id(self) -> str:
        return str(self.id)


class AssessmentSummary(Assessment):
    probability: float = Field(ge=0, le=1)
    explanation: dict[str, Any] | None


class SavedPredictionResponse(Assessment, PredictionResponse):
    model_sha256: str
    explanation: LocalExplanation


class AssessmentDetail(Assessment):
    input_data: dict[str, int | float | None]
    prediction: Literal[0, 1]
    probabilities: PredictionProbabilities
    model_sha256: str
    explanation: dict[str, Any] | None
    disclaimer: str | None = Field(default=None, exclude_if=lambda value: value is None)


class AssessmentPage(BaseModel):
    items: list[AssessmentSummary]
    total: int
    limit: int
    offset: int
