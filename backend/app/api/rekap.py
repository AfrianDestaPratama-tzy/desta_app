# app/api/rekap.py
# Rekap kehadiran bulanan

from datetime import datetime, date
from calendar import monthrange

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.db.database import SessionLocal
from app.models.attendance import Attendance, AttendanceStatus
from app.models.leave_request import LeaveRequest, LeaveStatus
from app.models.user import User
from app.services.jwt_service import get_current_user
from app.services.role_guard import admin_only
from app.core.timezone import WIB

router = APIRouter()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def _hitung_hari_kerja(tahun: int, bulan: int) -> int:
    """Hitung jumlah hari kerja (Senin-Jumat) dalam sebulan."""
    total = 0
    _, jumlah_hari = monthrange(tahun, bulan)
    for hari in range(1, jumlah_hari + 1):
        if date(tahun, bulan, hari).weekday() < 5:
            total += 1
    return total


@router.get("/bulanan")
def rekap_bulanan(
    bulan: int = Query(..., ge=1, le=12),
    tahun: int = Query(..., ge=2020),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Rekap kehadiran bulanan user sendiri."""
    return _hitung_rekap(current_user.id, bulan, tahun, db)


@router.get("/bulanan/admin")
def rekap_bulanan_admin(
    bulan: int = Query(..., ge=1, le=12),
    tahun: int = Query(..., ge=2020),
    user_id: str = Query(None),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Rekap kehadiran bulanan — admin bisa lihat semua user."""
    admin_only(current_user)

    if user_id:
        return _hitung_rekap(user_id, bulan, tahun, db)

    # Semua user aktif (exclude admin — admin tidak presensi)
    users = db.query(User).filter(User.is_active == "1", User.role != "admin").all()
    return [
        {
            "user": {
                "id": u.id,
                "nama": u.nama_lengkap,
                "role": u.role.value,
            },
            **_hitung_rekap(u.id, bulan, tahun, db),
        }
        for u in users
    ]


@router.get("/keterlambatan")
def laporan_keterlambatan(
    bulan: int = Query(..., ge=1, le=12),
    tahun: int = Query(..., ge=2020),
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Laporan keterlambatan semua user — admin only."""
    admin_only(current_user)

    from datetime import datetime
    from calendar import monthrange

    awal = datetime(tahun, bulan, 1)
    _, last_day = monthrange(tahun, bulan)
    akhir = datetime(tahun, bulan, last_day, 23, 59, 59)

    # Ambil semua attendance terlambat bulan ini (exclude admin)
    records = (
        db.query(Attendance, User)
        .join(User, Attendance.user_id == User.id)
        .filter(
            Attendance.status == AttendanceStatus.terlambat,
            Attendance.check_in >= awal,
            Attendance.check_in <= akhir,
            User.is_active == "1",
            User.role != "admin",
        )
        .order_by(Attendance.check_in.desc())
        .all()
    )

    # Hitung per user
    per_user: dict = {}
    for att, user in records:
        uid = user.id
        if uid not in per_user:
            per_user[uid] = {
                "user_id": uid,
                "nama": user.nama_lengkap,
                "role": user.role.value,
                "total_terlambat": 0,
                "detail": [],
            }
        per_user[uid]["total_terlambat"] += 1

        # Hitung menit terlambat dari keterangan
        menit = 0
        if att.keterangan:
            import re
            m = re.search(r"Terlambat (\d+) menit", att.keterangan)
            if m:
                menit = int(m.group(1))

        per_user[uid]["detail"].append({
            "tanggal": att.check_in.strftime("%Y-%m-%d") if att.check_in else None,
            "jam_masuk": att.check_in.strftime("%H:%M") if att.check_in else None,
            "menit_terlambat": menit,
            "keterangan": att.keterangan,
        })

    # Urutkan dari yang paling sering terlambat
    result = sorted(per_user.values(), key=lambda x: x["total_terlambat"], reverse=True)
    return {
        "bulan": bulan,
        "tahun": tahun,
        "total_kejadian": len(records),
        "data": result,
    }


def _hitung_rekap(user_id: str, bulan: int, tahun: int, db: Session) -> dict:
    awal = datetime(tahun, bulan, 1)
    _, last_day = monthrange(tahun, bulan)
    akhir = datetime(tahun, bulan, last_day, 23, 59, 59)

    # Ambil semua attendance bulan ini
    records = db.query(Attendance).filter(
        Attendance.user_id == user_id,
        Attendance.check_in >= awal,
        Attendance.check_in <= akhir,
    ).all()

    hadir = sum(1 for r in records if r.status == AttendanceStatus.hadir)
    terlambat = sum(1 for r in records if r.status == AttendanceStatus.terlambat)
    pulang_awal = sum(1 for r in records if r.status == AttendanceStatus.pulang_awal)
    total_hadir = hadir + terlambat + pulang_awal

    # Ambil pengajuan yang disetujui bulan ini
    cuti_izin = db.query(LeaveRequest).filter(
        LeaveRequest.user_id == user_id,
        LeaveRequest.status == LeaveStatus.disetujui,
        LeaveRequest.tanggal_mulai >= awal.date(),
        LeaveRequest.tanggal_selesai <= akhir.date(),
    ).all()

    total_cuti = sum(
        (r.tanggal_selesai - r.tanggal_mulai).days + 1 for r in cuti_izin
        if r.jenis.value == "cuti"
    )
    total_izin = sum(
        (r.tanggal_selesai - r.tanggal_mulai).days + 1 for r in cuti_izin
        if r.jenis.value == "izin"
    )
    total_sakit = sum(
        (r.tanggal_selesai - r.tanggal_mulai).days + 1 for r in cuti_izin
        if r.jenis.value == "sakit"
    )
    total_dinas = sum(
        (r.tanggal_selesai - r.tanggal_mulai).days + 1 for r in cuti_izin
        if r.jenis.value == "dinas_luar_kota"
    )

    hari_kerja = _hitung_hari_kerja(tahun, bulan)
    tidak_hadir = max(0, hari_kerja - total_hadir - total_cuti - total_izin - total_sakit - total_dinas)

    # Rata-rata jam kerja
    durasi_list = []
    for r in records:
        if r.check_in and r.check_out:
            menit = int((r.check_out - r.check_in).total_seconds() / 60)
            durasi_list.append(menit)

    rata_menit = int(sum(durasi_list) / len(durasi_list)) if durasi_list else 0

    # Detail per hari — termasuk hari cuti/izin yang disetujui
    detail = []
    for r in records:
        detail.append({
            "tanggal": r.check_in.strftime("%Y-%m-%d") if r.check_in else None,
            "check_in": r.check_in.strftime("%H:%M") if r.check_in else None,
            "check_out": r.check_out.strftime("%H:%M") if r.check_out else None,
            "status": r.status.value,
            "keterangan": r.keterangan,
        })

    # Tambahkan hari cuti/izin/sakit yang disetujui ke detail
    from datetime import timedelta
    jenis_labels = {
        "cuti": "Cuti", "izin": "Izin",
        "sakit": "Sakit", "dinas_luar_kota": "Dinas Luar Kota",
    }
    tanggal_hadir = {d["tanggal"] for d in detail if d["tanggal"]}
    for leave in cuti_izin:
        delta = (leave.tanggal_selesai - leave.tanggal_mulai).days + 1
        for i in range(delta):
            tgl = leave.tanggal_mulai + timedelta(days=i)
            tgl_str = tgl.strftime("%Y-%m-%d")
            # Hanya tambahkan jika belum ada record presensi di hari itu
            if tgl_str not in tanggal_hadir:
                detail.append({
                    "tanggal": tgl_str,
                    "check_in": None,
                    "check_out": None,
                    "status": leave.jenis.value,
                    "keterangan": f"{jenis_labels.get(leave.jenis.value, leave.jenis.value)} (disetujui)",
                })

    return {
        "bulan": bulan,
        "tahun": tahun,
        "hari_kerja": hari_kerja,
        "ringkasan": {
            "hadir": hadir,
            "terlambat": terlambat,
            "pulang_awal": pulang_awal,
            "total_hadir": total_hadir,
            "tidak_hadir": tidak_hadir,
            "cuti": total_cuti,
            "izin": total_izin,
            "sakit": total_sakit,
            "dinas_luar_kota": total_dinas,
        },
        "rata_jam_kerja": f"{rata_menit // 60}j {rata_menit % 60}m" if rata_menit else "-",
        "persentase_kehadiran": round(total_hadir / hari_kerja * 100, 1) if hari_kerja > 0 else 0,
        "detail": sorted(detail, key=lambda x: x["tanggal"] or ""),
    }
