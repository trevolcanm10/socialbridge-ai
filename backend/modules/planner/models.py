from datetime import date
from uuid import uuid4

from sqlalchemy import Float, ForeignKey, Index
from sqlalchemy.orm import Mapped, mapped_column

from core.database import Base


class Activity(Base):
    __tablename__ = "planner_activities"
    __table_args__ = (Index("ix_planner_owner_date", "user_id", "due_date"),)

    id: Mapped[str] = mapped_column(primary_key=True, default=lambda: str(uuid4()))
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id"))
    title: Mapped[str]
    kind: Mapped[str]
    due_date: Mapped[date]
    priority: Mapped[str]
    duration_hours: Mapped[float | None] = mapped_column(Float)
    completed: Mapped[bool]
