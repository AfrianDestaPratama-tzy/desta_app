import 'package:flutter/foundation.dart';
import '../../core/services/api_service.dart';
import 'models/admin_models.dart';

class AdminService {
  final _api = ApiService();

  // ── User Management ──────────────────────────────────────
  Future<List<UserModel>> getUsers() async {
    final res = await _api.get('/admin/users');
    final list = res.data as List<dynamic>;
    return list.map((e) => UserModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<UserModel> createUser({
    required String namaLengkap,
    required String email,
    required String noHp,
    required String nik,
    required String role,
    required String password,
  }) async {
    final res = await _api.post('/admin/users', {
      'nama_lengkap': namaLengkap,
      'email': email,
      'no_hp': noHp,
      'nik': nik,
      'role': role,
      'password': password,
    });
    return UserModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<UserModel> updateUser(
    String userId, {
    String? namaLengkap,
    String? noHp,
    String? role,
    bool? isActive,
  }) async {
    final data = <String, dynamic>{};
    if (namaLengkap != null) data['nama_lengkap'] = namaLengkap;
    if (noHp != null) data['no_hp'] = noHp;
    if (role != null) data['role'] = role;
    if (isActive != null) data['is_active'] = isActive;

    final res = await _api.patch('/admin/users/$userId', data);
    return UserModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deactivateUser(String userId) async {
    await _api.dio.delete('/admin/users/$userId');
  }

  Future<Map<String, dynamic>> deleteUserPermanent(String userId) async {
    final res = await _api.dio.delete('/admin/users/$userId/permanent');
    return res.data as Map<String, dynamic>;
  }

  Future<void> resetPassword(String userId, String newPassword) async {
    await _api.patch('/admin/users/$userId/reset-password', {
      'new_password': newPassword,
    });
  }

  // ── Shift Management ─────────────────────────────────────
  Future<List<Map<String, dynamic>>> getShifts() async {
    final res = await _api.get('/shifts/');
    return (res.data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getSchedules({String? userId}) async {
    final res = await _api.get('/shifts/schedules',
        params: userId != null ? {'user_id': userId} : null);
    return (res.data as List).cast<Map<String, dynamic>>();
  }

  Future<void> assignShift({
    required String userId,
    required String shiftId,
    required String tanggal,
  }) async {
    await _api.post('/shifts/assign', {
      'user_id': userId,
      'shift_id': shiftId,
      'tanggal': tanggal,
    });
  }

  Future<void> deleteSchedule(String userShiftId) async {
    await _api.dio.delete('/shifts/assign/$userShiftId');
  }

  Future<List<UserModel>> getSatpamList() async {
    final all = await getUsers();
    return all.where((u) => u.role == 'satpam').toList();
  }

  // ── Leave Management ─────────────────────────────────────
  Future<List<AdminLeaveRequest>> getLeaveRequests({
    String? status,
    int page = 1,
    int limit = 50,
  }) async {
    debugPrint('[AdminService] getLeaveRequests: page=$page limit=$limit status=$status');
    debugPrint('[AdminService] baseUrl: ${_api.dio.options.baseUrl}');
    debugPrint('[AdminService] hasToken: ${_api.dio.options.headers.containsKey('Authorization')}');

    final res = await _api.get('/leave/', params: {
      'page': page,
      'limit': limit,
      if (status != null) 'status': status,
    });

    debugPrint('[AdminService] response status: ${res.statusCode}');
    debugPrint('[AdminService] response type: ${res.data.runtimeType}');

    final list = res.data as List<dynamic>;
    debugPrint('[AdminService] list length: ${list.length}');

    // Parse satu per satu agar satu item gagal tidak crash semua
    final result = <AdminLeaveRequest>[];
    for (int i = 0; i < list.length; i++) {
      try {
        result.add(AdminLeaveRequest.fromJson(list[i] as Map<String, dynamic>));
      } catch (err) {
        debugPrint('[AdminService] parse error item $i: $err');
        debugPrint('[AdminService] item data: ${list[i]}');
      }
    }
    debugPrint('[AdminService] parsed ${result.length} items');
    return result;
  }

  Future<AdminLeaveRequest> reviewLeave({
    required String leaveId,
    required String status,
    String? catatanAdmin,
  }) async {
    final res = await _api.patch('/leave/$leaveId/review', {
      'status': status,
      if (catatanAdmin != null) 'catatan_admin': catatanAdmin,
    });
    return AdminLeaveRequest.fromJson(res.data as Map<String, dynamic>);
  }

  // ── Export ───────────────────────────────────────────────
  String getExportUsersUrl() => '${_api.dio.options.baseUrl}/export/users';

  String getExportAttendanceUrl({String? tanggalMulai, String? tanggalSelesai}) {
    var url = '${_api.dio.options.baseUrl}/export/attendance';
    final params = <String>[];
    if (tanggalMulai != null) params.add('tanggal_mulai=$tanggalMulai');
    if (tanggalSelesai != null) params.add('tanggal_selesai=$tanggalSelesai');
    if (params.isNotEmpty) url += '?${params.join('&')}';
    return url;
  }

  String getExportLeaveUrl({String? status}) {
    var url = '${_api.dio.options.baseUrl}/export/leave-requests';
    if (status != null) url += '?status=$status';
    return url;
  }

  // ── Rekap Kehadiran ──────────────────────────────────────
  Future<List<Map<String, dynamic>>> getRekapSemua({
    required int bulan,
    required int tahun,
  }) async {
    final res = await _api.get('/rekap/bulanan/admin',
        params: {'bulan': bulan, 'tahun': tahun});
    return (res.data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getRekapUser({
    required String userId,
    required int bulan,
    required int tahun,
  }) async {
    final res = await _api.get('/rekap/bulanan/admin',
        params: {'bulan': bulan, 'tahun': tahun, 'user_id': userId});
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getLaporanKeterlambatan({
    required int bulan,
    required int tahun,
  }) async {
    final res = await _api.get('/rekap/keterlambatan',
        params: {'bulan': bulan, 'tahun': tahun});
    return res.data as Map<String, dynamic>;
  }
}
