import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/face_camera_screen.dart';
import 'models/attendance_model.dart';

class AttendanceService {
  final _api = ApiService();

  /// Minta izin lokasi, kembalikan posisi saat ini
  Future<Position> _getPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Layanan lokasi tidak aktif. Aktifkan GPS terlebih dahulu.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Izin lokasi ditolak.');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Izin lokasi ditolak permanen. Aktifkan di pengaturan.');
    }

    return Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// Buka kamera realtime — untuk absensi selalu pose depan
  Future<String> _getPhotoRealtime(BuildContext context, String title) async {
    final path = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => FaceCameraScreen(
          title: title,
          requiredPose: FacePose.depan,
        ),
        fullscreenDialog: true,
      ),
    );
    if (path == null) throw Exception('Foto tidak diambil.');
    return path;
  }

  Future<Map<String, dynamic>> checkIn({
    required BuildContext context,
    String? alasanTerlambat,
  }) async {
    final pos = await _getPosition();
    final photoPath = await _getPhotoRealtime(context, 'Scan Wajah — Check In');

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(photoPath, filename: 'checkin.jpg'),
      'lat': pos.latitude,
      'lon': pos.longitude,
      if (alasanTerlambat != null && alasanTerlambat.isNotEmpty)
        'alasan_terlambat': alasanTerlambat,
    });

    final res = await _api.postFormData('/attendance/checkin', formData);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> checkOut({required BuildContext context}) async {
    final pos = await _getPosition();
    final photoPath = await _getPhotoRealtime(context, 'Scan Wajah — Check Out');

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(photoPath, filename: 'checkout.jpg'),
      'lat': pos.latitude,
      'lon': pos.longitude,
    });

    final res = await _api.postFormData('/attendance/checkout', formData);
    return res.data as Map<String, dynamic>;
  }

  /// Riwayat kehadiran user sendiri
  Future<List<AttendanceRecord>> getHistory({
    String? tanggalMulai,
    String? tanggalSelesai,
    String? status,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'limit': limit,
      if (tanggalMulai != null) 'tanggal_mulai': tanggalMulai,
      if (tanggalSelesai != null) 'tanggal_selesai': tanggalSelesai,
      if (status != null) 'status': status,
    };

    final res = await _api.get('/attendance/history', params: params);
    final list = res.data as List<dynamic>;
    return list
        .map((e) => AttendanceRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Cek status absensi hari ini + info keterlambatan dari server
  Future<Map<String, dynamic>> getStatusHariIni() async {
    final res = await _api.get('/attendance/status-hari-ini');
    return res.data as Map<String, dynamic>;
  }

  /// Jadwal shift satpam (hari ini dan ke depan)
  Future<List<Map<String, dynamic>>> getMyShift() async {
    final res = await _api.get('/shifts/my-shift');
    return (res.data as List).cast<Map<String, dynamic>>();
  }

  /// Satpam daftar shift sendiri
  Future<void> selfAssignShift({
    required String shiftId,
    required String tanggal,
  }) async {
    await _api.post('/shifts/self-assign', {
      'shift_id': shiftId,
      'tanggal': tanggal,
    });
  }

  /// Batalkan shift yang sudah didaftar (satpam membatalkan sendiri)
  Future<void> cancelShift(String userShiftId) async {
    await _api.dio.delete('/shifts/self-assign/$userShiftId');
  }

  /// Edit shift yang sudah didaftar (ganti jenis shift)
  Future<void> updateShift({
    required String userShiftId,
    required String shiftId,
  }) async {
    await _api.dio.put(
      '/shifts/self-assign/$userShiftId',
      data: {'shift_id': shiftId},
    );
  }

  /// Cek status absensi hari ini (ambil dari history hari ini)
  Future<AttendanceRecord?> getTodayAttendance() async {
    final today = DateTime.now();
    final dateStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final records = await getHistory(
      tanggalMulai: dateStr,
      tanggalSelesai: dateStr,
      limit: 1,
    );

    return records.isEmpty ? null : records.first;
  }
}
