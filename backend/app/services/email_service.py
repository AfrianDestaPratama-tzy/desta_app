# app/services/email_service.py
# Kirim email transaksional via Resend

import resend
from app.core.config import RESEND_API_KEY, EMAIL_FROM, EMAIL_FROM_NAME


def _init_resend():
    if RESEND_API_KEY:
        resend.api_key = RESEND_API_KEY


def send_reset_password_email(
    to_email: str,
    nama: str,
    reset_link: str,
) -> bool:
    """
    Kirim email reset password ke user.
    Kembalikan True jika berhasil.
    """
    _init_resend()

    if not RESEND_API_KEY:
        print("[EMAIL] RESEND_API_KEY belum dikonfigurasi di .env")
        return False

    # Format: "DESTA <noreply@mail.afrizacuy.my.id>"
    from_address = f"{EMAIL_FROM_NAME} <{EMAIL_FROM}>" if EMAIL_FROM_NAME else EMAIL_FROM

    html_body = f"""
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Reset Password DESTA</title>
</head>
<body style="margin:0;padding:0;background:#F3F4F6;font-family:'Segoe UI',Arial,sans-serif;">
  <table width="100%" cellpadding="0" cellspacing="0" style="background:#F3F4F6;padding:40px 0;">
    <tr>
      <td align="center">
        <table width="560" cellpadding="0" cellspacing="0" style="background:#ffffff;border-radius:16px;overflow:hidden;box-shadow:0 4px 24px rgba(0,0,0,0.08);">

          <!-- Header -->
          <tr>
            <td style="background:linear-gradient(135deg,#1E3A5F,#2D5A8E);padding:32px 40px;text-align:center;">
              <div style="font-size:28px;font-weight:800;color:#ffffff;letter-spacing:-0.5px;">DESTA</div>
              <div style="font-size:12px;color:rgba(255,255,255,0.7);margin-top:4px;">Data Elektronik Sistem Terpadu Absensi</div>
            </td>
          </tr>

          <!-- Body -->
          <tr>
            <td style="padding:40px 40px 32px;">
              <p style="margin:0 0 8px;font-size:22px;font-weight:700;color:#1E3A5F;">Reset Password</p>
              <p style="margin:0 0 24px;font-size:15px;color:#6B7280;">Halo, <strong style="color:#1E3A5F;">{nama}</strong></p>

              <p style="margin:0 0 24px;font-size:14px;color:#374151;line-height:1.6;">
                Kami menerima permintaan untuk mereset password akun DESTA Anda.
                Klik tombol di bawah untuk membuat password baru.
              </p>

              <!-- CTA Button -->
              <table width="100%" cellpadding="0" cellspacing="0">
                <tr>
                  <td align="center" style="padding:8px 0 32px;">
                    <a href="{reset_link}"
                       style="display:inline-block;background:#1E3A5F;color:#ffffff;text-decoration:none;
                              font-size:15px;font-weight:700;padding:14px 40px;border-radius:10px;
                              letter-spacing:0.3px;">
                      🔐 Reset Password Sekarang
                    </a>
                  </td>
                </tr>
              </table>

              <!-- Warning box -->
              <table width="100%" cellpadding="0" cellspacing="0">
                <tr>
                  <td style="background:#FFF8E1;border-left:4px solid #F59E0B;border-radius:0 8px 8px 0;padding:14px 16px;">
                    <p style="margin:0;font-size:13px;color:#92400E;line-height:1.5;">
                      ⚠️ <strong>Link ini hanya berlaku selama 30 menit.</strong><br>
                      Jika Anda tidak meminta reset password, abaikan email ini.
                    </p>
                  </td>
                </tr>
              </table>

              <p style="margin:24px 0 0;font-size:12px;color:#9CA3AF;line-height:1.6;">
                Jika tombol tidak berfungsi, salin dan tempel link berikut ke browser:<br>
                <a href="{reset_link}" style="color:#1E3A5F;word-break:break-all;">{reset_link}</a>
              </p>
            </td>
          </tr>

          <!-- Footer -->
          <tr>
            <td style="background:#F9FAFB;padding:20px 40px;border-top:1px solid #E5E7EB;text-align:center;">
              <p style="margin:0;font-size:12px;color:#9CA3AF;">
                © 2026 DESTA — Sistem Absensi BPJS<br>
                Email ini dikirim otomatis, jangan balas email ini.
              </p>
            </td>
          </tr>

        </table>
      </td>
    </tr>
  </table>
</body>
</html>
"""

    try:
        result = resend.Emails.send({
            "from": from_address,
            "to": [to_email],
            "subject": "🔐 Reset Password DESTA",
            "html": html_body,
        })
        print(f"[EMAIL] Berhasil kirim ke {to_email}, id: {result.get('id')}")
        return True
    except Exception as e:
        print(f"[EMAIL] Gagal kirim ke {to_email}: {e}")
        return False
