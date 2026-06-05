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

import openpyxl
from openpyxl.styles import (
    Font, PatternFill, Alignment, Border, Side, GradientFill
)
from openpyxl.utils import get_column_letter
from openpyxl.worksheet.table import Table, TableStyleInfo


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


# ── Konstanta warna ────────────────────────────────────────────────────────
COLOR_HEADER_BG   = "1E3A5F"   # biru tua DESTA
COLOR_HEADER_FONT = "FFFFFF"   # putih
COLOR_TITLE_BG    = "0A1937"   # biru sangat tua
COLOR_ROW_ALT     = "EEF4FF"   # biru muda untuk baris genap
COLOR_BORDER      = "C5D3E8"   # abu-abu biru
COLOR_GREEN       = "16A34A"
COLOR_RED         = "DC2626"
COLOR_YELLOW      = "D97706"
COLOR_GRAY        = "6B7280"


def _thin_border():
    side = Side(style="thin", color=COLOR_BORDER)
    return Border(left=side, right=side, top=side, bottom=side)


def _make_header_style():
    return {
        "font": Font(bold=True, color=COLOR_HEADER_FONT, size=10, name="Calibri"),
        "fill": PatternFill("solid", fgColor=COLOR_HEADER_BG),
        "alignment": Alignment(horizontal="center", vertical="center", wrap_text=True),
        "border": _thin_border(),
    }


def _make_title_style():
    return {
        "font": Font(bold=True, color=COLOR_HEADER_FONT, size=13, name="Calibri"),
        "fill": PatternFill("solid", fgColor=COLOR_TITLE_BG),
        "alignment": Alignment(horizontal="center", vertical="center"),
    }


def _apply_style(cell, style: dict):
    for attr, val in style.items():
        setattr(cell, attr, val)


def _add_title_row(ws, title: str, col_count: int, row: int = 1):
    """Tambah baris judul yang di-merge."""
    ws.row_dimensions[row].height = 28
    ws.merge_cells(
        start_row=row, start_column=1,
        end_row=row, end_column=col_count
    )
    cell = ws.cell(row=row, column=1, value=title)
    _apply_style(cell, _make_title_style())


def _add_meta_row(ws, text: str, col_count: int, row: int):
    """Baris metadata (tanggal cetak, dll)."""
    ws.row_dimensions[row].height = 16
    ws.merge_cells(
        start_row=row, start_column=1,
        end_row=row, end_column=col_count
    )
    cell = ws.cell(row=row, column=1, value=text)
    cell.font = Font(italic=True, color=COLOR_GRAY, size=9, name="Calibri")
    cell.alignment = Alignment(horizontal="left", vertical="center")


def _add_header_row(ws, headers: list[str], row: int):
    """Tambah baris header dengan style."""
    ws.row_dimensions[row].height = 22
    style = _make_header_style()
    for col, h in enumerate(headers, 1):
        cell = ws.cell(row=row, column=col, value=h)
        _apply_style(cell, style)


def _add_data_rows(ws, data_rows: list[list], start_row: int,
                   status_col: int = None, status_map: dict = None):
    """
    Tambah baris data dengan:
    - Baris bergantian (zebra striping)
    - Border tipis
    - Warna status otomatis
    """
    alt_fill = PatternFill("solid", fgColor=COLOR_ROW_ALT)
    normal_fill = PatternFill("solid", fgColor="FFFFFF")
    border = _thin_border()

    status_colors = {
        "Hadir":        ("E8F5E9", "1B5E20"),
        "Terlambat":    ("FFF8E1", "E65100"),
        "Tidak Hadir":  ("FFEBEE", "B71C1C"),
        "Pulang Awal":  ("FFF3E0", "BF360C"),
        "Disetujui":    ("E8F5E9", "1B5E20"),
        "Menunggu":     ("FFF8E1", "E65100"),
        "Ditolak":      ("FFEBEE", "B71C1C"),
        "Aktif":        ("E8F5E9", "1B5E20"),
        "Nonaktif":     ("FFEBEE", "B71C1C"),
    }

    for r_idx, row_data in enumerate(data_rows):
        excel_row = start_row + r_idx
        ws.row_dimensions[excel_row].height = 18
        is_alt = r_idx % 2 == 1

        for c_idx, value in enumerate(row_data, 1):
            cell = ws.cell(row=excel_row, column=c_idx, value=value)
            cell.border = border
            cell.font = Font(size=10, name="Calibri")

            # Warna baris bergantian
            if is_alt:
                cell.fill = alt_fill
            else:
                cell.fill = normal_fill

            # Alignment: angka rata kanan, teks rata kiri, kolom pertama (No) tengah
            if c_idx == 1:
                cell.alignment = Alignment(horizontal="center", vertical="center")
            elif isinstance(value, (int, float)):
                cell.alignment = Alignment(horizontal="right", vertical="center")
            else:
                cell.alignment = Alignment(
                    horizontal="left", vertical="center", wrap_text=False
                )

            # Warna khusus kolom status
            if status_col and c_idx == status_col and value in status_colors:
                bg, fg = status_colors[value]
                cell.fill = PatternFill("solid", fgColor=bg)
                cell.font = Font(
                    bold=True, color=fg, size=10, name="Calibri"
                )
                cell.alignment = Alignment(horizontal="center", vertical="center")


