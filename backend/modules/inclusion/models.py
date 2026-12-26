from uuid import uuid4

from sqlalchemy import ForeignKey
from sqlalchemy.orm import Mapped, mapped_column

from core.database import Base


class SelectedBarrier(Base):
    __tablename__ = "inclusion_selections"

    user_id: Mapped[str] = mapped_column(ForeignKey("users.id"), primary_key=True)
    barrier_id: Mapped[str] = mapped_column(primary_key=True)


class PrivateRequest(Base):
    __tablename__ = "inclusion_requests"

    id: Mapped[str] = mapped_column(primary_key=True, default=lambda: str(uuid4()))
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id"), index=True)
    barrier_id: Mapped[str]
    alternative_id: Mapped[str]
    message: Mapped[str]
