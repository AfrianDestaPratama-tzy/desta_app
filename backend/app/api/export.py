# app/api/export.py
# Export data ke Excel — admin only

import io
from datetime import date, datetime

from fastapi import APIRouter, Depends, Query
from fastapi.responses import StreamingResponse
from sqlalchemy.orm import Session

from app.db.database import SessionLocal
from app.models.user import User
from app.models.attendance import Attendance
from app.models.leave_request import LeaveRequest
from app.services.jwt_service import get_current_user
from app.services.role_guard import admin_only

router = APIRouter()

try:
    import openpyxl
    from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
    from openpyxl.utils import get_column_letter
    EXCEL_AVAILABLE = True
except ImportError:
    EXCEL_AVAILABLE = False


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def _style_header(ws, row: int, col_count: int, title: str):
    """Beri style header baris pertama."""
    header_fill = PatternFill("solid", fgColor="1E3A5F")
    header_font = Font(bold=True, color="FFFFFF", size=11)
    for col in range(1, col_count + 1):
        cell = ws.cell(row=row, column=col)
        cell.fill = header_fill
        cell.font = header_font
        cell.alignment = Alignment(horizontal="center", vertical="center")


def _auto_width(ws):
    """Auto-fit lebar kolom."""
    for col in ws.columns:
        max_len = 0
        col_letter = get_column_letter(col[0].column)
        for cell in col:
            try:
                if cell.value:
                    max_len = max(max_len, len(str(cell.value)))
            except Exception:
                pass
        ws.column_dimensions[col_letter].width = min(max_len + 4, 40)


def _fmt_dt(dt) -> str:
    if dt is None:
        return "-"
    if isinstance(dt, datetime):
        return dt.strftime("%d/%m/%Y %H:%M")
    if isinstance(dt, date):
        return dt.strftime("%d/%m/%Y")
    return str(dt)


