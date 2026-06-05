import os
from dotenv import load_dotenv

# Load .env jika ada (development)
load_dotenv()

DB_URL = os.getenv(
    "DATABASE_URL",
    "mysql+pymysql://root@localhost/absensi_db"
)

SECRET_KEY = os.getenv(
    "SECRET_KEY",
    "dev-secret-key-ganti-di-production"
)

ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = int(os.getenv("TOKEN_EXPIRE_MINUTES", "480"))

# Resend — layanan email transaksional
RESEND_API_KEY = os.getenv("RESEND_API_KEY", "")
EMAIL_FROM = os.getenv("EMAIL_FROM", "onboarding@resend.dev")
EMAIL_FROM_NAME = os.getenv("EMAIL_FROM_NAME", "DESTA")

# URL backend — dipakai untuk link reset password
BACKEND_URL = os.getenv("BACKEND_URL", "http://192.168.1.33:8000")
