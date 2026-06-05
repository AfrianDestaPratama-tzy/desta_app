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
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      jenis: json['jenis']?.toString() ?? '',
      tanggalMulai: _parseDate(json['tanggal_mulai']),
      tanggalSelesai: _parseDate(json['tanggal_selesai']),
      alasan: json['alasan']?.toString() ?? '',
      lampiranUrl: json['lampiran_url']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      catatanAdmin: json['catatan_admin']?.toString(),
      approvedBy: json['approved_by']?.toString(),
      approvedAt: json['approved_at'] != null
          ? _parseDatetime(json['approved_at'])
          : null,
      createdAt: _parseDatetime(json['created_at']),
    );
  }

  static DateTime _parseDate(dynamic val) {
    if (val == null) return DateTime.now();
    try { return DateTime.parse(val.toString()); } catch (_) { return DateTime.now(); }
  }

  static DateTime _parseDatetime(dynamic val) {
    if (val == null) return DateTime.now();
    try { return DateTime.parse(val.toString()).toLocal(); } catch (_) { return DateTime.now(); }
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
