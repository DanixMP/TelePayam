"""Per-member conversation pin.

Like archiving, pinning belongs to the individual member: it keeps a chat at
the top of that person's own list without affecting anyone else.
"""

import sqlalchemy as sa
from alembic import op

revision = "0010"
down_revision = "0009"
branch_labels = None
depends_on = None


def upgrade():
    from sqlalchemy import inspect

    bind = op.get_bind()
    inspector = inspect(bind)
    if "conversation_members" not in inspector.get_table_names():
        return
    columns = {column["name"] for column in inspector.get_columns("conversation_members")}
    if "pinned_at" in columns:
        return
    with op.batch_alter_table("conversation_members") as batch:
        batch.add_column(sa.Column("pinned_at", sa.DateTime(timezone=True), nullable=True))


def downgrade():
    with op.batch_alter_table("conversation_members") as batch:
        batch.drop_column("pinned_at")
