# Sistem Absensi - Production Ready

## 🎯 Fitur Utama

### 1. **Role Management**
Sistem mendukung 6 role dengan enum yang proper:
- `admin` - Administrator sistem
- `pegawai` - Pegawai tetap
- `magang` - Pegawai magang
- `satpam` - Tenaga Alih Daya (TAD) - Security
- `supir` - Tenaga Alih Daya (TAD) - Driver
- `office_boy` - Tenaga Alih Daya (TAD) - Office Boy

### 2. **Shift Management (Khusus Satpam)**
- Setiap satpam memiliki shift dengan durasi 8 jam
- 3 shift default:
  - **Shift Pagi**: 06:00 - 14:00
  - **Shift Siang**: 14:00 - 22:00
  - **Shift Malam**: 22:00 - 06:00
- Admin dapat menugaskan shift ke satpam per tanggal
- Satpam dapat melihat jadwal shift mereka

### 3. **Presensi Kehadiran & Kepulangan**
**Semua role wajib melakukan:**
- ✅ Check-in (presensi masuk)
- ✅ Check-out (presensi pulang)

**Validasi:**
- Face recognition (wajah harus cocok dengan data enrollment)
- Geofencing (lokasi harus dalam radius kantor)
- Satpam harus memiliki jadwal shift untuk hari tersebut

### 4. **Pengajuan Cuti/Izin**
**Semua role dapat mengajukan:**
- 🏖️ Cuti
- 📝 Izin
- 🏥 Sakit (dengan lampiran surat dokter)
- ✈️ Dinas luar kota

**Fitur:**
- Upload lampiran (JPG, PNG, PDF, max 5MB)
- Status: pending → disetujui/ditolak
- Admin dapat review dan memberikan catatan
- User dapat melihat riwayat pengajuan mereka

### 5. **Riwayat Kehadiran**
**Semua role dapat melihat:**
- Tanggal/waktu check-in dan check-out
- Status kehadiran (hadir, terlambat, pulang_awal, tidak_hadir)
- Lokasi presensi (latitude/longitude)
- Keterangan tambahan

**Filter:**
- Rentang tanggal
- Status kehadiran
- Pagination (default 20 per halaman)

**Admin dapat melihat:**
- Riwayat kehadiran semua user
- Filter berdasarkan user tertentu

---

## 🔒 Validasi Production-Ready

### User Schema
- ✅ Nama lengkap: min 3 karakter, tidak boleh angka saja
- ✅ Email: validasi format email
- ✅ No HP: format Indonesia (+62 atau 08)
- ✅ NIK: 16 digit angka
- ✅ Password: min 8 karakter, harus ada huruf kapital dan angka

### Leave Request
- ✅ Alasan: min 10 karakter, max 1000
- ✅ Tanggal selesai tidak boleh sebelum tanggal mulai
- ✅ Durasi maksimal 30 hari
- ✅ Catatan admin wajib jika ditolak

### Attendance
- ✅ Tidak bisa check-in 2x di hari yang sama
- ✅ Harus check-in dulu sebelum check-out
- ✅ Validasi wajah dan lokasi

### Security
- ✅ Password di-hash dengan bcrypt
- ✅ JWT token dengan expiry 8 jam
- ✅ Akun tidak aktif tidak bisa login
- ✅ Soft delete untuk user (is_active flag)

---

## 📊 Database Schema

### Tables
1. **users** - Data user dengan role
2. **shifts** - Master shift (pagi/siang/malam)
3. **user_shifts** - Penugasan shift ke satpam per tanggal
4. **offices** - Data kantor dengan geofencing
5. **face_encodings** - Encoding wajah user (max 5 per user)
6. **attendance** - Record presensi masuk & pulang
7. **attendance_logs** - Audit trail semua attempt presensi
8. **leave_requests** - Pengajuan cuti/izin/sakit/dinas

### Indexes (untuk performa)
- `idx_attendance_user_date` - Query riwayat kehadiran
- `idx_user_shifts_user_date` - Query jadwal shift
- `idx_leave_user_status` - Query pengajuan cuti

