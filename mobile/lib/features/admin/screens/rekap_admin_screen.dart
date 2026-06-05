import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/month_picker_dialog.dart';
import '../admin_service.dart';

class RekapAdminScreen extends StatefulWidget {
  const RekapAdminScreen({super.key});
  @override
  State<RekapAdminScreen> createState() => _RekapAdminScreenState();
}

class _RekapAdminScreenState extends State<RekapAdminScreen> {
  final _service = AdminService();
  final _now = DateTime.now();

  late int _bulan;
  late int _tahun;
  List<Map<String, dynamic>> _data = [];
  bool _loading = false;
  String _sortBy = 'nama';

  static const _bulanLabels = [
    '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  static const _roleLabels = {
    'admin': 'Admin', 'pegawai': 'Pegawai', 'magang': 'Magang',
    'satpam': 'Satpam', 'supir': 'Supir', 'office_boy': 'Office Boy',
  };

  static const _roleColors = {
    'admin': AppColors.error,
    'pegawai': AppColors.primary,
    'magang': AppColors.accent,
    'satpam': Color(0xFFF59E0B),
    'supir': Color(0xFFF59E0B),
    'office_boy': Color(0xFFF59E0B),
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
      final data = await _service.getRekapSemua(bulan: _bulan, tahun: _tahun);
      if (!mounted) return;
      setState(() { _data = data; _sort(); _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat rekap', type: AlertType.error);
    }
  }

  void _sort() {
    _data.sort((a, b) {
      final ua = a['user'] as Map<String, dynamic>;
      final ub = b['user'] as Map<String, dynamic>;
      final ra = a['ringkasan'] as Map<String, dynamic>;
      final rb = b['ringkasan'] as Map<String, dynamic>;
      return switch (_sortBy) {
        'kehadiran' => (rb['total_hadir'] as int).compareTo(ra['total_hadir'] as int),
        'terlambat' => (rb['terlambat'] as int).compareTo(ra['terlambat'] as int),
        _ => (ua['nama'] as String).compareTo(ub['nama'] as String),
      };
    });
  }

  void _prevBulan() {
    setState(() {
      _bulan == 1 ? (_bulan = 12, _tahun--) : _bulan--;
    });
    _load();
  }

  void _nextBulan() {
    if (DateTime(_tahun, _bulan + 1).isAfter(_now)) return;
    setState(() {
      _bulan == 12 ? (_bulan = 1, _tahun++) : _bulan++;
    });
    _load();
  }

  // Hitung summary
  Map<String, int> get _summary {
    int hadir = 0, terlambat = 0, absen = 0, bebasPresensi = 0;
    for (final d in _data) {
      final r = d['ringkasan'] as Map<String, dynamic>;
      hadir += r['total_hadir'] as int;
      terlambat += r['terlambat'] as int;
      absen += r['tidak_hadir'] as int;
      bebasPresensi +=
          (r['cuti'] as int) +
          (r['izin'] as int) +
          (r['sakit'] as int) +
          (r['dinas_luar_kota'] as int? ?? 0);
    }
    return {
      'hadir': hadir,
      'terlambat': terlambat,
      'absen': absen,
      'bebas_presensi': bebasPresensi,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isCurrentMonth = _bulan == _now.month && _tahun == _now.year;

    return Column(children: [
      // Header navigasi bulan (tanpa Scaffold — sudah ada di parent)
      _buildHeader(isCurrentMonth),

      // Konten
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _data.isEmpty
                ? _buildEmpty()
                : RefreshIndicator(
                    onRefresh: _load,
                    child: CustomScrollView(slivers: [
                      SliverToBoxAdapter(child: _buildSummarySection()),
                      SliverToBoxAdapter(child: _buildSortBar()),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) => _buildCard(_data[i], i + 1),
                            childCount: _data.length,
                          ),
                        ),
                      ),
                    ]),
                  ),
      ),
    ]);
  }

  Widget _buildHeader(bool isCurrentMonth) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.05),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded, color: AppColors.primary, size: 28),
          onPressed: _prevBulan,
        ),
        Expanded(
          child: GestureDetector(
            onTap: _openMonthPicker,
            child: Column(children: [
              // Label kecil di atas
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.bar_chart_rounded, color: AppColors.primary, size: 13),
                const SizedBox(width: 4),
                const Text('Rekap Kehadiran',
                    style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w500)),
              ]),
              const SizedBox(height: 4),
              // Bulan + tahun besar
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(
                  '${_bulanLabels[_bulan]} ',
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3),
                ),
                Text(
                  '$_tahun',
                  style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 18,
                      fontWeight: FontWeight.w400),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2), width: 1),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.calendar_month_rounded,
                        color: AppColors.primary, size: 11),
                    SizedBox(width: 3),
                    Text('Pilih',
                        style: TextStyle(
                            color: AppColors.primary,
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
              color: isCurrentMonth ? AppColors.border : AppColors.primary, size: 28),
          onPressed: isCurrentMonth ? null : _nextBulan,
        ),
      ]),
    );
  }

  Future<void> _openMonthPicker() async {
    final result = await showMonthPicker(
      context: context,
      initialBulan: _bulan,
      initialTahun: _tahun,
      accentColor: AppColors.primary,
    );
    if (result != null && mounted) {
      setState(() {
        _bulan = result.bulan;
        _tahun = result.tahun;
      });
      _load();
    }
  }

  Widget _buildSummarySection() {
    if (_data.isEmpty) return const SizedBox.shrink();
    final s = _summary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${_data.length} Pegawai',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          Text('${_bulanLabels[_bulan]} $_tahun',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _summaryCard('${s['hadir']}', 'Total Hadir', AppColors.success, Icons.check_circle_rounded),
          const SizedBox(width: 10),
          _summaryCard('${s['terlambat']}', 'Terlambat', const Color(0xFFF59E0B), Icons.access_time_rounded),
          const SizedBox(width: 10),
          _summaryCard('${s['absen']}', 'Absen', AppColors.error, Icons.cancel_rounded),
          const SizedBox(width: 10),
          _summaryCard(
            '${s['bebas_presensi']}',
            'Bebas Presensi',
            AppColors.primary,
            Icons.event_available_rounded,
          ),
        ]),
        const SizedBox(height: 16),
      ]),
    );
  }

  Widget _summaryCard(String value, String label, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 9, color: AppColors.textSecondary, height: 1.2),
              textAlign: TextAlign.center, maxLines: 2),
        ]),
      ),
    );
  }

  Widget _buildSortBar() {
    final options = [
      ('nama', 'Nama', Icons.sort_by_alpha_rounded),
      ('kehadiran', 'Kehadiran', Icons.trending_up_rounded),
      ('terlambat', 'Terlambat', Icons.access_time_rounded),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(children: [
        const Text('Urutkan:', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(width: 8),
        ...options.map((o) {
          final (val, label, icon) = o;
          final active = _sortBy == val;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: () => setState(() { _sortBy = val; _sort(); }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: active ? AppColors.primary : AppColors.border),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: 12, color: active ? Colors.white : AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(label, style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600,
                      color: active ? Colors.white : AppColors.textSecondary)),
                ]),
              ),
            ),
          );
        }),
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
          child: const Icon(Icons.bar_chart_rounded, size: 36, color: AppColors.border),
        ),
        const SizedBox(height: 16),
        const Text('Tidak ada data rekap',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        Text('${_bulanLabels[_bulan]} $_tahun',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
      ]),
    );
  }

  Widget _buildCard(Map<String, dynamic> d, int rank) {
    final user = d['user'] as Map<String, dynamic>;
    final r = d['ringkasan'] as Map<String, dynamic>;
    final persen = (d['persentase_kehadiran'] as num).toDouble();
    final hariKerja = d['hari_kerja'] as int;
    final role = user['role'] as String;
    final color = _roleColors[role] ?? AppColors.primary;

    final progressColor = persen >= 90
        ? AppColors.success
        : persen >= 75
            ? const Color(0xFFF59E0B)
            : AppColors.error;

    final hadir = r['hadir'] as int? ?? r['total_hadir'] as int? ?? 0;
    final terlambat = r['terlambat'] as int? ?? 0;
    final absen = r['tidak_hadir'] as int? ?? 0;
    final izinTotal = (r['cuti'] as int? ?? 0) + (r['izin'] as int? ?? 0) + (r['sakit'] as int? ?? 0);
    final dinas = r['dinas_luar_kota'] as int? ?? 0;
    final bebasPresensi = izinTotal + dinas;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Baris atas: avatar + nama + persentase
          Row(children: [
            // Nomor urut
            Container(
              width: 24, height: 24,
              decoration: BoxDecoration(
                color: rank <= 3
                    ? [const Color(0xFFF59E0B), AppColors.textSecondary, const Color(0xFFCD7F32)][rank - 1].withValues(alpha: 0.15)
                    : AppColors.background,
                shape: BoxShape.circle,
              ),
              child: Center(child: Text('$rank',
                  style: TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w700,
                      color: rank <= 3
                          ? [const Color(0xFFF59E0B), AppColors.textSecondary, const Color(0xFFCD7F32)][rank - 1]
                          : AppColors.textSecondary))),
            ),
            const SizedBox(width: 8),

            // Avatar
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Text((user['nama'] as String)[0].toUpperCase(),
                  style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14)),
            ),
            const SizedBox(width: 10),

            // Nama + role
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(user['nama'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4)),
                  child: Text(_roleLabels[role] ?? role,
                      style: TextStyle(fontSize: 9, color: color, fontWeight: FontWeight.w600)),
                ),
                if (bebasPresensi > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Bebas Presensi $bebasPresensi hari',
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ]),
            ])),

            // Persentase
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${persen.toStringAsFixed(0)}%',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: progressColor)),
              Text('${r['total_hadir'] ?? hadir}/$hariKerja hari',
                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
            ]),
          ]),

          const SizedBox(height: 10),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (persen / 100).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: AppColors.border.withValues(alpha: 0.5),
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),

          const SizedBox(height: 10),

          // Stats 4 kotak — responsif dengan LayoutBuilder
          LayoutBuilder(builder: (ctx, constraints) {
            final w = (constraints.maxWidth - 18) / 4;
            return Row(children: [
              _statBox('$hadir', 'Hadir', AppColors.success, w),
              const SizedBox(width: 6),
              _statBox('$terlambat', 'Terlambat', const Color(0xFFF59E0B), w),
              const SizedBox(width: 6),
              _statBox('$absen', 'Absen', AppColors.error, w),
              const SizedBox(width: 6),
              _statBox('$bebasPresensi', 'Bebas', AppColors.primary, w),
            ]);
          }),
        ]),
      ),
    );
  }

  Widget _statBox(String value, String label, Color color, double width) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Column(children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color)),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 9, color: AppColors.textSecondary),
              maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
