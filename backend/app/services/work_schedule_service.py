# app/services/work_schedule_service.py
# Aturan jam kerja dan deteksi keterlambatan

from datetime import datetime, time
import pytz

WIB = pytz.timezone("Asia/Jakarta")

# Jam masuk standar: 07:30 WIB
JAM_MASUK = time(7, 30)

# Jam pulang per hari (0=Senin, 4=Jumat)
JAM_PULANG = {
    0: time(16, 30),  # Senin
    1: time(16, 30),  # Selasa
    2: time(16, 30),  # Rabu
    3: time(16, 30),  # Kamis
    4: time(17, 0),   # Jumat
    5: None,          # Sabtu — libur
    6: None,          # Minggu — libur
}

# Hari WFA (Work From Anywhere) — geolocation dilewati, wajah tetap wajib
# 2 = Rabu
HARI_WFA = {2}  # weekday: 0=Senin, 1=Selasa, 2=Rabu, 3=Kamis, 4=Jumat


def is_hari_wfa(dt: datetime) -> bool:
    """Cek apakah hari ini adalah hari WFA (geolocation tidak diwajibkan)."""
    return dt.weekday() in HARI_WFA


def is_hari_kerja(dt: datetime) -> bool:
    """Cek apakah hari tersebut adalah hari kerja."""
    return dt.weekday() in (0, 1, 2, 3, 4)


def is_terlambat(check_in: datetime) -> bool:
    """
    Cek apakah check-in melebihi jam 07:30 WIB.
    check_in harus berupa datetime aware (WIB).
    """
    if not is_hari_kerja(check_in):
        return False
    waktu_masuk = check_in.time().replace(second=0, microsecond=0)
    return waktu_masuk > JAM_MASUK


def hitung_keterlambatan_menit(check_in: datetime) -> int:
    """Hitung berapa menit terlambat dari jam 07:30."""
    if not is_terlambat(check_in):
        return 0
    batas = datetime(
        check_in.year, check_in.month, check_in.day,
        JAM_MASUK.hour, JAM_MASUK.minute,
        tzinfo=check_in.tzinfo,
    )
    return int((check_in - batas).total_seconds() / 60)


def get_jam_pulang(dt: datetime) -> time | None:
    """Ambil jam pulang sesuai hari."""
    return JAM_PULANG.get(dt.weekday())


def format_jam_masuk() -> str:
    return f"{JAM_MASUK.hour:02d}:{JAM_MASUK.minute:02d}"
