# app/api/leave.py
# Pengajuan cuti, izin, sakit, dinas luar kota — semua role

import os
import uuid
from datetime import datetime, date

from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Query, Form
from sqlalchemy.orm import Session

from app.db.database import SessionLocal
from app.models.leave_request import LeaveRequest, LeaveStatus
from app.schemas.leave_schema import LeaveRequestCreate, LeaveRequestReview, LeaveRequestResponse
from app.services.jwt_service import get_current_user
from app.services.role_guard import admin_only
from app.core.timezone import now_wib
from app.services.fcm_service import send_notification

router = APIRouter()

UPLOAD_DIR = "uploads/leave"
os.makedirs(UPLOAD_DIR, exist_ok=True)


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


@router.post("/", response_model=LeaveRequestResponse, status_code=201)
async def buat_pengajuan(
    jenis: str = Form(...),
    tanggal_mulai: date = Form(...),
    tanggal_selesai: date = Form(...),
    alasan: str = Form(..., min_length=10, max_length=1000),
    lampiran: UploadFile = File(None),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Semua role bisa mengajukan cuti/izin/sakit/dinas luar kota."""
    from app.models.leave_request import LeaveType
    from datetime import date as date_type

    # Validasi manual (menggantikan Pydantic model validator)
    try:
        jenis_enum = LeaveType(jenis)
    except ValueError:
        raise HTTPException(status_code=422, detail=f"Jenis tidak valid. Pilihan: {[e.value for e in LeaveType]}")

    if tanggal_selesai < tanggal_mulai:
        raise HTTPException(status_code=422, detail="Tanggal selesai tidak boleh sebelum tanggal mulai")
    if (tanggal_selesai - tanggal_mulai).days > 30:
        raise HTTPException(status_code=422, detail="Durasi pengajuan maksimal 30 hari")

    # Validasi batas waktu pengajuan:
    # Cuti, Izin, Dinas Luar Kota → minimal H-1 (tidak boleh hari H)
    # Sakit → boleh hari H (tidak bisa direncanakan)
    today = date.today()
    if jenis_enum.value != "sakit" and tanggal_mulai <= today:
        raise HTTPException(
            status_code=422,
            detail=(
                f"Pengajuan {jenis_enum.value.replace('_', ' ')} harus diajukan "
                f"minimal 1 hari sebelumnya (H-1). "
                f"Tanggal mulai minimal: {(today + __import__('datetime').timedelta(days=1)).strftime('%d/%m/%Y')}."
            ),
        )

    lampiran_url = None

    if lampiran:
        # Validasi tipe file
        allowed_types = {"image/jpeg", "image/png", "application/pdf"}
        if lampiran.content_type not in allowed_types:
            raise HTTPException(
                status_code=400,
                detail="Lampiran hanya boleh berupa JPG, PNG, atau PDF",
            )
        # Validasi ukuran (max 5MB)
        content = await lampiran.read()
        if len(content) > 5 * 1024 * 1024:
            raise HTTPException(status_code=400, detail="Ukuran lampiran maksimal 5MB")

        filename = f"{uuid.uuid4()}_{lampiran.filename}"
        filepath = os.path.join(UPLOAD_DIR, filename)
        with open(filepath, "wb") as f:
            f.write(content)
        lampiran_url = filepath

    leave = LeaveRequest(
        user_id=current_user.id,
        jenis=jenis_enum,
        tanggal_mulai=tanggal_mulai,
        tanggal_selesai=tanggal_selesai,
        alasan=alasan.strip(),
        lampiran_url=lampiran_url,
        status=LeaveStatus.pending,
    )
    db.add(leave)
    db.commit()
    db.refresh(leave)

    # Kirim notifikasi ke semua admin
    from app.models.user import User, UserRole as UR
    admins = db.query(User).filter(
        User.role == UR.admin,
        User.is_active == "1",
        User.fcm_token != None,
    ).all()

    jenis_labels = {
        "cuti": "Cuti", "izin": "Izin",
        "sakit": "Sakit", "dinas_luar_kota": "Dinas Luar Kota",
    }
    jenis_str = jenis_labels.get(jenis_enum.value, jenis_enum.value)

    for admin in admins:
        if admin.fcm_token:
            try:
                await send_notification(
                    fcm_token=admin.fcm_token,
                    title=f"📋 Pengajuan {jenis_str} Baru",
                    body=f"{current_user.nama_lengkap} mengajukan {jenis_str} "
                         f"({tanggal_mulai.strftime('%d/%m')}–{tanggal_selesai.strftime('%d/%m/%Y')}). "
                         f"Segera tinjau.",
                    data={
                        "type": "new_leave",
                        "leave_id": leave.id,
                        "jenis": jenis_enum.value,
                    },
                )
            except Exception:
                pass  # Jangan gagalkan pengajuan jika notif error

    return leave


@router.get("/my", response_model=list[LeaveRequestResponse])
def riwayat_pengajuan_saya(
    status: LeaveStatus = Query(None),
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=20, ge=1, le=200),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Semua role bisa melihat riwayat pengajuan mereka sendiri."""
    query = db.query(LeaveRequest).filter(LeaveRequest.user_id == current_user.id)
    if status:
        query = query.filter(LeaveRequest.status == status)
    return query.order_by(LeaveRequest.created_at.desc()).offset((page - 1) * limit).limit(limit).all()


@router.get("/", response_model=list[LeaveRequestResponse])
def list_semua_pengajuan(
    user_id: str = Query(None),
    status: LeaveStatus = Query(None),
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=20, ge=1, le=500),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Admin melihat semua pengajuan beserta nama user."""
    admin_only(current_user)

    from app.models.user import User
    query = db.query(LeaveRequest, User).join(
        User, LeaveRequest.user_id == User.id, isouter=True
    )
    if user_id:
        query = query.filter(LeaveRequest.user_id == user_id)
    if status:
        query = query.filter(LeaveRequest.status == status)

    rows = query.order_by(LeaveRequest.created_at.desc()).offset((page - 1) * limit).limit(limit).all()

    result = []
    for leave, user in rows:
        item = LeaveRequestResponse(
            id=leave.id,
            user_id=leave.user_id,
            nama_lengkap=user.nama_lengkap if user else None,
            user_role=user.role.value if user else None,
            jenis=leave.jenis,
            tanggal_mulai=leave.tanggal_mulai,
            tanggal_selesai=leave.tanggal_selesai,
            alasan=leave.alasan,
            lampiran_url=leave.lampiran_url,
            status=leave.status,
            catatan_admin=leave.catatan_admin,
            approved_by=leave.approved_by,
            approved_at=leave.approved_at,
            created_at=leave.created_at,
        )
        result.append(item)
    return result


@router.patch("/{leave_id}/review", response_model=LeaveRequestResponse)
async def review_pengajuan(
    leave_id: str,
    data: LeaveRequestReview,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Admin menyetujui atau menolak pengajuan."""
    admin_only(current_user)

    leave = db.query(LeaveRequest).filter(LeaveRequest.id == leave_id).first()
    if not leave:
        raise HTTPException(status_code=404, detail="Pengajuan tidak ditemukan")

    if leave.status != LeaveStatus.pending:
        raise HTTPException(
            status_code=400,
            detail=f"Pengajuan sudah diproses dengan status: {leave.status}",
        )

    leave.status = data.status
    leave.catatan_admin = data.catatan_admin
    leave.approved_by = current_user.id
    leave.approved_at = now_wib()

    db.commit()
    db.refresh(leave)

    # Ambil data user untuk notifikasi dan response
    from app.models.user import User
    from app.models.leave_request import LeaveType
    user = db.query(User).filter(User.id == leave.user_id).first()

    # Kirim push notification ke user
    if user and user.fcm_token:
        jenis_labels = {
            "cuti": "Cuti", "izin": "Izin",
            "sakit": "Sakit", "dinas_luar_kota": "Dinas Luar Kota",
        }
        jenis_str = jenis_labels.get(leave.jenis.value, leave.jenis.value)

        if data.status == LeaveStatus.disetujui:
            title = f"✅ Pengajuan {jenis_str} Disetujui"
            body = f"Pengajuan {jenis_str} Anda telah disetujui oleh admin."
        else:
            title = f"❌ Pengajuan {jenis_str} Ditolak"
            body = f"Pengajuan {jenis_str} Anda ditolak. Alasan: {data.catatan_admin or '-'}"

        await send_notification(
            fcm_token=user.fcm_token,
            title=title,
            body=body,
            data={"leave_id": leave.id, "status": data.status.value},
        )

    # Kembalikan response dengan nama user
    return LeaveRequestResponse(
        id=leave.id,
        user_id=leave.user_id,
        nama_lengkap=user.nama_lengkap if user else None,
        user_role=user.role.value if user else None,
        jenis=leave.jenis,
        tanggal_mulai=leave.tanggal_mulai,
        tanggal_selesai=leave.tanggal_selesai,
        alasan=leave.alasan,
        lampiran_url=leave.lampiran_url,
        status=leave.status,
        catatan_admin=leave.catatan_admin,
        approved_by=leave.approved_by,
        approved_at=leave.approved_at,
        created_at=leave.created_at,
    )


@router.get("/{leave_id}", response_model=LeaveRequestResponse)
def detail_pengajuan(
    leave_id: str,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """User melihat detail pengajuan miliknya; admin bisa lihat semua."""
    from app.models.user import User

    leave = db.query(LeaveRequest).filter(LeaveRequest.id == leave_id).first()
    if not leave:
        raise HTTPException(status_code=404, detail="Pengajuan tidak ditemukan")

    if leave.user_id != current_user.id and current_user.role.value != "admin":
        raise HTTPException(status_code=403, detail="Akses ditolak")

    user = db.query(User).filter(User.id == leave.user_id).first()

    return LeaveRequestResponse(
        id=leave.id,
        user_id=leave.user_id,
        nama_lengkap=user.nama_lengkap if user else None,
        user_role=user.role.value if user else None,
        jenis=leave.jenis,
        tanggal_mulai=leave.tanggal_mulai,
        tanggal_selesai=leave.tanggal_selesai,
        alasan=leave.alasan,
        lampiran_url=leave.lampiran_url,
        status=leave.status,
        catatan_admin=leave.catatan_admin,
        approved_by=leave.approved_by,
        approved_at=leave.approved_at,
        created_at=leave.created_at,
    )
