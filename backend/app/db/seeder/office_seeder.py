# app/db/seeder/office_seeder.py
# Jalankan: python -m app.db.seeder.office_seeder

from app.db.database import SessionLocal
from app.models.office import Office


def seed_office():
    db = SessionLocal()
    try:
        existing = db.query(Office).first()
        if existing:
            print(f"Seeder office sudah ada: '{existing.name}' — skip.")
            return

        # Ganti koordinat ini sesuai lokasi kantor Anda
        office = Office(
            name="Kantor Pusat",
            latitude=-6.208763,   # contoh: Jakarta
            longitude=106.845599,
            radius=100,           # 100 meter
        )
        db.add(office)
        db.commit()
        print(f"Seeder office berhasil: '{office.name}' ({office.latitude}, {office.longitude}) radius {office.radius}m")
    finally:
        db.close()


if __name__ == "__main__":
    seed_office()