@router.get("/users")
def export_users(
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Export semua data user ke Excel."""
    admin_only(current_user)

    users = db.query(User).order_by(User.created_at.desc()).all()

    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "Data User"

    headers = ["No", "Nama Lengkap", "Email", "No HP", "NIK", "Role", "Status", "Terdaftar"]
    ws.append(headers)
    _style_header(ws, 1, len(headers), "Data User")

    role_labels = {
        "admin": "Administrator", "pegawai": "Pegawai", "magang": "Magang",
        "satpam": "Satpam", "supir": "Supir", "office_boy": "Office Boy",
    }

    for i, u in enumerate(users, 1):
        ws.append([
            i,
            u.nama_lengkap,
            u.email,
            u.no_hp,
            u.nik,
            role_labels.get(u.role.value, u.role.value),
            "Aktif" if u.is_active == "1" else "Nonaktif",
            _fmt_dt(u.created_at),
        ])

    _auto_width(ws)

    buf = io.BytesIO()
    wb.save(buf)
    buf.seek(0)

    filename = f"data_user_{date.today().strftime('%Y%m%d')}.xlsx"
    return StreamingResponse(
        buf,
        media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        headers={"Content-Disposition": f"attachment; filename={filename}"},
    )


@router.get("/attendance")
def export_attendance(
    tanggal_mulai: date = Query(None),
    tanggal_selesai: date = Query(None),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Export data kehadiran ke Excel."""
    admin_only(current_user)

    query = db.query(Attendance, User).join(User, Attendance.user_id == User.id)

    if tanggal_mulai:
        query = query.filter(
            Attendance.check_in >= datetime(tanggal_mulai.year, tanggal_mulai.month, tanggal_mulai.day)
        )
    if tanggal_selesai:
        query = query.filter(
            Attendance.check_in < datetime(tanggal_selesai.year, tanggal_selesai.month, tanggal_selesai.day + 1)
        )

    rows = query.order_by(Attendance.check_in.desc()).all()

    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "Data Kehadiran"

    headers = ["No", "Nama", "NIK", "Role", "Tanggal", "Jam Masuk", "Jam Pulang", "Durasi (menit)", "Status", "Keterangan"]
    ws.append(headers)
    _style_header(ws, 1, len(headers), "Data Kehadiran")

    status_labels = {
        "hadir": "Hadir", "terlambat": "Terlambat",
        "pulang_awal": "Pulang Awal", "tidak_hadir": "Tidak Hadir",
    }
    role_labels = {
        "admin": "Administrator", "pegawai": "Pegawai", "magang": "Magang",
        "satpam": "Satpam", "supir": "Supir", "office_boy": "Office Boy",
    }

    for i, (att, user) in enumerate(rows, 1):
        durasi = None
        if att.check_in and att.check_out:
            durasi = int((att.check_out - att.check_in).total_seconds() / 60)

        ws.append([
            i,
            user.nama_lengkap,
            user.nik,
            role_labels.get(user.role.value, user.role.value),
            _fmt_dt(att.check_in.date()) if att.check_in else "-",
            att.check_in.strftime("%H:%M") if att.check_in else "-",
            att.check_out.strftime("%H:%M") if att.check_out else "-",
            durasi if durasi is not None else "-",
            status_labels.get(att.status.value, att.status.value),
            att.keterangan or "-",
        ])

    _auto_width(ws)

    buf = io.BytesIO()
    wb.save(buf)
    buf.seek(0)

    suffix = ""
    if tanggal_mulai and tanggal_selesai:
        suffix = f"_{tanggal_mulai.strftime('%Y%m%d')}_sd_{tanggal_selesai.strftime('%Y%m%d')}"
    filename = f"data_kehadiran{suffix}.xlsx"

    return StreamingResponse(
        buf,
        media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        headers={"Content-Disposition": f"attachment; filename={filename}"},
    )


@router.get("/leave-requests")
def export_leave_requests(
    status: str = Query(None),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Export data pengajuan cuti/izin ke Excel."""
    admin_only(current_user)

    query = db.query(LeaveRequest, User).join(User, LeaveRequest.user_id == User.id)
    if status:
        query = query.filter(LeaveRequest.status == status)

    rows = query.order_by(LeaveRequest.created_at.desc()).all()

    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "Pengajuan"

    headers = [
        "No", "Nama", "NIK", "Role", "Jenis", "Tgl Mulai", "Tgl Selesai",
        "Jumlah Hari", "Alasan", "Status", "Catatan Admin", "Tgl Pengajuan",
    ]
    ws.append(headers)
    _style_header(ws, 1, len(headers), "Pengajuan")

    jenis_labels = {
        "cuti": "Cuti", "izin": "Izin", "sakit": "Sakit", "dinas_luar_kota": "Dinas Luar Kota",
    }
    status_labels = {"pending": "Menunggu", "disetujui": "Disetujui", "ditolak": "Ditolak"}
    role_labels = {
        "admin": "Administrator", "pegawai": "Pegawai", "magang": "Magang",
        "satpam": "Satpam", "supir": "Supir", "office_boy": "Office Boy",
    }

    for i, (leave, user) in enumerate(rows, 1):
        jumlah_hari = (leave.tanggal_selesai - leave.tanggal_mulai).days + 1
        ws.append([
            i,
            user.nama_lengkap,
            user.nik,
            role_labels.get(user.role.value, user.role.value),
            jenis_labels.get(leave.jenis.value, leave.jenis.value),
            _fmt_dt(leave.tanggal_mulai),
            _fmt_dt(leave.tanggal_selesai),
            jumlah_hari,
            leave.alasan,
            status_labels.get(leave.status.value, leave.status.value),
            leave.catatan_admin or "-",
            _fmt_dt(leave.created_at),
        ])

    _auto_width(ws)

    buf = io.BytesIO()
    wb.save(buf)
    buf.seek(0)

    filename = f"data_pengajuan_{date.today().strftime('%Y%m%d')}.xlsx"
    return StreamingResponse(
        buf,
        media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        headers={"Content-Disposition": f"attachment; filename={filename}"},
    )
