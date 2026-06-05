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

  // Dari join dengan user
  final String? namaLengkap;
  final String? userRole;

  // Legacy fields (tidak dipakai lagi)
  String? userName;
  String? userNik;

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
    this.namaLengkap,
    this.userRole,
    this.userName,
    this.userNik,
  });

  factory AdminLeaveRequest.fromJson(Map<String, dynamic> j) =>
      AdminLeaveRequest(
        id: j['id']?.toString() ?? '',
        userId: j['user_id']?.toString() ?? '',
        jenis: j['jenis']?.toString() ?? '',
        tanggalMulai: _parseDate(j['tanggal_mulai']),
        tanggalSelesai: _parseDate(j['tanggal_selesai']),
        alasan: j['alasan']?.toString() ?? '',
        status: j['status']?.toString() ?? 'pending',
        catatanAdmin: j['catatan_admin']?.toString(),
        createdAt: _parseDatetime(j['created_at']),
        namaLengkap: j['nama_lengkap']?.toString(),
        userRole: j['user_role']?.toString(),
      );

  static DateTime _parseDate(dynamic val) {
    if (val == null) return DateTime.now();
    try {
      return DateTime.parse(val.toString());
    } catch (_) {
      return DateTime.now();
    }
  }

  static DateTime _parseDatetime(dynamic val) {
    if (val == null) return DateTime.now();
    try {
      return DateTime.parse(val.toString()).toLocal();
    } catch (_) {
      return DateTime.now();
    }
  }

  int get jumlahHari => tanggalSelesai.difference(tanggalMulai).inDays + 1;

  // Nama yang ditampilkan — pakai nama_lengkap jika ada, fallback ke userId pendek
  String get displayName => namaLengkap ?? 'User ${userId.substring(0, 8)}...';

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
  static const roleLabels = {
    'admin': 'Admin', 'pegawai': 'Pegawai', 'magang': 'Magang',
    'satpam': 'Satpam', 'supir': 'Supir', 'office_boy': 'Office Boy',
  };

  String get jenisLabel => jenisLabels[jenis] ?? jenis;
  String get statusLabel => statusLabels[status] ?? status;
  String get roleLabel => roleLabels[userRole ?? ''] ?? (userRole ?? '');
}
