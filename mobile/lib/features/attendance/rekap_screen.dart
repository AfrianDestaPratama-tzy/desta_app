import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/month_picker_dialog.dart';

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

  static const _statusColors = {
    'hadir': AppColors.success,
    'terlambat': Color(0xFFF59E0B),
    'pulang_awal': Color(0xFFF59E0B),
    'tidak_hadir': AppColors.error,
    'cuti': AppColors.accent,
    'izin': AppColors.primary,
    'sakit': Color(0xFFE91E63),
    'dinas_luar_kota': Color(0xFFF59E0B),
  };
  static const _statusLabels = {
    'hadir': 'Hadir',
    'terlambat': 'Terlambat',
    'pulang_awal': 'Pulang Awal',
    'tidak_hadir': 'Tidak Hadir',
    'cuti': 'Cuti',
    'izin': 'Izin',
    'sakit': 'Sakit',
    'dinas_luar_kota': 'Dinas Luar Kota',
  };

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
      setState(() { _data = res.data as Map<String, dynamic>; _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat rekap', type: AlertType.error);
    }
  }

  void _prevBulan() {
    setState(() { _bulan == 1 ? (_bulan = 12, _tahun--) : _bulan--; });
    _load();
  }

  void _nextBulan() {
    if (DateTime(_tahun, _bulan + 1).isAfter(_now)) return;
    setState(() { _bulan == 12 ? (_bulan = 1, _tahun++) : _bulan++; });
    _load();
  }

  Future<void> _openMonthPicker() async {
    final result = await showMonthPicker(
      context: context,
      initialBulan: _bulan,
      initialTahun: _tahun,
      accentColor: AppColors.primary,
    );
    if (result != null && mounted) {
      setState(() { _bulan = result.bulan; _tahun = result.tahun; });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCurrentMonth = _bulan == _now.month && _tahun == _now.year;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        _buildHeader(isCurrentMonth),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _data == null
                  ? _buildEmpty()
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                        child: Column(children: [
                          _buildSummaryCards(),
                          const SizedBox(height: 14),
                          _buildProgressCard(),
                          const SizedBox(height: 14),
                          _buildDetailCard(),
                        ]),
                      ),
                    ),
        ),
      ]),
    );
  }

  Widget _buildHeader(bool isCurrentMonth) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
          8, MediaQuery.of(context).padding.top + 8, 8, 14),
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 28),
          onPressed: _prevBulan,
        ),
        Expanded(
          child: GestureDetector(
            onTap: _openMonthPicker,
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.bar_chart_rounded, color: Colors.white70, size: 13),
                const SizedBox(width: 4),
                const Text('Rekap Kehadiran',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500)),
              ]),
              const SizedBox(height: 4),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${_bulanLabels[_bulan]} ',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
                Text('$_tahun',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 20,
                        fontWeight: FontWeight.w400)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.calendar_month_rounded,
                        color: Colors.white, size: 11),
                    SizedBox(width: 3),
                    Text('Pilih',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),
            ]),
          ),
        ),
        IconButton(
          icon: Icon(Icons.chevron_right_rounded,
              color: isCurrentMonth ? Colors.white30 : Colors.white, size: 28),
          onPressed: isCurrentMonth ? null : _nextBulan,
        ),
      ]),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
              color: AppColors.border.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(20)),
          child: const Icon(Icons.bar_chart_rounded,
              size: 36, color: AppColors.border),
        ),
        const SizedBox(height: 14),
        const Text('Tidak ada data rekap',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        Text('${_bulanLabels[_bulan]} $_tahun',
            style: const TextStyle(
                fontSize: 12, color: AppColors.textSecondary)),
      ]),
    );
  }

  Widget _buildSummaryCards() {
    final r = _data!['ringkasan'] as Map<String, dynamic>;
    final hariKerja = _data!['hari_kerja'] as int;
    final rataJam = _data!['rata_jam_kerja'] as String? ?? '-';

    final stats = [
      ('${r['hadir']}', 'Hadir', AppColors.success, Icons.check_circle_rounded),
      ('${r['terlambat']}', 'Terlambat', const Color(0xFFF59E0B), Icons.access_time_rounded),
      ('${r['tidak_hadir']}', 'Absen', AppColors.error, Icons.cancel_rounded),
      ('${r['cuti']}', 'Cuti', AppColors.accent, Icons.beach_access_rounded),
      ('${r['izin']}', 'Izin', AppColors.primary, Icons.assignment_rounded),
      ('${r['sakit']}', 'Sakit', const Color(0xFFE91E63), Icons.local_hospital_rounded),
      ('${r['dinas_luar_kota']}', 'Dinas', const Color(0xFFF59E0B), Icons.flight_takeoff_rounded),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Ringkasan Bulan Ini',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.textPrimary)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8)),
                child: Text('$hariKerja hari kerja',
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),

        // Grid 3x2
        Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(builder: (ctx, constraints) {
            final w = (constraints.maxWidth - 20) / 3;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: stats.map((s) {
                final (value, label, color, icon) = s;
                return SizedBox(
                  width: w,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: color.withValues(alpha: 0.15)),
                    ),
                    child: Column(children: [
                      Icon(icon, color: color, size: 18),
                      const SizedBox(height: 5),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(value,
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: color)),
                      ),
                      const SizedBox(height: 2),
                      Text(label,
                          style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500),
                          textAlign: TextAlign.center),
                    ]),
                  ),
                );
              }).toList(),
            );
          }),
        ),

        // Rata-rata jam kerja
        Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(children: [
                Icon(Icons.timer_outlined, size: 15, color: AppColors.textSecondary),
                SizedBox(width: 6),
                Text('Rata-rata jam kerja',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              ]),
              Text(rataJam,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildProgressCard() {
    final persen = (_data!['persentase_kehadiran'] as num).toDouble();
    final r = _data!['ringkasan'] as Map<String, dynamic>;
    final totalHadir = r['total_hadir'] as int;
    final hariKerja = _data!['hari_kerja'] as int;

    final Color progressColor;
    final String label;
    if (persen >= 90) {
      progressColor = AppColors.success;
      label = '🌟 Sangat Baik';
    } else if (persen >= 75) {
      progressColor = const Color(0xFFF59E0B);
      label = '👍 Cukup Baik';
    } else {
      progressColor = AppColors.error;
      label = '⚠ Perlu Perhatian';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Tingkat Kehadiran',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.textPrimary)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: progressColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20)),
            child: Text(label,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: progressColor)),
          ),
        ]),
        const SizedBox(height: 14),

        // Persentase besar
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${persen.toStringAsFixed(1)}%',
              style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: progressColor,
                  height: 1)),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('$totalHadir / $hariKerja hari',
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondary)),
          ),
        ]),
        const SizedBox(height: 10),

        // Progress bar
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (persen / 100).clamp(0.0, 1.0),
            minHeight: 10,
            backgroundColor: AppColors.border.withValues(alpha: 0.5),
            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
          ),
        ),
      ]),
    );
  }

  Widget _buildDetailCard() {
    final detail = (_data!['detail'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    if (detail.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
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
        boxShadow: [BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(children: [
            const Icon(Icons.list_alt_rounded,
                size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text('Detail Kehadiran',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary)),
            const Spacer(),
            Text('${detail.length} hari',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
          ]),
        ),
        const Divider(height: 1, color: AppColors.border),
        ...detail.map((d) => _buildDetailRow(d)),
      ]),
    );
  }

  Widget _buildDetailRow(Map<String, dynamic> d) {
    final status = d['status'] as String? ?? '';
    final color = _statusColors[status] ?? AppColors.textSecondary;
    final label = _statusLabels[status] ?? status;

    DateTime? dt;
    try { dt = DateTime.parse(d['tanggal'] as String); } catch (_) {}

    final checkIn = d['check_in'] as String? ?? '--:--';
    final checkOut = d['check_out'] as String? ?? '--:--';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
          border: Border(
              bottom: BorderSide(color: AppColors.border, width: 0.5))),
      child: Row(children: [
        // Tanggal
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(
              dt != null ? DateFormat('d').format(dt) : '-',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: color),
            ),
            Text(
              dt != null ? DateFormat('MMM', 'id_ID').format(dt) : '',
              style: TextStyle(fontSize: 9, color: color),
            ),
          ]),
        ),
        const SizedBox(width: 10),

        // Jam masuk & pulang
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.login_rounded, size: 11, color: AppColors.success),
            const SizedBox(width: 3),
            Text(checkIn,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
            const SizedBox(width: 10),
            const Icon(Icons.logout_rounded, size: 11, color: AppColors.primary),
            const SizedBox(width: 3),
            Text(checkOut,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
          ]),
          if (d['keterangan'] != null && (d['keterangan'] as String).isNotEmpty)
            Text(d['keterangan'] as String,
                style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                    height: 1.3),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
        ])),

        // Status badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20)),
          child: Text(label,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: color)),
        ),
      ]),
    );
  }
}
