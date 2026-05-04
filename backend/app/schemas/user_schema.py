# app/schemas/user_schema.py

from pydantic import BaseModel, EmailStr, Field, field_validator, model_validator
from typing import Optional
from app.models.user import UserRole


class UserCreate(BaseModel):
    nama_lengkap: str = Field(..., min_length=3, max_length=100, strip_whitespace=True)
    email: EmailStr
    no_hp: str = Field(..., pattern=r"^\+?62[0-9]{8,13}$|^08[0-9]{8,12}$")
    nik: str = Field(..., min_length=16, max_length=16, pattern=r"^[0-9]{16}$")
    role: UserRole = UserRole.pegawai
    password: str = Field(..., min_length=8, max_length=128)

    @field_validator("nama_lengkap")
    @classmethod
    def nama_tidak_boleh_angka_saja(cls, v: str) -> str:
        if v.strip().isdigit():
            raise ValueError("Nama lengkap tidak boleh berupa angka saja")
        return v.strip()

    @field_validator("password")
    @classmethod
    def password_harus_kuat(cls, v: str) -> str:
        if not any(c.isupper() for c in v):
            raise ValueError("Password harus mengandung minimal 1 huruf kapital")
        if not any(c.isdigit() for c in v):
            raise ValueError("Password harus mengandung minimal 1 angka")
        return v


class UserUpdate(BaseModel):
    nama_lengkap: Optional[str] = Field(None, min_length=3, max_length=100)
    no_hp: Optional[str] = Field(None, pattern=r"^\+?62[0-9]{8,13}$|^08[0-9]{8,12}$")
    role: Optional[UserRole] = None
    is_active: Optional[bool] = None


class UserResponse(BaseModel):
    id: str
    nama_lengkap: str
    email: str
    no_hp: str
    nik: str
    role: UserRole
    is_active: str

    class Config:
        from_attributes = True


class UserLogin(BaseModel):
    email: EmailStr
    password: str = Field(..., min_length=1)