def _auto_width(ws, min_width: int = 8, max_width: int = 45):
    """Auto-fit lebar kolom berdasarkan konten."""
    for col in ws.columns:
        max_len = 0
        col_letter = get_column_letter(col[0].column)
        for cell in col:
            try:
                if cell.value:
                    # Hitung panjang teks (perkiraan)
                    val_len = len(str(cell.value))
                    max_len = max(max_len, val_len)
            except Exception:
                pass
        width = max(min_width, min(max_len + 3, max_width))
        ws.column_dimensions[col_letter].width = width


def _add_table(ws, ref: str, table_name: str):
    """Tambah Excel Table agar bisa di-filter dan di-sort langsung di Excel."""
    table = Table(displayName=table_name, ref=ref)
    style = TableStyleInfo(
        name="TableStyleMedium2",
        showFirstColumn=False,
        showLastColumn=False,
        showRowStripes=True,
        showColumnStripes=False,
    )
    table.tableStyleInfo = style
    ws.add_table(table)


def _fmt_dt(dt) -> str:
    if dt is None:
        return "-"
    if isinstance(dt, datetime):
        return dt.strftime("%d/%m/%Y %H:%M")
    if isinstance(dt, date):
        return dt.strftime("%d/%m/%Y")
    return str(dt)


def _make_response(wb: openpyxl.Workbook, filename: str) -> StreamingResponse:
    buf = io.BytesIO()
    wb.save(buf)
    buf.seek(0)
    return StreamingResponse(
        buf,
        media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        headers={"Content-Disposition": f"attachment; filename={filename}"},
    )


