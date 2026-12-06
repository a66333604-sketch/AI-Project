from typing import Annotated, Literal, Self

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    FiniteFloat,
    NonNegativeInt,
    PositiveInt,
    field_validator,
    model_validator,
)


class PredictionRequest(BaseModel):
    """All 13 measurements are required. Use synthetic demo inputs."""

    model_config = ConfigDict(
        extra="forbid",
        strict=True,
        json_schema_extra={
            "examples": [
                {
                    "age": 52,
                    "sex": 1,
                    "cp": 2,
                    "trestbps": 125,
                    "chol": 220,
                    "fbs": 0,
                    "restecg": 0,
                    "thalach": 160,
                    "exang": 0,
                    "oldpeak": 1.1,
                    "slope": 2,
                    "ca": 0,
                    "thal": 3,
                }
            ]
        },
    )

    age: FiniteFloat = Field(description="Age in years.")
    sex: Literal[0, 1] = Field(description="0 female, 1 male.")
    cp: Literal[1, 2, 3, 4] = Field(
        description=(
            "Chest pain type (1 typical angina, 2 atypical angina, "
            "3 non-anginal pain, 4 asymptomatic)."
        ),
    )
    trestbps: FiniteFloat = Field(
        description="Resting blood pressure in mm Hg."
    )
    chol: FiniteFloat = Field(
        description="Serum cholesterol in mg/dL."
    )
    fbs: Literal[0, 1] = Field(
        description="Fasting blood sugar above 120 mg/dL (0 false, 1 true).",
    )
    restecg: Literal[0, 1, 2] = Field(
        description=(
            "Resting ECG (0 normal, 1 ST-T abnormality, "
            "2 left ventricular hypertrophy)."
        ),
    )
    thalach: FiniteFloat = Field(
        description="Maximum heart rate achieved in beats per minute."
    )
    exang: Literal[0, 1] = Field(
        description="Exercise-induced angina (0 no, 1 yes)."
    )
    oldpeak: FiniteFloat = Field(
        description="ST depression induced by exercise relative to rest."
    )
    slope: Literal[1, 2, 3] = Field(
        description="Peak ST slope (1 upsloping, 2 flat, 3 downsloping).",
    )
    ca: Literal[0, 1, 2, 3] = Field(
        description="Number of major vessels colored by fluoroscopy (0–3).",
    )
    thal: Literal[3, 6, 7] = Field(
        description=(
            "Thallium test (3 normal, 6 fixed defect, 7 reversible defect)."
        ),
    )

    @field_validator(
        "sex", "cp", "fbs", "restecg", "exang", "slope", "ca", "thal",
        mode="before",
    )
    @classmethod
    def require_integer_code(cls, value: object) -> object:
        # Literal fields alone can accept booleans and whole-number floats.
        if type(value) is not int:
            raise ValueError("Category codes must be integers")
        return value


class PredictionProbabilities(BaseModel):
    no_disease: float = Field(ge=0, le=1)
    disease: float = Field(ge=0, le=1)


class PredictionResponse(BaseModel):
    prediction: Literal[0, 1] = Field(
        description="0 no disease predicted, 1 disease predicted."
    )
    probabilities: PredictionProbabilities
    model: str
    disclaimer: str


class ShapContribution(BaseModel):
    feature: str
    shap_value: FiniteFloat = Field(
        description="Signed contribution to the disease class log-odds relative to the training reference."
    )


class LocalExplanation(BaseModel):
    method: Literal["independent_linear_shap_grouped"]
    units: Literal["log_odds"]
    base_log_odds: FiniteFloat
    prediction_log_odds: FiniteFloat
    contributions: list[ShapContribution] = Field(
        min_length=13,
        max_length=13,
        description="Contributions grouped by input feature and sorted by absolute magnitude.",
    )


MetricScore = Annotated[float, Field(ge=0, le=1)]


class ConfusionMatrix(BaseModel):
    labels: tuple[Literal[0], Literal[1]]
    values: tuple[
        tuple[NonNegativeInt, NonNegativeInt],
        tuple[NonNegativeInt, NonNegativeInt],
    ]


class TestMetrics(BaseModel):
    accuracy: MetricScore
    precision: MetricScore
    recall: MetricScore
    f1: MetricScore
    roc_auc: MetricScore
    false_negatives: NonNegativeInt
    false_positives: NonNegativeInt


class BaselineMetrics(BaseModel):
    model: str
    test_metrics: TestMetrics


class GlobalShapFeature(BaseModel):
    feature: str
    mean_abs_shap: FiniteFloat = Field(ge=0)


class GlobalShap(BaseModel):
    method: str
    units: Literal["log_odds"]
    reference: Literal["training_set_transformed_mean"]
    evaluation_samples: PositiveInt
    features: list[GlobalShapFeature]
    top_5: list[GlobalShapFeature] = Field(min_length=5, max_length=5)


