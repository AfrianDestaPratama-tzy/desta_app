import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color? textColor;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.textColor,
  });

  factory StatusBadge.attendance(String status) {
    final map = {
      'hadir': (AppColors.success, Colors.white),
      'terlambat': (AppColors.warning, Colors.white),
      'pulang_awal': (AppColors.warning, Colors.white),
      'tidak_hadir': (AppColors.error, Colors.white),
    };
    final labels = {
      'hadir': 'Hadir',
      'terlambat': 'Terlambat',
      'pulang_awal': 'Pulang Awal',
      'tidak_hadir': 'Tidak Hadir',
    };
    final (color, textColor) = map[status] ?? (AppColors.textSecondary, Colors.white);
    return StatusBadge(
      label: labels[status] ?? status,
      color: color,
      textColor: textColor,
    );
  }

  factory StatusBadge.leave(String status) {
    final map = {
      'pending': (const Color(0xFFFFF3E0), AppColors.warning),
      'disetujui': (const Color(0xFFE8F5E9), AppColors.success),
      'ditolak': (const Color(0xFFFFEBEE), AppColors.error),
    };
    final labels = {
      'pending': 'Menunggu',
      'disetujui': 'Disetujui',
      'ditolak': 'Ditolak',
    };
    final (bg, text) = map[status] ?? (AppColors.border, AppColors.textSecondary);
    return StatusBadge(label: labels[status] ?? status, color: bg, textColor: text);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor ?? Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