# ── Export User ────────────────────────────────────────────────────────────
@router.get("/users")
def export_users(
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Export semua data user ke Excel dengan format rapi."""
    admin_only(current_user)

    users = db.query(User).order_by(User.nama_lengkap).all()

    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "Data User"

    headers = [
        "No", "Nama Lengkap", "Email", "No HP", "NIK",
        "Jabatan / Role", "Status Akun", "Tanggal Daftar",
    ]
    col_count = len(headers)

    role_labels = {
        "admin": "Administrator", "pegawai": "Pegawai", "magang": "Magang",
        "satpam": "Satpam", "supir": "Supir", "office_boy": "Office Boy",
    }

    # Baris 1: Judul
    _add_title_row(ws, "DESTA — Laporan Data User", col_count, row=1)
    # Baris 2: Metadata
    _add_meta_row(
        ws,
        f"Dicetak: {datetime.now().strftime('%d/%m/%Y %H:%M')}  |  "
        f"Total: {len(users)} user",
        col_count, row=2,
    )
    # Baris 3: Kosong
    ws.row_dimensions[3].height = 6

    # Baris 4: Header
    _add_header_row(ws, headers, row=4)

    # Baris 5+: Data
    data_rows = []
    for i, u in enumerate(users, 1):
        data_rows.append([
            i,
            u.nama_lengkap,
            u.email,
            u.no_hp,
            u.nik,
            role_labels.get(u.role.value, u.role.value),
            "Aktif" if u.is_active == "1" else "Nonaktif",
            _fmt_dt(u.created_at),
        ])

    _add_data_rows(ws, data_rows, start_row=5, status_col=7)

    # Table + auto width + freeze
    if data_rows:
        last_row = 4 + len(data_rows)
        last_col = get_column_letter(col_count)
        _add_table(ws, f"A4:{last_col}{last_row}", "TabelUser")

    _auto_width(ws)
    ws.freeze_panes = "B5"  # freeze header + kolom No

    filename = f"DESTA_User_{date.today().strftime('%Y%m%d')}.xlsx"
    return _make_response(wb, filename)


# ── Export Kehadiran ───────────────────────────────────────────────────────
@router.get("/attendance")
def export_attendance(
    tanggal_mulai: date = Query(None),
    tanggal_selesai: date = Query(None),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Export data kehadiran ke Excel dengan format rapi."""
    admin_only(current_user)

    query = db.query(Attendance, User).join(User, Attendance.user_id == User.id)

    if tanggal_mulai:
        query = query.filter(
            Attendance.check_in >= datetime(
                tanggal_mulai.year, tanggal_mulai.month, tanggal_mulai.day
            )
        )
    if tanggal_selesai:
        query = query.filter(
            Attendance.check_in < datetime(
                tanggal_selesai.year, tanggal_selesai.month,
                tanggal_selesai.day + 1
            )
        )

    rows = query.order_by(Attendance.check_in.desc()).all()

    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "Kehadiran"

    headers = [
        "No", "Nama Lengkap", "NIK", "Jabatan",
        "Tanggal", "Jam Masuk", "Jam Pulang",
        "Durasi (menit)", "Status", "Keterangan",
    ]
    col_count = len(headers)

    status_labels = {
        "hadir": "Hadir", "terlambat": "Terlambat",
        "pulang_awal": "Pulang Awal", "tidak_hadir": "Tidak Hadir",
    }
    role_labels = {
        "admin": "Administrator", "pegawai": "Pegawai", "magang": "Magang",
        "satpam": "Satpam", "supir": "Supir", "office_boy": "Office Boy",
    }

    # Judul
    periode = ""
    if tanggal_mulai and tanggal_selesai:
        periode = (
            f" | Periode: {tanggal_mulai.strftime('%d/%m/%Y')} "
            f"s/d {tanggal_selesai.strftime('%d/%m/%Y')}"
        )
    elif tanggal_mulai:
        periode = f" | Mulai: {tanggal_mulai.strftime('%d/%m/%Y')}"

    _add_title_row(ws, "DESTA — Laporan Data Kehadiran", col_count, row=1)
    _add_meta_row(
        ws,
        f"Dicetak: {datetime.now().strftime('%d/%m/%Y %H:%M')}"
        f"  |  Total: {len(rows)} record{periode}",
        col_count, row=2,
    )
    ws.row_dimensions[3].height = 6
    _add_header_row(ws, headers, row=4)

    data_rows = []
    for i, (att, user) in enumerate(rows, 1):
        durasi = None
        if att.check_in and att.check_out:
            durasi = int((att.check_out - att.check_in).total_seconds() / 60)

        data_rows.append([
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

    _add_data_rows(ws, data_rows, start_row=5, status_col=9)

    if data_rows:
        last_row = 4 + len(data_rows)
        last_col = get_column_letter(col_count)
        _add_table(ws, f"A4:{last_col}{last_row}", "TabelKehadiran")

    _auto_width(ws)
    ws.freeze_panes = "B5"

    suffix = ""
    if tanggal_mulai and tanggal_selesai:
        suffix = (
            f"_{tanggal_mulai.strftime('%Y%m%d')}"
            f"_sd_{tanggal_selesai.strftime('%Y%m%d')}"
        )
    filename = f"DESTA_Kehadiran{suffix}.xlsx"
    return _make_response(wb, filename)


# ── Export Pengajuan ───────────────────────────────────────────────────────
@router.get("/leave-requests")
def export_leave_requests(
    status: str = Query(None),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Export data pengajuan cuti/izin ke Excel dengan format rapi."""
    admin_only(current_user)

    query = db.query(LeaveRequest, User).join(
        User, LeaveRequest.user_id == User.id
    )
    if status:
        query = query.filter(LeaveRequest.status == status)

    rows = query.order_by(LeaveRequest.created_at.desc()).all()

    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "Pengajuan"

    headers = [
        "No", "Nama Lengkap", "NIK", "Jabatan",
        "Jenis", "Tgl Mulai", "Tgl Selesai", "Jumlah Hari",
        "Alasan", "Status", "Catatan Admin", "Tgl Pengajuan",
    ]
    col_count = len(headers)

    jenis_labels = {
        "cuti": "Cuti", "izin": "Izin",
        "sakit": "Sakit", "dinas_luar_kota": "Dinas Luar Kota",
    }
    status_labels = {
        "pending": "Menunggu", "disetujui": "Disetujui", "ditolak": "Ditolak",
    }
    role_labels = {
        "admin": "Administrator", "pegawai": "Pegawai", "magang": "Magang",
        "satpam": "Satpam", "supir": "Supir", "office_boy": "Office Boy",
    }

    filter_info = f" | Filter: {status_labels.get(status, status)}" if status else ""
    _add_title_row(ws, "DESTA — Laporan Pengajuan Cuti & Izin", col_count, row=1)
    _add_meta_row(
        ws,
        f"Dicetak: {datetime.now().strftime('%d/%m/%Y %H:%M')}"
        f"  |  Total: {len(rows)} pengajuan{filter_info}",
        col_count, row=2,
    )
    ws.row_dimensions[3].height = 6
    _add_header_row(ws, headers, row=4)

    data_rows = []
    for i, (leave, user) in enumerate(rows, 1):
        jumlah_hari = (leave.tanggal_selesai - leave.tanggal_mulai).days + 1
        data_rows.append([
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

    _add_data_rows(ws, data_rows, start_row=5, status_col=10)

    if data_rows:
        last_row = 4 + len(data_rows)
        last_col = get_column_letter(col_count)
        _add_table(ws, f"A4:{last_col}{last_row}", "TabelPengajuan")

    _auto_width(ws)
    ws.freeze_panes = "B5"

    filename = f"DESTA_Pengajuan_{date.today().strftime('%Y%m%d')}.xlsx"
    return _make_response(wb, filename)
