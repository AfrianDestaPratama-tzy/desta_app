# app/api/attedance.py

import os
import uuid
from datetime import datetime, date

from fastapi import APIRouter, UploadFile, File, Form, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.db.database import SessionLocal
from app.models.face_encoding import FaceEncoding
from app.models.attendance import Attendance, AttendanceStatus
from app.models.attendance_log import AttendanceLog
from app.models.office import Office
from app.models.shift import Shift
from app.models.user_shift import UserShift
from app.models.user import UserRole
from app.models.leave_request import LeaveRequest, LeaveStatus

from app.services.jwt_service import get_current_user
from app.services.face_service import extract_face_encoding
from app.services.face_compare_service import compare_face
from app.services.location_service import is_within_radius
from app.schemas.attendance_schema import AttendanceResponse
from app.core.timezone import now_wib
from app.services.work_schedule_service import (
    is_terlambat, hitung_keterlambatan_menit, is_hari_kerja,
    format_jam_masuk, is_hari_wfa
)

router = APIRouter()

UPLOAD_DIR = "uploads"
os.makedirs(UPLOAD_DIR, exist_ok=True)


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def _validate_face_and_location(
    file_bytes: bytes,
    lat: float,
    lon: float,
    user_id: str,
    action: str,
    db: Session,
    skip_location: bool = False,
):
    """
    Validasi wajah + lokasi, simpan log, kembalikan (office, distance, geo_distance).
    Jika skip_location=True (hari WFA), validasi lokasi dilewati.
    Raise HTTPException jika gagal.
    """
    encodings = db.query(FaceEncoding).filter(FaceEncoding.user_id == user_id).all()
    if not encodings:
        raise HTTPException(status_code=400, detail="User belum enroll wajah")

    known_encodings = [e.encoding for e in encodings]

    filename = f"{uuid.uuid4()}.jpg"
    filepath = os.path.join(UPLOAD_DIR, filename)
    try:
        with open(filepath, "wb") as f:
            f.write(file_bytes)

        unknown_encoding, error = extract_face_encoding(filepath)
    finally:
        if os.path.exists(filepath):
            os.remove(filepath)

    if error:
        raise HTTPException(status_code=400, detail=error)

    is_match, distance = compare_face(known_encodings, unknown_encoding)

    if not is_match:
        log = AttendanceLog(
            user_id=user_id,
            action=action,
            face_match=False,
            distance=distance,
            latitude=lat,
            longitude=lon,
        )
        db.add(log)
        db.commit()
        raise HTTPException(status_code=400, detail="Wajah tidak cocok")

    office = db.query(Office).first()
    if not office:
        raise HTTPException(status_code=500, detail="Data kantor belum dikonfigurasi")

    # Hari WFA: skip validasi lokasi
    if skip_location:
        log = AttendanceLog(
            user_id=user_id,
            action=action,
            face_match=True,
            distance=distance,
            latitude=lat,
            longitude=lon,
        )
        db.add(log)
        db.commit()
        return office, distance, 0.0  # geo_distance = 0 karena WFA

    valid_location, geo_distance = is_within_radius(
        lat, lon, office.latitude, office.longitude, office.radius
    )

    if not valid_location:
        log = AttendanceLog(
            user_id=user_id,
            action=action,
            face_match=True,
            distance=distance,
            latitude=lat,
            longitude=lon,
        )
        db.add(log)
        db.commit()
        raise HTTPException(
            status_code=400,
            detail=f"Diluar area kantor (jarak: {geo_distance:.0f}m, radius: {office.radius}m)",
        )

    return office, distance, geo_distance


def _approved_leave_today(db: Session, user_id: str, today: date):
    return db.query(LeaveRequest).filter(
        LeaveRequest.user_id == user_id,
        LeaveRequest.status == LeaveStatus.disetujui,
        LeaveRequest.tanggal_mulai <= today,
        LeaveRequest.tanggal_selesai >= today,
    ).first()


