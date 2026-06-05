import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';
import 'leave_service.dart';
import 'models/leave_model.dart';
import 'leave_form_screen.dart';

class LeaveScreen extends StatefulWidget {
  const LeaveScreen({super.key});

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen>
    with SingleTickerProviderStateMixin {
  final _service = LeaveService();
  late TabController _tab;

  List<LeaveRequest> _all = [];
  bool _loading = true;

  static const _jenisColors = {
    'cuti': Color(0xFF0EA5E9),
    'izin': AppColors.primary,
    'sakit': AppColors.error,
    'dinas_luar_kota': Color(0xFFF59E0B),
  };
  static const _jenisIcons = {
    'cuti': Icons.beach_access_rounded,
    'izin': Icons.assignment_rounded,
    'sakit': Icons.local_hospital_rounded,
    'dinas_luar_kota': Icons.flight_takeoff_rounded,
  };

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _service.getRiwayat(limit: 50);
      if (!mounted) return;
      setState(() { _all = data; _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat data', type: AlertType.error);
    }
  }

  List<LeaveRequest> _filtered(String? status) =>
      status == null ? _all : _all.where((r) => r.status == status).toList();

  @override
  Widget build(BuildContext context) {
    final pending = _filtered('pending').length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        _buildHeader(pending),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  controller: _tab,
                  children: [
                    _buildList(null, 'Belum ada pengajuan'),
                    _buildList('pending', 'Tidak ada pengajuan menunggu'),
                    _buildList('disetujui', 'Belum ada yang disetujui'),
                    _buildList('ditolak', 'Tidak ada yang ditolak'),
                  ],
                ),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const LeaveFormScreen()),
          );
          if (result == true) _load();
        },
        backgroundColor: AppColors.primary,
        elevation: 3,
        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
        label: const Text('Ajukan',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildHeader(int pendingCount) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
      ),
      child: Column(children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, MediaQuery.of(context).padding.top + 12, 16, 8),
          child: Row(children: [
            const Icon(Icons.event_note_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('Pengajuan Cuti & Izin',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w700)),
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              onPressed: _load,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
          ]),
        ),

        TabBar(
          controller: _tab,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          tabs: [
            const Tab(text: 'Semua'),
            Tab(
              child: pendingCount > 0
                  ? Badge(
                      label: Text('$pendingCount',
                          style: const TextStyle(
                              fontSize: 9, fontWeight: FontWeight.w800)),
                      backgroundColor: AppColors.error,
                      child: const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Text('Menunggu'),
                      ),
                    )
                  : const Text('Menunggu'),
            ),
            const Tab(text: 'Disetujui'),
            const Tab(text: 'Ditolak'),
          ],
        ),
      ]),
    );
  }

  Widget _buildList(String? status, String emptyMsg) {
    final items = _filtered(status);
    if (items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
                color: AppColors.border.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.inbox_rounded,
                size: 32, color: AppColors.border),
          ),
          const SizedBox(height: 12),
          Text(emptyMsg,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Tarik ke bawah untuk refresh',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        itemCount: items.length,
        itemBuilder: (ctx, i) => _buildCard(items[i]),
      ),
    );
  }

  Widget _buildCard(LeaveRequest r) {
    final color = _jenisColors[r.jenis] ?? AppColors.primary;
    final icon = _jenisIcons[r.jenis] ?? Icons.event_note_rounded;
    final fmt = DateFormat('d MMM yyyy', 'id_ID');
    final fmtShort = DateFormat('d MMM', 'id_ID');

    final statusColor = switch (r.status) {
      'disetujui' => AppColors.success,
      'ditolak' => AppColors.error,
      _ => const Color(0xFFF59E0B),
    };
    final statusIcon = switch (r.status) {
      'disetujui' => Icons.check_circle_rounded,
      'ditolak' => Icons.cancel_rounded,
      _ => Icons.pending_rounded,
    };
    final statusLabel = switch (r.status) {
      'disetujui' => 'Disetujui',
      'ditolak' => 'Ditolak',
      _ => 'Menunggu',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header: jenis + status
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.05),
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
              Text(r.jenisLabel,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: color)),
              Row(children: [
                const Icon(Icons.date_range_rounded,
                    size: 11, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    r.jumlahHari == 1
                        ? fmt.format(r.tanggalMulai)
                        : '${fmtShort.format(r.tanggalMulai)} – ${fmt.format(r.tanggalSelesai)}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6)),
                  child: Text('${r.jumlahHari} hari',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color)),
                ),
              ]),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(statusIcon, size: 12, color: statusColor),
                const SizedBox(width: 4),
                Text(statusLabel,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor)),
              ]),
            ),
          ]),
        ),

        // Body: alasan + catatan admin
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8)),
              child: Text(r.alasan,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textPrimary,
                      height: 1.5)),
            ),

            if (r.catatanAdmin != null && r.catatanAdmin!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.2))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.admin_panel_settings_rounded,
                      size: 13, color: AppColors.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(r.catatanAdmin!,
                        style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.error,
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
}
