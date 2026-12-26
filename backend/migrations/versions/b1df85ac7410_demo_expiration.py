"""Record the expiration of demo sessions only."""

import time

from alembic import op
import sqlalchemy as sa

revision = "b1df85ac7410"
down_revision = "4a91bcee7562"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("users", sa.Column("demo_expires_at", sa.Integer(), nullable=True))
    # Old tokens have no stored issue date. Allow the maximum supported lifetime.
    op.get_bind().execute(
        sa.text("UPDATE users SET demo_expires_at = :deadline WHERE is_demo = 1"),
        {"deadline": int(time.time()) + 86400},
    )
    op.create_index("ix_users_demo_expires_at", "users", ["demo_expires_at"])


def downgrade() -> None:
    op.drop_index("ix_users_demo_expires_at", table_name="users")
    op.drop_column("users", "demo_expires_at")
