# Attendance Logs (audit)

import uuid
from sqlalchemy import Column, String, Float, Boolean, TIMESTAMP, ForeignKey, text
from app.db.database import Base

class AttendanceLog(Base):
    __tablename__ = "attendance_logs"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))

    user_id = Column(String(36), ForeignKey("users.id"))

    action = Column(String(20))  # checkin / checkout
    face_match = Column(Boolean)
    distance = Column(Float)

    latitude = Column(Float)
    longitude = Column(Float)

    device_info = Column(String(255))

    created_at = Column(TIMESTAMP, server_default=text("CURRENT_TIMESTAMP"))