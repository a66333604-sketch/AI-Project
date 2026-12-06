import warnings
from collections.abc import Mapping
from hashlib import sha256
from io import BytesIO
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
from pydantic import ValidationError
from sklearn.exceptions import InconsistentVersionWarning
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import Pipeline

from ..schemas.assessments import RiskLevel
from ..schemas.prediction import (
    DemoScoreBands,
    ExplanationMetadata,
    ModelMetadata,
    PredictionProbabilities,
    PredictionRequest,
    PredictionResponse,
)


FEATURE_NAMES = (
    "age",
    "sex",
    "cp",
    "trestbps",
    "chol",
    "fbs",
    "restecg",
    "thalach",
    "exang",
    "oldpeak",
    "slope",
    "ca",
    "thal",
)


def load_artifacts(
    model_path: Path, metadata_path: Path, explanation_path: Path
) -> tuple[Pipeline, ModelMetadata, ExplanationMetadata]:
    try:
        model_bytes = model_path.read_bytes()
        metadata = ModelMetadata.model_validate_json(metadata_path.read_bytes())
        explanation = ExplanationMetadata.model_validate_json(
            explanation_path.read_bytes()
        )
    except OSError as exc:
        raise RuntimeError(
            f"Could not read required model artifact: {exc.filename}"
        ) from None
    except ValidationError as exc:
        raise RuntimeError(f"Invalid model artifact schema: {exc.title}") from None

    model_hash = sha256(model_bytes).hexdigest()
    if metadata.model_sha256 != model_hash:
        raise RuntimeError("model_metadata.json model SHA-256 mismatch.")
    if explanation.model_sha256 != model_hash:
        raise RuntimeError("explanation_metadata.json model SHA-256 mismatch.")
    if (
        tuple(metadata.input_features) != FEATURE_NAMES
        or explanation.feature_names != metadata.input_features
        or metadata.class_labels != {"0": "no_disease", "1": "disease"}
    ):
        raise RuntimeError("Unexpected artifact input features or class labels.")

    # Deserialize the same trusted bytes that were checked against both exports.
    try:
        with warnings.catch_warnings():
            warnings.simplefilter("error", InconsistentVersionWarning)
            model = joblib.load(BytesIO(model_bytes))
    except InconsistentVersionWarning:
        raise RuntimeError(
            "The model requires the scikit-learn version in requirements.txt."
        ) from None
    except Exception:
        raise RuntimeError(
            f"Could not load the prediction model at {model_path}."
        ) from None

    if not isinstance(model, Pipeline):
        raise RuntimeError("Expected a fitted prediction pipeline.")
    if (
        tuple(getattr(model, "feature_names_in_", ())) != FEATURE_NAMES
        or list(getattr(model, "classes_", ())) != [0, 1]
    ):
        raise RuntimeError("Unexpected pipeline input features or class labels.")
    _validate_explanation_reference(model, explanation)
    return model, metadata, explanation


def _validate_explanation_reference(
    model: Pipeline, explanation: ExplanationMetadata
) -> None:
    prep = model.named_steps.get("prep")
    classifier = model.named_steps.get("clf")
    if prep is None or not isinstance(classifier, LogisticRegression):
        raise RuntimeError(
            "Expected a preprocessing step and a Logistic Regression classifier."
        )

    transformed_names = list(prep.get_feature_names_out())
    expected_count = len(transformed_names)
    if (
        explanation.transformed_feature_names != transformed_names
        or len(explanation.reference_mean) != expected_count
        or classifier.coef_.shape != (1, expected_count)
    ):
        raise RuntimeError(
            "Explanation reference dimensions or transformed feature names "
            "differ from the model."
        )

    columns = {name: features for name, _, features in prep.transformers_}
    encoder = prep.named_transformers_["cat"].named_steps["onehot"]
    groups = list(columns["num"])
    for feature, categories in zip(columns["cat"], encoder.categories_, strict=True):
        groups.extend([feature] * len(categories))
    groups.extend(columns["bin"])
    if (
        groups != explanation.transformed_feature_groups
        or len(groups) != expected_count
    ):
        raise RuntimeError("Explanation feature groups differ from the model.")

    expected_base = classifier.intercept_[0] + np.dot(
        explanation.reference_mean, classifier.coef_[0]
    )
    if not np.isclose(explanation.base_log_odds, expected_base, rtol=1e-7, atol=1e-8):
        raise RuntimeError("Explanation base log-odds differ from the model reference.")


def prediction_frame(features: Mapping[str, int | float]) -> pd.DataFrame:
    return pd.DataFrame([features], columns=FEATURE_NAMES, dtype=float)


def predict_one(
    model: Pipeline, features: Mapping[str, int | float]
) -> tuple[int, dict[int, float]]:
    """Run the fitted pipeline on one row of validated features."""
    inputs = prediction_frame(features)
    prediction = int(model.predict(inputs)[0])
    probabilities = {
        int(label): float(probability)
        for label, probability in zip(
            model.classes_, model.predict_proba(inputs)[0], strict=True
        )
    }
    return prediction, probabilities


def predict(
    model: Pipeline, features: PredictionRequest, model_name: str
) -> PredictionResponse:
    prediction, probabilities = predict_one(model, features.model_dump())
    return PredictionResponse(
        prediction=prediction,
        probabilities=PredictionProbabilities(
            no_disease=probabilities[0], disease=probabilities[1]
        ),
        model=model_name,
        disclaimer=(
            "For educational use only. Probabilities are model outputs "
            "without clinical calibration or diagnostic confirmation."
        ),
    )


def classify_risk(disease_probability: float, bands: DemoScoreBands) -> RiskLevel:
    if disease_probability < bands.low_below:
        return "LOW"
    if disease_probability < bands.high_from:
        return "MODERATE"
    return "HIGH"
