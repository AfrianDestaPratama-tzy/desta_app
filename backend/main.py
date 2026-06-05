# main.py

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
import os

from app.api import auth, admin, face, attedance
from app.api import shift, leave, office, export, rekap
from app.api import password_reset

app = FastAPI(
    title="Sistem Absensi API",
    version="1.0.0",
    description="API absensi dengan face recognition dan geofencing",
)

# CORS
_env = os.getenv("ENVIRONMENT", "development")

if _env == "production":
    _origins = os.getenv("ALLOWED_ORIGINS", "").split(",")
else:
    # Development: izinkan semua localhost (Flutter Web pakai port random)
    _origins = ["*"]

app.add_middleware(
    CORSMiddleware,
    allow_origins=_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router, prefix="/auth", tags=["Auth"])
app.include_router(password_reset.router, prefix="/auth", tags=["Auth"])
app.include_router(admin.router, prefix="/admin", tags=["Admin"])
app.include_router(face.router, prefix="/face", tags=["Face"])
app.include_router(attedance.router, prefix="/attendance", tags=["Attendance"])
app.include_router(shift.router, prefix="/shifts", tags=["Shift"])
app.include_router(leave.router, prefix="/leave", tags=["Leave"])
app.include_router(office.router, prefix="/office", tags=["Office"])
app.include_router(export.router, prefix="/export", tags=["Export"])
app.include_router(rekap.router, prefix="/rekap", tags=["Rekap"])


@app.get("/", tags=["Health"])
def root():
    return {"status": "ok", "message": "Sistem Absensi API berjalan"}
