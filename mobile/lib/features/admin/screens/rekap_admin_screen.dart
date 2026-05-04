import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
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
  String _sortBy = 'nama'; // nama | kehadiran | terlambat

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
      final data = await _service.getRekapSemua(bulan: _bulan, tahun: _tahun);
      if (!mounted) return;
      setState(() {
        _data = data;
        _sort();
        _loading = false;
      });
    } catch (e) {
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
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded, color: Colors.white),
            tooltip: 'Urutkan',
            onSelected: (v) => setState(() { _sortBy = v; _sort(); }),
            itemBuilder: (_) => [
              _sortItem('nama', 'Nama A-Z', Icons.sort_by_alpha_rounded),
              _sortItem('kehadiran', 'Kehadiran Tertinggi', Icons.trending_up_rounded),
              _sortItem('terlambat', 'Terlambat Terbanyak', Icons.access_time_rounded),
            ],
          ),
        ],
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
                  icon: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 28),
                  onPressed: _prevBulan,
                ),
                Text(
                  '${_bulanLabels[_bulan]} $_tahun',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                ),
                IconButton(
                  icon: Icon(Icons.chevron_right_rounded,
                      color: isCurrentMonth ? Colors.white38 : Colors.white, size: 28),
                  onPressed: isCurrentMonth ? null : _nextBulan,
                ),
              ],
            ),
          ),

          // Summary bar
          if (!_loading && _data.isNotEmpty) _buildSummaryBar(),

          // List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _data.isEmpty
                    ? const Center(
                        child: Text('Tidak ada data',
                            style: TextStyle(color: AppColors.textSecondary)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                          itemCount: _data.length,
                          itemBuilder: (ctx, i) => _buildCard(_data[i], i + 1),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _sortItem(String value, String label, IconData icon) {
    return PopupMenuItem(
      value: value,
      child: Row(children: [
        Icon(icon, size: 18, color: _sortBy == value ? AppColors.primary : AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(
          color: _sortBy == value ? AppColors.primary : AppColors.textPrimary,
          fontWeight: _sortBy == value ? FontWeight.w600 : FontWeight.normal,
        )),
      ]),
    );
  }

  Widget _buildSummaryBar() {
    int totalHadir = 0, totalTerlambat = 0, totalTidakHadir = 0;
    for (final d in _data) {
      final r = d['ringkasan'] as Map<String, dynamic>;
      totalHadir += r['total_hadir'] as int;
      totalTerlambat += r['terlambat'] as int;
      totalTidakHadir += r['tidak_hadir'] as int;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: Colors.white,
      child: Row(
        children: [
          _summaryChip('${_data.length} Pegawai', AppColors.primary, Icons.people_rounded),
          const SizedBox(width: 8),
          _summaryChip('$totalHadir Hadir', AppColors.success, Icons.check_circle_rounded),
          const SizedBox(width: 8),
          _summaryChip('$totalTerlambat Terlambat', AppColors.warning, Icons.access_time_rounded),
          const SizedBox(width: 8),
          _summaryChip('$totalTidakHadir Absen', AppColors.error, Icons.cancel_rounded),
        ],
      ),
    );
  }

  Widget _summaryChip(String label, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> d, int rank) {
    final user = d['user'] as Map<String, dynamic>;
    final r = d['ringkasan'] as Map<String, dynamic>;
    final persen = (d['persentase_kehadiran'] as num).toDouble();
    final hariKerja = d['hari_kerja'] as int;

    final roleLabels = {
      'admin': 'Admin', 'pegawai': 'Pegawai', 'magang': 'Magang',
      'satpam': 'Satpam', 'supir': 'Supir', 'office_boy': 'Office Boy',
    };
    final roleColors = {
      'admin': AppColors.error, 'pegawai': AppColors.primary,
      'magang': AppColors.accent, 'satpam': AppColors.warning,
      'supir': AppColors.warning, 'office_boy': AppColors.warning,
    };
    final role = user['role'] as String;
    final color = roleColors[role] ?? AppColors.primary;

    Color progressColor;
    if (persen >= 90) {
      progressColor = AppColors.success;
    } else if (persen >= 75) {
      progressColor = AppColors.warning;
    } else {
      progressColor = AppColors.error;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 8, offset: const Offset(0, 2),
        )],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: avatar + nama + role
            Row(
              children: [
                // Rank
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: rank <= 3
                        ? [AppColors.warning, AppColors.textSecondary, const Color(0xFFCD7F32)][rank - 1].withValues(alpha: 0.15)
                        : AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  child: Center(child: Text('$rank',
                      style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700,
                        color: rank <= 3
                            ? [AppColors.warning, AppColors.textSecondary, const Color(0xFFCD7F32)][rank - 1]
                            : AppColors.textSecondary,
                      ))),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  radius: 20,
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Text(
                    (user['nama'] as String)[0].toUpperCase(),
                    style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user['nama'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(roleLabels[role] ?? role,
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                // Persentase
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${persen.toStringAsFixed(0)}%',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: progressColor)),
                    Text('${r['total_hadir']}/$hariKerja hari',
                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: persen / 100,
                minHeight: 6,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),

            const SizedBox(height: 10),

            // Stats row — responsif
            LayoutBuilder(
              builder: (ctx, constraints) {
                final chipW = (constraints.maxWidth - 18) / 4;
                return Row(
                  children: [
                    _statChip('${r['hadir']}', 'Hadir', AppColors.success, chipW),
                    const SizedBox(width: 6),
                    _statChip('${r['terlambat']}', 'Terlambat', AppColors.warning, chipW),
                    const SizedBox(width: 6),
                    _statChip('${r['tidak_hadir']}', 'Absen', AppColors.error, chipW),
                    const SizedBox(width: 6),
                    _statChip(
                      '${(r['cuti'] as int) + (r['izin'] as int) + (r['sakit'] as int)}',
                      'Izin/Cuti', AppColors.primary, chipW,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _statChip(String value, String label, Color color, double width) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w800, color: color)),
            ),
            Text(label,
                style: const TextStyle(
                    fontSize: 9, color: AppColors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
