"""Add identity users

Revision ID: c8928d7d8a7a
Revises: fee82b63b067
Create Date: 2026-12-12 22:50:38.940431

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = 'c8928d7d8a7a'
down_revision: Union[str, Sequence[str], None] = 'fee82b63b067'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Upgrade schema."""
    op.create_table(
        "users",
        sa.Column("id", sa.String(), nullable=False, primary_key=True),
        sa.Column("email", sa.String(), nullable=True, unique=True),
        sa.Column("password_hash", sa.String(), nullable=True),
        sa.Column("is_demo", sa.Boolean(), nullable=False),
        sa.CheckConstraint(
            "(is_demo = 1 AND email IS NULL AND password_hash IS NULL) OR "
            "(is_demo = 0 AND email IS NOT NULL AND password_hash IS NOT NULL)",
            name="ck_user_credentials",
        ),
    )


def downgrade() -> None:
    op.drop_table("users")
