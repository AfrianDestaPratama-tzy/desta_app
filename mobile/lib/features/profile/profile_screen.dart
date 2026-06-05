import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';
import '../../core/services/reminder_service.dart';
import '../../core/services/api_service.dart';
import '../auth/auth_service.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _storage = const FlutterSecureStorage();
  final _authService = AuthService();

  String _nama = '';
  String _role = '';
  String _email = '';
  bool _reminderEnabled = false;

  static const _roleLabels = {
    'admin': 'Administrator',
    'pegawai': 'Pegawai',
    'magang': 'Magang',
    'satpam': 'Satpam',
    'supir': 'Supir',
    'office_boy': 'Office Boy',
  };

  static const _roleColors = {
    'admin': AppColors.error,
    'pegawai': AppColors.primary,
    'magang': AppColors.accent,
    'satpam': Color(0xFFF59E0B),
    'supir': Color(0xFFF59E0B),
    'office_boy': Color(0xFFF59E0B),
  };

  static const _roleIcons = {
    'admin': Icons.admin_panel_settings_rounded,
    'pegawai': Icons.badge_rounded,
    'magang': Icons.school_rounded,
    'satpam': Icons.security_rounded,
    'supir': Icons.drive_eta_rounded,
    'office_boy': Icons.cleaning_services_rounded,
  };

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final nama = await _storage.read(key: 'user_name');
    final role = await _storage.read(key: 'user_role');
    final email = await _storage.read(key: 'user_email');
    final reminderOn = await ReminderService.isEnabled();
    if (!mounted) return;
    setState(() {
      _nama = nama ?? '';
      _role = role ?? '';
      _email = email ?? '';
      _reminderEnabled = reminderOn;
    });
  }

  Future<void> _showChangePasswordDialog() async {
    final oldPwCtrl = TextEditingController();
    final newPwCtrl = TextEditingController();
    final confirmPwCtrl = TextEditingController();
    bool obscureOld = true;
    bool obscureNew = true;
    bool loading = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(children: [
            Icon(Icons.lock_rounded, color: AppColors.primary, size: 20),
            SizedBox(width: 8),
            Text('Ganti Password',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ]),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: oldPwCtrl,
                obscureText: obscureOld,
                decoration: InputDecoration(
                  labelText: 'Password Lama',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(obscureOld ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                    onPressed: () => setS(() => obscureOld = !obscureOld),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPwCtrl,
                obscureText: obscureNew,
                decoration: InputDecoration(
                  labelText: 'Password Baru',
                  hintText: 'Min 8 karakter, ada kapital & angka',
                  prefixIcon: const Icon(Icons.lock_rounded, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(obscureNew ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                    onPressed: () => setS(() => obscureNew = !obscureNew),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmPwCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Konfirmasi Password Baru',
                  prefixIcon: const Icon(Icons.check_circle_outline_rounded, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: loading ? null : () async {
                final oldPw = oldPwCtrl.text;
                final newPw = newPwCtrl.text;
                final confirmPw = confirmPwCtrl.text;

                if (oldPw.isEmpty || newPw.isEmpty || confirmPw.isEmpty) return;
                if (newPw != confirmPw) {
                  AppAlert.show(ctx, message: 'Konfirmasi password tidak cocok', type: AlertType.warning);
                  return;
                }
                if (newPw.length < 8) {
                  AppAlert.show(ctx, message: 'Password baru minimal 8 karakter', type: AlertType.warning);
                  return;
                }

                setS(() => loading = true);
                try {
                  await ApiService().post('/auth/change-password', {
                    'old_password': oldPw,
                    'new_password': newPw,
                  });
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  if (!mounted) return;
                  AppAlert.show(context,
                      message: 'Password berhasil diubah',
                      type: AlertType.success);
                } catch (e) {
                  setS(() => loading = false);
                  if (!ctx.mounted) return;
                  String msg = 'Gagal mengubah password';
                  try {
                    final err = e as dynamic;
                    final detail = err.response?.data?['detail'];
                    if (detail != null) msg = detail.toString();
                  } catch (_) {}
                  AppAlert.show(ctx, message: msg, type: AlertType.error);
                }
              },
              child: loading
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout() async {
    final confirm = await AppAlert.confirm(
      context,
      title: 'Keluar dari DESTA',
      message: 'Sesi Anda akan diakhiri dan Anda perlu login kembali.',
      confirmText: 'Keluar',
      type: AlertType.warning,
    );
    if (confirm != true) return;

    await _authService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  // Inisial untuk avatar
  String get _initials {
    if (_nama.isEmpty) return '?';
    final parts = _nama.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return _nama[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final roleLabel = _roleLabels[_role] ?? _role;
    final roleColor = _roleColors[_role] ?? AppColors.primary;
    final roleIcon = _roleIcons[_role] ?? Icons.person_rounded;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(children: [
          // ── Hero Header ────────────────────────────────────────────────────
          _buildHeroHeader(roleLabel, roleColor, roleIcon),

          // ── Info Cards ─────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Column(children: [
              // Kartu info akun
              _buildInfoSection(roleLabel, roleColor, roleIcon),
              const SizedBox(height: 20),

              // Kartu pengaturan
              _buildSettingsSection(),
              const SizedBox(height: 20),

              // Tombol logout
              _buildLogoutButton(),
              const SizedBox(height: 32),

              // Versi app
              const Text('DESTA v1.0.0',
                  style: TextStyle(fontSize: 11, color: AppColors.border)),
              const SizedBox(height: 4),
              const Text('Data Elektronik Sistem Terpadu Absensi',
                  style: TextStyle(fontSize: 10, color: AppColors.border)),
              const SizedBox(height: 24),
            ]),
          ),
        ]),
      ),
    );
  }

  // ── Hero Header ────────────────────────────────────────────────────────────
  Widget _buildHeroHeader(String roleLabel, Color roleColor, IconData roleIcon) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
      ),
      child: Column(children: [
        // Status bar padding
        SizedBox(height: MediaQuery.of(context).padding.top + 16),

        // Avatar
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.15),
            border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 3),
          ),
          child: Center(
            child: _nama.isEmpty
                ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                : Text(_initials,
                    style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
          ),
        ),
        const SizedBox(height: 14),

        // Nama
        Text(
          _nama.isEmpty ? '...' : _nama,
          style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.3),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),

        // Email
        if (_email.isNotEmpty)
          Text(_email,
              style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.75))),
        const SizedBox(height: 10),

        // Role badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(roleIcon, color: Colors.white, size: 14),
            const SizedBox(width: 6),
            Text(roleLabel,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ]),
        ),
        const SizedBox(height: 24),

        // Wave bottom
        Container(
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
        ),
      ]),
    );
  }

  // ── Info Section ───────────────────────────────────────────────────────────
  Widget _buildInfoSection(String roleLabel, Color roleColor, IconData roleIcon) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(children: [
        // Header section
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(children: [
            const Icon(Icons.person_rounded, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text('Informasi Akun',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
          ]),
        ),
        const Divider(height: 1, color: AppColors.border),

        // Nama
        _infoRow(
          icon: Icons.person_outline_rounded,
          label: 'Nama Lengkap',
          value: _nama.isEmpty ? '...' : _nama,
        ),
        const Divider(height: 1, indent: 56, color: AppColors.border),

        // Email
        _infoRow(
          icon: Icons.email_outlined,
          label: 'Email',
          value: _email.isEmpty ? '...' : _email,
        ),
        const Divider(height: 1, indent: 56, color: AppColors.border),

        // Role
        _infoRow(
          icon: roleIcon,
          label: 'Jabatan / Role',
          value: roleLabel,
          valueColor: roleColor,
        ),
      ]),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? AppColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ])),
      ]),
    );
  }

  // ── Settings Section ───────────────────────────────────────────────────────
  Widget _buildSettingsSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(children: [
            const Icon(Icons.settings_rounded, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text('Pengaturan',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
          ]),
        ),
        const Divider(height: 1, color: AppColors.border),

        // Ganti password
        _settingsRow(
          icon: Icons.lock_outline_rounded,
          label: 'Ganti Password',
          subtitle: 'Ubah password akun Anda',
          color: const Color(0xFFF59E0B),
          onTap: _showChangePasswordDialog,
        ),

        // Divider
        const Divider(height: 1, indent: 56, color: AppColors.border),

        // Toggle reminder presensi
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.alarm_rounded,
                  size: 18, color: Color(0xFFF59E0B)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Reminder Presensi',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              const Text('Notifikasi jam 07:15 Senin–Jumat',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ])),
            Switch(
              value: _reminderEnabled,
              activeColor: AppColors.primary,
              onChanged: (val) async {
                if (val) {
                  await ReminderService.requestPermission();
                }
                try {
                  await ReminderService.setEnabled(val);
                  if (!mounted) return;
                  setState(() => _reminderEnabled = val);
                  AppAlert.show(
                    context,
                    message: val
                        ? 'Reminder presensi diaktifkan ✓'
                        : 'Reminder presensi dinonaktifkan',
                    type: val ? AlertType.success : AlertType.info,
                  );
                } catch (e) {
                  if (!mounted) return;
                  AppAlert.show(
                    context,
                    message: 'Gagal mengatur reminder',
                    type: AlertType.error,
                  );
                }
              },
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _settingsRow({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16), bottomRight: Radius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
            Text(subtitle,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary)),
          ])),
          const Icon(Icons.chevron_right_rounded,
              size: 18, color: AppColors.textSecondary),
        ]),
      ),
    );
  }

  // ── Logout Button ──────────────────────────────────────────────────────────
  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _logout,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.error,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
        ),
        child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.logout_rounded, color: Colors.white, size: 20),
          SizedBox(width: 8),
          Text('Keluar dari Aplikasi',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
        ]),
      ),
    );
  }
}
