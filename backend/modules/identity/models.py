from uuid import uuid4

from sqlalchemy import CheckConstraint
from sqlalchemy.orm import Mapped, mapped_column

from core.database import Base


class User(Base):
    __tablename__ = "users"
    __table_args__ = (
        CheckConstraint(
            "(is_demo = 1 AND email IS NULL AND password_hash IS NULL) OR "
            "(is_demo = 0 AND email IS NOT NULL AND password_hash IS NOT NULL)",
            name="ck_user_credentials",
        ),
    )

    id: Mapped[str] = mapped_column(primary_key=True, default=lambda: str(uuid4()))
    email: Mapped[str | None] = mapped_column(unique=True)
    password_hash: Mapped[str | None]
    is_demo: Mapped[bool] = mapped_column(default=False)
    demo_expires_at: Mapped[int | None] = mapped_column(index=True)
