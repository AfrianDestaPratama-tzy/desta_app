# app/schemas/shift_schema.py

from pydantic import BaseModel, Field
from typing import Optional
from datetime import time, date
from app.models.shift import ShiftName


class ShiftCreate(BaseModel):
    nama: str = Field(..., min_length=3, max_length=50)
    kode: ShiftName
    jam_mulai: time
    jam_selesai: time


class ShiftResponse(BaseModel):
    id: str
    nama: str
    kode: str
    jam_mulai: time
    jam_selesai: time
    durasi_jam: str

    class Config:
        from_attributes = True


class UserShiftAssign(BaseModel):
    user_id: Optional[str] = Field(None, min_length=36, max_length=36)
    shift_id: str = Field(..., min_length=36, max_length=36)
    tanggal: date


class SelfShiftAssign(BaseModel):
    """Untuk satpam daftar shift sendiri — tidak perlu user_id."""
    shift_id: str = Field(..., min_length=36, max_length=36)
    tanggal: Optional[date] = None


class UserShiftResponse(BaseModel):
    id: str
    user_id: str
    shift_id: str
    tanggal: date

    class Config:
        from_attributes = True
