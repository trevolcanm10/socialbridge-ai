import json
import secrets

import httpx
import pytest
from pydantic import ValidationError

from modules.wellbeing import reports
from modules.wellbeing.catalog import calculate

ROOT = "/api/v1/wellbeing"
SAMPLE = {"demo_scenario": "exam_week"}
VALID = '{"actions":["focus","routine"]}'


@pytest.fixture
def demo(client):
    token = client.post("/api/v1/identity/demo").json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def transport(monkeypatch):
    monkeypatch.setenv("GEMINI_ENABLED", "true")
    monkeypatch.setenv("GEMINI_API_KEY", secrets.token_hex(24))
    monkeypatch.setenv("GEMINI_MODEL", "gemini-test")
    monkeypatch.setenv("GEMINI_TIMEOUT_MS", "1500")
    monkeypatch.delenv("GOOGLE_API_KEY", raising=False)
    calls, responses = [], []

    def send(self, request, **kwargs):
        calls.append(request)
        result = responses.pop(0)
        if result == "timeout":
            raise httpx.ReadTimeout("private-marker")
        if isinstance(result, int):
            return httpx.Response(result, request=request, json={
                "error": {"code": result, "message": "private-marker"}
            })
        return httpx.Response(200, request=request, json={
            "candidates": [{
                "finishReason": "STOP",
                "content": {"role": "model", "parts": [{"text": result}]},
            }]
        })

    monkeypatch.setattr(httpx.HTTPTransport, "handle_request", send)
    return calls, responses


@pytest.mark.parametrize("raw", [
    "invalid", '{"actions":[]}', '{"actions":["plan","plan"]}',
    '{"actions":["focus","diagnosis"]}', '{"actions":["focus","plan"],"risk":0.9}',
])
def test_reject_invalid_plan(raw):
    with pytest.raises(ValidationError):
        reports.ActionPlan.model_validate_json(raw)


def test_disabled_prediction_uses_local_report(client, demo, transport, monkeypatch):
    monkeypatch.setenv("WELLBEING_ML_ENABLED", "false")
    results = [client.post(ROOT + "/assessments", headers=demo, json=SAMPLE).json()
               for _ in range(2)]
    assert results[0]["report"] == results[1]["report"]
    assert results[0]["report"]["source"] == "local"
    assert results[0]["prediction"] is None
    assert not transport[0]


def test_manual_input_never_sent(client, demo, transport, monkeypatch):
    monkeypatch.setenv("WELLBEING_ML_ENABLED", "true")
    payload = {"answers": reports.SyntheticSubmission(**SAMPLE).answers().model_dump()}
    payload["answers"]["phq9"] = 2
    response = client.post(ROOT + "/assessments", headers=demo, json=payload)
    assert response.json()["report"]["source"] == "local"
    assert response.json()["private_guidance"]
    mixed = client.post(ROOT + "/assessments", headers=demo, json=payload | SAMPLE)
    assert mixed.status_code == 422
    assert not transport[0]


def test_registered_account_never_uses_experimental_models(client, transport, monkeypatch):
    monkeypatch.setenv("WELLBEING_ML_ENABLED", "true")
    user = {"email": "demo-test@example.com", "password": "synthetic-example"}
    client.post("/api/v1/identity/register", json=user)
    token = client.post("/api/v1/identity/login", json=user).json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}
    assert client.post(ROOT + "/assessments", headers=headers, json=SAMPLE).status_code == 403
    payload = {"answers": reports.SyntheticSubmission(**SAMPLE).answers().model_dump()}
    result = client.post(ROOT + "/assessments", headers=headers, json=payload).json()
    assert result["prediction"] is None and result["report"]["source"] == "local"
    assert not transport[0]


