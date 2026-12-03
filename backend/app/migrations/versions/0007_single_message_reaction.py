"""Keep one reaction per user per message and order reaction snapshots."""

import sqlalchemy as sa
from alembic import op

revision = "0007"
down_revision = "0006"
branch_labels = None
depends_on = None


def upgrade():
    # Keep the newest selection. Emoji breaks ties in legacy rows with the same timestamp.
    op.execute(
        """
        DELETE FROM message_reactions
        WHERE (message_id, user_id, emoji) IN (
            SELECT message_id, user_id, emoji FROM (
                SELECT message_id, user_id, emoji, ROW_NUMBER() OVER (
                    PARTITION BY message_id, user_id ORDER BY created_at DESC, emoji DESC
                ) AS reaction_rank
                FROM message_reactions
            ) AS ranked
            WHERE reaction_rank > 1
        )
        """
    )
    with op.batch_alter_table("message_reactions") as batch:
        batch.drop_constraint(op.f("pk_message_reactions"), type_="primary")
        batch.create_primary_key(op.f("pk_message_reactions"), ["message_id", "user_id"])
    op.add_column(
        "messages",
        sa.Column("reaction_version", sa.BigInteger(), nullable=False, server_default="0"),
    )


def downgrade():
    op.drop_column("messages", "reaction_version")
    with op.batch_alter_table("message_reactions") as batch:
        batch.drop_constraint(op.f("pk_message_reactions"), type_="primary")
        batch.create_primary_key(op.f("pk_message_reactions"), ["message_id", "user_id", "emoji"])
