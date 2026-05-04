import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/services/api_service.dart';
import '../admin_service.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  final _service = AdminService();
  final _api = ApiService();

  DateTime? _tanggalMulai;
  DateTime? _tanggalSelesai;
  String? _filterStatusLeave;
  bool _downloading = false;

  Future<void> _pickDate(bool isMulai) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isMulai
          ? (_tanggalMulai ?? now)
          : (_tanggalSelesai ?? _tanggalMulai ?? now),
      firstDate: DateTime(2020),
      lastDate: now,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isMulai) {
        _tanggalMulai = picked;
        if (_tanggalSelesai != null && _tanggalSelesai!.isBefore(picked)) {
          _tanggalSelesai = picked;
        }
      } else {
        _tanggalSelesai = picked;
      }
    });
  }

  Future<void> _download(String url) async {
    setState(() => _downloading = true);
    try {
      // Tambahkan token ke URL
      final token = _api.dio.options.headers['Authorization']
          ?.toString()
          .replaceFirst('Bearer ', '');

      final fullUrl = token != null
          ? '$url${url.contains('?') ? '&' : '?'}token=$token'
          : url;

      final uri = Uri.parse(fullUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (!mounted) return;
        AppAlert.show(context,
            message: 'Tidak bisa membuka browser', type: AlertType.error);
      }
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Gagal mengunduh file', type: AlertType.error);
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM yyyy', 'id_ID');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Export Data'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      color: AppColors.primary, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'File Excel akan diunduh melalui browser. Pastikan browser mengizinkan unduhan.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.primary, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Export User ──────────────────────────────
            _buildSection(
              title: 'Data User',
              icon: Icons.people_rounded,
              color: AppColors.primary,
              description: 'Export semua data user beserta role dan status akun.',
              child: ElevatedButton.icon(
                onPressed: _downloading
                    ? null
                    : () => _download(_service.getExportUsersUrl()),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Download Excel'),
              ),
            ),

            const SizedBox(height: 16),

            // ── Export Kehadiran ─────────────────────────
            _buildSection(
              title: 'Data Kehadiran',
              icon: Icons.fact_check_rounded,
              color: AppColors.success,
              description: 'Export rekap kehadiran. Filter berdasarkan rentang tanggal.',
              child: Column(
                children: [
                  // Date range picker
                  Row(
                    children: [
                      Expanded(
                        child: _buildDateBtn(
                          label: 'Dari',
                          value: _tanggalMulai != null
                              ? fmt.format(_tanggalMulai!)
                              : null,
                          onTap: () => _pickDate(true),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.arrow_forward_rounded,
                            size: 16, color: AppColors.textSecondary),
                      ),
                      Expanded(
                        child: _buildDateBtn(
                          label: 'Sampai',
                          value: _tanggalSelesai != null
                              ? fmt.format(_tanggalSelesai!)
                              : null,
                          onTap: () => _pickDate(false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _downloading
                        ? null
                        : () {
                            final fmtApi = DateFormat('yyyy-MM-dd');
                            _download(_service.getExportAttendanceUrl(
                              tanggalMulai: _tanggalMulai != null
                                  ? fmtApi.format(_tanggalMulai!)
                                  : null,
                              tanggalSelesai: _tanggalSelesai != null
                                  ? fmtApi.format(_tanggalSelesai!)
                                  : null,
                            ));
                          },
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Download Excel'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Export Pengajuan ─────────────────────────
            _buildSection(
              title: 'Data Pengajuan',
              icon: Icons.event_note_rounded,
              color: AppColors.warning,
              description: 'Export data pengajuan cuti/izin/sakit/dinas.',
              child: Column(
                children: [
                  // Filter status
                  Row(
                    children: [
                      const Text('Filter status:',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textSecondary)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: _filterStatusLeave,
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(value: null, child: Text('Semua')),
                            DropdownMenuItem(
                                value: 'pending', child: Text('Menunggu')),
                            DropdownMenuItem(
                                value: 'disetujui', child: Text('Disetujui')),
                            DropdownMenuItem(
                                value: 'ditolak', child: Text('Ditolak')),
                          ],
                          onChanged: (v) =>
                              setState(() => _filterStatusLeave = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _downloading
                        ? null
                        : () => _download(_service.getExportLeaveUrl(
                            status: _filterStatusLeave)),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.warning),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Download Excel'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Color color,
    required String description,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description,
                  style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.4),
                ),
                const SizedBox(height: 14),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateBtn({
    required String label,
    required String? value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_rounded,
                size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                value ?? label,
                style: TextStyle(
                  fontSize: 12,
                  color: value != null
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontWeight:
                      value != null ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