class ExplanationStability(BaseModel):
    status: str
    method: str
    top_k: PositiveInt
    perturbation_fraction_of_training_iqr: FiniteFloat = Field(ge=0)
    perturbed_features: list[str]
    test_samples: NonNegativeInt
    samples_with_valid_trials: NonNegativeInt
    trials: NonNegativeInt
    unchanged_trials: NonNegativeInt
    stability_rate: MetricScore | None
    acceptance_status: str


class RecallGroup(BaseModel):
    group: str
    sample_count: NonNegativeInt
    positive_count: NonNegativeInt
    true_positives: NonNegativeInt
    recall: MetricScore | None
    recall_ci95: tuple[MetricScore, MetricScore] | None
    small_positive_support: bool


class SubgroupEvaluation(BaseModel):
    groups: list[RecallGroup]
    recall_gap: MetricScore | None
    status: str
    small_support_warning: bool


class BiasCheck(BaseModel):
    metric: str
    sex: SubgroupEvaluation
    age: SubgroupEvaluation
    age_cutoff: int
    small_positive_support_threshold: NonNegativeInt
    max_recall_gap: MetricScore | None
    acceptance_status: str
    limitation: str


class ReviewCheck(BaseModel):
    status: str
    acceptance_status: str


class PerformanceReviewCheck(ReviewCheck):
    metric: str


class ReviewChecklist(BaseModel):
    performance_vs_baseline: PerformanceReviewCheck
    explanation_stability: ReviewCheck
    bias_by_age_and_sex: ReviewCheck


class ModelInfoResponse(BaseModel):
    model_config = ConfigDict(strict=True)

    schema_version: Literal["1.0"]
    generated_at: str
    model_name: Literal["Logistic Regression"]
    model_sha256: str
    selection_metric: Literal["training_cv_roc_auc"]
    dataset_name: str
    dataset_size: PositiveInt
    training_samples: PositiveInt
    testing_samples: PositiveInt
    split_seed: int
    input_features: list[str]
    class_labels: dict[str, str]
    cv_roc_auc: MetricScore
    test_metrics: TestMetrics
    confusion_matrix: ConfusionMatrix
    baseline: BaselineMetrics
    global_shap: GlobalShap
    explanation_stability: ExplanationStability
    bias_check: BiasCheck
    review_checklist: ReviewChecklist
    limitations: list[str]


class AuditReportStatus(BaseModel):
    status: Literal["not_exported", "exported"] = Field(
        description="Backend report generation status for this model and evaluation."
    )
    last_exported_at: str | None


class AuditorModelInfoResponse(ModelInfoResponse):
    audit_report: AuditReportStatus


class DemoScoreBands(BaseModel):
    model_config = ConfigDict(strict=True)

    low_below: float = Field(gt=0, lt=1)
    high_from: float = Field(gt=0, lt=1)
    clinically_validated: Literal[False]

    @model_validator(mode="after")
    def validate_order(self) -> Self:
        if self.low_below >= self.high_from:
            raise ValueError("The low threshold must be below the high threshold.")
        return self


class ModelComparisonEntry(BaseModel):
    model: str
    selected: bool
    cv_roc_auc: MetricScore | None
    test_metrics: TestMetrics


class ModelComparisonResponse(BaseModel):
    selected_model: str
    selection_metric: Literal["training_cv_roc_auc"]
    comparison_sort: Literal["test_recall_desc"]
    models: list[ModelComparisonEntry]


class ModelMetadata(ModelInfoResponse):
    demo_score_bands: DemoScoreBands
    comparison_sort: Literal["test_recall_desc"]
    model_comparison: list[ModelComparisonEntry] = Field(min_length=7, max_length=7)

    @model_validator(mode="after")
    def validate_comparison(self) -> Self:
        model_names = {entry.model for entry in self.model_comparison}
        if (
            len(model_names) != len(self.model_comparison)
            or self.baseline.model not in model_names
        ):
            raise ValueError("Comparison must contain distinct models and the exported baseline.")
        selected = [
            (entry.model, entry.cv_roc_auc)
            for entry in self.model_comparison
            if entry.selected
        ]
        if selected != [(self.model_name, self.cv_roc_auc)]:
            raise ValueError("Selected comparison entry must match the exported model and CV score.")
        return self


class ExplanationMetadata(BaseModel):
    model_config = ConfigDict(strict=True)

    schema_version: Literal["1.0"]
    model_name: Literal["Logistic Regression"]
    model_sha256: str
    method: Literal["independent_linear_shap_grouped"]
    units: Literal["log_odds"]
    positive_class: Literal[1]
    feature_names: list[str]
    transformed_feature_names: list[str]
    transformed_feature_groups: list[str]
    reference_mean: list[FiniteFloat]
    base_log_odds: FiniteFloat
