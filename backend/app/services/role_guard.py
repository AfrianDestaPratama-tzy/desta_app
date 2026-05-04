# app/services/role_guard.py

from fastapi import HTTPException
from app.models.user import UserRole

# Kelompok TAD (Tenaga Alih Daya)
TAD_ROLES = {UserRole.satpam, UserRole.supir, UserRole.office_boy}

# Semua role yang valid
ALL_ROLES = set(UserRole)


def require_role(user, *allowed_roles: UserRole):
    """Generic role guard — raise 403 jika role user tidak ada di allowed_roles."""
    if user.role not in allowed_roles:
        raise HTTPException(status_code=403, detail="Akses ditolak")


def admin_only(user):
    require_role(user, UserRole.admin)


def is_tad(user) -> bool:
    return user.role in TAD_ROLES


def is_satpam(user) -> bool:
    return user.role == UserRole.satpam


def require_active(user):
    """Pastikan akun user aktif."""
    if user.is_active != "1":
        raise HTTPException(status_code=403, detail="Akun tidak aktif")
