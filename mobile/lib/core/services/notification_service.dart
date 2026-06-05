import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../widgets/app_alert.dart';
import 'api_service.dart';

/// Handler untuk notifikasi background (harus top-level function)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background message diterima — tidak perlu action khusus
}

class NotificationService {
  static final _messaging = FirebaseMessaging.instance;
  static final _api = ApiService();
  static bool _initialized = false;

  /// Inisialisasi FCM — panggil setelah user berhasil login
  static Future<void> init(BuildContext context) async {
    // Register background handler (bisa dipanggil berkali-kali, aman)
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Minta izin notifikasi
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      debugPrint('[FCM] Izin notifikasi ditolak user');
      return;
    }

    debugPrint('[FCM] Status izin: ${settings.authorizationStatus}');

    // Kirim token ke backend (dengan retry)
    await _sendTokenToBackend();

    // Listen token refresh — kirim ulang jika token berubah
    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('[FCM] Token diperbarui, kirim ulang...');
      await _sendTokenWithValue(newToken);
    });

    // Notifikasi saat app foreground
    FirebaseMessaging.onMessage.listen((message) {
      if (!context.mounted) return;
      final notification = message.notification;
      final data = message.data;

      if (notification != null) {
        // Tentukan tipe alert berdasarkan data
        AlertType alertType = AlertType.info;
        final type = data['type'] as String? ?? '';
        if (type == 'new_leave') {
          alertType = AlertType.warning; // pengajuan baru → kuning
        } else if (data['status'] == 'disetujui') {
          alertType = AlertType.success;
        } else if (data['status'] == 'ditolak') {
          alertType = AlertType.error;
        }

        debugPrint('[FCM] Foreground message: ${notification.title}');
        AppAlert.show(
          context,
          message: '${notification.title}\n${notification.body}',
          type: alertType,
          duration: const Duration(seconds: 5),
        );
      }
    });

    _initialized = true;
    debugPrint('[FCM] NotificationService berhasil diinisialisasi');
  }

  /// Kirim token ke backend — dipanggil setelah login
  static Future<void> sendTokenAfterLogin() async {
    await _sendTokenToBackend();
  }

  static Future<void> _sendTokenToBackend() async {
    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('[FCM] Token null — Firebase belum siap');
        return;
      }
      await _sendTokenWithValue(token);
    } catch (e) {
      debugPrint('[FCM] Error ambil token: $e');
    }
  }

  static Future<void> _sendTokenWithValue(String token) async {
    try {
      debugPrint('[FCM] Mengirim token: ${token.substring(0, 20)}...');

      // Pastikan JWT header sudah ada
      await _api.init();

      final res = await _api.post('/auth/fcm-token', {'fcm_token': token});
      debugPrint('[FCM] Token berhasil dikirim: ${res.statusCode}');
    } catch (e) {
      debugPrint('[FCM] Gagal kirim token ke backend: $e');
    }
  }
}
