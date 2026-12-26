"""Add wellbeing assessments

Revision ID: 6710a5817533
Revises: cdb4a565d53e
Create Date: 2026-12-13 00:26:17.114747

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '6710a5817533'
down_revision: Union[str, Sequence[str], None] = 'cdb4a565d53e'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "wellbeing_assessments",
        sa.Column("id", sa.String(), primary_key=True),
        sa.Column("user_id", sa.String(), sa.ForeignKey("users.id"), nullable=False),
        sa.Column("created_at", sa.DateTime(), nullable=False),
        sa.Column("catalog_version", sa.String(), nullable=False),
        sa.Column("indicators", sa.JSON(), nullable=False),
    )
    op.create_index("ix_wellbeing_user_created", "wellbeing_assessments", ["user_id", "created_at"])


def downgrade() -> None:
    op.drop_index("ix_wellbeing_user_created", table_name="wellbeing_assessments")
    op.drop_table("wellbeing_assessments")
