# app/services/fcm_service.py
# Kirim push notification via Firebase Cloud Messaging HTTP v1 API
# Menggunakan Service Account (bukan Legacy API yang sudah deprecated)

import os
import json
import httpx
import google.auth
import google.auth.transport.requests
from google.oauth2 import service_account

# Path ke file service account JSON
SERVICE_ACCOUNT_FILE = os.getenv(
    "FIREBASE_SERVICE_ACCOUNT",
    "firebase-service-account.json"
)

# Firebase project ID — ambil dari service account file atau env
FIREBASE_PROJECT_ID = os.getenv("FIREBASE_PROJECT_ID", "")

FCM_URL_TEMPLATE = (
    "https://fcm.googleapis.com/v1/projects/{project_id}/messages:send"
)

SCOPES = ["https://www.googleapis.com/auth/firebase.messaging"]


def _get_access_token() -> str | None:
    """Ambil OAuth2 access token dari service account."""
    try:
        credentials = service_account.Credentials.from_service_account_file(
            SERVICE_ACCOUNT_FILE,
            scopes=SCOPES,
        )
        request = google.auth.transport.requests.Request()
        credentials.refresh(request)
        return credentials.token
    except Exception:
        return None


def _get_project_id() -> str | None:
    """Ambil project ID dari service account file atau env."""
    if FIREBASE_PROJECT_ID:
        return FIREBASE_PROJECT_ID
    try:
        with open(SERVICE_ACCOUNT_FILE) as f:
            data = json.load(f)
            return data.get("project_id")
    except Exception:
        return None


async def send_notification(
    fcm_token: str,
    title: str,
    body: str,
    data: dict | None = None,
) -> bool:
    """
    Kirim push notification ke satu device via FCM HTTP v1.
    Kembalikan True jika berhasil, False jika gagal.
    """
    if not fcm_token:
        return False

    # Cek service account file ada
    if not os.path.exists(SERVICE_ACCOUNT_FILE):
        return False

    access_token = _get_access_token()
    if not access_token:
        return False

    project_id = _get_project_id()
    if not project_id:
        return False

    url = FCM_URL_TEMPLATE.format(project_id=project_id)

    payload = {
        "message": {
            "token": fcm_token,
            "notification": {
                "title": title,
                "body": body,
            },
            "android": {
                "priority": "high",
                "notification": {
                    "sound": "default",
                    "channel_id": "absensi_channel",
                },
            },
            "data": {k: str(v) for k, v in (data or {}).items()},
        }
    }

    headers = {
        "Authorization": f"Bearer {access_token}",
        "Content-Type": "application/json",
    }

    try:
        async with httpx.AsyncClient(timeout=10) as client:
            res = await client.post(url, json=payload, headers=headers)
            return res.status_code == 200
    except Exception:
        return False
