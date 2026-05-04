class LeaveRequest {
  final String id;
  final String userId;
  final String jenis;
  final DateTime tanggalMulai;
  final DateTime tanggalSelesai;
  final String alasan;
  final String? lampiranUrl;
  final String status;
  final String? catatanAdmin;
  final String? approvedBy;
  final DateTime? approvedAt;
  final DateTime createdAt;

  const LeaveRequest({
    required this.id,
    required this.userId,
    required this.jenis,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    required this.alasan,
    this.lampiranUrl,
    required this.status,
    this.catatanAdmin,
    this.approvedBy,
    this.approvedAt,
    required this.createdAt,
  });

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      jenis: json['jenis'] as String,
      tanggalMulai: DateTime.parse(json['tanggal_mulai'] as String),
      tanggalSelesai: DateTime.parse(json['tanggal_selesai'] as String),
      alasan: json['alasan'] as String,
      lampiranUrl: json['lampiran_url'] as String?,
      status: json['status'] as String,
      catatanAdmin: json['catatan_admin'] as String?,
      approvedBy: json['approved_by'] as String?,
      approvedAt: json['approved_at'] != null
          ? DateTime.parse(json['approved_at'] as String).toLocal()
          : null,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }

  int get jumlahHari =>
      tanggalSelesai.difference(tanggalMulai).inDays + 1;

  String get jenisLabel {
    const labels = {
      'cuti': 'Cuti',
      'izin': 'Izin',
      'sakit': 'Sakit',
      'dinas_luar_kota': 'Dinas Luar Kota',
    };
    return labels[jenis] ?? jenis;
  }

  String get statusLabel {
    const labels = {
      'pending': 'Menunggu',
      'disetujui': 'Disetujui',
      'ditolak': 'Ditolak',
    };
    return labels[status] ?? status;
  }
}
