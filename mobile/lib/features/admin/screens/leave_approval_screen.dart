import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../admin_service.dart';
import '../models/admin_models.dart';

class LeaveApprovalScreen extends StatefulWidget {
  const LeaveApprovalScreen({super.key});

  @override
  State<LeaveApprovalScreen> createState() => _LeaveApprovalScreenState();
}

class _LeaveApprovalScreenState extends State<LeaveApprovalScreen>
    with SingleTickerProviderStateMixin {
  final _service = AdminService();
  late TabController _tab;

  List<AdminLeaveRequest> _all = [];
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
    _tab = TabController(length: 3, vsync: this);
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
      final data = await _service.getLeaveRequests(limit: 200);
      if (!mounted) return;
      setState(() { _all = data; _loading = false; });
    } catch (e, st) {
      debugPrint('LeaveApproval ERROR: $e');
      debugPrint('Stack: $st');
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context,
          message: 'Gagal memuat pengajuan: ${e.toString().substring(0, e.toString().length.clamp(0, 100))}',
          type: AlertType.error);
    }
  }

  List<AdminLeaveRequest> _byStatus(String status) =>
      _all.where((r) => r.status == status).toList();

  Future<void> _review(AdminLeaveRequest leave, String status) async {
    String? catatan;
    if (status == 'ditolak') {
      catatan = await _showCatatanDialog(leave);
      if (catatan == null) return;
    }
    try {
      await _service.reviewLeave(
          leaveId: leave.id, status: status, catatanAdmin: catatan);
      if (!mounted) return;
      AppAlert.show(
        context,
        message: status == 'disetujui' ? 'Pengajuan disetujui ✓' : 'Pengajuan ditolak',
        type: status == 'disetujui' ? AlertType.success : AlertType.warning,
      );
      _load();
    } catch (_) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Gagal memproses pengajuan', type: AlertType.error);
    }
  }

  Future<String?> _showCatatanDialog(AdminLeaveRequest leave) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.cancel_rounded, color: AppColors.error, size: 20),
            SizedBox(width: 8),
            Text('Tolak Pengajuan',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ]),
          const SizedBox(height: 4),
          Text('${leave.jenisLabel} — ${leave.displayName}',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.normal)),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 4),
          TextField(
            controller: ctrl,
            maxLines: 3,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Tulis alasan penolakan...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, ctrl.text.trim());
            },
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending = _byStatus('pending');
    final disetujui = _byStatus('disetujui');
    final ditolak = _byStatus('ditolak');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        // ── Header ──────────────────────────────────────────────────────────
        _buildHeader(pending.length),

        // ── Tab content ─────────────────────────────────────────────────────
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  controller: _tab,
                  children: [
                    _buildList(pending, showActions: true, emptyMsg: 'Tidak ada pengajuan menunggu'),
                    _buildList(disetujui, emptyMsg: 'Belum ada pengajuan disetujui'),
                    _buildList(ditolak, emptyMsg: 'Belum ada pengajuan ditolak'),
                  ],
                ),
        ),
      ]),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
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
        // Title row
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, MediaQuery.of(context).padding.top + 12, 8, 8),
          child: Row(children: [
            const Expanded(
              child: Text('Persetujuan Pengajuan',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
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

        // Tab bar
        TabBar(
          controller: _tab,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontSize: 13),
          tabs: [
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

  // ── List ──────────────────────────────────────────────────────────────────
  Widget _buildList(List<AdminLeaveRequest> items,
      {bool showActions = false, required String emptyMsg}) {
    if (items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
                color: AppColors.border.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.inbox_rounded, size: 36, color: AppColors.border),
          ),
          const SizedBox(height: 14),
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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        itemCount: items.length,
        itemBuilder: (ctx, i) => _buildCard(items[i], showActions: showActions),
      ),
    );
  }

  // ── Card ──────────────────────────────────────────────────────────────────
  Widget _buildCard(AdminLeaveRequest r, {bool showActions = false}) {
    final color = _jenisColors[r.jenis] ?? AppColors.primary;
    final icon = _jenisIcons[r.jenis] ?? Icons.event_note_rounded;
    final roleColor = _roleColors[r.userRole ?? ''] ?? AppColors.primary;
    final fmt = DateFormat('d MMM yyyy', 'id_ID');
    final fmtShort = DateFormat('d MMM', 'id_ID');

    // Warna status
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

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: showActions
            ? Border.all(color: color.withValues(alpha: 0.2))
            : null,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Baris atas: user info ──────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Row(children: [
            // Avatar
            CircleAvatar(
              radius: 20,
              backgroundColor: roleColor.withValues(alpha: 0.12),
              child: Text(
                r.displayName.isNotEmpty ? r.displayName[0].toUpperCase() : '?',
                style: TextStyle(
                    color: roleColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 16),
              ),
            ),
            const SizedBox(width: 10),

            // Nama + role
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.displayName,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              if (r.userRole != null)
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                        color: roleColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4)),
                    child: Text(r.roleLabel,
                        style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: roleColor)),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(r.createdAt),
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                  ),
                ]),
            ])),

            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(statusIcon, size: 12, color: statusColor),
                const SizedBox(width: 4),
                Text(r.statusLabel,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor)),
              ]),
            ),
          ]),
        ),

        // ── Divider ───────────────────────────────────────────────────────
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 14),
          height: 1,
          color: AppColors.border.withValues(alpha: 0.5),
        ),

        // ── Detail pengajuan ──────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Ikon jenis
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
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
                    size: 12, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    r.jumlahHari == 1
                        ? fmt.format(r.tanggalMulai)
                        : '${fmtShort.format(r.tanggalMulai)} – ${fmt.format(r.tanggalSelesai)}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8)),
                  child: Text('${r.jumlahHari} hari',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color)),
                ),
              ]),
              const SizedBox(height: 6),

              // Alasan
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(
                  r.alasan,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textPrimary,
                      height: 1.5),
                ),
              ),

              // Catatan admin (jika ada)
              if (r.catatanAdmin != null && r.catatanAdmin!.isNotEmpty) ...[
                const SizedBox(height: 6),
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
            ])),
          ]),
        ),

        // ── Tombol aksi (hanya pending) ───────────────────────────────────
        if (showActions) ...[
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            height: 1,
            color: AppColors.border.withValues(alpha: 0.5),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _review(r, 'ditolak'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Tolak',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () => _review(r, 'disetujui'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Setujui',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}
