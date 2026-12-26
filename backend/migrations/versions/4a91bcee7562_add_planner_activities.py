"""Add private academic activities."""

from alembic import op
import sqlalchemy as sa

revision = "4a91bcee7562"
down_revision = "6710a5817533"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "planner_activities",
        sa.Column("id", sa.String(), primary_key=True),
        sa.Column("user_id", sa.String(), sa.ForeignKey("users.id"), nullable=False),
        sa.Column("title", sa.String(), nullable=False),
        sa.Column("kind", sa.String(), nullable=False),
        sa.Column("due_date", sa.Date(), nullable=False),
        sa.Column("priority", sa.String(), nullable=False),
        sa.Column("duration_hours", sa.Float(), nullable=True),
        sa.Column("completed", sa.Boolean(), nullable=False),
    )
    op.create_index("ix_planner_owner_date", "planner_activities", ["user_id", "due_date"])


def downgrade() -> None:
    op.drop_table("planner_activities")
