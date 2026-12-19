"""Per-member conversation archive.

Archive state belongs to the individual member, matching how chat apps let
each person hide a conversation from their own list without affecting others.
"""

import sqlalchemy as sa
from alembic import op

revision = "0009"
down_revision = "0008"
branch_labels = None
depends_on = None


def upgrade():
    from sqlalchemy import inspect

    bind = op.get_bind()
    inspector = inspect(bind)
    if "conversation_members" not in inspector.get_table_names():
        return
    columns = {column["name"] for column in inspector.get_columns("conversation_members")}
    if "archived_at" in columns:
        return
    with op.batch_alter_table("conversation_members") as batch:
        batch.add_column(sa.Column("archived_at", sa.DateTime(timezone=True), nullable=True))


def downgrade():
    with op.batch_alter_table("conversation_members") as batch:
        batch.drop_column("archived_at")
