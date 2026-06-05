import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/api_config.dart';
import '../../features/auth/login_screen.dart';


// Global navigator key — diset dari main.dart
GlobalKey<NavigatorState>? _globalNavigatorKey;

void setGlobalNavigatorKey(GlobalKey<NavigatorState> key) {
  _globalNavigatorKey = key;
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal() {
    _setupInterceptors();
  }

  Dio dio = Dio(BaseOptions(
    baseUrl: ApiConfig.serverUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    headers: {'Content-Type': 'application/json'},
  ));

  final _storage = const FlutterSecureStorage();
  bool _isLoggingOut = false;

  void _setupInterceptors() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Selalu baca token terbaru dari storage setiap request
          final token = await _storage.read(key: 'token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (error, handler) async {
          // Auto-logout jika 401 — token tidak valid atau akun dihapus
          // Skip untuk endpoint yang tidak butuh auth (login, forgot-password)
          final path = error.requestOptions.path;
          final skipPaths = ['/auth/login', '/auth/forgot-password', '/auth/reset-password'];
          if (error.response?.statusCode == 401 &&
              !_isLoggingOut &&
              !skipPaths.any((p) => path.contains(p))) {
            _isLoggingOut = true;
            await _autoLogout();
            _isLoggingOut = false;
          }
          return handler.next(error);
        },
      ),
    );
  }

  /// Auto-logout: hapus storage dan redirect ke halaman login
  Future<void> _autoLogout() async {
    try {
      await _storage.deleteAll();
      clearAuth();

      // Navigasi ke login menggunakan global navigator key
      final nav = _globalNavigatorKey?.currentState;
      if (nav != null && nav.mounted) {
        nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
    } catch (_) {}
  }

  Future<void> init() async {
    dio.options.baseUrl = ApiConfig.serverUrl;

    final token = await _storage.read(key: 'token');
    if (token != null && token.isNotEmpty) {
      dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }

  void clearAuth() {
    dio.options.headers.remove('Authorization');
  }

  Future<Response> post(String path, dynamic data) async {
    return dio.post(path, data: data);
  }

  Future<Response> get(String path, {Map<String, dynamic>? params}) async {
    return dio.get(path, queryParameters: params);
  }

  Future<Response> patch(String path, dynamic data) async {
    return dio.patch(path, data: data);
  }

  Future<Response> postFormData(String path, FormData data) async {
    return dio.post(
      path,
      data: data,
      options: Options(contentType: 'multipart/form-data'),
    );
  }
}
