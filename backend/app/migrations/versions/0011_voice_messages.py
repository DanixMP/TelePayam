"""Voice notes: waveform on media and per-user listen state."""

import sqlalchemy as sa
from alembic import op

revision = "0011"
down_revision = "0010"
branch_labels = None
depends_on = None


def upgrade():
    from sqlalchemy import inspect

    inspector = inspect(op.get_bind())
    tables = inspector.get_table_names()
    if "media" not in tables:
        return
    if "waveform" not in {column["name"] for column in inspector.get_columns("media")}:
        with op.batch_alter_table("media") as batch:
            batch.add_column(sa.Column("waveform", sa.JSON(), nullable=True))
    if "media_listens" not in tables:
        op.create_table(
            "media_listens",
            sa.Column(
                "media_id",
                sa.Uuid(),
                sa.ForeignKey("media.id", ondelete="CASCADE"),
                primary_key=True,
            ),
            sa.Column(
                "user_id",
                sa.Uuid(),
                sa.ForeignKey("users.id", ondelete="CASCADE"),
                primary_key=True,
            ),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        )


def downgrade():
    op.drop_table("media_listens")
    with op.batch_alter_table("media") as batch:
        batch.drop_column("waveform")
