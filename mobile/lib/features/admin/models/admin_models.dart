// Models untuk fitur admin

class UserModel {
  final String id;
  final String namaLengkap;
  final String email;
  final String noHp;
  final String nik;
  final String role;
  final String isActive;

  const UserModel({
    required this.id,
    required this.namaLengkap,
    required this.email,
    required this.noHp,
    required this.nik,
    required this.role,
    required this.isActive,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: j['id'] as String,
        namaLengkap: j['nama_lengkap'] as String,
        email: j['email'] as String,
        noHp: j['no_hp'] as String,
        nik: j['nik'] as String,
        role: j['role'] as String,
        isActive: j['is_active'] as String,
      );

  bool get aktif => isActive == '1';

  static const roleLabels = {
    'admin': 'Administrator',
    'pegawai': 'Pegawai',
    'magang': 'Magang',
    'satpam': 'Satpam',
    'supir': 'Supir',
    'office_boy': 'Office Boy',
  };

  String get roleLabel => roleLabels[role] ?? role;
}

class AdminLeaveRequest {
  final String id;
  final String userId;
  final String jenis;
  final DateTime tanggalMulai;
  final DateTime tanggalSelesai;
  final String alasan;
  final String status;
  final String? catatanAdmin;
  final DateTime createdAt;

  // Dari join dengan user (diisi manual)
  String? userName;
  String? userNik;
  String? userRole;

  AdminLeaveRequest({
    required this.id,
    required this.userId,
    required this.jenis,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    required this.alasan,
    required this.status,
    this.catatanAdmin,
    required this.createdAt,
    this.userName,
    this.userNik,
    this.userRole,
  });

  factory AdminLeaveRequest.fromJson(Map<String, dynamic> j) =>
      AdminLeaveRequest(
        id: j['id'] as String,
        userId: j['user_id'] as String,
        jenis: j['jenis'] as String,
        tanggalMulai: DateTime.parse(j['tanggal_mulai'] as String),
        tanggalSelesai: DateTime.parse(j['tanggal_selesai'] as String),
        alasan: j['alasan'] as String,
        status: j['status'] as String,
        catatanAdmin: j['catatan_admin'] as String?,
        createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
      );

  int get jumlahHari => tanggalSelesai.difference(tanggalMulai).inDays + 1;

  static const jenisLabels = {
    'cuti': 'Cuti',
    'izin': 'Izin',
    'sakit': 'Sakit',
    'dinas_luar_kota': 'Dinas Luar Kota',
  };
  static const statusLabels = {
    'pending': 'Menunggu',
    'disetujui': 'Disetujui',
    'ditolak': 'Ditolak',
  };

  String get jenisLabel => jenisLabels[jenis] ?? jenis;
  String get statusLabel => statusLabels[status] ?? status;
}
