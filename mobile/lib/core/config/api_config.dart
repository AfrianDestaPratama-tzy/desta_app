import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiConfig {
  static const _storage = FlutterSecureStorage();
  static const _key = 'server_url';

  // Default URL — ganti sesuai platform
  // Flutter Web: http://localhost:8000
  // HP fisik: http://192.168.1.36:8000
  // Emulator: http://10.0.2.2:8000
  static const String _defaultUrl = 'http://localhost:8000';

  static Future<String> getBaseUrl() async {
    final saved = await _storage.read(key: _key);
    return saved ?? _defaultUrl;
  }

  static Future<void> setBaseUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/$'), '');
    await _storage.write(key: _key, value: clean);
  }

  static Future<void> resetToDefault() async {
    await _storage.delete(key: _key);
  }
}
