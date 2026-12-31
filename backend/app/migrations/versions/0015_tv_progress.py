"""Persist the percentage of a television upload processed by the worker."""

import sqlalchemy as sa
from alembic import op

revision = "0015"
down_revision = "0014"
branch_labels = None
depends_on = None


def upgrade():
    op.add_column(
        "tv_uploads", sa.Column("progress", sa.Integer(), nullable=False, server_default="0")
    )


def downgrade():
    op.drop_column("tv_uploads", "progress")
