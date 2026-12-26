"""Optional local inference for the audited Wellbeing artifact."""

import hashlib
import logging
import math
import os
from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import BaseModel

from modules.wellbeing.catalog import FEATURES
from modules.wellbeing.integrations import ordered_features

MODEL_PATH = Path(__file__).parent / "artifacts" / "xgboost_risk.ubj"
MODEL_SHA256 = "8ddc45656c07823b30cf183e770373f18e4c1450322383549c12d77a2a3f02c1"
logger = logging.getLogger(__name__)


class Factor(BaseModel):
    name: str
    contribution: float
    direction: Literal["increases", "decreases", "neutral"]


class Prediction(BaseModel):
    class_0_probability: float
    level: Literal["low", "medium", "high"]
    shap_scale: Literal["class_0_log_odds"] = "class_0_log_odds"
    factors: list[Factor] | None = None


def level_for(probability: float) -> str:
    if not 0 <= probability <= 1:
        raise ValueError("Invalid probability")
    if probability < 0.35:
        return "low"
    return "medium" if probability <= 0.70 else "high"


def verified_bytes(path: Path) -> bytearray:
    payload = bytearray(path.read_bytes())
    if hashlib.sha256(payload).hexdigest() != MODEL_SHA256:
        raise ValueError("Unexpected Wellbeing artifact digest")
    return payload


@lru_cache(maxsize=1)
def load_model():
    payload = verified_bytes(MODEL_PATH)
    from xgboost import XGBClassifier

    model = XGBClassifier(n_jobs=1)
    model.load_model(payload)
    labels = list(model.classes_)
    if (
        sorted(labels) != [0, 1]
        or model.n_features_in_ != 7
        or tuple(model.feature_names_in_) != FEATURES
        or model.get_xgb_params()["objective"] != "binary:logistic"
    ):
        raise ValueError("Unexpected Wellbeing model contract")
    return model, labels.index(0)


def explain(model, frame, probability: float) -> list[Factor]:
    import numpy as np
    import shap

    explanation = shap.TreeExplainer(model, model_output="raw")(frame)
    # Binary raw margins refer to class 1. Class 0 has the opposite log-odds.
    values = -np.asarray(explanation.values, dtype=float)
    base = -np.asarray(explanation.base_values, dtype=float)
    if values.shape != (1, 7) or base.size != 1 or not np.isfinite(values).all():
        raise ValueError("Invalid explanation dimensions or values")
    margin = base.item() + values.sum()
    if not math.isfinite(margin) or not math.isclose(
        1 / (1 + math.exp(-margin)), probability, abs_tol=1e-4, rel_tol=1e-6
    ):
        raise ValueError("Explanation does not reconstruct the prediction")
    ranked = sorted(zip(FEATURES, values[0]), key=lambda pair: -abs(pair[1]))
    return [
        Factor(
            name=name,
            contribution=value,
            direction="increases" if value > 0 else "decreases" if value < 0 else "neutral",
        )
        for name, value in ranked[:3]
    ]


def predict(indicators: dict[str, int | float]) -> Prediction | None:
    if os.getenv("WELLBEING_ML_ENABLED", "").lower() != "true":
        return None
    try:
        import pandas as pd

        model, index = load_model()
        frame = pd.DataFrame([ordered_features(indicators)], columns=FEATURES)
        probabilities = model.predict_proba(frame)
        if probabilities.shape != (1, 2) or not all(0 <= p <= 1 for p in probabilities[0]):
            raise ValueError("Invalid model output")
        if not math.isclose(sum(map(float, probabilities[0])), 1, abs_tol=1e-6):
            raise ValueError("Invalid probability sum")
        probability = float(probabilities[0, index])
        result = Prediction(class_0_probability=probability, level=level_for(probability))
    except Exception as error:
        # Keep provider errors and private input values out of logs and HTTP responses.
        logger.warning("Wellbeing prediction unavailable (%s)", type(error).__name__)
        return None
    try:
        result.factors = explain(model, frame, probability)
    except Exception as error:
        logger.warning("Wellbeing explanation unavailable (%s)", type(error).__name__)
    return result
