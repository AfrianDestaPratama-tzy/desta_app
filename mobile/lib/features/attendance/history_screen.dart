import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';
import 'attendance_service.dart';
import 'models/attendance_model.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _service = AttendanceService();
  final _scrollCtrl = ScrollController();

  List<AttendanceRecord> _records = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 1;
  String? _filterStatus;
  bool _bebasPresensiHariIni = false;
  String? _leaveJenisHariIni;

  static const _statuses = <(String?, String, Color)>[
    (null, 'Semua', AppColors.primary),
    ('hadir', 'Hadir', AppColors.success),
    ('terlambat', 'Terlambat', Color(0xFFF59E0B)),
    ('tidak_hadir', 'Tidak Hadir', AppColors.error),
  ];

  static const _statusColors = {
    'hadir': AppColors.success,
    'terlambat': Color(0xFFF59E0B),
    'tidak_hadir': AppColors.error,
    'pulang_awal': Color(0xFFF59E0B),
  };
  static const _statusLabels = {
    'hadir': 'Hadir',
    'terlambat': 'Terlambat',
    'tidak_hadir': 'Tidak Hadir',
    'pulang_awal': 'Pulang Awal',
  };

  @override
  void initState() {
    super.initState();
    _load();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
            _scrollCtrl.position.maxScrollExtent - 200 &&
        !_loadingMore && _hasMore) {
      _loadMore();
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() { _records = []; _page = 1; _hasMore = true; _loading = true; });
    }
    try {
      Map<String, dynamic> statusHariIni = const {};
      try {
        statusHariIni = await _service.getStatusHariIni();
      } catch (_) {}
      final data = await _service.getHistory(
          status: _filterStatus, page: _page, limit: 20);
      if (!mounted) return;
      final leaveHariIni = statusHariIni['leave_hari_ini'] as Map<String, dynamic>?;
      setState(() {
        _records.addAll(data);
        _hasMore = data.length == 20;
        _bebasPresensiHariIni = statusHariIni['bebas_presensi'] as bool? ?? false;
        _leaveJenisHariIni = leaveHariIni?['jenis']?.toString();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat riwayat', type: AlertType.error);
    }
  }

  Future<void> _loadMore() async {
    setState(() { _loadingMore = true; _page++; });
    await _load();
    if (mounted) setState(() => _loadingMore = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        _buildHeader(),
        Expanded(child: _buildContent()),
      ]),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
      ),
      child: Column(children: [
        // Title
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, MediaQuery.of(context).padding.top + 12, 16, 8),
          child: const Row(children: [
            Icon(Icons.history_rounded, color: Colors.white, size: 22),
            SizedBox(width: 10),
            Text('Riwayat Kehadiran',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700)),
          ]),
        ),

        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Row(
            children: _statuses.map((s) {
              final (value, label, color) = s;
              final selected = _filterStatus == value;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () {
                    setState(() => _filterStatus = value);
                    _load(reset: true);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(label,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? color : Colors.white)),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ]),
    );
  }

  Widget _buildContent() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_records.isEmpty) {
      return Column(
        children: [
          if (_bebasPresensiHariIni) _buildLeaveInfo(),
          Expanded(child: _buildEmpty()),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        itemCount: _records.length + (_loadingMore ? 1 : 0) + (_bebasPresensiHariIni ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (_bebasPresensiHariIni && i == 0) {
            return _buildLeaveInfo();
          }
          final offsetIndex = _bebasPresensiHariIni ? i - 1 : i;
          if (offsetIndex == _records.length) {
            return const Center(
                child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator()));
          }
          return _buildCard(_records[offsetIndex]);
        },
      ),
    );
  }

  Widget _buildLeaveInfo() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available_rounded, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${_leaveLabel(_leaveJenisHariIni)} disetujui hari ini - presensi tidak wajib.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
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
          child: const Icon(Icons.event_busy_rounded,
              size: 36, color: AppColors.border),
        ),
        const SizedBox(height: 14),
        const Text('Belum ada riwayat kehadiran',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        const Text('Data kehadiran Anda akan muncul di sini',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ]),
    );
  }

  Widget _buildCard(AttendanceRecord r) {
    final dt = r.checkIn ?? r.createdAt;
    final status = r.status;
    final statusColor = _statusColors[status] ?? AppColors.textSecondary;
    final statusLabel = _statusLabels[status] ?? status;
    final fmt = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
    final timeFmt = DateFormat('HH:mm');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header: tanggal + status
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.04),
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16), topRight: Radius.circular(16)),
          ),
          child: Row(children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10)),
              child: Center(
                child: Text(
                  DateFormat('d').format(dt),
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: statusColor),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(fmt.format(dt),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppColors.textPrimary)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20)),
              child: Text(statusLabel,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor)),
            ),
          ]),
        ),

        // Body: jam masuk, pulang, durasi
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _timeBox(
                icon: Icons.login_rounded,
                label: 'Masuk',
                time: r.checkIn != null ? timeFmt.format(r.checkIn!) : '--:--',
                color: AppColors.success,
                filled: r.checkIn != null,
              ),
              const SizedBox(width: 8),
              _timeBox(
                icon: Icons.logout_rounded,
                label: 'Pulang',
                time: r.checkOut != null ? timeFmt.format(r.checkOut!) : '--:--',
                color: AppColors.primary,
                filled: r.checkOut != null,
              ),
              const SizedBox(width: 8),
              _timeBox(
                icon: Icons.timer_outlined,
                label: 'Durasi',
                time: r.durasi != null
                    ? '${r.durasi!.inHours}j ${r.durasi!.inMinutes.remainder(60)}m'
                    : '-',
                color: AppColors.textSecondary,
                filled: r.durasi != null,
              ),
            ]),

            if (r.keterangan != null && r.keterangan!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.notes_rounded,
                      size: 13, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(r.keterangan!,
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.4)),
                  ),
                ]),
              ),
            ],
          ]),
        ),
      ]),
    );
  }

  Widget _timeBox({
    required IconData icon,
    required String label,
    required String time,
    required Color color,
    required bool filled,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: filled ? color.withValues(alpha: 0.06) : AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: filled
                  ? color.withValues(alpha: 0.2)
                  : AppColors.border.withValues(alpha: 0.5)),
        ),
        child: Column(children: [
          Icon(icon, size: 16, color: filled ? color : AppColors.border),
          const SizedBox(height: 4),
          Text(time,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: filled ? color : AppColors.textSecondary)),
          Text(label,
              style: const TextStyle(
                  fontSize: 10, color: AppColors.textSecondary)),
        ]),
      ),
    );
  }

  String _leaveLabel(String? jenis) {
    switch (jenis) {
      case 'cuti':
        return 'Cuti';
      case 'izin':
        return 'Izin';
      case 'sakit':
        return 'Sakit';
      case 'dinas_luar_kota':
        return 'Dinas Luar Kota';
      default:
        return 'Pengajuan';
    }
  }
}
