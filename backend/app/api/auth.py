# app/api/auth.py

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy.orm import Session
from app.db.database import SessionLocal
from app.models.user import User
from app.schemas.user_schema import UserLogin, UserResponse
from app.services.auth_service import verify_password, create_token, hash_password
from app.services.jwt_service import get_current_user

router = APIRouter()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


class FcmTokenUpdate(BaseModel):
    fcm_token: str


@router.post("/login")
def login(data: UserLogin, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == data.email).first()

    # Gunakan pesan generik agar tidak bocorkan info akun
    if not user or not verify_password(data.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Email atau password salah")

    if user.is_active != "1":
        raise HTTPException(status_code=403, detail="Akun tidak aktif, hubungi admin")

    token = create_token({"user_id": user.id, "role": user.role})

    return {
        "access_token": token,
        "token_type": "bearer",
        "user": {
            "id": user.id,
            "nama_lengkap": user.nama_lengkap,
            "email": user.email,
            "role": user.role,
        },
    }


@router.post("/fcm-token")
def update_fcm_token(
    data: FcmTokenUpdate,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Update FCM token user — dipanggil setiap app dibuka."""
    user = db.query(User).filter(User.id == current_user.id).first()
    if user:
        user.fcm_token = data.fcm_token
        db.commit()
    return {"message": "FCM token updated"}


class ChangePasswordRequest(BaseModel):
    old_password: str
    new_password: str


@router.post("/change-password")
def change_password(
    data: ChangePasswordRequest,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """User ganti password sendiri — wajib masukkan password lama."""
    user = db.query(User).filter(User.id == current_user.id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")

    # Verifikasi password lama
    if not verify_password(data.old_password, user.password_hash):
        raise HTTPException(status_code=401, detail="Password lama salah")

    # Validasi password baru
    pw = data.new_password
    if len(pw) < 8:
        raise HTTPException(status_code=422, detail="Password baru minimal 8 karakter")
    if not any(c.isupper() for c in pw):
        raise HTTPException(status_code=422, detail="Password baru harus ada huruf kapital")
    if not any(c.isdigit() for c in pw):
        raise HTTPException(status_code=422, detail="Password baru harus ada angka")
    if data.old_password == data.new_password:
        raise HTTPException(status_code=422, detail="Password baru tidak boleh sama dengan yang lama")

    user.password_hash = hash_password(pw)
    db.commit()

    return {"message": "Password berhasil diubah"}
