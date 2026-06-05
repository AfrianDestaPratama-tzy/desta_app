import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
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

  // Loading state per tombol
  bool _loadingUser = false;
  bool _loadingAttendance = false;
  bool _loadingLeave = false;

  // Progress download (0.0 – 1.0)
  double _progressUser = 0;
  double _progressAttendance = 0;
  double _progressLeave = 0;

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

  /// Download file Excel langsung via Dio, simpan ke Downloads, lalu buka
  Future<void> _downloadFile({
    required String url,
    required String fileName,
    required void Function(bool) setLoading,
    required void Function(double) setProgress,
  }) async {
    setLoading(true);
    setProgress(0);

    try {
      // Ambil token dari header Dio
      final token = _api.dio.options.headers['Authorization']
          ?.toString()
          .replaceFirst('Bearer ', '');

      // Tentukan direktori penyimpanan
      Directory dir;
      if (Platform.isAndroid) {
        // Simpan ke folder Downloads yang bisa diakses user
        dir = Directory('/storage/emulated/0/Download');
        if (!await dir.exists()) {
          dir = await getApplicationDocumentsDirectory();
        }
      } else {
        dir = await getApplicationDocumentsDirectory();
      }

      final savePath = '${dir.path}/$fileName';

      // Download dengan Dio langsung (bukan browser)
      await _api.dio.download(
        url,
        savePath,
        options: Options(
          headers: {
            if (token != null) 'Authorization': 'Bearer $token',
          },
          responseType: ResponseType.bytes,
        ),
        onReceiveProgress: (received, total) {
          if (total > 0) {
            setProgress(received / total);
          }
        },
      );

      if (!mounted) return;

      // Buka file dengan aplikasi yang sesuai
      final result = await OpenFilex.open(savePath);

      if (result.type != ResultType.done) {
        // Jika tidak bisa dibuka langsung, tampilkan lokasi file
        if (!mounted) return;
        AppAlert.show(
          context,
          message: 'File disimpan di: $savePath\n\nBuka dengan aplikasi Files.',
          type: AlertType.success,
          duration: const Duration(seconds: 6),
        );
      } else {
        if (!mounted) return;
        AppAlert.show(
          context,
          message: '✓ File berhasil diunduh: $fileName',
          type: AlertType.success,
        );
      }
    } on DioException catch (e) {
      if (!mounted) return;
      String msg = 'Gagal mengunduh file';
      if (e.response?.statusCode == 401) {
        msg = 'Sesi habis, silakan login ulang';
      } else if (e.response?.statusCode == 403) {
        msg = 'Tidak memiliki akses untuk export';
      } else if (e.type == DioExceptionType.connectionError) {
        msg = 'Tidak dapat terhubung ke server';
      }
      AppAlert.show(context, message: msg, type: AlertType.error);
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Gagal mengunduh: ${e.toString().substring(0, 60)}',
          type: AlertType.error);
    } finally {
      setLoading(false);
      setProgress(0);
    }
  }

  String _buildFileName(String prefix) {
    final now = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    return 'DESTA_${prefix}_$now.xlsx';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        // ── Header ──────────────────────────────────────────────────────────
        _buildHeader(),

        // ── Content ─────────────────────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            child: Column(children: [
              // Info banner
              _buildInfoBanner(),
              const SizedBox(height: 16),

              // Export User
              _buildExportCard(
                title: 'Data User',
                subtitle: 'Semua data user beserta role dan status akun',
                icon: Icons.people_rounded,
                color: AppColors.primary,
                loading: _loadingUser,
                progress: _progressUser,
                onDownload: () => _downloadFile(
                  url: _service.getExportUsersUrl(),
                  fileName: _buildFileName('User'),
                  setLoading: (v) => setState(() => _loadingUser = v),
                  setProgress: (v) => setState(() => _progressUser = v),
                ),
              ),
              const SizedBox(height: 12),

              // Export Kehadiran
              _buildExportCard(
                title: 'Data Kehadiran',
                subtitle: 'Rekap kehadiran dengan filter rentang tanggal',
                icon: Icons.fact_check_rounded,
                color: AppColors.success,
                loading: _loadingAttendance,
                progress: _progressAttendance,
                extra: _buildDateRangePicker(),
                onDownload: () {
                  final fmtApi = DateFormat('yyyy-MM-dd');
                  _downloadFile(
                    url: _service.getExportAttendanceUrl(
                      tanggalMulai: _tanggalMulai != null
                          ? fmtApi.format(_tanggalMulai!) : null,
                      tanggalSelesai: _tanggalSelesai != null
                          ? fmtApi.format(_tanggalSelesai!) : null,
                    ),
                    fileName: _buildFileName('Kehadiran'),
                    setLoading: (v) => setState(() => _loadingAttendance = v),
                    setProgress: (v) => setState(() => _progressAttendance = v),
                  );
                },
              ),
              const SizedBox(height: 12),

              // Export Pengajuan
              _buildExportCard(
                title: 'Data Pengajuan',
                subtitle: 'Pengajuan cuti, izin, sakit, dan dinas luar kota',
                icon: Icons.event_note_rounded,
                color: const Color(0xFFF59E0B),
                loading: _loadingLeave,
                progress: _progressLeave,
                extra: _buildStatusFilter(),
                onDownload: () => _downloadFile(
                  url: _service.getExportLeaveUrl(status: _filterStatusLeave),
                  fileName: _buildFileName('Pengajuan'),
                  setLoading: (v) => setState(() => _loadingLeave = v),
                  setProgress: (v) => setState(() => _progressLeave = v),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
          4, MediaQuery.of(context).padding.top + 4, 16, 16),
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        const Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Export Data',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
            Text('Unduh laporan dalam format Excel',
                style: TextStyle(color: Colors.white60, fontSize: 11)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.table_chart_rounded, color: Colors.white, size: 14),
            SizedBox(width: 4),
            Text('.xlsx', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  // ── Info Banner ───────────────────────────────────────────────────────────
  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
      ),
      child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.download_done_rounded, color: AppColors.success, size: 16),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'File Excel diunduh langsung ke folder Downloads HP Anda. Tidak perlu browser.',
            style: TextStyle(fontSize: 12, color: AppColors.success, height: 1.4),
          ),
        ),
      ]),
    );
  }

  // ── Export Card ───────────────────────────────────────────────────────────
  Widget _buildExportCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool loading,
    required double progress,
    required VoidCallback onDownload,
    Widget? extra,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header kartu
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.06),
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16), topRight: Radius.circular(16)),
          ),
          child: Row(children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: color)),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textSecondary)),
            ])),
          ]),
        ),

        // Body
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (extra != null) ...[extra, const SizedBox(height: 12)],

            // Progress bar
            if (loading && progress > 0) ...[
              Row(children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: color.withValues(alpha: 0.1),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text('${(progress * 100).toInt()}%',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ]),
              const SizedBox(height: 10),
            ],

            // Tombol download
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: loading ? null : onDownload,
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  disabledBackgroundColor: color.withValues(alpha: 0.4),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: loading
                    ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                              value: progress > 0 ? progress : null),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          progress > 0
                              ? 'Mengunduh ${(progress * 100).toInt()}%...'
                              : 'Menyiapkan...',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13)),
                      ])
                    : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.download_rounded, color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text('Download Excel',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14)),
                      ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  // ── Date Range Picker ─────────────────────────────────────────────────────
  Widget _buildDateRangePicker() {
    final fmt = DateFormat('d MMM yyyy', 'id_ID');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Filter Tanggal (opsional)',
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: _datePill(
          label: 'Dari',
          value: _tanggalMulai != null ? fmt.format(_tanggalMulai!) : null,
          onTap: () => _pickDate(true),
          onClear: _tanggalMulai != null
              ? () => setState(() => _tanggalMulai = null) : null,
        )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Icon(Icons.arrow_forward_rounded,
              size: 14, color: AppColors.textSecondary.withValues(alpha: 0.5)),
        ),
        Expanded(child: _datePill(
          label: 'Sampai',
          value: _tanggalSelesai != null ? fmt.format(_tanggalSelesai!) : null,
          onTap: () => _pickDate(false),
          onClear: _tanggalSelesai != null
              ? () => setState(() => _tanggalSelesai = null) : null,
        )),
      ]),
      if (_tanggalMulai != null && _tanggalSelesai != null) ...[
        const SizedBox(height: 6),
        Row(children: [
          const Icon(Icons.date_range_rounded,
              size: 12, color: AppColors.success),
          const SizedBox(width: 4),
          Text(
            '${_tanggalSelesai!.difference(_tanggalMulai!).inDays + 1} hari dipilih',
            style: const TextStyle(
                fontSize: 11,
                color: AppColors.success,
                fontWeight: FontWeight.w600),
          ),
        ]),
      ],
    ]);
  }

  Widget _datePill({
    required String label,
    required String? value,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    final hasValue = value != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: hasValue
              ? AppColors.success.withValues(alpha: 0.06)
              : AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: hasValue
                  ? AppColors.success.withValues(alpha: 0.3)
                  : AppColors.border),
        ),
        child: Row(children: [
          Icon(Icons.calendar_today_rounded,
              size: 13,
              color: hasValue ? AppColors.success : AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value ?? label,
              style: TextStyle(
                  fontSize: 11,
                  color: hasValue ? AppColors.success : AppColors.textSecondary,
                  fontWeight: hasValue ? FontWeight.w600 : FontWeight.normal),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (hasValue && onClear != null)
            GestureDetector(
              onTap: onClear,
              child: const Icon(Icons.close_rounded,
                  size: 13, color: AppColors.textSecondary),
            ),
        ]),
      ),
    );
  }

  // ── Status Filter ─────────────────────────────────────────────────────────
  Widget _buildStatusFilter() {
    final options = [
      (null, 'Semua'),
      ('pending', 'Menunggu'),
      ('disetujui', 'Disetujui'),
      ('ditolak', 'Ditolak'),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Filter Status (opsional)',
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary)),
      const SizedBox(height: 8),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: options.map((o) {
            final (val, label) = o;
            final selected = _filterStatusLeave == val;
            const color = Color(0xFFF59E0B);
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _filterStatusLeave = val),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: selected ? color : AppColors.background,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: selected ? color : AppColors.border),
                  ),
                  child: Text(label,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary)),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    ]);
  }
}
