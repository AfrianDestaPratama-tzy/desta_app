class AttendanceRecord {
  final String id;
  final String userId;
  final String? officeId;
  final String? shiftId;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final double? checkinLat;
  final double? checkinLon;
  final double? checkoutLat;
  final double? checkoutLon;
  final String status;
  final String? keterangan;
  final DateTime createdAt;

  const AttendanceRecord({
    required this.id,
    required this.userId,
    this.officeId,
    this.shiftId,
    this.checkIn,
    this.checkOut,
    this.checkinLat,
    this.checkinLon,
    this.checkoutLat,
    this.checkoutLon,
    required this.status,
    this.keterangan,
    required this.createdAt,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      officeId: json['office_id'] as String?,
      shiftId: json['shift_id'] as String?,
      checkIn: json['check_in'] != null
          ? _parseWib(json['check_in'] as String)
          : null,
      checkOut: json['check_out'] != null
          ? _parseWib(json['check_out'] as String)
          : null,
      checkinLat: (json['checkin_lat'] as num?)?.toDouble(),
      checkinLon: (json['checkin_lon'] as num?)?.toDouble(),
      checkoutLat: (json['checkout_lat'] as num?)?.toDouble(),
      checkoutLon: (json['checkout_lon'] as num?)?.toDouble(),
      status: json['status'] as String? ?? 'hadir',
      keterangan: json['keterangan'] as String?,
      createdAt: _parseWib(json['created_at'] as String),
    );
  }

  /// Parse datetime string dari backend.
  /// Jika string sudah ada timezone info (+07:00) → parse langsung ke local.
  /// Jika tidak ada timezone info → anggap UTC, konversi ke local.
  static DateTime _parseWib(String s) {
    final dt = DateTime.parse(s);
    // Jika string mengandung offset timezone, DateTime.parse sudah handle
    if (s.contains('+') || s.contains('Z')) {
      return dt.toLocal();
    }
    // String tanpa timezone dari MySQL → anggap UTC, tambah 7 jam (WIB)
    return dt.toUtc().toLocal();
  }

  bool get sudahCheckIn => checkIn != null;
  bool get sudahCheckOut => checkOut != null;

  Duration? get durasi {
    if (checkIn == null || checkOut == null) return null;
    return checkOut!.difference(checkIn!);
  }
}
