# app/api/auth.py

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy.orm import Session
from app.db.database import SessionLocal
from app.models.user import User
from app.schemas.user_schema import UserLogin, UserResponse
from app.services.auth_service import verify_password, create_token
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
