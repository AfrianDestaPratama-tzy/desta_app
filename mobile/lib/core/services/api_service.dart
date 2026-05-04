import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/api_config.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  Dio dio = Dio(BaseOptions(
    baseUrl: 'http://localhost:8000', // sementara, akan diupdate di init()
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    headers: {'Content-Type': 'application/json'},
  ));

  final _storage = const FlutterSecureStorage();

  Future<void> init() async {
    // Load URL dari storage
    final url = await ApiConfig.getBaseUrl();
    dio.options.baseUrl = url;

    // Load token
    final token = await _storage.read(key: 'token');
    if (token != null) {
      dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }

  /// Update base URL dan reinit
  Future<void> updateBaseUrl(String url) async {
    await ApiConfig.setBaseUrl(url);
    dio.options.baseUrl = url;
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
