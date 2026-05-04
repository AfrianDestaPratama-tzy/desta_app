# app/models/attendance.py

import uuid
import enum
from sqlalchemy import Column, String, Float, TIMESTAMP, ForeignKey, Enum, text
from app.db.database import Base


class AttendanceStatus(str, enum.Enum):
    hadir = "hadir"
    terlambat = "terlambat"
    pulang_awal = "pulang_awal"
    tidak_hadir = "tidak_hadir"


class Attendance(Base):
    __tablename__ = "attendance"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))

    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    office_id = Column(String(36), ForeignKey("offices.id"), nullable=True)
    shift_id = Column(String(36), ForeignKey("shifts.id"), nullable=True)  # untuk satpam

    check_in = Column(TIMESTAMP, nullable=True)
    check_out = Column(TIMESTAMP, nullable=True)

    checkin_lat = Column(Float, nullable=True)
    checkin_lon = Column(Float, nullable=True)
    checkout_lat = Column(Float, nullable=True)
    checkout_lon = Column(Float, nullable=True)

    status = Column(
        Enum(AttendanceStatus),
        nullable=False,
        default=AttendanceStatus.hadir,
    )

    keterangan = Column(String(255), nullable=True)  # catatan tambahan

    created_at = Column(TIMESTAMP, server_default=text("CURRENT_TIMESTAMP"))
    updated_at = Column(
        TIMESTAMP,
        server_default=text("CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP"),
    )
