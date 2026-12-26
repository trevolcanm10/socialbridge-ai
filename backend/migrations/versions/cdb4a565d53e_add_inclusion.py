"""Add inclusion selections and private requests

Revision ID: cdb4a565d53e
Revises: c8928d7d8a7a
Create Date: 2026-12-12 23:46:30.195469

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = 'cdb4a565d53e'
down_revision: Union[str, Sequence[str], None] = 'c8928d7d8a7a'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "inclusion_requests",
        sa.Column("id", sa.String(), primary_key=True),
        sa.Column("user_id", sa.String(), sa.ForeignKey("users.id"), nullable=False),
        sa.Column("barrier_id", sa.String(), nullable=False),
        sa.Column("alternative_id", sa.String(), nullable=False),
        sa.Column("message", sa.String(), nullable=False),
    )
    op.create_index("ix_inclusion_requests_user_id", "inclusion_requests", ["user_id"])
    op.create_table(
        "inclusion_selections",
        sa.Column("user_id", sa.String(), sa.ForeignKey("users.id"), primary_key=True),
        sa.Column("barrier_id", sa.String(), primary_key=True),
    )


def downgrade() -> None:
    op.drop_table("inclusion_selections")
    op.drop_index("ix_inclusion_requests_user_id", table_name="inclusion_requests")
    op.drop_table("inclusion_requests")
