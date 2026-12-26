import math
import os
import random
from pathlib import Path

import pytest

from modules.wellbeing import inference
from modules.wellbeing.catalog import FEATURES, ITEMS, Answers, calculate


@pytest.mark.parametrize(("value", "expected"), [
    (0, "low"), (math.nextafter(0.35, 0), "low"), (0.35, "medium"),
    (0.70, "medium"), (math.nextafter(0.70, 1), "high"), (1, "high"),
])
def test_thresholds(value, expected):
    assert inference.level_for(value) == expected


@pytest.mark.parametrize("value", [-0.01, 1.01, math.nan, math.inf])
def test_invalid_probability(value):
    with pytest.raises(ValueError):
        inference.level_for(value)


def test_integrity_before_loading(tmp_path, monkeypatch, caplog):
    path = tmp_path / "invalid.ubj"
    path.write_bytes(b"invalid")
    with pytest.raises(ValueError):
        inference.verified_bytes(path)
    monkeypatch.setenv("WELLBEING_ML_ENABLED", "true")
    monkeypatch.setattr(inference, "MODEL_PATH", path)
    inference.load_model.cache_clear()
    assert inference.predict({"private-marker": 42}) is None
    assert "private-marker" not in caplog.text


def test_artifact_digests_when_present():
    import hashlib

    if inference.MODEL_PATH.exists():
        inference.verified_bytes(inference.MODEL_PATH)
    planner = (
        Path(__file__).resolve().parents[1]
        / "modules/planner/artifacts/modelo_carga_academica.joblib"
    )
    if planner.exists():
        assert hashlib.sha256(planner.read_bytes()).hexdigest() == (
            "062d6d24f487d1d9cf8981acdf35c40ba4c61b83cf34675ac8d6140d0ccc9c14"
        )


def synthetic_cases():
    for bound in ("min", "max"):
        yield {k: spec["range"][bound] for k, spec in ITEMS.items()}
    rng = random.Random(20261213)
    for _ in range(30):
        yield {
            k: rng.randint(spec["range"]["min"], spec["range"]["max"])
            for k, spec in ITEMS.items()
        }


requires_model = pytest.mark.skipif(
    os.getenv("WELLBEING_ML_ENABLED", "").lower() != "true",
    reason="Requires authorized Wellbeing inference",
)


@requires_model
def test_real_receipt_and_explanation_failure(client, monkeypatch):
    token = client.post("/api/v1/identity/demo").json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}
    data = {"answers": next(synthetic_cases())}
    url = "/api/v1/wellbeing/assessments"
    response = client.post(url, headers=headers, json=data)
    assert response.status_code == 201
    result = response.json()["prediction"]
    assert len(result["factors"]) == 3
    assert all(f["name"] in FEATURES for f in result["factors"])
    assert result["level"] == inference.level_for(result["class_0_probability"])

    def unavailable(*args):
        raise RuntimeError("SHAP unavailable")

    monkeypatch.setattr(inference, "explain", unavailable)
    retry = client.post(url, headers=headers, json=data).json()["prediction"]
    assert retry == result | {"factors": None}
    history = client.get("/api/v1/wellbeing/history", headers=headers).json()
    assert all("prediction" not in entry for entry in history)


@requires_model
@pytest.mark.skipif(not os.getenv("WELLBEING_REFERENCE_DIR"), reason="Requires audited reference")
def test_reference_parity(monkeypatch):
    # Use an authorized, isolated source directory, never a model from that directory.
    import hashlib

    root = Path(os.environ["WELLBEING_REFERENCE_DIR"])
    for path, digest in {
        "src/domain/risk.py": "3c2886c8fc18bba285bd0c891ac5fab47b7858da",
        "src/infrastructure/xgboost_predictor.py": "90d0bb0d280a2578bb167ce65abae47f208bdd3f",
    }.items():
        content = (root / path).read_bytes().replace(b"\r\n", b"\n")
        blob = f"blob {len(content)}\0".encode() + content
        assert hashlib.sha1(blob).hexdigest() == digest
    inference.verified_bytes(inference.MODEL_PATH)
    monkeypatch.syspath_prepend(str(root))
    from src.domain.risk import categorize_risk
    from src.infrastructure.xgboost_predictor import XGBoostPredictor

    previous = XGBoostPredictor(inference.MODEL_PATH.parent)
    keys = ("phq9_score", "gad7_score", "online_stress", "financial_stress",
            "exercise_freq", "social_activity", "sleep_hours")
    levels = {"BAJO": "low", "MEDIO": "medium", "ALTO": "high"}
    directions = {"aumenta": "increases", "disminuye": "decreases", "neutra": "neutral"}
    for answers in synthetic_cases():
        indicators = calculate(Answers(**answers))
        inputs = dict(zip(keys, inference.ordered_features(indicators), strict=True))
        probability = previous.predict_probability(inputs)
        original = previous.explain_risk(inputs, probability)
        result = inference.predict(indicators)
        assert result.class_0_probability == pytest.approx(probability, abs=1e-7)
        assert result.level == levels[categorize_risk(probability)]
        assert len(result.factors) == 3
        for factor, baseline in zip(result.factors, original["factores"], strict=True):
            assert factor.name == baseline["nombre"]
            assert factor.contribution == pytest.approx(baseline["valor"], abs=1e-6)
            assert factor.direction == directions[baseline["direccion"]]
