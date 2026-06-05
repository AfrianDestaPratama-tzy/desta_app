"""add password_resets table

Revision ID: 004_add_password_resets
Revises: 003_merge_heads
Create Date: 2026-05-07
"""
from alembic import op
import sqlalchemy as sa

revision = '004_add_password_resets'
down_revision = '003_merge_heads'
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        'password_resets',
        sa.Column('id', sa.String(36), primary_key=True),
        sa.Column('user_id', sa.String(36), nullable=False, index=True),
        sa.Column('token', sa.String(64), unique=True, nullable=False, index=True),
        sa.Column('is_used', sa.Boolean, default=False, nullable=False),
        sa.Column('expires_at', sa.TIMESTAMP, nullable=False),
        sa.Column('created_at', sa.TIMESTAMP,
                  server_default=sa.text('CURRENT_TIMESTAMP')),
    )


def downgrade():
    op.drop_table('password_resets')