@router.post("/checkin")
async def checkin(
    file: UploadFile = File(...),
    lat: float = Form(...),
    lon: float = Form(...),
    alasan_terlambat: str = Form(None),  # opsional, wajib jika terlambat
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    today = date.today()
    leave_today = _approved_leave_today(db, current_user.id, today)
    if leave_today:
        raise HTTPException(
            status_code=409,
            detail=(
                f"Anda sedang {leave_today.jenis.value} yang sudah disetujui "
                f"untuk tanggal {today.isoformat()}, tidak perlu check-in."
            ),
        )

    # Cek sudah check-in hari ini
    existing = db.query(Attendance).filter(
        Attendance.user_id == current_user.id,
        Attendance.check_in >= datetime(today.year, today.month, today.day),
    ).first()
    if existing:
        raise HTTPException(status_code=409, detail="Sudah melakukan check-in hari ini")

    file_bytes = await file.read()
    now_pre = now_wib()
    wfa_hari_ini = (
        is_hari_wfa(now_pre)
        and current_user.role != UserRole.satpam
    )

    office, distance, geo_distance = _validate_face_and_location(
        file_bytes, lat, lon, current_user.id, "checkin", db,
        skip_location=wfa_hari_ini,
    )

    # Tentukan shift untuk satpam
    shift_id = None
    shift_info = None
    if current_user.role == UserRole.satpam:
        user_shift = db.query(UserShift).filter(
            UserShift.user_id == current_user.id,
            UserShift.tanggal == today,
        ).first()
        if not user_shift:
            raise HTTPException(
                status_code=400,
                detail="Belum ada jadwal shift hari ini. Silakan daftar shift terlebih dahulu melalui menu Jadwal Shift.",
            )
        shift_id = user_shift.shift_id
        shift_obj = db.query(Shift).filter(Shift.id == shift_id).first() if shift_id else None
        if shift_obj:
            shift_info = {
                "nama": shift_obj.nama,
                "kode": shift_obj.kode,
                "jam_mulai": str(shift_obj.jam_mulai)[:5],
                "jam_selesai": str(shift_obj.jam_selesai)[:5],
            }

            # ── Validasi waktu check-in terhadap jam mulai shift ──────────
            # Satpam hanya boleh check-in dalam window:
            #   30 menit sebelum shift s/d shift selesai
            # Contoh shift siang 15:00–23:00:
            #   boleh check-in mulai 14:30, tidak boleh sebelum itu
            from datetime import timedelta
            now_check = now_wib()
            jam_mulai_shift = shift_obj.jam_mulai   # time object
            jam_selesai_shift = shift_obj.jam_selesai

            # Buat datetime batas awal (30 menit sebelum shift)
            shift_mulai_dt = datetime(
                today.year, today.month, today.day,
                jam_mulai_shift.hour, jam_mulai_shift.minute,
                tzinfo=now_check.tzinfo,
            )
            batas_awal_checkin = shift_mulai_dt - timedelta(minutes=30)

            # Buat datetime batas akhir (jam selesai shift)
            # Untuk shift malam yang melewati tengah malam, jam selesai < jam mulai
            if jam_selesai_shift < jam_mulai_shift:
                # Shift malam: selesai keesokan harinya
                from datetime import date as date_type
                tomorrow = today + timedelta(days=1)
                shift_selesai_dt = datetime(
                    tomorrow.year, tomorrow.month, tomorrow.day,
                    jam_selesai_shift.hour, jam_selesai_shift.minute,
                    tzinfo=now_check.tzinfo,
                )
            else:
                shift_selesai_dt = datetime(
                    today.year, today.month, today.day,
                    jam_selesai_shift.hour, jam_selesai_shift.minute,
                    tzinfo=now_check.tzinfo,
                )

            if now_check < batas_awal_checkin:
                menit_menunggu = int((batas_awal_checkin - now_check).total_seconds() / 60)
                raise HTTPException(
                    status_code=400,
                    detail=(
                        f"Belum waktunya check-in. Shift {shift_obj.nama} dimulai pukul "
                        f"{jam_mulai_shift.hour:02d}:{jam_mulai_shift.minute:02d}. "
                        f"Check-in dibuka 30 menit sebelum shift "
                        f"(pukul {batas_awal_checkin.hour:02d}:{batas_awal_checkin.minute:02d}). "
                        f"Tunggu {menit_menunggu} menit lagi."
                    ),
                )

            if now_check > shift_selesai_dt:
                raise HTTPException(
                    status_code=400,
                    detail=(
                        f"Shift {shift_obj.nama} sudah berakhir pukul "
                        f"{jam_selesai_shift.hour:02d}:{jam_selesai_shift.minute:02d}. "
                        f"Tidak bisa check-in setelah shift selesai."
                    ),
                )

    now = now_wib()

    # Deteksi keterlambatan untuk NON-satpam (hari kerja biasa)
    terlambat = False
    menit_terlambat = 0
    status_absen = AttendanceStatus.hadir
    keterangan = None

    if current_user.role != UserRole.satpam and is_hari_kerja(now):
        terlambat = is_terlambat(now)
        if terlambat:
            menit_terlambat = hitung_keterlambatan_menit(now)
            status_absen = AttendanceStatus.terlambat
            if not alasan_terlambat or not alasan_terlambat.strip():
                raise HTTPException(
                    status_code=422,
                    detail=f"Anda terlambat {menit_terlambat} menit dari jam {format_jam_masuk()}. "
                           f"Wajib mengisi alasan keterlambatan.",
                )
            keterangan = f"Terlambat {menit_terlambat} menit. Alasan: {alasan_terlambat.strip()}"

    # Deteksi keterlambatan untuk SATPAM berdasarkan jam mulai shift
    elif current_user.role == UserRole.satpam and shift_id:
        shift_obj_check = db.query(Shift).filter(Shift.id == shift_id).first()
        if shift_obj_check:
            jam_mulai_shift = shift_obj_check.jam_mulai  # time object
            waktu_checkin = now.time().replace(second=0, microsecond=0)
            if waktu_checkin > jam_mulai_shift:
                from datetime import timedelta
                batas = datetime(
                    now.year, now.month, now.day,
                    jam_mulai_shift.hour, jam_mulai_shift.minute,
                    tzinfo=now.tzinfo,
                )
                menit_terlambat = int((now - batas).total_seconds() / 60)
                terlambat = True
                status_absen = AttendanceStatus.terlambat
                if not alasan_terlambat or not alasan_terlambat.strip():
                    raise HTTPException(
                        status_code=422,
                        detail=f"Anda terlambat {menit_terlambat} menit dari jam mulai shift "
                               f"{jam_mulai_shift.hour:02d}:{jam_mulai_shift.minute:02d}. "
                               f"Wajib mengisi alasan keterlambatan.",
                    )
                keterangan = (
                    f"Terlambat {menit_terlambat} menit dari jam shift "
                    f"{jam_mulai_shift.hour:02d}:{jam_mulai_shift.minute:02d}. "
                    f"Alasan: {alasan_terlambat.strip()}"
                )

    attendance = Attendance(
        user_id=current_user.id,
        office_id=office.id,
        shift_id=shift_id,
        check_in=now,
        checkin_lat=lat,
        checkin_lon=lon,
        status=status_absen,
        keterangan=keterangan,
    )
    db.add(attendance)

    log = AttendanceLog(
        user_id=current_user.id,
        action="checkin",
        face_match=True,
        distance=distance,
        latitude=lat,
        longitude=lon,
    )
    db.add(log)
    db.commit()

    pesan = "Check-in berhasil"
    if wfa_hari_ini:
        pesan = "Check-in WFA berhasil ✓ (Work From Anywhere)"
    elif terlambat:
        pesan = f"Check-in berhasil — Terlambat {menit_terlambat} menit"

    return {
        "message": pesan,
        "waktu": now.strftime("%Y-%m-%dT%H:%M:%S+07:00"),
        "status": status_absen.value,
        "terlambat": terlambat,
        "menit_terlambat": menit_terlambat,
        "face_distance": round(distance, 4),
        "geo_distance_meter": round(geo_distance, 1),
        "shift": shift_info,
        "wfa": wfa_hari_ini,
    }


@router.post("/checkout")
async def checkout(
    file: UploadFile = File(...),
    lat: float = Form(...),
    lon: float = Form(...),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    today = date.today()
    leave_today = _approved_leave_today(db, current_user.id, today)
    if leave_today:
        raise HTTPException(
            status_code=409,
            detail=(
                f"Anda sedang {leave_today.jenis.value} yang sudah disetujui "
                f"untuk tanggal {today.isoformat()}, tidak perlu check-out."
            ),
        )

    # Cari attendance hari ini yang belum checkout
    # Untuk shift malam, cek juga kemarin (shift bisa mulai kemarin)
    from datetime import timedelta
    yesterday = today - timedelta(days=1)

    attendance = db.query(Attendance).filter(
        Attendance.user_id == current_user.id,
        Attendance.check_in >= datetime(yesterday.year, yesterday.month, yesterday.day),
        Attendance.check_out == None,
    ).order_by(Attendance.check_in.desc()).first()

    if not attendance:
        raise HTTPException(
            status_code=400,
            detail="Belum melakukan check-in atau sudah check-out hari ini",
        )

    file_bytes = await file.read()
    now_co = now_wib()
    wfa_checkout = (
        is_hari_wfa(now_co)
        and current_user.role != UserRole.satpam
    )

    office, distance, geo_distance = _validate_face_and_location(
        file_bytes, lat, lon, current_user.id, "checkout", db,
        skip_location=wfa_checkout,
    )

    now = now_wib()
    attendance.check_out = now
    attendance.checkout_lat = lat
    attendance.checkout_lon = lon

    log = AttendanceLog(
        user_id=current_user.id,
        action="checkout",
        face_match=True,
        distance=distance,
        latitude=lat,
        longitude=lon,
    )
    db.add(log)
    db.commit()

    return {
        "message": "Check-out WFA berhasil ✓" if wfa_checkout else "Check-out berhasil",
        "waktu": now.strftime("%Y-%m-%dT%H:%M:%S+07:00"),
        "face_distance": round(distance, 4),
        "geo_distance_meter": round(geo_distance, 1),
        "wfa": wfa_checkout,
    }


@router.get("/status-hari-ini")
def status_hari_ini(
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Cek status absensi hari ini + info keterlambatan."""
    from app.services.work_schedule_service import get_jam_pulang, format_jam_masuk
    today = date.today()
    now = now_wib()
    leave_today = _approved_leave_today(db, current_user.id, today)

    existing = db.query(Attendance).filter(
        Attendance.user_id == current_user.id,
        Attendance.check_in >= datetime(today.year, today.month, today.day),
    ).first()

    jam_pulang = get_jam_pulang(now)

    terlambat_sekarang = (
        current_user.role != UserRole.satpam
        and is_hari_kerja(now)
        and is_terlambat(now)
    )
    menit = hitung_keterlambatan_menit(now) if terlambat_sekarang else 0
    jam_masuk_label = format_jam_masuk()

    # Info shift untuk satpam + cek terlambat berdasarkan jam shift
    shift_hari_ini = None
    if current_user.role == UserRole.satpam:
        user_shift = db.query(UserShift).filter(
            UserShift.user_id == current_user.id,
            UserShift.tanggal == today,
        ).first()
        if user_shift:
            shift_obj = db.query(Shift).filter(Shift.id == user_shift.shift_id).first()
            if shift_obj:
                shift_hari_ini = {
                    "id": user_shift.id,
                    "nama": shift_obj.nama,
                    "kode": shift_obj.kode,
                    "jam_mulai": str(shift_obj.jam_mulai)[:5],
                    "jam_selesai": str(shift_obj.jam_selesai)[:5],
                }
                # Cek terlambat berdasarkan jam mulai shift
                jam_mulai_shift = shift_obj.jam_mulai
                waktu_sekarang = now.time().replace(second=0, microsecond=0)
                if waktu_sekarang > jam_mulai_shift:
                    from datetime import timedelta
                    batas = datetime(
                        now.year, now.month, now.day,
                        jam_mulai_shift.hour, jam_mulai_shift.minute,
                        tzinfo=now.tzinfo,
                    )
                    menit = int((now - batas).total_seconds() / 60)
                    terlambat_sekarang = True
                    jam_masuk_label = f"{jam_mulai_shift.hour:02d}:{jam_mulai_shift.minute:02d}"

                # Tambahkan info batas waktu check-in (30 menit sebelum shift)
                from datetime import timedelta as td
                shift_mulai_dt = datetime(
                    today.year, today.month, today.day,
                    jam_mulai_shift.hour, jam_mulai_shift.minute,
                    tzinfo=now.tzinfo,
                )
                batas_awal = shift_mulai_dt - td(minutes=30)
                menit_menunggu = max(0, int((batas_awal - now).total_seconds() / 60))
                shift_hari_ini["batas_checkin"] = f"{batas_awal.hour:02d}:{batas_awal.minute:02d}"
                shift_hari_ini["bisa_checkin"] = now >= batas_awal
                shift_hari_ini["menit_menunggu"] = menit_menunggu
    return {
        "sudah_checkin": existing is not None,
        "sudah_checkout": existing is not None and existing.check_out is not None,
        "status": existing.status.value if existing else None,
        "bebas_presensi": leave_today is not None,
        "leave_hari_ini": (
            {
                "id": leave_today.id,
                "jenis": leave_today.jenis.value,
                "tanggal_mulai": leave_today.tanggal_mulai.isoformat(),
                "tanggal_selesai": leave_today.tanggal_selesai.isoformat(),
            }
            if leave_today
            else None
        ),
        "terlambat_sekarang": terlambat_sekarang,
        "menit_terlambat": menit,
        "jam_masuk_standar": jam_masuk_label,
        "jam_pulang_standar": f"{jam_pulang.hour:02d}:{jam_pulang.minute:02d}" if jam_pulang else None,
        "hari_kerja": is_hari_kerja(now),
        "shift_hari_ini": shift_hari_ini,
        "wfa_hari_ini": (
            is_hari_wfa(now)
            and current_user.role != UserRole.satpam
        ),
    }


@router.get("/history", response_model=list[AttendanceResponse])
def attendance_history(
    tanggal_mulai: date = Query(None),
    tanggal_selesai: date = Query(None),
    status: AttendanceStatus = Query(None),
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=20, ge=1, le=100),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Semua role bisa melihat riwayat kehadiran mereka sendiri."""
    query = db.query(Attendance).filter(Attendance.user_id == current_user.id)

    if tanggal_mulai:
        query = query.filter(
            Attendance.check_in >= datetime(tanggal_mulai.year, tanggal_mulai.month, tanggal_mulai.day)
        )
    if tanggal_selesai:
        query = query.filter(
            Attendance.check_in < datetime(tanggal_selesai.year, tanggal_selesai.month, tanggal_selesai.day + 1)
        )
    if status:
        query = query.filter(Attendance.status == status)

    total = query.count()
    records = query.order_by(Attendance.check_in.desc()).offset((page - 1) * limit).limit(limit).all()

    return records


@router.get("/history/admin", response_model=list[AttendanceResponse])
def attendance_history_admin(
    user_id: str = Query(None),
    tanggal_mulai: date = Query(None),
    tanggal_selesai: date = Query(None),
    status: AttendanceStatus = Query(None),
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=20, ge=1, le=100),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Admin melihat riwayat kehadiran semua user atau user tertentu."""
    from app.services.role_guard import admin_only
    admin_only(current_user)

    query = db.query(Attendance)

    if user_id:
        query = query.filter(Attendance.user_id == user_id)
    if tanggal_mulai:
        query = query.filter(
            Attendance.check_in >= datetime(tanggal_mulai.year, tanggal_mulai.month, tanggal_mulai.day)
        )
    if tanggal_selesai:
        query = query.filter(
            Attendance.check_in < datetime(tanggal_selesai.year, tanggal_selesai.month, tanggal_selesai.day + 1)
        )
    if status:
        query = query.filter(Attendance.status == status)

    records = query.order_by(Attendance.check_in.desc()).offset((page - 1) * limit).limit(limit).all()
    return records
