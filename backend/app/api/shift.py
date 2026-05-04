# app/api/shift.py
# Manajemen shift untuk satpam (admin only)

from datetime import date
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.db.database import SessionLocal
from app.models.shift import Shift
from app.models.user import User, UserRole
from app.models.user_shift import UserShift
from app.schemas.shift_schema import ShiftCreate, ShiftResponse, UserShiftAssign, UserShiftResponse, SelfShiftAssign
from app.services.jwt_service import get_current_user
from app.services.role_guard import admin_only

router = APIRouter()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


@router.post("/", response_model=ShiftResponse, status_code=201)
def create_shift(
    data: ShiftCreate,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    admin_only(current_user)

    if db.query(Shift).filter(Shift.kode == data.kode).first():
        raise HTTPException(status_code=409, detail="Kode shift sudah ada")

    shift = Shift(
        nama=data.nama,
        kode=data.kode,
        jam_mulai=data.jam_mulai,
        jam_selesai=data.jam_selesai,
        durasi_jam="8",
    )
    db.add(shift)
    db.commit()
    db.refresh(shift)
    return shift


@router.get("/", response_model=list[ShiftResponse])
def list_shifts(
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return db.query(Shift).all()


@router.post("/assign", response_model=UserShiftResponse, status_code=201)
def assign_shift(
    data: UserShiftAssign,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Tugaskan shift ke satpam untuk tanggal tertentu."""
    admin_only(current_user)

    # Pastikan user adalah satpam
    target = db.query(User).filter(User.id == data.user_id).first()
    if not target:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")
    if target.role != UserRole.satpam:
        raise HTTPException(status_code=400, detail="Shift hanya bisa ditugaskan ke satpam")

    # Pastikan shift ada
    shift = db.query(Shift).filter(Shift.id == data.shift_id).first()
    if not shift:
        raise HTTPException(status_code=404, detail="Shift tidak ditemukan")

    # Cek duplikat penugasan di tanggal yang sama
    existing = db.query(UserShift).filter(
        UserShift.user_id == data.user_id,
        UserShift.tanggal == data.tanggal,
    ).first()
    if existing:
        raise HTTPException(
            status_code=409,
            detail="Satpam sudah memiliki shift di tanggal tersebut",
        )

    user_shift = UserShift(
        user_id=data.user_id,
        shift_id=data.shift_id,
        tanggal=data.tanggal,
    )
    db.add(user_shift)
    db.commit()
    db.refresh(user_shift)
    return user_shift


@router.get("/schedules")
def list_schedules(
    user_id: str = None,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Admin lihat jadwal shift semua satpam atau satpam tertentu."""
    admin_only(current_user)

    query = db.query(UserShift, User, Shift).join(
        User, UserShift.user_id == User.id
    ).join(
        Shift, UserShift.shift_id == Shift.id
    )

    if user_id:
        query = query.filter(UserShift.user_id == user_id)

    query = query.order_by(UserShift.tanggal.desc())
    rows = query.all()

    return [
        {
            "id": us.id,
            "user_id": us.user_id,
            "nama_satpam": user.nama_lengkap,
            "tanggal": str(us.tanggal),
            "shift": {
                "id": shift.id,
                "nama": shift.nama,
                "kode": shift.kode,
                "jam_mulai": str(shift.jam_mulai),
                "jam_selesai": str(shift.jam_selesai),
            },
        }
        for us, user, shift in rows
    ]


@router.put("/self-assign/{user_shift_id}", response_model=UserShiftResponse)
def update_own_shift(
    user_shift_id: str,
    data: SelfShiftAssign,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Satpam mengedit shift (ganti jenis shift) untuk jadwal yang sudah didaftar."""
    if current_user.role != UserRole.satpam:
        raise HTTPException(status_code=403, detail="Hanya satpam yang bisa mengedit shift sendiri")

    us = db.query(UserShift).filter(
        UserShift.id == user_shift_id,
        UserShift.user_id == current_user.id,
    ).first()
    if not us:
        raise HTTPException(status_code=404, detail="Jadwal tidak ditemukan")

    # Pastikan shift baru ada
    shift = db.query(Shift).filter(Shift.id == data.shift_id).first()
    if not shift:
        raise HTTPException(status_code=404, detail="Shift tidak ditemukan")

    # Cek apakah sudah ada presensi di tanggal ini (tidak boleh edit jika sudah absen)
    from app.models.attendance import Attendance
    from datetime import datetime
    existing_attendance = db.query(Attendance).filter(
        Attendance.user_id == current_user.id,
        Attendance.shift_id == us.shift_id,
        Attendance.check_in >= datetime(us.tanggal.year, us.tanggal.month, us.tanggal.day),
    ).first()
    if existing_attendance:
        raise HTTPException(
            status_code=409,
            detail="Tidak bisa mengedit shift karena sudah melakukan presensi hari ini",
        )

    us.shift_id = data.shift_id
    db.commit()
    db.refresh(us)
    return us


@router.delete("/self-assign/{user_shift_id}", status_code=204)
def cancel_own_shift(
    user_shift_id: str,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Satpam membatalkan shift yang sudah didaftar sendiri."""
    if current_user.role != UserRole.satpam:
        raise HTTPException(status_code=403, detail="Hanya satpam yang bisa membatalkan shift sendiri")

    us = db.query(UserShift).filter(
        UserShift.id == user_shift_id,
        UserShift.user_id == current_user.id,
    ).first()
    if not us:
        raise HTTPException(status_code=404, detail="Jadwal tidak ditemukan")

    # Cek apakah sudah ada presensi (tidak boleh hapus jika sudah absen)
    from app.models.attendance import Attendance
    from datetime import datetime
    existing_attendance = db.query(Attendance).filter(
        Attendance.user_id == current_user.id,
        Attendance.shift_id == us.shift_id,
        Attendance.check_in >= datetime(us.tanggal.year, us.tanggal.month, us.tanggal.day),
    ).first()
    if existing_attendance:
        raise HTTPException(
            status_code=409,
            detail="Tidak bisa menghapus shift karena sudah melakukan presensi hari ini",
        )

    db.delete(us)
    db.commit()


@router.delete("/assign/{user_shift_id}", status_code=204)
def delete_schedule(
    user_shift_id: str,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Hapus jadwal shift satpam — admin only."""
    admin_only(current_user)

    us = db.query(UserShift).filter(UserShift.id == user_shift_id).first()
    if not us:
        raise HTTPException(status_code=404, detail="Jadwal tidak ditemukan")

    db.delete(us)
    db.commit()


@router.get("/my-shift")
def my_shift(
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Satpam melihat shift mereka hari ini dan ke depan."""
    if current_user.role != UserRole.satpam:
        raise HTTPException(status_code=403, detail="Hanya satpam yang memiliki shift")

    today = date.today()
    shifts = (
        db.query(UserShift)
        .filter(UserShift.user_id == current_user.id, UserShift.tanggal >= today)
        .order_by(UserShift.tanggal)
        .all()
    )

    result = []
    for us in shifts:
        shift = db.query(Shift).filter(Shift.id == us.shift_id).first()
        result.append(
            {
                "id": us.id,
                "tanggal": us.tanggal,
                "shift": {
                    "nama": shift.nama,
                    "kode": shift.kode,
                    "jam_mulai": str(shift.jam_mulai),
                    "jam_selesai": str(shift.jam_selesai),
                    "durasi_jam": shift.durasi_jam,
                },
            }
        )

    return result


@router.post("/self-assign", response_model=UserShiftResponse, status_code=201)
def self_assign_shift(
    data: SelfShiftAssign,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Satpam daftar shift sendiri untuk tanggal tertentu."""
    if current_user.role != UserRole.satpam:
        raise HTTPException(status_code=403, detail="Hanya satpam yang bisa daftar shift")

    # Pastikan shift ada
    shift = db.query(Shift).filter(Shift.id == data.shift_id).first()
    if not shift:
        raise HTTPException(status_code=404, detail="Shift tidak ditemukan")

    # Cek duplikat
    existing = db.query(UserShift).filter(
        UserShift.user_id == current_user.id,
        UserShift.tanggal == data.tanggal,
    ).first()
    if existing:
        raise HTTPException(
            status_code=409,
            detail="Anda sudah terdaftar shift di tanggal tersebut",
        )

    user_shift = UserShift(
        user_id=current_user.id,
        shift_id=data.shift_id,
        tanggal=data.tanggal,
    )
    db.add(user_shift)
    db.commit()
    db.refresh(user_shift)
    return user_shift
