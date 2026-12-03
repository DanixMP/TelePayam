"""One reaction per user per message, and per-message read receipts."""

import sqlalchemy as sa
from alembic import op

revision = "0006"
down_revision = "0005"
branch_labels = None
depends_on = None

def upgrade():
    # Keep only the most recent reaction of each user on each message.
    op.execute(
        """
        DELETE FROM message_reactions
        WHERE EXISTS (
            SELECT 1 FROM message_reactions newer
            WHERE newer.message_id = message_reactions.message_id
              AND newer.user_id = message_reactions.user_id
              AND (
                newer.created_at > message_reactions.created_at
                OR (
                    newer.created_at = message_reactions.created_at
                    AND newer.emoji > message_reactions.emoji
                )
              )
        )
        """
    )

    op.create_index(
        "uq_message_reactions_user",
        "message_reactions",
        ["message_id", "user_id"],
        unique=True,
    )

    # Create only if the table does not already exist.
    from sqlalchemy import inspect

    bind = op.get_bind()
    inspector = inspect(bind)

    if "message_read_receipts" not in inspector.get_table_names():
        op.create_table(
            "message_read_receipts",
            sa.Column(
                "conversation_id",
                sa.Uuid(),
                sa.ForeignKey("conversations.id", ondelete="CASCADE"),
                primary_key=True,
            ),
            sa.Column(
                "user_id",
                sa.Uuid(),
                sa.ForeignKey("users.id", ondelete="CASCADE"),
                primary_key=True,
            ),
            sa.Column("up_to_seq", sa.BigInteger(), primary_key=True),
            sa.Column("read_at", sa.DateTime(timezone=True), nullable=False),
        )

def downgrade():
    op.drop_table("message_read_receipts")
    op.drop_index("uq_message_reactions_user", table_name="message_reactions")
