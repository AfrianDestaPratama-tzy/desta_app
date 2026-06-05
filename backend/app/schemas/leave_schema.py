# app/schemas/leave_schema.py

from pydantic import BaseModel, Field, model_validator
from typing import Optional
from datetime import date, datetime
from app.models.leave_request import LeaveType, LeaveStatus


class LeaveRequestCreate(BaseModel):
    jenis: LeaveType
    tanggal_mulai: date
    tanggal_selesai: date
    alasan: str = Field(..., min_length=10, max_length=1000, strip_whitespace=True)

    @model_validator(mode="after")
    def tanggal_valid(self) -> "LeaveRequestCreate":
        if self.tanggal_selesai < self.tanggal_mulai:
            raise ValueError("Tanggal selesai tidak boleh sebelum tanggal mulai")
        if (self.tanggal_selesai - self.tanggal_mulai).days > 30:
            raise ValueError("Durasi pengajuan maksimal 30 hari")
        return self


class LeaveRequestReview(BaseModel):
    status: LeaveStatus
    catatan_admin: Optional[str] = Field(None, max_length=500)

    @model_validator(mode="after")
    def catatan_wajib_jika_ditolak(self) -> "LeaveRequestReview":
        if self.status == LeaveStatus.ditolak and not self.catatan_admin:
            raise ValueError("Catatan admin wajib diisi jika pengajuan ditolak")
        return self


class LeaveRequestResponse(BaseModel):
    id: str
    user_id: str
    nama_lengkap: Optional[str] = None   # diisi dari join
    user_role: Optional[str] = None       # diisi dari join
    jenis: LeaveType
    tanggal_mulai: date
    tanggal_selesai: date
    alasan: str
    lampiran_url: Optional[str]
    status: LeaveStatus
    catatan_admin: Optional[str]
    approved_by: Optional[str]
    approved_at: Optional[datetime]
    created_at: datetime

    class Config:
        from_attributes = True
