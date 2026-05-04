# app/core/timezone.py
# Helper timezone WIB (UTC+7)

from datetime import datetime
import pytz

WIB = pytz.timezone("Asia/Jakarta")


def now_wib() -> datetime:
    """Kembalikan waktu sekarang dalam WIB (aware datetime)."""
    return datetime.now(WIB)


def to_wib(dt: datetime) -> datetime:
    """Konversi datetime UTC ke WIB."""
    if dt.tzinfo is None:
        dt = pytz.utc.localize(dt)
    return dt.astimezone(WIB)
