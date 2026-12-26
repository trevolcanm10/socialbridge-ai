from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Response
from pydantic import BaseModel, ConfigDict, Field, StringConstraints
from sqlalchemy import delete, select

from modules.identity.models import User
from modules.identity.router import DB, current_user
from modules.inclusion.catalog import BARRIERS, CATALOG, Barrier, CatalogID, Category
from modules.inclusion.models import PrivateRequest, SelectedBarrier


def private_response(response: Response):
    response.headers["Cache-Control"] = "no-store"


router = APIRouter(
    prefix="/inclusion", tags=["Inclusion"],
    dependencies=[Depends(current_user), Depends(private_response)],
)
Owner = Annotated[User, Depends(current_user)]
Message = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=2000)]


class Selection(BaseModel):
    model_config = ConfigDict(extra="forbid")
    barrier_ids: list[CatalogID] = Field(max_length=len(BARRIERS))


class Draft(BaseModel):
    model_config = ConfigDict(extra="forbid")
    barrier_id: CatalogID
    alternative_id: CatalogID
    message: Message


class Edit(BaseModel):
    model_config = ConfigDict(extra="forbid")
    barrier_id: CatalogID | None = None
    alternative_id: CatalogID | None = None
    message: Message | None = None


class SavedRequest(Draft):
    model_config = ConfigDict(from_attributes=True)
    id: UUID


def validate_pair(barrier_id: str, alternative_id: str):
    barrier = BARRIERS.get(barrier_id)
    if not barrier or not any(item.id == alternative_id for item in barrier.alternatives):
        raise HTTPException(422, "Invalid barrier or alternative")


@router.get("/barriers")
def barriers() -> list[Category]:
    return CATALOG


@router.get("/barriers/{barrier_id}")
def barrier_detail(barrier_id: CatalogID) -> Barrier:
    if barrier_id not in BARRIERS:
        raise HTTPException(404, "Barrier not found")
    return BARRIERS[barrier_id]


@router.get("/selection")
def selection(db: DB, user: Owner) -> Selection:
    selected = set(db.scalars(
        select(SelectedBarrier.barrier_id).where(SelectedBarrier.user_id == user.id)
    ))
    return Selection(barrier_ids=[key for key in BARRIERS if key in selected])


@router.put("/selection")
def replace_selection(data: Selection, db: DB, user: Owner) -> Selection:
    ids = set(data.barrier_ids)
    if len(ids) != len(data.barrier_ids) or not ids.issubset(BARRIERS):
        raise HTTPException(422, "Unknown or duplicate barrier")
    db.execute(delete(SelectedBarrier).where(SelectedBarrier.user_id == user.id))
    db.add_all(SelectedBarrier(user_id=user.id, barrier_id=key) for key in ids)
    db.commit()
    return selection(db, user)


@router.get("/recommendations")
def recommendations(db: DB, user: Owner) -> list[Barrier]:
    return [BARRIERS[key] for key in selection(db, user).barrier_ids]


def owned_request(request_id: UUID, db: DB, user: Owner) -> PrivateRequest:
    item = db.scalar(select(PrivateRequest).where(
        PrivateRequest.user_id == user.id, PrivateRequest.id == str(request_id)
    ))
    if item is None:
        raise HTTPException(404, "Request not found")
    return item


OwnedRequest = Annotated[PrivateRequest, Depends(owned_request)]


@router.get("/requests", response_model=list[SavedRequest])
def list_requests(db: DB, user: Owner):
    return db.scalars(select(PrivateRequest).where(
        PrivateRequest.user_id == user.id
    ).order_by(PrivateRequest.id)).all()


@router.post("/requests", status_code=201, response_model=SavedRequest)
def create_request(data: Draft, db: DB, user: Owner):
    validate_pair(data.barrier_id, data.alternative_id)
    item = PrivateRequest(user_id=user.id, **data.model_dump())
    db.add(item)
    db.commit()
    return item


@router.get("/requests/{request_id}", response_model=SavedRequest)
def get_request(item: OwnedRequest):
    return item


@router.patch("/requests/{request_id}", response_model=SavedRequest)
def edit_request(data: Edit, item: OwnedRequest, db: DB):
    changes = data.model_dump(exclude_unset=True)
    if not changes or None in changes.values():
        raise HTTPException(422, "Provide non-null changes")
    validate_pair(
        changes.get("barrier_id", item.barrier_id),
        changes.get("alternative_id", item.alternative_id),
    )
    for field, value in changes.items():
        setattr(item, field, value)
    db.commit()
    return item


@router.delete("/requests/{request_id}", status_code=204)
def delete_request(item: OwnedRequest, db: DB):
    db.delete(item)
    db.commit()
