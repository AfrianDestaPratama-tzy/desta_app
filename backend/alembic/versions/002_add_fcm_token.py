"""add fcm_token to users

Revision ID: 002_add_fcm_token
Revises: 001_production_ready
Create Date: 2026-04-27 12:00:00.000000
"""
from typing import Union
from alembic import op
import sqlalchemy as sa

revision: str = '002_add_fcm_token'
down_revision: Union[str, None] = '001_production_ready'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column('users', sa.Column(
        'fcm_token', sa.String(255), nullable=True
    ))


def downgrade() -> None:
    op.drop_column('users', 'fcm_token')
