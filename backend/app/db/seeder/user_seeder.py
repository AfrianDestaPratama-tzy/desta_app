# app/db/seeder/user_seeder.py

from datetime import time
from app.db.database import SessionLocal
from app.models.user import User, UserRole
from app.models.shift import Shift, ShiftName
from app.services.auth_service import hash_password


def seed_users():
    db = SessionLocal()
    try:
        existing = db.query(User).filter(User.email == "admin@mail.com").first()
        if existing:
            print("Seeder user sudah dijalankan, skip.")
            return

        users = [
            User(
                nama_lengkap="Administrator",
                nik="1111111111111111",
                no_hp="081234567890",
                email="admin@mail.com",
                password_hash=hash_password("Admin123"),
                role=UserRole.admin,
            ),
            User(
                nama_lengkap="Budi Santoso",
                nik="2222222222222222",
                no_hp="082345678901",
                email="pegawai@mail.com",
                password_hash=hash_password("Pegawai123"),
                role=UserRole.pegawai,
            ),
            User(
                nama_lengkap="Citra Dewi",
                nik="3333333333333333",
                no_hp="083456789012",
                email="magang@mail.com",
                password_hash=hash_password("Magang123"),
                role=UserRole.magang,
            ),
            User(
                nama_lengkap="Doni Satpam",
                nik="4444444444444444",
                no_hp="084567890123",
                email="satpam@mail.com",
                password_hash=hash_password("Satpam123"),
                role=UserRole.satpam,
            ),
            User(
                nama_lengkap="Eko Supir",
                nik="5555555555555555",
                no_hp="085678901234",
                email="supir@mail.com",
                password_hash=hash_password("Supir1234"),
                role=UserRole.supir,
            ),
            User(
                nama_lengkap="Fajar OB",
                nik="6666666666666666",
                no_hp="086789012345",
                email="ob@mail.com",
                password_hash=hash_password("OfficeBoy1"),
                role=UserRole.office_boy,
            ),
        ]

        db.add_all(users)
        db.commit()
        print(f"Seeder user berhasil: {len(users)} user ditambahkan")
    finally:
        db.close()


def seed_shifts():
    db = SessionLocal()
    try:
        existing = db.query(Shift).first()
        if existing:
            print("Seeder shift sudah dijalankan, skip.")
            return

        shifts = [
            Shift(
                nama="Shift Pagi",
                kode=ShiftName.pagi,
                jam_mulai=time(7, 0),    # 07:00
                jam_selesai=time(15, 0), # 15:00
                durasi_jam="8",
            ),
            Shift(
                nama="Shift Siang",
                kode=ShiftName.siang,
                jam_mulai=time(15, 0),   # 15:00
                jam_selesai=time(23, 0), # 23:00
                durasi_jam="8",
            ),
            Shift(
                nama="Shift Malam",
                kode=ShiftName.malam,
                jam_mulai=time(23, 0),   # 23:00
                jam_selesai=time(7, 0),  # 07:00 (besok)
                durasi_jam="8",
            ),
        ]

        db.add_all(shifts)
        db.commit()
        print(f"Seeder shift berhasil: {len(shifts)} shift ditambahkan")
    finally:
        db.close()


if __name__ == "__main__":
    seed_users()
    seed_shifts()
