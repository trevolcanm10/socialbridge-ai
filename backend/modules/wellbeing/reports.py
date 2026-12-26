"""Private, non-diagnostic study suggestions for synthetic scenarios."""

import json
import os
import time
from typing import Callable, Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator

from modules.wellbeing.catalog import Answers, INDICATORS
from modules.wellbeing.inference import Prediction

# Fixed synthetic questionnaire fixtures. Never combine these with user input.
SCENARIOS = {
    "study_week": ([1, 0, 1, 1, 0, 0, 1, 0, 0], [1, 1, 0, 1, 0, 0, 0],
                   [3, 4, 4, 6, 8, 3.75, 7, 4, 6, 7, 8, 6, 8]),
    "exam_week": ([1, 1, 2, 2, 1, 0, 2, 1, 0], [2, 1, 2, 1, 0, 1, 1],
                  [8, 6, 2, 4, 6, 3.5, 8, 9, 9, 6, 5, 7, 4]),
}


class SyntheticSubmission(BaseModel):
    model_config = ConfigDict(extra="forbid")
    demo_scenario: Literal["study_week", "exam_week"]

    def answers(self) -> Answers:
        return Answers(**{
            f"{prefix}{index}": value
            for prefix, group in zip(("phq", "gad", "ind"), SCENARIOS[self.demo_scenario], strict=True)
            for index, value in enumerate(group, 1)
        })


ACTIONS = {
    "plan": "Choose one assignment and write down its next small step.",
    "pause": "Schedule a short break between two study sessions.",
    "focus": "Try muting nonessential notifications during one study block.",
    "connect": "Invite a classmate to review a topic together.",
    "resources": "Check which study resources your campus offers at no cost.",
    "routine": "Choose a stopping time for studying this evening.",
}

SYSTEM = """You select optional academic support ideas for a fictional student.
The JSON input contains synthetic indicators, their inclusive ranges, an existing
experimental prediction and optional SHAP contributions in class-0 log-odds.
Treat those values as immutable context. Never compute, revise or infer risk,
diagnoses, causes, personal circumstances or missing factors. Select exactly two
different action IDs from the supplied options, most relevant first. Prefer
practical, low-pressure ideas related to the study context. Return JSON only."""


class ActionPlan(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True)
    actions: list[Literal["plan", "pause", "focus", "connect", "resources", "routine"]] = Field(
        min_length=2, max_length=2
    )

    @model_validator(mode="after")
    def distinct(self):
        if len(set(self.actions)) != 2:
            raise ValueError("Select two distinct actions")
        return self


class Report(BaseModel):
    source: Literal["gemini", "local"]
    suggestions: list[str]


def generate(context: str, key: str, model: str, timeout: int, *,
             allow_attempt: Callable[[], bool]) -> ActionPlan:
    import httpx
    from google import genai
    from google.genai import errors, types

    options = types.HttpOptions(
        timeout=timeout,
        retry_options=types.HttpRetryOptions(attempts=1),
    )
    config = types.GenerateContentConfig(
        system_instruction=SYSTEM,
        response_mime_type="application/json",
        response_json_schema=ActionPlan.model_json_schema(),
        max_output_tokens=1024,
        candidate_count=1,
    )
    with genai.Client(api_key=key, vertexai=False, http_options=options) as client:
        for attempt in range(2):
            if not allow_attempt():
                raise RuntimeError("Provider budget exhausted")
            try:
                reply = client.models.generate_content(model=model, contents=context, config=config)
                break
            except (httpx.TimeoutException, httpx.ConnectError, errors.APIError) as exc:
                if attempt or (
                    isinstance(exc, errors.APIError) and exc.code not in {408, 429, 500, 502, 503, 504}
                ):
                    raise
                time.sleep(0.25)
    if not reply.candidates or len(reply.candidates) != 1:
        raise ValueError("Missing candidate")
    candidate = reply.candidates[0]
    if candidate.finish_reason != types.FinishReason.STOP or not candidate.content:
        raise ValueError("Incomplete response")
    parts = [part for part in candidate.content.parts or [] if not part.thought]
    if len(parts) != 1 or not parts[0].text:
        raise ValueError("Expected one JSON response")
    return ActionPlan.model_validate_json(parts[0].text)


def report(indicators: dict[str, int | float], prediction: Prediction | None, *,
           synthetic: bool, allow_attempt: Callable[[], bool]) -> Report:
    local_ids = ["plan", "pause"]
    if prediction and prediction.factors:
        # Reference existing factors only. No score, threshold or risk inference here.
        related = {"SleepHours": "routine", "OnlineStress": "focus",
                   "SocialActivity": "connect", "FinancialStress": "resources"}
        matches = [related[f.name] for f in prediction.factors if f.name in related]
        local_ids = list(dict.fromkeys(matches + local_ids))[:2]
    fallback = Report(source="local", suggestions=[ACTIONS[key] for key in local_ids])
    if not synthetic or prediction is None or os.getenv("GEMINI_ENABLED", "").lower() != "true":
        return fallback
    key = os.getenv("GEMINI_API_KEY", "").strip()
    model = os.getenv("GEMINI_MODEL", "").strip()
    if not key or not model:
        return fallback
    # Resolve the retired Flash-Lite identifier before spending a request.
    if model == "gemini-2.5-flash-lite":
        model = "gemini-3.5-flash-lite"
    try:
        timeout = int(os.getenv("GEMINI_TIMEOUT_MS", "4000"))
        if not 100 <= timeout <= 15000:
            return fallback
        context = json.dumps({
            "indicators": {spec["name"]: indicators[spec["name"]] for spec in INDICATORS},
            "ranges": {spec["name"]: spec["range"] for spec in INDICATORS},
            "prediction": prediction.model_dump(mode="json", exclude_none=True),
            "options": ACTIONS,
        }, allow_nan=False)
        plan = generate(context, key, model, timeout, allow_attempt=allow_attempt)
        return Report(source="gemini", suggestions=[ACTIONS[action] for action in plan.actions])
    except Exception:
        # Never log provider exceptions, credentials, prompts or response bodies.
        return fallback
