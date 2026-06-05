import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/theme/app_theme.dart';
import 'core/services/api_service.dart';
import 'core/services/reminder_service.dart';
import 'features/splash/splash_screen.dart';

/// Global navigator key — dipakai untuk auto-logout dari mana saja
final navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  // Inisialisasi Firebase
  try {
    await Firebase.initializeApp();
  } catch (_) {}

  // Inisialisasi reminder lokal (dibungkus try-catch agar tidak crash)
  try {
    await ReminderService.init();
  } catch (_) {}

  final api = ApiService();
  await api.init();
  // Daftarkan navigatorKey untuk auto-logout
  setGlobalNavigatorKey(navigatorKey);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'DESTA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashScreen(),
    );
  }
}
