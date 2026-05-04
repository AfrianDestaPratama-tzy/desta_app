import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';
import '../../core/services/api_service.dart';

class RekapScreen extends StatefulWidget {
  const RekapScreen({super.key});

  @override
  State<RekapScreen> createState() => _RekapScreenState();
}

class _RekapScreenState extends State<RekapScreen> {
  final _api = ApiService();

  final _now = DateTime.now();
  late int _bulan;
  late int _tahun;

  Map<String, dynamic>? _data;
  bool _loading = false;

  static const _bulanLabels = [
    '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  @override
  void initState() {
    super.initState();
    _bulan = _now.month;
    _tahun = _now.year;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await _api.get('/rekap/bulanan',
          params: {'bulan': _bulan, 'tahun': _tahun});
      if (!mounted) return;
      setState(() {
        _data = res.data as Map<String, dynamic>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat rekap', type: AlertType.error);
    }
  }

  void _prevBulan() {
    setState(() {
      if (_bulan == 1) {
        _bulan = 12;
        _tahun--;
      } else {
        _bulan--;
      }
    });
    _load();
  }

  void _nextBulan() {
    final next = DateTime(_tahun, _bulan + 1);
    if (next.isAfter(_now)) return;
    setState(() {
      if (_bulan == 12) {
        _bulan = 1;
        _tahun++;
      } else {
        _bulan++;
      }
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isCurrentMonth = _bulan == _now.month && _tahun == _now.year;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rekap Kehadiran'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Navigasi bulan
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded,
                      color: Colors.white, size: 28),
                  onPressed: _prevBulan,
                ),
                Text(
                  '${_bulanLabels[_bulan]} $_tahun',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.chevron_right_rounded,
                      color: isCurrentMonth
                          ? Colors.white38
                          : Colors.white,
                      size: 28),
                  onPressed: isCurrentMonth ? null : _nextBulan,
                ),
              ],
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _data == null
                    ? const Center(
                        child: Text('Tidak ada data',
                            style: TextStyle(color: AppColors.textSecondary)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _buildSummaryCard(),
                              const SizedBox(height: 16),
                              _buildProgressCard(),
                              const SizedBox(height: 16),
                              _buildDetailCard(),
                              const SizedBox(height: 40),
                            ],
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final r = _data!['ringkasan'] as Map<String, dynamic>;
    final hariKerja = _data!['hari_kerja'] as int;
    final rataJam = _data!['rata_jam_kerja'] as String;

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
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Ringkasan Bulan Ini',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary)),
                Text('$hariKerja hari kerja',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
              // Grid statistik — responsif dengan LayoutBuilder
                LayoutBuilder(
                  builder: (ctx, constraints) {
                    final itemW = (constraints.maxWidth - 20) / 3;
                    final itemH = itemW * 0.95;
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _statItem('Hadir', '${r['hadir']}',
                            AppColors.success, Icons.check_circle_rounded, itemW, itemH),
                        _statItem('Terlambat', '${r['terlambat']}',
                            AppColors.warning, Icons.access_time_rounded, itemW, itemH),
                        _statItem('Tidak Hadir', '${r['tidak_hadir']}',
                            AppColors.error, Icons.cancel_rounded, itemW, itemH),
                        _statItem('Cuti', '${r['cuti']}',
                            AppColors.accent, Icons.beach_access_rounded, itemW, itemH),
                        _statItem('Izin', '${r['izin']}',
                            AppColors.primary, Icons.assignment_rounded, itemW, itemH),
                        _statItem('Sakit', '${r['sakit']}',
                            const Color(0xFFE91E63), Icons.local_hospital_rounded, itemW, itemH),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 12),

                // Rata-rata jam kerja
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.timer_outlined,
                            size: 16, color: AppColors.textSecondary),
                        SizedBox(width: 6),
                        Text('Rata-rata jam kerja',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ),
                    Text(
                      rataJam,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, Color color, IconData icon,
      double width, double height) {
    return SizedBox(
      width: width,
      height: height,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard() {
    final persen = (_data!['persentase_kehadiran'] as num).toDouble();
    final r = _data!['ringkasan'] as Map<String, dynamic>;
    final totalHadir = r['total_hadir'] as int;
    final hariKerja = _data!['hari_kerja'] as int;

    Color progressColor;
    String label;
    if (persen >= 90) {
      progressColor = AppColors.success;
      label = 'Sangat Baik';
    } else if (persen >= 75) {
      progressColor = AppColors.warning;
      label = 'Cukup';
    } else {
      progressColor = AppColors.error;
      label = 'Perlu Perhatian';
    }

    return Container(
      padding: const EdgeInsets.all(16),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Tingkat Kehadiran',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.textPrimary)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: progressColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: progressColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: persen / 100,
              minHeight: 12,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$totalHadir dari $hariKerja hari kerja',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary),
              ),
              Text(
                '${persen.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: progressColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard() {
    final detail = (_data!['detail'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    if (detail.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Text('Belum ada data kehadiran bulan ini',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
        ),
      );
    }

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
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text('Detail Kehadiran',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary)),
          ),
          const Divider(height: 1, color: AppColors.border),
          ...detail.map((d) => _buildDetailRow(d)),
        ],
      ),
    );
  }

  Widget _buildDetailRow(Map<String, dynamic> d) {
    final status = d['status'] as String;
    final statusColors = {
      'hadir': AppColors.success,
      'terlambat': AppColors.warning,
      'pulang_awal': AppColors.warning,
      'tidak_hadir': AppColors.error,
    };
    final statusLabels = {
      'hadir': 'Hadir',
      'terlambat': 'Terlambat',
      'pulang_awal': 'Pulang Awal',
      'tidak_hadir': 'Tidak Hadir',
    };
    final color = statusColors[status] ?? AppColors.textSecondary;
    final label = statusLabels[status] ?? status;

    DateTime? dt;
    try {
      dt = DateTime.parse(d['tanggal'] as String);
    } catch (_) {}

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(
        children: [
          // Tanggal
          SizedBox(
            width: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dt != null
                      ? DateFormat('d MMM', 'id_ID').format(dt)
                      : d['tanggal'] as String? ?? '-',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: AppColors.textPrimary),
                ),
                if (dt != null)
                  Text(
                    DateFormat('EEE', 'id_ID').format(dt),
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),

          // Jam masuk - pulang
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.login_rounded,
                        size: 12, color: AppColors.success),
                    const SizedBox(width: 4),
                    Text(
                      d['check_in'] as String? ?? '--:--',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textPrimary),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.logout_rounded,
                        size: 12, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      d['check_out'] as String? ?? '--:--',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                if (d['keterangan'] != null)
                  Text(
                    d['keterangan'] as String,
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        height: 1.3),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),

          // Status badge
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              label,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: color),
            ),
          ),
        ],
      ),
    );
  }
}
