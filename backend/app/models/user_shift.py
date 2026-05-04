# app/models/user_shift.py
# Penugasan shift ke user satpam per tanggal

import uuid
from sqlalchemy import Column, String, Date, ForeignKey, TIMESTAMP, text
from app.db.database import Base


class UserShift(Base):
    __tablename__ = "user_shifts"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    shift_id = Column(String(36), ForeignKey("shifts.id", ondelete="CASCADE"), nullable=False)
    tanggal = Column(Date, nullable=False)
    created_at = Column(TIMESTAMP, server_default=text("CURRENT_TIMESTAMP"))
