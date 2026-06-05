# app/api/admin.py

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session
from app.db.database import SessionLocal
from app.models.user import User
from app.schemas.user_schema import UserCreate, UserUpdate, UserResponse
from app.services.auth_service import hash_password
from app.services.jwt_service import get_current_user
from app.services.role_guard import admin_only


class ResetPasswordRequest(BaseModel):
    new_password: str = Field(..., min_length=8, max_length=128)

    @classmethod
    def validate_password(cls, v: str) -> str:
        if not any(c.isupper() for c in v):
            raise ValueError("Password harus mengandung minimal 1 huruf kapital")
        if not any(c.isdigit() for c in v):
            raise ValueError("Password harus mengandung minimal 1 angka")
        return v

router = APIRouter()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


@router.post("/users", response_model=UserResponse, status_code=201)
def create_user(
    data: UserCreate,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    admin_only(current_user)

    # Cek duplikat email
    if db.query(User).filter(User.email == data.email).first():
        raise HTTPException(status_code=409, detail="Email sudah terdaftar")

    # Cek duplikat NIK
    if db.query(User).filter(User.nik == data.nik).first():
        raise HTTPException(status_code=409, detail="NIK sudah terdaftar")

    # Cek duplikat no_hp
    if db.query(User).filter(User.no_hp == data.no_hp).first():
        raise HTTPException(status_code=409, detail="Nomor HP sudah terdaftar")

    new_user = User(
        nama_lengkap=data.nama_lengkap,
        nik=data.nik,
        no_hp=data.no_hp,
        email=data.email,
        password_hash=hash_password(data.password),
        role=data.role,
    )

    db.add(new_user)
    db.commit()
    db.refresh(new_user)

    return new_user


@router.get("/users", response_model=list[UserResponse])
def list_users(
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    admin_only(current_user)
    return db.query(User).all()


@router.get("/users/{user_id}", response_model=UserResponse)
def get_user(
    user_id: str,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    admin_only(current_user)
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")
    return user


@router.patch("/users/{user_id}", response_model=UserResponse)
def update_user(
    user_id: str,
    data: UserUpdate,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    admin_only(current_user)

    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")

    if data.nama_lengkap is not None:
        user.nama_lengkap = data.nama_lengkap
    if data.no_hp is not None:
        # Cek duplikat no_hp
        existing = db.query(User).filter(User.no_hp == data.no_hp, User.id != user_id).first()
        if existing:
            raise HTTPException(status_code=409, detail="Nomor HP sudah digunakan")
        user.no_hp = data.no_hp
    if data.role is not None:
        user.role = data.role
    if data.is_active is not None:
        user.is_active = "1" if data.is_active else "0"

    db.commit()
    db.refresh(user)
    return user


@router.delete("/users/{user_id}", status_code=204)
def deactivate_user(
    user_id: str,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Soft delete — nonaktifkan user, tidak hapus data."""
    admin_only(current_user)

    if user_id == current_user.id:
        raise HTTPException(status_code=400, detail="Tidak bisa menonaktifkan akun sendiri")

    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")

    user.is_active = "0"
    db.commit()


@router.delete("/users/{user_id}/permanent", status_code=200)
def delete_user_permanent(
    user_id: str,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """
    Hard delete — hapus akun beserta SEMUA data terkait secara permanen.
    Tidak bisa dibatalkan!
    """
    admin_only(current_user)

    if user_id == current_user.id:
        raise HTTPException(
            status_code=400,
            detail="Tidak bisa menghapus akun sendiri"
        )

    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")

    nama = user.nama_lengkap

    # Hapus semua data terkait secara berurutan (foreign key)
    from app.models.attendance import Attendance
    from app.models.attendance_log import AttendanceLog
    from app.models.face_encoding import FaceEncoding
    from app.models.user_shift import UserShift
    from app.models.leave_request import LeaveRequest
    from app.models.password_reset import PasswordReset

    # 1. Hapus log presensi
    db.query(AttendanceLog).filter(AttendanceLog.user_id == user_id).delete()

    # 2. Hapus presensi
    db.query(Attendance).filter(Attendance.user_id == user_id).delete()

    # 3. Hapus face encoding
    db.query(FaceEncoding).filter(FaceEncoding.user_id == user_id).delete()

    # 4. Hapus jadwal shift
    db.query(UserShift).filter(UserShift.user_id == user_id).delete()

    # 5. Hapus pengajuan cuti/izin
    db.query(LeaveRequest).filter(LeaveRequest.user_id == user_id).delete()

    # 6. Hapus token reset password
    try:
        db.query(PasswordReset).filter(PasswordReset.user_id == user_id).delete()
    except Exception:
        pass  # Tabel mungkin belum ada

    # 7. Hapus user
    db.delete(user)
    db.commit()

    return {"message": f"Akun {nama} dan semua datanya berhasil dihapus permanen"}


@router.patch("/users/{user_id}/reset-password", status_code=200)
def reset_password(
    user_id: str,
    data: ResetPasswordRequest,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Reset password user — admin only."""
    admin_only(current_user)

    if user_id == current_user.id:
        raise HTTPException(
            status_code=400,
            detail="Gunakan fitur ganti password untuk akun sendiri",
        )

    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")

    # Validasi password kuat
    pwd = data.new_password
    if not any(c.isupper() for c in pwd):
        raise HTTPException(
            status_code=422,
            detail="Password harus mengandung minimal 1 huruf kapital",
        )
    if not any(c.isdigit() for c in pwd):
        raise HTTPException(
            status_code=422,
            detail="Password harus mengandung minimal 1 angka",
        )

    user.password_hash = hash_password(data.new_password)
    db.commit()

    return {"message": f"Password {user.nama_lengkap} berhasil direset"}
