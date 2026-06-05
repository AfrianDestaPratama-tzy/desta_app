import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../core/services/api_service.dart';
import '../../core/services/notification_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Exception khusus login dengan pesan yang bisa ditampilkan ke user
class LoginException implements Exception {
  final String message;
  const LoginException(this.message);
}

class AuthService {
  final _api = ApiService();
  final _storage = const FlutterSecureStorage();

  Future<void> login(String email, String password) async {
    try {
      final res = await _api.post('/auth/login', {
        'email': email,
        'password': password,
      });

      final token = res.data['access_token'];
      if (token == null) {
        throw const LoginException('Respons server tidak valid. Coba lagi.');
      }

      await _storage.write(key: 'token', value: token as String);

      // Simpan info user jika dibutuhkan di layar lain
      final user = res.data['user'];
      if (user != null) {
        await _storage.write(key: 'user_id', value: user['id']?.toString());
        await _storage.write(key: 'user_name', value: user['nama_lengkap']?.toString());
        await _storage.write(key: 'user_role', value: user['role']?.toString());
        await _storage.write(key: 'user_email', value: user['email']?.toString());
      }

      await _api.init();

      // Kirim FCM token ke backend setelah login berhasil
      // Jalankan di background agar tidak delay login
      NotificationService.sendTokenAfterLogin().catchError((_) {});
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      final detail = e.response?.data?['detail'];

      // Debug info
      debugPrint('DioException type: ${e.type}');
      debugPrint('DioException message: ${e.message}');
      debugPrint('DioException url: ${e.requestOptions.uri}');

      if (statusCode == 401) {
        throw LoginException(detail?.toString() ?? 'Email atau password salah.');
      } else if (statusCode == 403) {
        throw LoginException(detail?.toString() ?? 'Akun tidak aktif. Hubungi admin.');
      } else if (statusCode == 422) {
        throw const LoginException('Data yang dimasukkan tidak valid.');
      } else if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw const LoginException('Koneksi timeout. Periksa jaringan Anda.');
      } else if (e.type == DioExceptionType.connectionError) {
        throw const LoginException('Tidak dapat terhubung ke server.');
      } else {
        throw LoginException(detail?.toString() ?? 'Terjadi kesalahan. Coba lagi.');
      }
    }
  }

  Future<void> logout() async {
    await _storage.deleteAll();
    _api.clearAuth();
  }

  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: 'token');
    return token != null && token.isNotEmpty;
  }

  Future<String?> getUserRole() async {
    return _storage.read(key: 'user_role');
  }

  Future<String?> getUserName() async {
    return _storage.read(key: 'user_name');
  }
}
