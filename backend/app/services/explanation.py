import numpy as np
import pandas as pd
from sklearn.pipeline import Pipeline

from ..schemas.prediction import (
    ExplanationMetadata,
    LocalExplanation,
    ShapContribution,
)


def explain_for_backend(
    model: Pipeline, reference: ExplanationMetadata, input_frame: pd.DataFrame
) -> LocalExplanation:
    """Adapt the notebook's linear SHAP calculation for one synthetic assessment."""
    if len(input_frame) != 1:
        raise ValueError("Expected one assessment.")

    # Startup verifies the fitted steps, transformed feature order, and groups.
    frame = input_frame[reference.feature_names]
    transformer = model.named_steps["prep"]
    classifier = model.named_steps["clf"]
    transformed = transformer.transform(frame)
    if hasattr(transformed, "toarray"):
        transformed = transformed.toarray()
    values = (
        np.asarray(transformed)[0] - np.asarray(reference.reference_mean)
    ) * classifier.coef_[0]
    # Add the transformed columns belonging to each original input feature.
    grouped_values = list(
        zip(values, reference.transformed_feature_groups, strict=True)
    )
    contributions = [
        ShapContribution(
            feature=feature,
            shap_value=float(
                sum(value for value, group in grouped_values if group == feature)
            ),
        )
        for feature in reference.feature_names
    ]

    decision = float(model.decision_function(frame)[0])
    reconstructed = reference.base_log_odds + sum(
        item.shap_value for item in contributions
    )
    if not np.isclose(reconstructed, decision, rtol=1e-7, atol=1e-8):
        raise ValueError("Local SHAP contributions do not reconstruct the model score.")

    return LocalExplanation(
        method=reference.method,
        units=reference.units,
        base_log_odds=reference.base_log_odds,
        prediction_log_odds=decision,
        contributions=sorted(
            contributions, key=lambda item: abs(item.shap_value), reverse=True
        ),
    )
