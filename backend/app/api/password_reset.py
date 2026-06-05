# app/api/password_reset.py
# Reset password via email menggunakan Resend

import secrets
from datetime import datetime, timedelta

from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.responses import HTMLResponse
from pydantic import BaseModel, EmailStr
from sqlalchemy.orm import Session

from app.db.database import SessionLocal
from app.models.user import User
from app.models.password_reset import PasswordReset
from app.services.auth_service import hash_password
from app.services.email_service import send_reset_password_email
from app.core.config import BACKEND_URL
from app.core.timezone import now_wib

router = APIRouter()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


class ForgotPasswordRequest(BaseModel):
    email: EmailStr


class ResetPasswordRequest(BaseModel):
    token: str
    new_password: str


# ── POST /auth/forgot-password ────────────────────────────────────────────────
@router.post("/forgot-password")
def forgot_password(
    data: ForgotPasswordRequest,
    db: Session = Depends(get_db),
):
    """
    Kirim link reset password ke email user.
    Selalu kembalikan 200 agar tidak bocorkan info akun.
    """
    user = db.query(User).filter(User.email == data.email.lower()).first()
    if not user:
        # Coba case-insensitive
        from sqlalchemy import func
        user = db.query(User).filter(
            func.lower(User.email) == data.email.lower()
        ).first()

    if user and user.is_active == "1":
        # Hapus token lama yang belum dipakai
        db.query(PasswordReset).filter(
            PasswordReset.user_id == user.id,
            PasswordReset.is_used == False,
        ).delete()

        # Buat token baru (64 karakter hex = 32 bytes)
        token = secrets.token_hex(32)
        expires_at = now_wib() + timedelta(minutes=30)

        reset = PasswordReset(
            user_id=user.id,
            token=token,
            is_used=False,
            expires_at=expires_at,
        )
        db.add(reset)
        db.commit()

        # Kirim email
        reset_link = f"{BACKEND_URL}/auth/reset-password-page?token={token}"
        print(f"[RESET] Mengirim email ke {user.email}, link: {reset_link[:50]}...")
        result = send_reset_password_email(
            to_email=user.email,
            nama=user.nama_lengkap,
            reset_link=reset_link,
        )
        print(f"[RESET] Hasil kirim: {'OK' if result else 'GAGAL'}")

    # Selalu kembalikan pesan yang sama (security: jangan bocorkan apakah email terdaftar)
    return {
        "message": "Jika email terdaftar, link reset password telah dikirim. Periksa inbox Anda."
    }


# ── GET /auth/reset-password-page ────────────────────────────────────────────
@router.get("/reset-password-page", response_class=HTMLResponse)
def reset_password_page(token: str, db: Session = Depends(get_db)):
    """Halaman web untuk isi password baru."""

    # Validasi token
    reset = db.query(PasswordReset).filter(
        PasswordReset.token == token,
        PasswordReset.is_used == False,
    ).first()

    now = now_wib()

    if not reset:
        return _html_error("Link tidak valid atau sudah digunakan.")

    # Cek expired — bandingkan naive datetime
    expires_naive = reset.expires_at.replace(tzinfo=None) if reset.expires_at.tzinfo else reset.expires_at
    now_naive = now.replace(tzinfo=None)
    if now_naive > expires_naive:
        return _html_error("Link sudah kadaluarsa. Silakan minta link baru.")

    return _html_form(token)


