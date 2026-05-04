# app/models/leave_request.py
# Pengajuan cuti, izin, sakit, dinas luar kota

import uuid
import enum
from sqlalchemy import Column, String, Date, Text, TIMESTAMP, ForeignKey, Enum, text
from app.db.database import Base


class LeaveType(str, enum.Enum):
    cuti = "cuti"
    izin = "izin"
    sakit = "sakit"
    dinas_luar_kota = "dinas_luar_kota"


class LeaveStatus(str, enum.Enum):
    pending = "pending"
    disetujui = "disetujui"
    ditolak = "ditolak"


class LeaveRequest(Base):
    __tablename__ = "leave_requests"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)

    jenis = Column(Enum(LeaveType), nullable=False)
    tanggal_mulai = Column(Date, nullable=False)
    tanggal_selesai = Column(Date, nullable=False)

    alasan = Column(Text, nullable=False)
    lampiran_url = Column(String(255), nullable=True)  # untuk surat dokter, dll

    status = Column(Enum(LeaveStatus), nullable=False, default=LeaveStatus.pending)
    catatan_admin = Column(Text, nullable=True)  # alasan approve/reject

    approved_by = Column(String(36), ForeignKey("users.id"), nullable=True)
    approved_at = Column(TIMESTAMP, nullable=True)

    created_at = Column(TIMESTAMP, server_default=text("CURRENT_TIMESTAMP"))
    updated_at = Column(
        TIMESTAMP,
        server_default=text("CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP"),
    )
