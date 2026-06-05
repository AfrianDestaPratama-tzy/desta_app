import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_service.dart';

/// Service untuk auto-logout ketika token tidak valid (akun dihapus/expired)
class AutoLogoutService {
  static final _storage = const FlutterSecureStorage();
  static bool _isHandling = false;

  /// Dipanggil dari interceptor ApiService ketika dapat 401
  static Future<void> handle(BuildContext? context) async {
    if (_isHandling) return;
    _isHandling = true;

    try {
      // Hapus semua data lokal
      await _storage.deleteAll();
      ApiService().clearAuth();
    } catch (_) {}

    _isHandling = false;
  }
}
