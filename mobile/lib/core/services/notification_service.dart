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

  /// Inisialisasi FCM — panggil sekali saat app start
  static Future<void> init(BuildContext context) async {
    // Minta izin notifikasi
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) return;

    // Register background handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Ambil dan kirim token ke backend
    await _refreshToken();

    // Listen token refresh
    _messaging.onTokenRefresh.listen((_) => _refreshToken());

    // Notifikasi saat app foreground
    FirebaseMessaging.onMessage.listen((message) {
      if (!context.mounted) return;
      final notification = message.notification;
      if (notification != null) {
        AppAlert.show(
          context,
          message: '${notification.title}: ${notification.body}',
          type: AlertType.info,
          duration: const Duration(seconds: 5),
        );
      }
    });
  }

  static Future<void> _refreshToken() async {
    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('[FCM] Token null — Firebase mungkin belum siap');
        return;
      }
      debugPrint('[FCM] Token: ${token.substring(0, 20)}...');

      // Pastikan JWT token sudah ada di header sebelum kirim
      await _api.init();
      await _api.post('/auth/fcm-token', {'fcm_token': token});
      debugPrint('[FCM] Token berhasil dikirim ke backend');
    } catch (e) {
      debugPrint('[FCM] Gagal kirim token: $e');
    }
  }
}
