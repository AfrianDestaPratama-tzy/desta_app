"""merge heads

Revision ID: 3a49db0f1065
Revises: 001_production_ready, 536c81dbd0a6
Create Date: 2026-04-24 08:51:59.409835

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '3a49db0f1065'
down_revision: Union[str, Sequence[str], None] = ('001_production_ready', '536c81dbd0a6')
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Upgrade schema."""
    pass


def downgrade() -> None:
    """Downgrade schema."""
    pass
