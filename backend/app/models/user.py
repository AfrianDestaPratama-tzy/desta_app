# app/models/user.py

import uuid
import enum
from sqlalchemy import Column, String, TIMESTAMP, Enum, text
from app.db.database import Base


class UserRole(str, enum.Enum):
    admin = "admin"
    pegawai = "pegawai"
    magang = "magang"
    satpam = "satpam"
    supir = "supir"
    office_boy = "office_boy"


class User(Base):
    __tablename__ = "users"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    nama_lengkap = Column(String(100), nullable=False)
    no_hp = Column(String(20), unique=True, nullable=False)
    nik = Column(String(16), unique=True, nullable=False)
    email = Column(String(100), unique=True, nullable=False)
    password_hash = Column(String(255), nullable=False)
    role = Column(Enum(UserRole), nullable=False, default=UserRole.pegawai)
    is_active = Column(String(1), nullable=False, default="1")
    fcm_token = Column(String(255), nullable=True)  # Firebase push token
    created_at = Column(TIMESTAMP, server_default=text("CURRENT_TIMESTAMP"))
    updated_at = Column(
        TIMESTAMP,
        server_default=text("CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP"),
    )
