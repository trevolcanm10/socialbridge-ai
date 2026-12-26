from datetime import datetime, timezone
from uuid import uuid4

from sqlalchemy import JSON, ForeignKey, Index
from sqlalchemy.orm import Mapped, mapped_column

from core.database import Base


class Assessment(Base):
    __tablename__ = "wellbeing_assessments"
    __table_args__ = (Index("ix_wellbeing_user_created", "user_id", "created_at"),)

    id: Mapped[str] = mapped_column(primary_key=True, default=lambda: str(uuid4()))
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id"))
    created_at: Mapped[datetime] = mapped_column(default=lambda: datetime.now(timezone.utc))
    catalog_version: Mapped[str]
    indicators: Mapped[dict[str, int | float]] = mapped_column(JSON)
