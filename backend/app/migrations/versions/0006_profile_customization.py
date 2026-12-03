"""Add profile covers, a photo gallery, birthdays and privacy preferences."""

import sqlalchemy as sa
from alembic import op

revision = "0006"
down_revision = "0005"
branch_labels = None
depends_on = None


def upgrade():
    op.add_column(
        "users", sa.Column("additional_photo_ids", sa.JSON(), nullable=False, server_default="[]")
    )
    op.add_column("users", sa.Column("banner_media_id", sa.Uuid()))
    op.add_column("users", sa.Column("banner_preset", sa.String(24)))
    op.add_column("users", sa.Column("birthday", sa.Date()))
    op.add_column(
        "users", sa.Column("hide_presence", sa.Boolean(), nullable=False, server_default=sa.false())
    )
    op.add_column(
        "users",
        sa.Column("share_birthday", sa.Boolean(), nullable=False, server_default=sa.false()),
    )
    op.add_column(
        "users",
        sa.Column("share_profile_media", sa.Boolean(), nullable=False, server_default=sa.true()),
    )


def downgrade():
    for column in (
        "share_profile_media",
        "share_birthday",
        "hide_presence",
        "birthday",
        "banner_preset",
        "banner_media_id",
        "additional_photo_ids",
    ):
        op.drop_column("users", column)
