import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../admin_service.dart';
import '../models/admin_models.dart';

/// Halaman admin untuk MELIHAT jadwal shift satpam (read-only).
/// Satpam mendaftar shift sendiri melalui aplikasi mereka.
class ShiftManagementScreen extends StatefulWidget {
  const ShiftManagementScreen({super.key});

  @override
  State<ShiftManagementScreen> createState() => _ShiftManagementScreenState();
}

class _ShiftManagementScreenState extends State<ShiftManagementScreen>
    with SingleTickerProviderStateMixin {
  final _service = AdminService();
  late TabController _tabController;

  List<Map<String, dynamic>> _shifts = [];
  List<Map<String, dynamic>> _schedules = [];
  bool _loading = true;
  String? _filterUserId;
  List<Map<String, dynamic>> _satpamList = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _service.getShifts(),
        _service.getSchedules(),
        _service.getSatpamList(),
      ]);
      if (!mounted) return;
      setState(() {
        _shifts = results[0] as List<Map<String, dynamic>>;
        _schedules = results[1] as List<Map<String, dynamic>>;
        _satpamList = (results[2] as List<UserModel>)
            .map((u) => {'id': u.id, 'nama': u.namaLengkap})
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat data', type: AlertType.error);
    }
  }

  String _formatTanggal(String s) {
    try {
      return DateFormat('EEE, d MMM yyyy', 'id_ID').format(DateTime.parse(s));
    } catch (_) {
      return s;
    }
  }

  Color _shiftColor(String kode) => switch (kode) {
    'pagi' => AppColors.warning,
    'siang' => AppColors.primary,
    'malam' => const Color(0xFF5C35CC),
    _ => AppColors.textSecondary,
  };

  IconData _shiftIcon(String kode) => switch (kode) {
    'pagi' => Icons.wb_sunny_rounded,
    'siang' => Icons.wb_cloudy_rounded,
    'malam' => Icons.nights_stay_rounded,
    _ => Icons.schedule_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Jadwal Shift Satpam'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAll),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          tabs: const [
            Tab(text: 'Jadwal Aktif'),
            Tab(text: 'Master Shift'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [_buildScheduleTab(), _buildMasterShiftTab()],
            ),
    );
  }

  Widget _buildScheduleTab() {
    // Filter berdasarkan satpam
    final filtered = _filterUserId == null
        ? _schedules
        : _schedules.where((s) => s['user_id'] == _filterUserId).toList();

    return Column(
      children: [
        // Info banner
        Container(
          color: AppColors.primary.withValues(alpha: 0.06),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: const Row(children: [
            Icon(Icons.info_outline_rounded, size: 14, color: AppColors.primary),
            SizedBox(width: 8),
            Expanded(child: Text(
              'Satpam mendaftar shift sendiri melalui aplikasi mereka.',
              style: TextStyle(fontSize: 12, color: AppColors.primary),
            )),
          ]),
        ),

        // Filter chips
        if (_satpamList.isNotEmpty)
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip(null, 'Semua'),
                  ..._satpamList.map((s) => _filterChip(s['id'] as String, s['nama'] as String)),
                ],
              ),
            ),
          ),

        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.event_busy_rounded, size: 64, color: AppColors.border),
                    const SizedBox(height: 12),
                    const Text('Belum ada jadwal shift',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 15)),
                    const SizedBox(height: 8),
                    const Text('Satpam dapat mendaftar shift sendiri\nmelalui aplikasi mereka.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ]),
                )
              : RefreshIndicator(
                  onRefresh: _loadAll,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) => _buildScheduleCard(filtered[i]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String? userId, String label) {
    final selected = _filterUserId == userId;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => setState(() => _filterUserId = userId),
        selectedColor: AppColors.primary,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        checkmarkColor: Colors.white,
        side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
    );
  }

  Widget _buildScheduleCard(Map<String, dynamic> s) {
    final shift = s['shift'] as Map<String, dynamic>;
    final kode = shift['kode'] as String;
    final color = _shiftColor(kode);
    final icon = _shiftIcon(kode);
    final jamMulai = (shift['jam_mulai'] as String).substring(0, 5);
    final jamSelesai = (shift['jam_selesai'] as String).substring(0, 5);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(width: 48, height: 48,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 24)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(s['nama_satpam'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary))),
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(shift['nama'] as String,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color))),
            ]),
            const SizedBox(height: 4),
            Text(_formatTanggal(s['tanggal'] as String),
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.access_time_rounded, size: 12, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text('$jamMulai – $jamSelesai WIB',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
            ]),
          ])),
        ]),
      ),
    );
  }

  Widget _buildMasterShiftTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _shifts.length,
      itemBuilder: (ctx, i) {
        final s = _shifts[i];
        final kode = s['kode'] as String;
        final color = _shiftColor(kode);
        final icon = _shiftIcon(kode);
        final jamMulai = (s['jam_mulai'] as String).substring(0, 5);
        final jamSelesai = (s['jam_selesai'] as String).substring(0, 5);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Row(children: [
            Container(width: 52, height: 52,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 26)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s['nama'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.access_time_rounded, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text('$jamMulai – $jamSelesai WIB',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                const SizedBox(width: 12),
                const Icon(Icons.timer_outlined, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text('${s['durasi_jam']} jam',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              ]),
            ])),
          ]),
        );
      },
    );
  }
}
