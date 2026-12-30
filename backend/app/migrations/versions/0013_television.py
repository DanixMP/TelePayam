"""Store the university channel and its programming in TelePayam."""

import sqlalchemy as sa
from alembic import op

revision = "0013"
down_revision = "0012"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "tv_channels",
        sa.Column("slug", sa.String(32), primary_key=True),
        sa.Column("title", sa.String(160), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("epoch_ms", sa.BigInteger(), nullable=False),
        sa.Column("seq_offset", sa.BigInteger(), nullable=False),
        sa.Column("disc_offset", sa.BigInteger(), nullable=False),
    )
    op.create_table(
        "tv_videos",
        sa.Column("id", sa.Uuid(), primary_key=True),
        sa.Column("title", sa.String(255), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("category", sa.String(120), nullable=False),
        sa.Column("duration", sa.Float(), nullable=False),
        sa.Column("created_at", sa.BigInteger(), nullable=False),
    )
    op.create_table(
        "tv_channel_items",
        sa.Column(
            "channel_slug",
            sa.String(32),
            sa.ForeignKey("tv_channels.slug", ondelete="CASCADE"),
            primary_key=True,
        ),
        sa.Column("position", sa.Integer(), primary_key=True),
        sa.Column("video_id", sa.Uuid(), sa.ForeignKey("tv_videos.id"), nullable=False),
    )
    op.create_table(
        "tv_programs",
        sa.Column("id", sa.Uuid(), primary_key=True),
        sa.Column(
            "channel_slug",
            sa.String(32),
            sa.ForeignKey("tv_channels.slug", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("video_id", sa.Uuid(), sa.ForeignKey("tv_videos.id"), nullable=False),
        sa.Column("start_ms", sa.BigInteger(), nullable=False),
        sa.UniqueConstraint("channel_slug", "start_ms"),
    )


def downgrade():
    for name in ("tv_programs", "tv_channel_items", "tv_videos", "tv_channels"):
        op.drop_table(name)
