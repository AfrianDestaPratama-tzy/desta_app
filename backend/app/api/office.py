# app/api/office.py
# Manajemen data kantor (admin only untuk write, semua role bisa read)

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.db.database import SessionLocal
from app.models.office import Office
from app.schemas.office_schema import OfficeCreate, OfficeUpdate, OfficeResponse
from app.services.jwt_service import get_current_user
from app.services.role_guard import admin_only

router = APIRouter()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


@router.post("/", response_model=OfficeResponse, status_code=201)
def create_office(
    data: OfficeCreate,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Buat data kantor baru (admin only)."""
    admin_only(current_user)

    office = Office(
        name=data.name,
        latitude=data.latitude,
        longitude=data.longitude,
        radius=data.radius,
    )
    db.add(office)
    db.commit()
    db.refresh(office)
    return office


@router.get("/", response_model=list[OfficeResponse])
def list_offices(
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Lihat semua kantor (semua role)."""
    return db.query(Office).all()


@router.get("/active", response_model=OfficeResponse)
def get_active_office(
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Ambil kantor aktif pertama — dipakai untuk validasi checkin."""
    office = db.query(Office).first()
    if not office:
        raise HTTPException(
            status_code=404,
            detail="Data kantor belum dikonfigurasi. Hubungi admin.",
        )
    return office


@router.patch("/{office_id}", response_model=OfficeResponse)
def update_office(
    office_id: str,
    data: OfficeUpdate,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Update data kantor (admin only)."""
    admin_only(current_user)

    office = db.query(Office).filter(Office.id == office_id).first()
    if not office:
        raise HTTPException(status_code=404, detail="Kantor tidak ditemukan")

    if data.name is not None:
        office.name = data.name
    if data.latitude is not None:
        office.latitude = data.latitude
    if data.longitude is not None:
        office.longitude = data.longitude
    if data.radius is not None:
        office.radius = data.radius

    db.commit()
    db.refresh(office)
    return office


@router.delete("/{office_id}", status_code=204)
def delete_office(
    office_id: str,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Hapus data kantor (admin only)."""
    admin_only(current_user)

    office = db.query(Office).filter(Office.id == office_id).first()
    if not office:
        raise HTTPException(status_code=404, detail="Kantor tidak ditemukan")

    db.delete(office)
    db.commit()
