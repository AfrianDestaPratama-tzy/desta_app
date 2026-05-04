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
  List<UserModel> _users = [];
  List<UserModel> _filtered = [];
  bool _loading = true;
  String _search = '';
  String? _filterRole;

  static const _roles = [
    (null, 'Semua'),
    ('pegawai', 'Pegawai'),
    ('magang', 'Magang'),
    ('satpam', 'Satpam'),
    ('supir', 'Supir'),
    ('office_boy', 'Office Boy'),
    ('admin', 'Admin'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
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
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat data user', type: AlertType.error);
    }
  }

  void _applyFilter() {
    _filtered = _users.where((u) {
      final matchSearch = _search.isEmpty ||
          u.namaLengkap.toLowerCase().contains(_search.toLowerCase()) ||
          u.email.toLowerCase().contains(_search.toLowerCase()) ||
          u.nik.contains(_search);
      final matchRole = _filterRole == null || u.role == _filterRole;
      return matchSearch && matchRole;
    }).toList();
  }

  Future<void> _deactivate(UserModel user) async {
    final confirm = await AppAlert.confirm(
      context,
      title: 'Nonaktifkan User',
      message: 'Nonaktifkan akun ${user.namaLengkap}? User tidak bisa login.',
      confirmText: 'Nonaktifkan',
      type: AlertType.warning,
    );
    if (confirm != true) return;

    try {
      await _service.deactivateUser(user.id);
      if (!mounted) return;
      AppAlert.show(context, message: 'User berhasil dinonaktifkan', type: AlertType.success);
      _load();
    } catch (e) {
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
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Gagal mengaktifkan user', type: AlertType.error);
    }
  }

  Future<void> _resetPassword(UserModel user) async {
    final passwordController = TextEditingController();
    bool obscure = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Reset Password',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
              const SizedBox(height: 4),
              Text(
                user.namaLengkap,
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.normal),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Password baru minimal 8 karakter,\nmengandung huruf kapital dan angka.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passwordController,
                obscureText: obscure,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Password Baru',
                  hintText: 'Min 8 karakter',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () => setDialogState(() => obscure = !obscure),
                  ),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(80, 40),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Reset'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    final newPassword = passwordController.text.trim();
    if (newPassword.isEmpty) return;

    // Validasi di sisi client
    if (newPassword.length < 8) {
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Password minimal 8 karakter', type: AlertType.warning);
      return;
    }
    if (!RegExp(r'[A-Z]').hasMatch(newPassword)) {
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Password harus ada huruf kapital', type: AlertType.warning);
      return;
    }
    if (!RegExp(r'[0-9]').hasMatch(newPassword)) {
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Password harus ada angka', type: AlertType.warning);
      return;
    }

    try {
      await _service.resetPassword(user.id, newPassword);
      if (!mounted) return;
      AppAlert.show(
        context,
        message: 'Password ${user.namaLengkap} berhasil direset',
        type: AlertType.success,
      );
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Gagal mereset password', type: AlertType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Manajemen User'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const UserFormScreen()),
          );
          if (result == true) _load();
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
        label: const Text('Tambah User', style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        children: [
          // Search + filter
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                // Search bar
                TextField(
                  onChanged: (v) => setState(() {
                    _search = v;
                    _applyFilter();
                  }),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Cari nama, email, NIK...',
                    hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                    prefixIcon: Icon(Icons.search_rounded,
                        color: Colors.white.withValues(alpha: 0.7)),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.15),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
                const SizedBox(height: 10),
                // Role filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _roles.map((r) {
                      final (value, label) = r;
                      final selected = _filterRole == value;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(label, style: const TextStyle(fontSize: 12)),
                          selected: selected,
                          onSelected: (_) => setState(() {
                            _filterRole = value;
                            _applyFilter();
                          }),
                          selectedColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          labelStyle: TextStyle(
                            color: selected ? AppColors.primary : Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                          checkmarkColor: AppColors.primary,
                          side: BorderSide.none,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // Count
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Text(
                  '${_filtered.length} user ditemukan',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? const Center(
                        child: Text('Tidak ada user',
                            style: TextStyle(color: AppColors.textSecondary)),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                          itemCount: _filtered.length,
                          itemBuilder: (ctx, i) => _buildCard(_filtered[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(UserModel u) {
    final roleColors = {
      'admin': AppColors.error,
      'pegawai': AppColors.primary,
      'magang': AppColors.accent,
      'satpam': AppColors.warning,
      'supir': AppColors.warning,
      'office_boy': AppColors.warning,
    };
    final color = roleColors[u.role] ?? AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: u.aktif
            ? null
            : Border.all(color: AppColors.error.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Text(
                u.namaLengkap.isNotEmpty ? u.namaLengkap[0].toUpperCase() : '?',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          u.namaLengkap,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _roleBadge(u.role, color),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(u.email,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text('NIK: ${u.nik}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                  if (!u.aktif) ...[
                    const SizedBox(height: 4),
                    const Text('⚠ Nonaktif',
                        style: TextStyle(
                            fontSize: 11,
                            color: AppColors.error,
                            fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            ),

            // Actions
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded,
                  color: AppColors.textSecondary),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onSelected: (action) async {
                if (action == 'edit') {
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                        builder: (_) => UserFormScreen(user: u)),
                  );
                  if (result == true) _load();
                } else if (action == 'enroll') {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => FaceEnrollScreen(user: u)),
                  );
                } else if (action == 'reset_password') {
                  _resetPassword(u);
                } else if (action == 'deactivate') {
                  _deactivate(u);
                } else if (action == 'activate') {
                  _reactivate(u);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(children: [
                    Icon(Icons.edit_rounded, size: 18, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text('Edit'),
                  ]),
                ),
                const PopupMenuItem(
                  value: 'enroll',
                  child: Row(children: [
                    Icon(Icons.face_rounded, size: 18, color: AppColors.accent),
                    SizedBox(width: 8),
                    Text('Enroll Wajah'),
                  ]),
                ),
                const PopupMenuItem(
                  value: 'reset_password',
                  child: Row(children: [
                    Icon(Icons.lock_reset_rounded,
                        size: 18, color: AppColors.warning),
                    SizedBox(width: 8),
                    Text('Reset Password',
                        style: TextStyle(color: AppColors.warning)),
                  ]),
                ),
                if (u.aktif)
                  const PopupMenuItem(
                    value: 'deactivate',
                    child: Row(children: [
                      Icon(Icons.block_rounded, size: 18, color: AppColors.error),
                      SizedBox(width: 8),
                      Text('Nonaktifkan',
                          style: TextStyle(color: AppColors.error)),
                    ]),
                  )
                else
                  const PopupMenuItem(
                    value: 'activate',
                    child: Row(children: [
                      Icon(Icons.check_circle_rounded,
                          size: 18, color: AppColors.success),
                      SizedBox(width: 8),
                      Text('Aktifkan',
                          style: TextStyle(color: AppColors.success)),
                    ]),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleBadge(String role, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        UserModel.roleLabels[role] ?? role,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
