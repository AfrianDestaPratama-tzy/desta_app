import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AlertType { success, error, warning, info }

class AppAlert {
  /// Snackbar ringan di bagian bawah layar
  static void show(
    BuildContext context, {
    required String message,
    AlertType type = AlertType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final colors = {
      AlertType.success: AppColors.success,
      AlertType.error: AppColors.error,
      AlertType.warning: AppColors.warning,
      AlertType.info: AppColors.primary,
    };
    final icons = {
      AlertType.success: Icons.check_circle_outline_rounded,
      AlertType.error: Icons.error_outline_rounded,
      AlertType.warning: Icons.warning_amber_rounded,
      AlertType.info: Icons.info_outline_rounded,
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          backgroundColor: colors[type],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: duration,
          content: Row(
            children: [
              Icon(icons[type], color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  /// Dialog modal untuk konfirmasi atau error kritis
  static Future<bool?> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'Ya',
    String cancelText = 'Batal',
    AlertType type = AlertType.warning,
  }) {
    final colors = {
      AlertType.success: AppColors.success,
      AlertType.error: AppColors.error,
      AlertType.warning: AppColors.warning,
      AlertType.info: AppColors.primary,
    };

    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              cancelText,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors[type],
              minimumSize: const Size(80, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmText),
          ),
        ],
      ),
    );
  }
}