# ── POST /auth/reset-password ─────────────────────────────────────────────────
@router.post("/reset-password")
def reset_password(
    data: ResetPasswordRequest,
    db: Session = Depends(get_db),
):
    """Proses reset password dengan token."""

    reset = db.query(PasswordReset).filter(
        PasswordReset.token == data.token,
        PasswordReset.is_used == False,
    ).first()

    if not reset:
        raise HTTPException(status_code=400, detail="Token tidak valid atau sudah digunakan.")

    now = now_wib()
    expires_naive = reset.expires_at.replace(tzinfo=None) if reset.expires_at.tzinfo else reset.expires_at
    now_naive = now.replace(tzinfo=None)
    if now_naive > expires_naive:
        raise HTTPException(status_code=400, detail="Token sudah kadaluarsa.")

    # Validasi password baru
    pw = data.new_password
    if len(pw) < 8:
        raise HTTPException(status_code=422, detail="Password minimal 8 karakter.")
    if not any(c.isupper() for c in pw):
        raise HTTPException(status_code=422, detail="Password harus mengandung huruf kapital.")
    if not any(c.isdigit() for c in pw):
        raise HTTPException(status_code=422, detail="Password harus mengandung angka.")

    # Update password user
    user = db.query(User).filter(User.id == reset.user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User tidak ditemukan.")

    user.password_hash = hash_password(pw)
    reset.is_used = True
    db.commit()

    return {"message": "Password berhasil direset. Silakan login dengan password baru."}


# ── HTML helpers ──────────────────────────────────────────────────────────────
def _html_form(token: str) -> str:
    return f"""<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Reset Password — DESTA</title>
  <style>
    * {{ box-sizing: border-box; margin: 0; padding: 0; }}
    body {{ background: #F3F4F6; font-family: 'Segoe UI', Arial, sans-serif;
           min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 20px; }}
    .card {{ background: #fff; border-radius: 16px; padding: 40px 36px;
             max-width: 420px; width: 100%; box-shadow: 0 8px 32px rgba(0,0,0,0.1); }}
    .logo {{ text-align: center; margin-bottom: 28px; }}
    .logo h1 {{ font-size: 28px; font-weight: 800; color: #1E3A5F; letter-spacing: -0.5px; }}
    .logo p {{ font-size: 12px; color: #9CA3AF; margin-top: 4px; }}
    h2 {{ font-size: 20px; font-weight: 700; color: #1E3A5F; margin-bottom: 8px; }}
    .subtitle {{ font-size: 14px; color: #6B7280; margin-bottom: 28px; line-height: 1.5; }}
    label {{ display: block; font-size: 13px; font-weight: 600; color: #374151; margin-bottom: 6px; }}
    .input-wrap {{ position: relative; margin-bottom: 16px; }}
    input[type=password] {{ width: 100%; padding: 13px 44px 13px 14px; border: 1.5px solid #E5E7EB;
                            border-radius: 10px; font-size: 14px; color: #111827; outline: none;
                            transition: border-color 0.15s; }}
    input[type=password]:focus {{ border-color: #1E3A5F; }}
    .toggle-pw {{ position: absolute; right: 12px; top: 50%; transform: translateY(-50%);
                  cursor: pointer; color: #9CA3AF; font-size: 18px; user-select: none; }}
    .hints {{ background: #F9FAFB; border-radius: 8px; padding: 12px 14px; margin-bottom: 20px; }}
    .hint {{ font-size: 12px; color: #6B7280; margin-bottom: 4px; display: flex; align-items: center; gap: 6px; }}
    .hint.ok {{ color: #16A34A; }}
    button {{ width: 100%; padding: 14px; background: #1E3A5F; color: #fff; border: none;
              border-radius: 10px; font-size: 15px; font-weight: 700; cursor: pointer;
              transition: background 0.15s; }}
    button:hover {{ background: #2D5A8E; }}
    button:disabled {{ background: #9CA3AF; cursor: not-allowed; }}
    .msg {{ margin-top: 16px; padding: 12px 14px; border-radius: 8px; font-size: 13px;
            display: none; text-align: center; }}
    .msg.success {{ background: #DCFCE7; color: #166534; display: block; }}
    .msg.error {{ background: #FEE2E2; color: #991B1B; display: block; }}
  </style>
</head>
<body>
  <div class="card">
    <div class="logo">
      <h1>DESTA</h1>
      <p>Data Elektronik Sistem Terpadu Absensi</p>
    </div>
    <h2>Buat Password Baru</h2>
    <p class="subtitle">Masukkan password baru untuk akun Anda. Pastikan mudah diingat namun sulit ditebak.</p>

    <form id="form">
      <label>Password Baru</label>
      <div class="input-wrap">
        <input type="password" id="pw1" placeholder="Min 8 karakter" oninput="checkHints()" required>
        <span class="toggle-pw" onclick="togglePw('pw1', this)">👁</span>
      </div>

      <label>Konfirmasi Password</label>
      <div class="input-wrap">
        <input type="password" id="pw2" placeholder="Ulangi password" oninput="checkHints()" required>
        <span class="toggle-pw" onclick="togglePw('pw2', this)">👁</span>
      </div>

      <div class="hints">
        <div class="hint" id="h1">○ Minimal 8 karakter</div>
        <div class="hint" id="h2">○ Ada huruf kapital (A-Z)</div>
        <div class="hint" id="h3">○ Ada angka (0-9)</div>
        <div class="hint" id="h4">○ Password cocok</div>
      </div>

      <button type="submit" id="btn" disabled>Simpan Password Baru</button>
    </form>

    <div class="msg" id="msg"></div>
  </div>

  <script>
    const TOKEN = "{token}";

    function togglePw(id, el) {{
      const inp = document.getElementById(id);
      inp.type = inp.type === 'password' ? 'text' : 'password';
      el.textContent = inp.type === 'password' ? '👁' : '🙈';
    }}

    function checkHints() {{
      const pw = document.getElementById('pw1').value;
      const pw2 = document.getElementById('pw2').value;
      const h = (id, ok) => {{
        const el = document.getElementById(id);
        el.className = 'hint' + (ok ? ' ok' : '');
        el.textContent = (ok ? '✓ ' : '○ ') + el.textContent.replace(/^[✓○] /, '');
      }};
      h('h1', pw.length >= 8);
      h('h2', /[A-Z]/.test(pw));
      h('h3', /[0-9]/.test(pw));
      h('h4', pw === pw2 && pw.length > 0);
      document.getElementById('btn').disabled = !(pw.length >= 8 && /[A-Z]/.test(pw) && /[0-9]/.test(pw) && pw === pw2);
    }}

    document.getElementById('form').addEventListener('submit', async (e) => {{
      e.preventDefault();
      const btn = document.getElementById('btn');
      const msg = document.getElementById('msg');
      btn.disabled = true;
      btn.textContent = 'Menyimpan...';
      msg.className = 'msg';

      try {{
        const res = await fetch('/auth/reset-password', {{
          method: 'POST',
          headers: {{'Content-Type': 'application/json'}},
          body: JSON.stringify({{ token: TOKEN, new_password: document.getElementById('pw1').value }})
        }});
        const data = await res.json();
        if (res.ok) {{
          msg.className = 'msg success';
          msg.textContent = '✓ ' + data.message;
          document.getElementById('form').style.display = 'none';
        }} else {{
          msg.className = 'msg error';
          msg.textContent = '✗ ' + (data.detail || 'Terjadi kesalahan.');
          btn.disabled = false;
          btn.textContent = 'Simpan Password Baru';
        }}
      }} catch (err) {{
        msg.className = 'msg error';
        msg.textContent = '✗ Tidak dapat terhubung ke server.';
        btn.disabled = false;
        btn.textContent = 'Simpan Password Baru';
      }}
    }});
  </script>
</body>
</html>"""


def _html_error(message: str) -> str:
    return f"""<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Link Tidak Valid — DESTA</title>
  <style>
    body {{ background:#F3F4F6; font-family:'Segoe UI',Arial,sans-serif;
           min-height:100vh; display:flex; align-items:center; justify-content:center; padding:20px; }}
    .card {{ background:#fff; border-radius:16px; padding:40px 36px; max-width:400px; width:100%;
             box-shadow:0 8px 32px rgba(0,0,0,0.1); text-align:center; }}
    .icon {{ font-size:48px; margin-bottom:16px; }}
    h2 {{ font-size:20px; font-weight:700; color:#991B1B; margin-bottom:8px; }}
    p {{ font-size:14px; color:#6B7280; line-height:1.6; }}
  </style>
</head>
<body>
  <div class="card">
    <div class="icon">⚠️</div>
    <h2>Link Tidak Valid</h2>
    <p>{message}</p>
    <p style="margin-top:16px;">Silakan buka aplikasi DESTA dan minta link reset password baru.</p>
  </div>
</body>
</html>"""
