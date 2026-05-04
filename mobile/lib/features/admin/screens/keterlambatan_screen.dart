import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../admin_service.dart';

class KeterlambatanScreen extends StatefulWidget {
  const KeterlambatanScreen({super.key});

  @override
  State<KeterlambatanScreen> createState() => _KeterlambatanScreenState();
}

class _KeterlambatanScreenState extends State<KeterlambatanScreen> {
  final _service = AdminService();
  final _now = DateTime.now();

  late int _bulan;
  late int _tahun;

  Map<String, dynamic>? _data;
  bool _loading = false;
  String? _expandedUserId;

  static const _bulanLabels = [
    '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  static const _roleLabels = {
    'admin': 'Admin', 'pegawai': 'Pegawai', 'magang': 'Magang',
    'satpam': 'Satpam', 'supir': 'Supir', 'office_boy': 'Office Boy',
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
      final data = await _service.getLaporanKeterlambatan(
          bulan: _bulan, tahun: _tahun);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context,
          message: 'Gagal memuat laporan', type: AlertType.error);
    }
  }

  void _prevBulan() {
    setState(() {
      if (_bulan == 1) { _bulan = 12; _tahun--; } else { _bulan--; }
    });
    _load();
  }

  void _nextBulan() {
    final next = DateTime(_tahun, _bulan + 1);
    if (next.isAfter(_now)) return;
    setState(() {
      if (_bulan == 12) { _bulan = 1; _tahun++; } else { _bulan++; }
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isCurrentMonth = _bulan == _now.month && _tahun == _now.year;
    final dataList = (_data?['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final totalKejadian = _data?['total_kejadian'] as int? ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Laporan Keterlambatan'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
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
                  icon: const Icon(Icons.chevron_left_rounded,
                      color: Colors.white, size: 28),
                  onPressed: _prevBulan,
                ),
                Text(
                  '${_bulanLabels[_bulan]} $_tahun',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700),
                ),
                IconButton(
                  icon: Icon(Icons.chevron_right_rounded,
                      color: isCurrentMonth ? Colors.white38 : Colors.white,
                      size: 28),
                  onPressed: isCurrentMonth ? null : _nextBulan,
                ),
              ],
            ),
          ),

          // Summary
          if (!_loading && _data != null)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  _summaryItem(
                    '${dataList.length}',
                    'Pegawai Terlambat',
                    AppColors.warning,
                    Icons.people_rounded,
                  ),
                  const SizedBox(width: 12),
                  _summaryItem(
                    '$totalKejadian',
                    'Total Kejadian',
                    AppColors.error,
                    Icons.access_time_rounded,
                  ),
                  const SizedBox(width: 12),
                  _summaryItem(
                    dataList.isEmpty
                        ? '0'
                        : '${(totalKejadian / dataList.length).toStringAsFixed(1)}x',
                    'Rata-rata',
                    AppColors.primary,
                    Icons.bar_chart_rounded,
                  ),
                ],
              ),
            ),

          // List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : dataList.isEmpty
                    ? _buildEmpty()
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: dataList.length,
                          itemBuilder: (ctx, i) =>
                              _buildCard(dataList[i], i + 1),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(
      String value, String label, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: color)),
            Text(label,
                style: const TextStyle(
                    fontSize: 10, color: AppColors.textSecondary),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline_rounded,
              size: 64, color: AppColors.success),
          const SizedBox(height: 12),
          const Text(
            'Tidak ada keterlambatan bulan ini!',
            style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 15,
                fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          const Text(
            'Semua pegawai hadir tepat waktu.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> d, int rank) {
    final userId = d['user_id'] as String;
    final nama = d['nama'] as String;
    final role = d['role'] as String;
    final total = d['total_terlambat'] as int;
    final detail =
        (d['detail'] as List).cast<Map<String, dynamic>>();
    final isExpanded = _expandedUserId == userId;

    // Warna berdasarkan frekuensi
    Color rankColor;
    if (total >= 5) {
      rankColor = AppColors.error;
    } else if (total >= 3) {
      rankColor = AppColors.warning;
    } else {
      rankColor = AppColors.textSecondary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: total >= 5
            ? Border.all(color: AppColors.error.withValues(alpha: 0.3))
            : null,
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
          // Header — tap untuk expand
          InkWell(
            onTap: () => setState(() =>
                _expandedUserId = isExpanded ? null : userId),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // Rank badge
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: rankColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text('$rank',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: rankColor)),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Avatar
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        AppColors.warning.withValues(alpha: 0.12),
                    child: Text(
                      nama[0].toUpperCase(),
                      style: const TextStyle(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w700,
                          fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nama,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        Text(
                          _roleLabels[role] ?? role,
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),

                  // Total badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: rankColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time_rounded,
                            size: 14, color: rankColor),
                        const SizedBox(width: 4),
                        Text(
                          '$total×',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: rankColor),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 4),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          // Detail (expandable)
          if (isExpanded) ...[
            const Divider(height: 1, color: AppColors.border),
            ...detail.map((d) => _buildDetailRow(d)),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(Map<String, dynamic> d) {
    final tanggal = d['tanggal'] as String? ?? '-';
    final jamMasuk = d['jam_masuk'] as String? ?? '-';
    final menit = d['menit_terlambat'] as int? ?? 0;
    final keterangan = d['keterangan'] as String?;

    // Parse alasan dari keterangan
    String alasan = '-';
    if (keterangan != null && keterangan.contains('Alasan:')) {
      alasan = keterangan.split('Alasan:').last.trim();
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: const BoxDecoration(
        border: Border(
            bottom: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tanggal
          SizedBox(
            width: 70,
            child: Text(
              tanggal,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary),
            ),
          ),

          // Jam + menit terlambat
          SizedBox(
            width: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(jamMasuk,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textPrimary)),
                if (menit > 0)
                  Text('+$menit mnt',
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.error,
                          fontWeight: FontWeight.w600)),
              ],
            ),
          ),

          // Alasan
          Expanded(
            child: Text(
              alasan,
              style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.4),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
