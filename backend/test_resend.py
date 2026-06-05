import os
from dotenv import load_dotenv
load_dotenv(override=True)

import resend

api_key = os.getenv("RESEND_API_KEY", "")
email_from = os.getenv("EMAIL_FROM", "")

resend.api_key = api_key

output = []
output.append(f"API Key: {api_key[:15]}...")
output.append(f"From: {email_from}")

try:
    result = resend.Emails.send({
        "from": email_from,
        "to": ["afriandesta401@gmail.com"],
        "subject": "Test DESTA Reset Password",
        "html": "<h2>Berhasil!</h2><p>Domain terverifikasi.</p>",
    })
    output.append(f"BERHASIL! ID: {result.get('id')}")
except Exception as e:
    output.append(f"ERROR: {e}")

with open("test_result.txt", "w") as f:
    f.write("\n".join(output))
