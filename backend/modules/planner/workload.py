"""Calendar-only weekly workload and optional trusted model inference."""

import hashlib
import io
import math
from collections import defaultdict
from datetime import date, datetime, time, timedelta, timezone
from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import BaseModel

from modules.planner.models import Activity

LOCAL = timezone(timedelta(hours=-5))
MODEL_PATH = Path(__file__).with_name("artifacts") / "modelo_carga_academica.joblib"
SHA256 = "062d6d24f487d1d9cf8981acdf35c40ba4c61b83cf34675ac8d6140d0ccc9c14"
LEVELS = {"BAJA": "light", "MODERADA": "moderate", "ALTA": "intense"}
IDEAS = {
    "light": "Reserve a study block for the next pending activity.",
    "moderate": "Start with upcoming deadlines and split larger tasks into smaller blocks.",
    "intense": "Review urgent and high-priority work first. Reschedule flexible commitments.",
}


class Features(BaseModel):
    # The serialization order is the original DataFrame contract.
    horas_totales: float
    num_actividades: int
    num_examenes: int
    num_entregas: int
    num_urgentes_48h: int
    num_prioridad_alta: int
    dias_con_actividades: int
    max_horas_dia: float
    concentracion_3dias: float
    num_sin_duracion: int


class WeeklyLoad(BaseModel):
    week_start: date
    week_end: date
    as_of: datetime
    completed_count: int
    features: Features
    source: Literal["logistic_regression", "hours_fallback"]
    level: Literal["light", "moderate", "intense"]
    probabilities: dict[str, float] | None
    suggestion: str


def features(pending: list[Activity], now: datetime) -> Features:
    daily = defaultdict(float)
    missing = urgent = 0
    for task in pending:
        # Count distinct dates even when no duration was supplied.
        daily[task.due_date] += task.duration_hours or 0
        missing += task.duration_hours is None
        midnight = datetime.combine(task.due_date, time.min, LOCAL)
        if task.due_date >= now.date() and midnight < now + timedelta(hours=48):
            urgent += 1
    hours = sorted(daily.values(), reverse=True)
    total = sum(hours)
    return Features(
        horas_totales=total,
        num_actividades=len(pending),
        num_examenes=sum(t.kind == "exam" for t in pending),
        num_entregas=sum(t.kind in {"assignment", "project"} for t in pending),
        num_urgentes_48h=urgent,
        num_prioridad_alta=sum(t.priority == "high" for t in pending),
        dias_con_actividades=len(hours),
        max_horas_dia=max(hours, default=0),
        concentracion_3dias=sum(hours[:3]) / total if total else 0,
        num_sin_duracion=missing,
    )


@lru_cache(maxsize=1)
def load_model(payload: bytes):
    if hashlib.sha256(payload).hexdigest() != SHA256:
        raise ValueError("Unexpected Planner artifact")
    import joblib
    import sklearn

    if sklearn.__version__ != "1.8.0" or joblib.__version__ != "1.5.3":
        raise ValueError("Incompatible Planner runtime")
    model = joblib.load(io.BytesIO(payload))
    if tuple(model.feature_names_in_) != tuple(Features.model_fields) or set(model.classes_) != set(LEVELS):
        raise ValueError("Unexpected Planner contract")
    return model


def classify(values: Features) -> tuple[str, dict[str, float] | None]:
    try:
        model = load_model(MODEL_PATH.read_bytes())
        import pandas as pd

        frame = pd.DataFrame([values.model_dump()])
        level = LEVELS[model.predict(frame)[0]]
        probabilities = {
            LEVELS[name]: float(p)
            for name, p in zip(model.classes_, model.predict_proba(frame)[0], strict=True)
        }
        if not all(0 <= p <= 1 for p in probabilities.values()) or not math.isclose(
            sum(probabilities.values()), 1, abs_tol=1e-7
        ):
            raise ValueError("Invalid class probabilities")
        return level, probabilities
    except Exception:
        # The reference calendar uses known hours only when inference is unavailable.
        hours = values.horas_totales
        return ("intense" if hours > 20 else "moderate" if hours >= 10 else "light"), None


def summarize(week_start: date, activities: list[Activity], now: datetime) -> WeeklyLoad:
    pending = [a for a in activities if not a.completed]
    values = features(pending, now)
    level, probabilities = classify(values)
    return WeeklyLoad(
        week_start=week_start,
        week_end=week_start + timedelta(days=6),
        as_of=now,
        completed_count=len(activities) - len(pending),
        features=values,
        source="logistic_regression" if probabilities is not None else "hours_fallback",
        level=level,
        probabilities=probabilities,
        suggestion=IDEAS[level] if pending else "No pending activities this week.",
    )