@pytest.mark.parametrize(("responses", "attempts"), [
    (["timeout", VALID], 2), ([429, VALID], 2), ([503, 503], 2),
    ([403], 1), (["bad json"], 1),
])
def test_sdk_retry_budget(transport, responses, attempts):
    pytest.importorskip("google.genai")
    calls, queue = transport
    queue.extend(responses)
    if VALID in responses:
        plan = reports.generate("{}", secrets.token_hex(24), "gemini-test", 1500, allow_attempt=lambda: True)
        assert plan.actions == ["focus", "routine"]
    else:
        from google.genai import errors
        with pytest.raises((errors.APIError, ValueError)):
            reports.generate("{}", secrets.token_hex(24), "gemini-test", 1500, allow_attempt=lambda: True)
    assert len(calls) == attempts


def test_gemini_budget_includes_retries(client, demo, transport, monkeypatch):
    from modules.wellbeing.inference import Prediction

    prediction = Prediction(class_0_probability=0.5, level="medium")
    monkeypatch.setattr("modules.wellbeing.router.predict", lambda _: prediction)
    client.app.state.limits.budgets["gemini"] = 1
    calls, queue = transport
    queue.extend([503, VALID])
    for _ in range(2):
        response = client.post(ROOT + "/assessments", headers=demo, json=SAMPLE)
        assert response.status_code == 201
        assert response.json()["report"]["source"] == "local"
    assert len(calls) == 1
    assert len(client.get(ROOT + "/history", headers=demo).json()) == 2


def test_synthetic_report_with_real_model(client, demo, transport, monkeypatch, caplog):
    from modules.wellbeing.inference import MODEL_PATH

    if not MODEL_PATH.exists():
        pytest.skip("Requires local demo artifact")
    for name in ("google.genai", "xgboost", "shap", "pandas"):
        pytest.importorskip(name)
    monkeypatch.setenv("WELLBEING_ML_ENABLED", "true")
    calls, queue = transport
    queue.extend([VALID, '{"actions":["plan","pause"],"risk":1}', 403])
    url = ROOT + "/assessments"
    response = client.post(url, headers=demo, json=SAMPLE)
    assert response.status_code == 201
    data = response.json()
    assert len(calls) == 1
    request = calls[0]
    assert request.extensions["timeout"]["read"] == 1.5
    payload = json.loads(request.content)
    config = payload["generationConfig"]
    assert config["responseMimeType"] == "application/json"
    assert config["responseJsonSchema"]["additionalProperties"] is False
    context = json.loads(payload["contents"][0]["parts"][0]["text"])
    assert set(context) == {"indicators", "ranges", "prediction", "options"}
    assert len(context["indicators"]) == 15
    assert context["indicators"] == calculate(reports.SyntheticSubmission(**SAMPLE).answers())
    assert context["prediction"] == data["prediction"]
    assert len(context["prediction"]["factors"]) == 3
    assert data["report"] == {"source": "gemini", "suggestions": [
        reports.ACTIONS["focus"], reports.ACTIONS["routine"]
    ]}
    for _ in range(2):
        fallback = client.post(url, headers=demo, json=SAMPLE).json()
        assert fallback["report"]["source"] == "local"
        assert fallback["prediction"] == data["prediction"]
    def unavailable(*args):
        raise RuntimeError("SHAP unavailable")

    monkeypatch.setattr("modules.wellbeing.inference.explain", unavailable)
    queue.append(VALID)
    partial = client.post(url, headers=demo, json=SAMPLE).json()
    assert partial["prediction"]["factors"] is None
    assert partial["report"]["source"] == "gemini"
    partial_context = json.loads(json.loads(calls[-1].content)["contents"][0]["parts"][0]["text"])
    assert "factors" not in partial_context["prediction"]
    monkeypatch.delenv("GEMINI_API_KEY")
    missing = client.post(url, headers=demo, json=SAMPLE).json()
    assert missing["report"]["source"] == "local"
    assert len(calls) == 4
    assert "private-marker" not in caplog.text
    assert all("report" not in item for item in client.get(ROOT + "/history", headers=demo).json())
