from datetime import date, datetime, timedelta
from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, Response
from pydantic import BaseModel, BeforeValidator, ConfigDict, Field, StrictBool
from sqlalchemy import select

from modules.identity.models import User
from modules.identity.router import DB, current_user
from modules.planner.models import Activity
from modules.planner.workload import LOCAL, WeeklyLoad, summarize


def private_response(response: Response):
    response.headers["Cache-Control"] = "no-store"


router = APIRouter(prefix="/planner", tags=["Planner"], dependencies=[Depends(private_response)])
Owner = Annotated[User, Depends(current_user)]


def calendar_date(value):
    if isinstance(value, date):
        return value
    if not isinstance(value, str) or len(value) != 10:
        raise ValueError("Expected YYYY-MM-DD")
    day = date.fromisoformat(value)
    if day.isoformat() != value:
        raise ValueError("Expected YYYY-MM-DD")
    return day


Day = Annotated[date, BeforeValidator(calendar_date), Field(le=date(9999, 12, 26))]


class ActivityInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    title: str = Field(min_length=1, max_length=160)
    kind: Literal["assignment", "project", "exam", "event", "commitment"]
    due_date: Day
    priority: Literal["low", "medium", "high"] = "medium"
    duration_hours: Annotated[float, Field(strict=True, ge=0, le=168, allow_inf_nan=False)] | None = None
    completed: StrictBool = False


class ActivityView(ActivityInput):
    model_config = ConfigDict(from_attributes=True)
    id: UUID


def owned(activity_id: UUID, db: DB, user: Owner) -> Activity:
    item = db.scalar(select(Activity).where(Activity.user_id == user.id, Activity.id == str(activity_id)))
    if item is None:
        raise HTTPException(404, "Activity not found")
    return item


@router.post("/activities", status_code=201)
def create(data: ActivityInput, db: DB, user: Owner) -> ActivityView:
    activity = Activity(user_id=user.id, **data.model_dump())
    db.add(activity)
    db.commit()
    return ActivityView.model_validate(activity)


@router.get("/activities")
def activities(
    db: DB, user: Owner,
    start: Day | None = None, end: Day | None = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    offset: Annotated[int, Query(ge=0, le=2**63 - 1)] = 0,
) -> list[ActivityView]:
    if start and end and end < start:
        raise HTTPException(422, "Invalid date range")
    query = select(Activity).where(Activity.user_id == user.id)
    if start:
        query = query.where(Activity.due_date >= start)
    if end:
        query = query.where(Activity.due_date <= end)
    return db.scalars(query.order_by(Activity.due_date, Activity.id).limit(limit).offset(offset)).all()


@router.get("/activities/{activity_id}")
def detail(item: Annotated[Activity, Depends(owned)]) -> ActivityView:
    return ActivityView.model_validate(item)


@router.put("/activities/{activity_id}")
def replace(data: ActivityInput, item: Annotated[Activity, Depends(owned)], db: DB) -> ActivityView:
    for key, value in data.model_dump().items():
        setattr(item, key, value)
    db.commit()
    return ActivityView.model_validate(item)


@router.delete("/activities/{activity_id}", status_code=204)
def delete(item: Annotated[Activity, Depends(owned)], db: DB):
    db.delete(item)
    db.commit()


@router.get("/weekly-load")
def weekly_load(db: DB, user: Owner, week_of: Day | None = None) -> WeeklyLoad:
    now = datetime.now(LOCAL)
    day = week_of or now.date()
    monday = day - timedelta(days=day.weekday())
    rows = db.scalars(select(Activity).where(
        Activity.user_id == user.id,
        Activity.due_date.between(monday, monday + timedelta(days=6)),
    )).all()
    return summarize(monday, rows, now)
