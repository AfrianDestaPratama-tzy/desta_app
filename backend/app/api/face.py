# app/api/face.py

import os
import uuid
from fastapi import APIRouter, UploadFile, File, Depends, HTTPException, Form
from sqlalchemy.orm import Session

from app.db.database import SessionLocal
from app.models.face_encoding import FaceEncoding
from app.models.user import User
from app.services.face_service import extract_face_encoding
from app.services.jwt_service import get_current_user
from app.services.role_guard import admin_only

router = APIRouter()

UPLOAD_DIR = "uploads"
os.makedirs(UPLOAD_DIR, exist_ok=True)

MAX_ENCODING = 5


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


@router.post("/enroll")
async def enroll_face(
    user_id: str = Form(...),
    file: UploadFile = File(...),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    admin_only(current_user)

    target_user = db.query(User).filter(User.id == user_id).first()
    if not target_user:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")

    count = db.query(FaceEncoding).filter(FaceEncoding.user_id == user_id).count()
    if count >= MAX_ENCODING:
        raise HTTPException(
            status_code=400,
            detail=f"Maksimal {MAX_ENCODING} foto wajah sudah tercapai",
        )

    filename = f"{uuid.uuid4()}.jpg"
    filepath = os.path.join(UPLOAD_DIR, filename)

    try:
        with open(filepath, "wb") as f:
            f.write(await file.read())
        encoding, error = extract_face_encoding(filepath)
    finally:
        if os.path.exists(filepath):
            os.remove(filepath)

    if error:
        raise HTTPException(status_code=400, detail=error)

    face = FaceEncoding(user_id=user_id, encoding=encoding)
    db.add(face)
    db.commit()

    return {
        "message": "Wajah berhasil dienroll",
        "user_id": user_id,
        "total_encoding": count + 1,
        "max_encoding": MAX_ENCODING,
    }


@router.get("/status/{user_id}")
def get_face_status(
    user_id: str,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    admin_only(current_user)

    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")

    encodings = (
        db.query(FaceEncoding)
        .filter(FaceEncoding.user_id == user_id)
        .order_by(FaceEncoding.created_at)
        .all()
    )

    return {
        "user_id": user_id,
        "nama": user.nama_lengkap,
        "total_encoding": len(encodings),
        "max_encoding": MAX_ENCODING,
        "sudah_enroll": len(encodings) > 0,
        "encodings": [
            {"id": e.id, "created_at": e.created_at.isoformat()}
            for e in encodings
        ],
    }


@router.delete("/encoding/{encoding_id}", status_code=204)
def delete_encoding(
    encoding_id: str,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    admin_only(current_user)

    enc = db.query(FaceEncoding).filter(FaceEncoding.id == encoding_id).first()
    if not enc:
        raise HTTPException(status_code=404, detail="Encoding tidak ditemukan")

    db.delete(enc)
    db.commit()


@router.delete("/reset/{user_id}", status_code=204)
def reset_face(
    user_id: str,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    admin_only(current_user)

    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")

    db.query(FaceEncoding).filter(FaceEncoding.user_id == user_id).delete()
    db.commit()
