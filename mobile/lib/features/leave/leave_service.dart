import 'package:dio/dio.dart';
import '../../core/services/api_service.dart';
import 'models/leave_model.dart';

class LeaveService {
  final _api = ApiService();

  Future<LeaveRequest> buatPengajuan({
    required String jenis,
    required String tanggalMulai,
    required String tanggalSelesai,
    required String alasan,
    String? lampiranPath,
  }) async {
    final formData = FormData.fromMap({
      'jenis': jenis,
      'tanggal_mulai': tanggalMulai,
      'tanggal_selesai': tanggalSelesai,
      'alasan': alasan,
      if (lampiranPath != null)
        'lampiran': await MultipartFile.fromFile(lampiranPath),
    });

    final res = await _api.postFormData('/leave/', formData);
    return LeaveRequest.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<LeaveRequest>> getRiwayat({
    String? status,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _api.get('/leave/my', params: {
      'page': page,
      'limit': limit,
      if (status != null) 'status': status,
    });
    final list = res.data as List<dynamic>;
    return list
        .map((e) => LeaveRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
