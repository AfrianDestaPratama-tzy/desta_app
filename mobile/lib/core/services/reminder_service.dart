import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

/// Service untuk reminder presensi harian
class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static final _storage = const FlutterSecureStorage();
  static bool _initialized = false;

  static const _channelId = 'desta_reminder';
  static const _channelName = 'Reminder Presensi';
  static const _reminderKey = 'reminder_enabled';

  /// Inisialisasi — panggil sekali di main()
  static Future<void> init() async {
    if (_initialized) return;

    try {
      tz_data.initializeTimeZones();
    } catch (_) {}

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);

    try {
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (_) {},
      );
    } catch (_) {
      return; // Jika gagal init, skip saja
    }

    // Buat notification channel
    try {
      const channel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: 'Pengingat untuk melakukan presensi harian',
        importance: Importance.high,
        playSound: true,
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    } catch (_) {}

    _initialized = true;

    // Jadwalkan ulang jika reminder aktif
    try {
      final enabled = await isEnabled();
      if (enabled) {
        await scheduleDaily();
      }
    } catch (_) {}
  }

  /// Cek apakah reminder aktif
  static Future<bool> isEnabled() async {
    final val = await _storage.read(key: _reminderKey);
    return val == 'true';
  }

  /// Aktifkan/nonaktifkan reminder
  static Future<void> setEnabled(bool enabled) async {
    await _storage.write(key: _reminderKey, value: enabled.toString());
    if (enabled) {
      try {
        await scheduleDaily();
      } catch (_) {}
    } else {
      try {
        await cancelAll();
      } catch (_) {}
    }
  }

  /// Jadwalkan notifikasi harian jam 07:15 WIB (Senin-Jumat)
  static Future<void> scheduleDaily() async {
    await cancelAll();

    final wib = tz.getLocation('Asia/Jakarta');
    final now = tz.TZDateTime.now(wib);

    // Jadwalkan untuk 5 hari kerja (Senin=1 s/d Jumat=5)
    for (int weekday = 1; weekday <= 5; weekday++) {
      // Hitung hari berikutnya yang sesuai
      int daysAhead = weekday - now.weekday;
      if (daysAhead < 0) daysAhead += 7;
      if (daysAhead == 0 && now.hour >= 7 && now.minute >= 15) {
        daysAhead = 7; // sudah lewat hari ini, jadwalkan minggu depan
      }

      final scheduledDate = tz.TZDateTime(
        wib,
        now.year,
        now.month,
        now.day + daysAhead,
        7, // jam 07:15
        15,
      );

      await _plugin.zonedSchedule(
        weekday, // ID unik per hari
        '⏰ Jangan Lupa Presensi!',
        'Selamat pagi! Segera lakukan check-in sebelum jam 07:30.',
        scheduledDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Pengingat presensi harian',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            color: const Color(0xFF1E3A5F),
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  /// Batalkan semua reminder
  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  /// Minta izin notifikasi (Android 13+)
  static Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? false;
  }
}
