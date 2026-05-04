"""merge heads

Revision ID: 003_merge_heads
Revises: 002_add_fcm_token, 3a49db0f1065
Create Date: 2026-04-27 12:30:00.000000
"""
from typing import Sequence, Union

revision: str = '003_merge_heads'
down_revision: Union[str, Sequence[str], None] = ('002_add_fcm_token', '3a49db0f1065')
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass
