# app/schemas/attendance_schema.py

from pydantic import BaseModel, Field
from typing import Optional
from datetime import datetime, date
from app.models.attendance import AttendanceStatus


class AttendanceResponse(BaseModel):
    id: str
    user_id: str
    office_id: Optional[str]
    shift_id: Optional[str]
    check_in: Optional[datetime]
    check_out: Optional[datetime]
    checkin_lat: Optional[float]
    checkin_lon: Optional[float]
    checkout_lat: Optional[float]
    checkout_lon: Optional[float]
    status: AttendanceStatus
    keterangan: Optional[str]
    created_at: datetime

    class Config:
        from_attributes = True


class AttendanceHistoryFilter(BaseModel):
    tanggal_mulai: Optional[date] = None
    tanggal_selesai: Optional[date] = None
    status: Optional[AttendanceStatus] = None
    page: int = Field(default=1, ge=1)
    limit: int = Field(default=20, ge=1, le=100)
