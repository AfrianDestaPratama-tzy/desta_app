import os
from dotenv import load_dotenv

# Load .env jika ada (development)
load_dotenv()

DB_URL = os.getenv(
    "DATABASE_URL",
    "mysql+pymysql://root@localhost/absensi_db"  # fallback development
)

SECRET_KEY = os.getenv(
    "SECRET_KEY",
    "dev-secret-key-ganti-di-production"  # fallback development
)

ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = int(os.getenv("TOKEN_EXPIRE_MINUTES", "480"))  # 8 jam
