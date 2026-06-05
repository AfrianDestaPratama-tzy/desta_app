with open('app/api/attedance.py', 'r', encoding='utf-8') as f:
    content = f.read()

# 1. Tambah import LeaveRequest
old_import = "from app.models.user_shift import UserShift\nfrom app.models.user import UserRole"
new_import = "from app.models.user_shift import UserShift\nfrom app.models.user import UserRole\nfrom app.models.leave_request import LeaveRequest, LeaveStatus"
content = content.replace(old_import, new_import, 1)

# 2. Tambah helper function sebelum router = APIRouter()
old_router = "router = APIRouter()"
new_helper = '''def _cek_izin_hari_ini(user_id: str, today, db) -> dict | None:
    """Cek apakah user punya cuti/izin/sakit disetujui untuk hari ini."""
    leave = db.query(LeaveRequest).filter(
        LeaveRequest.user_id == user_id,
        LeaveRequest.status == LeaveStatus.disetujui,
        LeaveRequest.tanggal_mulai <= today,
        LeaveRequest.tanggal_selesai >= today,
    ).first()
    if not leave:
        return None
    jenis_labels = {
        "cuti": "Cuti", "izin": "Izin",
        "sakit": "Sakit", "dinas_luar_kota": "Dinas Luar Kota",
    }
    return {
        "id": leave.id,
        "jenis": leave.jenis.value,
        "jenis_label": jenis_labels.get(leave.jenis.value, leave.jenis.value),
        "tanggal_mulai": str(leave.tanggal_mulai),
        "tanggal_selesai": str(leave.tanggal_selesai),
    }


router = APIRouter()'''
content = content.replace(old_router, new_helper, 1)

# 3. Tambah izin_hari_ini ke return status_hari_ini
old_return = '        "wfa_hari_ini": (\n            is_hari_wfa(now)\n            and current_user.role != UserRole.satpam\n        ),\n    }'
new_return = '        "wfa_hari_ini": (\n            is_hari_wfa(now)\n            and current_user.role != UserRole.satpam\n        ),\n        "izin_hari_ini": _cek_izin_hari_ini(current_user.id, today, db),\n    }'
content = content.replace(old_return, new_return, 1)

# 4. Tambah endpoint checkin-izin sebelum checkout
old_checkout = '@router.post("/checkout")'
new_endpoint = '''@router.post("/checkin-izin")
async def checkin_izin(
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Auto check-in untuk user yang punya cuti/izin/sakit disetujui hari ini."""
    today = date.today()

    existing = db.query(Attendance).filter(
        Attendance.user_id == current_user.id,
        Attendance.check_in >= datetime(today.year, today.month, today.day),
    ).first()
    if existing:
        raise HTTPException(status_code=409, detail="Sudah melakukan check-in hari ini")

    izin = _cek_izin_hari_ini(current_user.id, today, db)
    if not izin:
        raise HTTPException(
            status_code=400,
            detail="Tidak ada pengajuan cuti/izin yang disetujui untuk hari ini",
        )

    now = now_wib()
    office = db.query(Office).first()

    attendance = Attendance(
        user_id=current_user.id,
        office_id=office.id if office else None,
        check_in=now,
        checkin_lat=0.0,
        checkin_lon=0.0,
        status=AttendanceStatus.izin,
        keterangan=f"Auto check-in: {izin['jenis_label']} (disetujui)",
    )
    db.add(attendance)
    db.commit()

    return {
        "message": f"Presensi otomatis berhasil — {izin['jenis_label']}",
        "waktu": now.strftime("%Y-%m-%dT%H:%M:%S+07:00"),
        "status": AttendanceStatus.izin.value,
        "jenis_izin": izin["jenis_label"],
    }


@router.post("/checkout")'''
content = content.replace(old_checkout, new_endpoint, 1)

with open('app/api/attedance.py', 'w', encoding='utf-8') as f:
    f.write(content)

checks = ['_cek_izin_hari_ini', 'izin_hari_ini', 'checkin-izin', 'LeaveRequest']
for c in checks:
    print(f"{'OK' if c in content else 'MISSING'}: {c}")
print("SELESAI")
