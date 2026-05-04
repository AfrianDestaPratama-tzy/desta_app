# app/models/shift.py
# Shift hanya berlaku untuk role satpam (TAD - Satpam)

import uuid
import enum
from sqlalchemy import Column, String, Time, TIMESTAMP, text
from app.db.database import Base


class ShiftName(str, enum.Enum):
    pagi = "pagi"       # 06:00 - 14:00
    siang = "siang"     # 14:00 - 22:00
    malam = "malam"     # 22:00 - 06:00


class Shift(Base):
    __tablename__ = "shifts"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    nama = Column(String(50), nullable=False)           # e.g. "Shift Pagi"
    kode = Column(String(20), unique=True, nullable=False)  # pagi / siang / malam
    jam_mulai = Column(Time, nullable=False)            # 06:00:00
    jam_selesai = Column(Time, nullable=False)          # 14:00:00
    durasi_jam = Column(String(3), nullable=False, default="8")  # selalu 8 jam
    created_at = Column(TIMESTAMP, server_default=text("CURRENT_TIMESTAMP"))