---

## 🚀 Setup & Migration

### 1. Install Dependencies
```bash
cd backend
pip install -r requirements.txt
```

### 2. Setup Database
```bash
# Buat database
mysql -u root -p
CREATE DATABASE absensi_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
EXIT;

# Jalankan migration
alembic upgrade head
```

### 3. Seed Data
```bash
python -m app.db.seeder.user_seeder
```

**Default Users:**
| Email | Password | Role |
|-------|----------|------|
| admin@mail.com | Admin123 | admin |
| pegawai@mail.com | Pegawai123 | pegawai |
| magang@mail.com | Magang123 | magang |
| satpam@mail.com | Satpam123 | satpam |
| supir@mail.com | Supir1234 | supir |
| ob@mail.com | OfficeBoy1 | office_boy |

**Default Shifts:**
- Shift Pagi (06:00-14:00)
- Shift Siang (14:00-22:00)
- Shift Malam (22:00-06:00)

### 4. Run Server
```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

API akan berjalan di: `http://localhost:8000`
Dokumentasi: `http://localhost:8000/docs`

---

## 📡 API Endpoints

### Auth
- `POST /auth/login` - Login user

### Admin (Admin Only)
- `POST /admin/users` - Buat user baru
- `GET /admin/users` - List semua user
- `GET /admin/users/{id}` - Detail user
- `PATCH /admin/users/{id}` - Update user
- `DELETE /admin/users/{id}` - Nonaktifkan user

### Face (Admin Only)
- `POST /face/enroll` - Enroll wajah user

### Shift
- `POST /shifts/` - Buat shift baru (admin)
- `GET /shifts/` - List semua shift
- `POST /shifts/assign` - Tugaskan shift ke satpam (admin)
- `GET /shifts/my-shift` - Lihat jadwal shift saya (satpam)

### Attendance
- `POST /attendance/checkin` - Check-in (semua role)
- `POST /attendance/checkout` - Check-out (semua role)
- `GET /attendance/history` - Riwayat kehadiran saya
- `GET /attendance/history/admin` - Riwayat semua user (admin)

### Leave
- `POST /leave/` - Buat pengajuan cuti/izin (semua role)
- `GET /leave/my` - Riwayat pengajuan saya
- `GET /leave/` - List semua pengajuan (admin)
- `GET /leave/{id}` - Detail pengajuan
- `PATCH /leave/{id}/review` - Review pengajuan (admin)

---

## 🔐 Authorization

Semua endpoint (kecuali `/auth/login`) membutuhkan JWT token di header:
```
Authorization: Bearer <token>
```

---

## 📝 Catatan Production

### Security Checklist
- [ ] Ganti `SECRET_KEY` di `config.py` dengan nilai random yang kuat
- [ ] Set `allow_origins` di CORS middleware ke domain frontend saja
- [ ] Gunakan HTTPS di production
- [ ] Set environment variables untuk credentials database
- [ ] Enable rate limiting untuk API endpoints
- [ ] Setup logging dan monitoring
- [ ] Backup database secara berkala

### Performance
- Database indexes sudah ditambahkan untuk query yang sering digunakan
- Pagination default 20 items, max 100
- File upload max 5MB

### Monitoring
- Semua attempt presensi dicatat di `attendance_logs`
- Timestamp `created_at` dan `updated_at` di semua tabel utama

---

## 🐛 Troubleshooting

### Error: "User belum enroll wajah"
Admin harus enroll wajah user dulu via `/face/enroll`

### Error: "Tidak ada jadwal shift hari ini"
Admin harus assign shift ke satpam via `/shifts/assign`

### Error: "Diluar area kantor"
Pastikan data office sudah diisi dengan koordinat dan radius yang benar

### Error: "Token tidak valid"
Token expired (8 jam), user harus login ulang

---

## 📞 Support

Untuk pertanyaan atau issue, silakan buat issue di repository atau hubungi tim development.
