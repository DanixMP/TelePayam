"""Pixel art banners: 32x8 palette grid stored as hexadecimal text."""

import sqlalchemy as sa
from alembic import op

revision = "0012"
down_revision = "0011"
branch_labels = None
depends_on = None


def upgrade():
    from sqlalchemy import inspect

    inspector = inspect(op.get_bind())
    if "users" not in inspector.get_table_names():
        return
    columns = {column["name"] for column in inspector.get_columns("users")}
    if "banner_pixels" not in columns:
        with op.batch_alter_table("users") as batch:
            batch.add_column(sa.Column("banner_pixels", sa.String(256), nullable=True))


def downgrade():
    with op.batch_alter_table("users") as batch:
        batch.drop_column("banner_pixels")
