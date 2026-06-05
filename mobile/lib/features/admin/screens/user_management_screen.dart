import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../face/face_enroll_screen.dart';
import '../admin_service.dart';
import '../models/admin_models.dart';
import 'user_form_screen.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final _service = AdminService();
  final _searchCtrl = TextEditingController();

  List<UserModel> _users = [];
  List<UserModel> _filtered = [];
  bool _loading = true;
  String _search = '';
  String? _filterRole;

  // Role filter: value → (label, icon, color)
  static const _roles = <(String?, String, IconData, Color)>[
    (null, 'Semua', Icons.people_rounded, AppColors.primary),
    ('pegawai', 'Pegawai', Icons.badge_rounded, AppColors.primary),
    ('magang', 'Magang', Icons.school_rounded, AppColors.accent),
    ('satpam', 'Satpam', Icons.security_rounded, Color(0xFFF59E0B)),
    ('supir', 'Supir', Icons.drive_eta_rounded, Color(0xFFF59E0B)),
    ('office_boy', 'OB', Icons.cleaning_services_rounded, Color(0xFFF59E0B)),
    ('admin', 'Admin', Icons.admin_panel_settings_rounded, AppColors.error),
  ];

  static const _roleColors = {
    'admin': AppColors.error,
    'pegawai': AppColors.primary,
    'magang': AppColors.accent,
    'satpam': Color(0xFFF59E0B),
    'supir': Color(0xFFF59E0B),
    'office_boy': Color(0xFFF59E0B),
  };

  static const _roleLabels = {
    'admin': 'Admin',
    'pegawai': 'Pegawai',
    'magang': 'Magang',
    'satpam': 'Satpam',
    'supir': 'Supir',
    'office_boy': 'Office Boy',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _service.getUsers();
      if (!mounted) return;
      setState(() {
        _users = data;
        _applyFilter();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat data user', type: AlertType.error);
    }
  }

  void _applyFilter() {
    _filtered = _users.where((u) {
      final q = _search.toLowerCase();
      final matchSearch = q.isEmpty ||
          u.namaLengkap.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.nik.contains(q);
      final matchRole = _filterRole == null || u.role == _filterRole;
      return matchSearch && matchRole;
    }).toList();
  }

  // Hitung jumlah per role untuk badge
  int _countRole(String? role) =>
      role == null ? _users.length : _users.where((u) => u.role == role).length;

  Future<void> _deactivate(UserModel user) async {
    final confirm = await AppAlert.confirm(
      context,
      title: 'Nonaktifkan User',
      message: 'Nonaktifkan akun ${user.namaLengkap}?\nUser tidak bisa login.',
      confirmText: 'Nonaktifkan',
      type: AlertType.warning,
    );
    if (confirm != true) return;
    try {
      await _service.deactivateUser(user.id);
      if (!mounted) return;
      AppAlert.show(context, message: 'User berhasil dinonaktifkan', type: AlertType.success);
      _load();
    } catch (_) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Gagal menonaktifkan user', type: AlertType.error);
    }
  }

  Future<void> _reactivate(UserModel user) async {
    try {
      await _service.updateUser(user.id, isActive: true);
      if (!mounted) return;
      AppAlert.show(context, message: 'User berhasil diaktifkan', type: AlertType.success);
      _load();
    } catch (_) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Gagal mengaktifkan user', type: AlertType.error);
    }
  }

  Future<void> _resetPassword(UserModel user) async {
    final ctrl = TextEditingController();
    bool obscure = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Reset Password',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            const SizedBox(height: 3),
            Text(user.namaLengkap,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.normal)),
          ]),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: AppColors.background, borderRadius: BorderRadius.circular(10)),
              child: const Text(
                'Password baru minimal 8 karakter,\nmengandung huruf kapital dan angka.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              obscureText: obscure,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Password Baru',
                hintText: 'Min 8 karakter',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setS(() => obscure = !obscure),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Reset'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    final newPw = ctrl.text.trim();
    if (newPw.isEmpty) return;

    if (newPw.length < 8) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Password minimal 8 karakter', type: AlertType.warning);
      return;
    }
    if (!RegExp(r'[A-Z]').hasMatch(newPw)) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Password harus ada huruf kapital', type: AlertType.warning);
      return;
    }
    if (!RegExp(r'[0-9]').hasMatch(newPw)) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Password harus ada angka', type: AlertType.warning);
      return;
    }

    try {
      await _service.resetPassword(user.id, newPw);
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Password ${user.namaLengkap} berhasil direset', type: AlertType.success);
    } catch (_) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Gagal mereset password', type: AlertType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        // ── Header ──────────────────────────────────────────────────────────
        _buildHeader(),

        // ── Filter Role Chips ────────────────────────────────────────────────
        _buildRoleFilter(),

        // ── Count bar ───────────────────────────────────────────────────────
        _buildCountBar(),

        // ── List ────────────────────────────────────────────────────────────
        Expanded(child: _buildList()),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const UserFormScreen()),
          );
          if (result == true) _load();
        },
        backgroundColor: AppColors.primary,
        elevation: 3,
        icon: const Icon(Icons.person_add_rounded, color: Colors.white, size: 20),
        label: const Text('Tambah User',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  // ── Header dengan search ──────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.of(context).padding.top + 12, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Title row
        Row(children: [
          const Expanded(
            child: Text('Manajemen User',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _load,
            tooltip: 'Refresh',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
        ]),
        const SizedBox(height: 12),

        // Search bar
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2))
            ],
          ),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() {
              _search = v;
              _applyFilter();
            }),
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Cari nama, email, NIK...',
              hintStyle: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 14),
              prefixIcon: const Icon(Icons.search_rounded,
                  color: AppColors.textSecondary, size: 20),
              suffixIcon: _search.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded,
                          color: AppColors.textSecondary, size: 18),
                      onPressed: () => setState(() {
                        _searchCtrl.clear();
                        _search = '';
                        _applyFilter();
                      }),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            ),
          ),
        ),
      ]),
    );
  }

  // ── Role filter — selalu tampil teks, tidak perlu diklik dulu ─────────────
  Widget _buildRoleFilter() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _roles.map((r) {
            final (value, label, icon, color) = r;
            final selected = _filterRole == value;
            final count = _countRole(value);

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() {
                  _filterRole = value;
                  _applyFilter();
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? color : AppColors.background,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: selected ? color : AppColors.border,
                      width: selected ? 1.5 : 1,
                    ),
                    boxShadow: selected
                        ? [BoxShadow(
                            color: color.withValues(alpha: 0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 2))]
                        : null,
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icon,
                        size: 14,
                        color: selected ? Colors.white : AppColors.textSecondary),
                    const SizedBox(width: 5),
                    Text(label,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppColors.textPrimary)),
                    const SizedBox(width: 5),
                    // Badge jumlah — selalu tampil
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.white.withValues(alpha: 0.25)
                            : color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('$count',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : color)),
                    ),
                  ]),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Count bar ─────────────────────────────────────────────────────────────
  Widget _buildCountBar() {
    final activeCount = _filtered.where((u) => u.aktif).length;
    final inactiveCount = _filtered.where((u) => !u.aktif).length;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      color: Colors.white,
      child: Row(children: [
        Text('${_filtered.length} user',
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
        const SizedBox(width: 8),
        if (activeCount > 0) _countChip('$activeCount aktif', AppColors.success),
        if (inactiveCount > 0) ...[
          const SizedBox(width: 6),
          _countChip('$inactiveCount nonaktif', AppColors.error),
        ],
        const Spacer(),
        if (_search.isNotEmpty || _filterRole != null)
          GestureDetector(
            onTap: () => setState(() {
              _searchCtrl.clear();
              _search = '';
              _filterRole = null;
              _applyFilter();
            }),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.filter_alt_off_rounded,
                  size: 14, color: AppColors.textSecondary),
              SizedBox(width: 4),
              Text('Reset filter',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ]),
          ),
      ]),
    );
  }

  Widget _countChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8)),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }

  // ── List ──────────────────────────────────────────────────────────────────
  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_filtered.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
                color: AppColors.border.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.person_search_rounded,
                size: 32, color: AppColors.border),
          ),
          const SizedBox(height: 14),
          const Text('Tidak ada user ditemukan',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Coba ubah filter atau kata kunci pencarian',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        itemCount: _filtered.length,
        itemBuilder: (ctx, i) => _buildCard(_filtered[i], i),
      ),
    );
  }

  // ── User Card ─────────────────────────────────────────────────────────────
  Widget _buildCard(UserModel u, int index) {
    final color = _roleColors[u.role] ?? AppColors.primary;
    final roleLabel = _roleLabels[u.role] ?? u.role;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: u.aktif
            ? null
            : Border.all(color: AppColors.error.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(children: [
          // Avatar
          Stack(children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Text(
                u.namaLengkap.isNotEmpty ? u.namaLengkap[0].toUpperCase() : '?',
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
            if (!u.aktif)
              Positioned(
                right: 0, bottom: 0,
                child: Container(
                  width: 14, height: 14,
                  decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5)),
                  child: const Icon(Icons.close_rounded,
                      size: 8, color: Colors.white),
                ),
              ),
          ]),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(u.namaLengkap,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: u.aktif
                              ? AppColors.textPrimary
                              : AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 6),
                // Role badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(roleLabel,
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color)),
                ),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.email_outlined,
                    size: 11, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(u.email,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ]),
              const SizedBox(height: 2),
              Row(children: [
                const Icon(Icons.badge_outlined,
                    size: 11, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(u.nik,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary,
                        fontFamily: 'monospace')),
              ]),
              if (!u.aktif) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6)),
                  child: const Text('Akun Nonaktif',
                      style: TextStyle(
                          fontSize: 10,
                          color: AppColors.error,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ]),
          ),

          // Menu aksi
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded,
                color: AppColors.textSecondary, size: 22),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            offset: const Offset(0, 8),
            onSelected: (action) async {
              switch (action) {
                case 'edit':
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(builder: (_) => UserFormScreen(user: u)),
                  );
                  if (result == true) _load();
                case 'enroll':
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => FaceEnrollScreen(user: u)),
                  );
                case 'reset_password':
                  _resetPassword(u);
                case 'deactivate':
                  _deactivate(u);
                case 'activate':
                  _reactivate(u);
                case 'delete_permanent':
                  _deletePermanent(u);
              }
            },
            itemBuilder: (_) => [
              _menuItem('edit', Icons.edit_rounded, 'Edit', AppColors.primary),
              _menuItem('enroll', Icons.face_rounded, 'Enroll Wajah', AppColors.accent),
              _menuItem('reset_password', Icons.lock_reset_rounded,
                  'Reset Password', AppColors.warning),
              const PopupMenuDivider(height: 1),
              if (u.aktif)
                _menuItem('deactivate', Icons.block_rounded,
                    'Nonaktifkan', AppColors.error)
              else
                _menuItem('activate', Icons.check_circle_rounded,
                    'Aktifkan', AppColors.success),
              const PopupMenuDivider(height: 1),
              _menuItem('delete_permanent', Icons.delete_forever_rounded,
                  'Hapus Permanen', AppColors.error),
            ],
          ),
        ]),
      ),
    );
  }

  Future<void> _deletePermanent(UserModel user) async {
    // Dialog konfirmasi dengan input nama user
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.delete_forever_rounded, color: AppColors.error, size: 22),
          SizedBox(width: 8),
          Text('Hapus Akun Permanen',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.error)),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                'Akun ${user.namaLengkap} akan dihapus PERMANEN beserta:',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.error),
              ),
              const SizedBox(height: 8),
              const Text('• Semua data presensi', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const Text('• Face encoding (wajah)', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const Text('• Jadwal shift', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const Text('• Pengajuan cuti/izin', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              const Text('Tindakan ini TIDAK BISA dibatalkan!',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.error)),
            ]),
          ),
          const SizedBox(height: 16),
          const Text('Ketik nama user untuk konfirmasi:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: ctrl,
            autofocus: true,
            decoration: InputDecoration(
              hintText: user.namaLengkap,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              if (ctrl.text.trim() != user.namaLengkap) {
                AppAlert.show(ctx, message: 'Nama tidak sesuai', type: AlertType.warning);
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final result = await _service.deleteUserPermanent(user.id);
      if (!mounted) return;
      AppAlert.show(
        context,
        message: result['message']?.toString() ?? 'Akun berhasil dihapus',
        type: AlertType.success,
        duration: const Duration(seconds: 4),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Gagal menghapus akun', type: AlertType.error);
    }
  }

  PopupMenuItem<String> _menuItem(
      String value, IconData icon, String label, Color color) {
    return PopupMenuItem(
      value: value,
      height: 44,
      child: Row(children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 10),
        Text(label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: value == 'deactivate' || value == 'activate'
                    ? color
                    : AppColors.textPrimary)),
      ]),
    );
  }
}


