import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/month_picker_dialog.dart';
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
      setState(() { _data = data; _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat laporan', type: AlertType.error);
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
      accentColor: const Color(0xFFE65100),
    );
    if (result != null && mounted) {
      setState(() { _bulan = result.bulan; _tahun = result.tahun; });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCurrentMonth = _bulan == _now.month && _tahun == _now.year;
    final dataList = (_data?['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final totalKejadian = _data?['total_kejadian'] as int? ?? 0;

    // Tidak pakai Scaffold — sudah ada di parent (_RekapLaporanScreen)
    return Column(children: [
      _buildHeader(isCurrentMonth),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : dataList.isEmpty
                ? _buildEmpty()
                : RefreshIndicator(
                    onRefresh: _load,
                    child: CustomScrollView(slivers: [
                      SliverToBoxAdapter(
                        child: _buildSummary(dataList.length, totalKejadian),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) => _buildCard(dataList[i], i + 1),
                            childCount: dataList.length,
                          ),
                        ),
                      ),
                    ]),
                  ),
      ),
    ]);
  }

  // ── Header navigasi bulan ─────────────────────────────────────────────────
  Widget _buildHeader(bool isCurrentMonth) {
    return Container(
      color: const Color(0xFFE65100).withValues(alpha: 0.06),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded,
              color: Color(0xFFE65100), size: 28),
          onPressed: _prevBulan,
        ),
        Expanded(
          child: GestureDetector(
            onTap: _openMonthPicker,
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.access_time_rounded,
                    color: Color(0xFFE65100), size: 12),
                const SizedBox(width: 4),
                const Text('Laporan Keterlambatan',
                    style: TextStyle(
                        color: Color(0xFFE65100),
                        fontSize: 11,
                        fontWeight: FontWeight.w500)),
              ]),
              const SizedBox(height: 4),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${_bulanLabels[_bulan]} ',
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
                Text('$_tahun',
                    style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 18,
                        fontWeight: FontWeight.w400)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE65100).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: const Color(0xFFE65100).withValues(alpha: 0.2)),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.calendar_month_rounded,
                        color: Color(0xFFE65100), size: 11),
                    SizedBox(width: 3),
                    Text('Pilih',
                        style: TextStyle(
                            color: Color(0xFFE65100),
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
              color: isCurrentMonth
                  ? AppColors.border
                  : const Color(0xFFE65100),
              size: 28),
          onPressed: isCurrentMonth ? null : _nextBulan,
        ),
      ]),
    );
  }

  // ── Summary cards ─────────────────────────────────────────────────────────
  Widget _buildSummary(int jumlahPegawai, int totalKejadian) {
    final rataRata = jumlahPegawai == 0 ? 0.0 : totalKejadian / jumlahPegawai;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(children: [
        _summaryCard('$jumlahPegawai', 'Pegawai\nTerlambat',
            const Color(0xFFF59E0B), Icons.people_rounded),
        const SizedBox(width: 10),
        _summaryCard('$totalKejadian', 'Total\nKejadian',
            AppColors.error, Icons.access_time_rounded),
        const SizedBox(width: 10),
        _summaryCard(rataRata.toStringAsFixed(1), 'Rata-rata\nper Orang',
            AppColors.primary, Icons.bar_chart_rounded),
      ]),
    );
  }

  Widget _summaryCard(String value, String label, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 3),
          Text(label,
              style: const TextStyle(
                  fontSize: 10, color: AppColors.textSecondary, height: 1.3),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  // ── Empty state ───────────────────────────────────────────────────────────
  Widget _buildEmpty() {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(24)),
          child: const Icon(Icons.check_circle_outline_rounded,
              size: 44, color: AppColors.success),
        ),
        const SizedBox(height: 16),
        const Text('Tidak ada keterlambatan!',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
        const SizedBox(height: 6),
        Text('${_bulanLabels[_bulan]} $_tahun — semua hadir tepat waktu',
            style: const TextStyle(
                fontSize: 13, color: AppColors.textSecondary)),
      ]),
    );
  }

  // ── Card pegawai ──────────────────────────────────────────────────────────
  Widget _buildCard(Map<String, dynamic> d, int rank) {
    final userId = d['user_id'] as String;
    final nama = d['nama'] as String;
    final role = d['role'] as String;
    final total = d['total_terlambat'] as int;
    final detail = (d['detail'] as List).cast<Map<String, dynamic>>();
    final isExpanded = _expandedUserId == userId;

    final Color rankColor;
    final Color bgColor;
    if (total >= 5) {
      rankColor = AppColors.error;
      bgColor = AppColors.error.withValues(alpha: 0.03);
    } else if (total >= 3) {
      rankColor = const Color(0xFFF59E0B);
      bgColor = const Color(0xFFF59E0B).withValues(alpha: 0.03);
    } else {
      rankColor = AppColors.textSecondary;
      bgColor = Colors.white;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: total >= 5
            ? Border.all(color: AppColors.error.withValues(alpha: 0.25))
            : Border.all(color: AppColors.border.withValues(alpha: 0.5)),
        boxShadow: [BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(children: [
        // Header baris — tap untuk expand
        InkWell(
          onTap: () => setState(() =>
              _expandedUserId = isExpanded ? null : userId),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(children: [
              // Rank
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                    color: rankColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle),
                child: Center(child: Text('$rank',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: rankColor))),
              ),
              const SizedBox(width: 10),

              // Avatar
              CircleAvatar(
                radius: 18,
                backgroundColor: rankColor.withValues(alpha: 0.12),
                child: Text(nama[0].toUpperCase(),
                    style: TextStyle(
                        color: rankColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
              ),
              const SizedBox(width: 10),

              // Nama + role
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(nama,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                      color: AppColors.border.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(4)),
                  child: Text(_roleLabels[role] ?? role,
                      style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600)),
                ),
              ])),

              // Badge total
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                    color: rankColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.access_time_rounded,
                      size: 13, color: rankColor),
                  const SizedBox(width: 4),
                  Text('$total×',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: rankColor)),
                ]),
              ),
              const SizedBox(width: 4),

              // Expand icon
              AnimatedRotation(
                turns: isExpanded ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary, size: 20),
              ),
            ]),
          ),
        ),

        // Detail expandable
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: _buildDetailSection(detail),
          crossFadeState: isExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
      ]),
    );
  }

  Widget _buildDetailSection(List<Map<String, dynamic>> detail) {
    return Column(children: [
      const Divider(height: 1, color: AppColors.border),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
        child: Row(children: const [
          SizedBox(width: 72,
              child: Text('Tanggal',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary))),
          SizedBox(width: 68,
              child: Text('Jam Masuk',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary))),
          Expanded(
              child: Text('Alasan',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary))),
        ]),
      ),
      ...detail.map((d) => _buildDetailRow(d)),
      const SizedBox(height: 8),
    ]);
  }

  Widget _buildDetailRow(Map<String, dynamic> d) {
    final tanggal = d['tanggal'] as String? ?? '-';
    final jamMasuk = d['jam_masuk'] as String? ?? '-';
    final menit = d['menit_terlambat'] as int? ?? 0;
    final keterangan = d['keterangan'] as String? ?? '';

    String alasan = '-';
    if (keterangan.contains('Alasan:')) {
      alasan = keterangan.split('Alasan:').last.trim();
    }

    String tanggalFmt = tanggal;
    try {
      tanggalFmt = DateFormat('d MMM', 'id_ID').format(DateTime.parse(tanggal));
    } catch (_) {}

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      decoration: const BoxDecoration(
          border: Border(
              bottom: BorderSide(color: AppColors.border, width: 0.5))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 72,
          child: Text(tanggalFmt,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
        ),
        SizedBox(
          width: 68,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(jamMasuk.length >= 5 ? jamMasuk.substring(0, 5) : jamMasuk,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textPrimary)),
            if (menit > 0)
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4)),
                child: Text('+$menit mnt',
                    style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.error,
                        fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
        Expanded(
          child: Text(alasan,
              style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.4),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ),
      ]),
    );
  }
}
