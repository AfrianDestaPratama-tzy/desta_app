import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/face_camera_screen.dart';

class FaceEncodingInfo {
  final String id;
  final DateTime createdAt;
  const FaceEncodingInfo({required this.id, required this.createdAt});
  factory FaceEncodingInfo.fromJson(Map<String, dynamic> j) => FaceEncodingInfo(
        id: j['id'] as String,
        createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
      );
}

class FaceStatus {
  final String userId;
  final String nama;
  final int totalEncoding;
  final int maxEncoding;
  final bool sudahEnroll;
  final List<FaceEncodingInfo> encodings;
  const FaceStatus({
    required this.userId, required this.nama, required this.totalEncoding,
    required this.maxEncoding, required this.sudahEnroll, required this.encodings,
  });
  factory FaceStatus.fromJson(Map<String, dynamic> j) => FaceStatus(
        userId: j['user_id'] as String,
        nama: j['nama'] as String,
        totalEncoding: j['total_encoding'] as int,
        maxEncoding: j['max_encoding'] as int,
        sudahEnroll: j['sudah_enroll'] as bool,
        encodings: (j['encodings'] as List<dynamic>)
            .map((e) => FaceEncodingInfo.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
  bool get penuh => totalEncoding >= maxEncoding;
}

class FaceService {
  final _api = ApiService();

  Future<FaceStatus> getStatus(String userId) async {
    final res = await _api.get('/face/status/$userId');
    return FaceStatus.fromJson(res.data as Map<String, dynamic>);
  }

  /// Enroll wajah dengan pose tertentu via kamera realtime
  Future<int> enrollFromCamera(
    String userId,
    BuildContext context,
    FacePose pose,
  ) async {
    final path = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => FaceCameraScreen(
          title: 'Enroll — Pose ${pose.label}',
          requiredPose: pose,
        ),
        fullscreenDialog: true,
      ),
    );
    if (path == null) throw Exception('Foto tidak diambil');

    final formData = FormData.fromMap({
      'user_id': userId,
      'pose': pose.name,
      'file': await MultipartFile.fromFile(path, filename: 'face_${pose.name}.jpg'),
    });
    final res = await _api.postFormData('/face/enroll', formData);
    return (res.data['total_encoding'] as int);
  }

  Future<void> deleteEncoding(String encodingId) async {
    await _api.dio.delete('/face/encoding/$encodingId');
  }

  Future<void> resetFace(String userId) async {
    await _api.dio.delete('/face/reset/$userId');
  }
}
