from datetime import datetime, timezone
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response
from pydantic import BaseModel, ConfigDict, field_serializer
from sqlalchemy import select

from core.public_demo import client_host
from modules.identity.models import User
from modules.identity.router import DB, current_user
from modules.wellbeing.catalog import Answers, CATALOG, ITEMS, calculate
from modules.wellbeing.inference import Prediction, predict
from modules.wellbeing.models import Assessment
from modules.wellbeing.reports import Report, SyntheticSubmission, report


def private_response(response: Response):
    response.headers["Cache-Control"] = "no-store"


router = APIRouter(
    prefix="/wellbeing", tags=["Wellbeing"], dependencies=[Depends(private_response)]
)
Owner = Annotated[User, Depends(current_user)]


class Submission(BaseModel):
    model_config = ConfigDict(extra="forbid")
    answers: Answers


class Result(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    created_at: datetime
    catalog_version: str
    indicators: dict[str, int | float]

    @field_serializer("created_at")
    def utc_timestamp(self, value: datetime) -> str:
        # SQLite returns naive datetimes. All writes use UTC.
        return value.replace(tzinfo=timezone.utc).isoformat()


class Receipt(Result):
    report: Report
    prediction: Prediction | None = None
    private_guidance: str | None = None


@router.get("/catalog", dependencies=[Depends(current_user)])
def catalog():
    return CATALOG


@router.post("/assessments", status_code=201)
def submit(data: Submission | SyntheticSubmission, db: DB, user: Owner, request: Request) -> Receipt:
    synthetic = isinstance(data, SyntheticSubmission)
    demo = user.is_demo
    if synthetic and not demo:
        raise HTTPException(403, "Synthetic scenarios require a demo session")
    answers = data.answers() if synthetic else data.answers
    item = Assessment(
        user_id=user.id,
        catalog_version=CATALOG["version"],
        indicators=calculate(answers),
    )
    db.add(item)
    db.commit()
    result = Result.model_validate(item)
    db.close()
    prediction = predict(result.indicators) if demo else None
    return Receipt(
        **result.model_dump(),
        prediction=prediction,
        report=report(
            result.indicators, prediction, synthetic=synthetic,
            allow_attempt=lambda: request.app.state.limits.retry_after("gemini", client_host(request)) == 0,
        ),
        private_guidance=ITEMS["phq9"]["private_guidance"] if answers.phq9 > 0 else None,
    )


@router.get("/history", response_model=list[Result])
def history(
    db: DB,
    user: Owner,
    limit: Annotated[int, Query(ge=1, le=100)] = 20,
    offset: Annotated[int, Query(ge=0)] = 0,
):
    return db.scalars(
        select(Assessment)
        .where(Assessment.user_id == user.id)
        .order_by(Assessment.created_at.desc(), Assessment.id.desc())
        .limit(limit)
        .offset(offset)
    ).all()


@router.get("/history/{assessment_id}", response_model=Result)
def detail(assessment_id: UUID, db: DB, user: Owner):
    item = db.scalar(select(Assessment).where(
        Assessment.id == str(assessment_id), Assessment.user_id == user.id
    ))
    if item is None:
        raise HTTPException(404, "Assessment not found")
    return item
