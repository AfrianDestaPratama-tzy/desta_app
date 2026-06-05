import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/utils/validators.dart';
import '../admin_service.dart';
import '../models/admin_models.dart';

class UserFormScreen extends StatefulWidget {
  final UserModel? user;
  const UserFormScreen({super.key, this.user});

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _noHpCtrl = TextEditingController();
  final _nikCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _service = AdminService();

  String _role = 'pegawai';
  bool _loading = false;
  bool _obscure = true;

  bool get _isEdit => widget.user != null;

  static const _roleOptions = <(String, String, IconData, Color)>[
    ('pegawai', 'Pegawai', Icons.badge_rounded, AppColors.primary),
    ('magang', 'Magang', Icons.school_rounded, AppColors.accent),
    ('satpam', 'Satpam', Icons.security_rounded, Color(0xFFF59E0B)),
    ('supir', 'Supir', Icons.drive_eta_rounded, Color(0xFFF59E0B)),
    ('office_boy', 'Office Boy', Icons.cleaning_services_rounded, Color(0xFFF59E0B)),
    ('admin', 'Administrator', Icons.admin_panel_settings_rounded, AppColors.error),
  ];

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final u = widget.user!;
      _namaCtrl.text = u.namaLengkap;
      _emailCtrl.text = u.email;
      _noHpCtrl.text = u.noHp;
      _nikCtrl.text = u.nik;
      _role = u.role;
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _emailCtrl.dispose();
    _noHpCtrl.dispose();
    _nikCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      if (_isEdit) {
        await _service.updateUser(
          widget.user!.id,
          namaLengkap: _namaCtrl.text.trim(),
          noHp: _noHpCtrl.text.trim(),
          role: _role,
        );
      } else {
        await _service.createUser(
          namaLengkap: _namaCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          noHp: _noHpCtrl.text.trim(),
          nik: _nikCtrl.text.trim(),
          role: _role,
          password: _passwordCtrl.text,
        );
      }
      if (!mounted) return;
      AppAlert.show(context,
          message: _isEdit ? 'User berhasil diupdate' : 'User berhasil dibuat',
          type: AlertType.success);
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      String error = 'Gagal menyimpan user';
      if (msg.contains('Email sudah')) { error = 'Email sudah digunakan'; }
      else if (msg.contains('NIK sudah')) { error = 'NIK sudah terdaftar'; }
      else if (msg.contains('Nomor HP sudah')) { error = 'Nomor HP sudah digunakan'; }
      AppAlert.show(context, message: error, type: AlertType.error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Warna role yang dipilih
  Color get _roleColor {
    for (final r in _roleOptions) {
      if (r.$1 == _role) return r.$4;
    }
    return AppColors.primary;
  }

  // Inisial nama untuk avatar preview
  String get _initials {
    final nama = _namaCtrl.text.trim();
    if (nama.isEmpty) return '?';
    final parts = nama.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return nama[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        // ── Header ──────────────────────────────────────────────────────────
        _buildHeader(context),

        // ── Form ────────────────────────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar preview
                  if (!_isEdit) _buildAvatarPreview(),
                  if (!_isEdit) const SizedBox(height: 20),

                  // ── Seksi: Informasi Dasar ───────────────────────────────
                  _sectionLabel('Informasi Dasar', Icons.person_rounded),
                  const SizedBox(height: 12),

                  _buildField(
                    controller: _namaCtrl,
                    label: 'Nama Lengkap',
                    hint: 'Masukkan nama lengkap',
                    icon: Icons.person_outline_rounded,
                    enabled: !_loading,
                    onChanged: (_) => setState(() {}),
                    validator: (v) => Validators.required(v, label: 'Nama lengkap'),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),

                  _buildField(
                    controller: _emailCtrl,
                    label: 'Email',
                    hint: 'contoh@email.com',
                    icon: Icons.email_outlined,
                    enabled: !_isEdit && !_loading,
                    locked: _isEdit,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 12),

                  _buildField(
                    controller: _noHpCtrl,
                    label: 'Nomor HP',
                    hint: '08123456789',
                    icon: Icons.phone_outlined,
                    enabled: !_loading,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'No HP wajib diisi';
                      if (!RegExp(r'^(08|\+?628)[0-9]{8,11}$').hasMatch(v.trim())) {
                        return 'Format: 08xxx atau +628xxx';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  _buildField(
                    controller: _nikCtrl,
                    label: 'NIK',
                    hint: '16 digit angka',
                    icon: Icons.badge_outlined,
                    enabled: !_isEdit && !_loading,
                    locked: _isEdit,
                    keyboardType: TextInputType.number,
                    maxLength: 16,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'NIK wajib diisi';
                      if (v.trim().length != 16) return 'NIK harus 16 digit';
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  // ── Seksi: Role ──────────────────────────────────────────
                  _sectionLabel('Role / Jabatan', Icons.work_rounded),
                  const SizedBox(height: 12),
                  _buildRoleSelector(),

                  // ── Seksi: Password (hanya create) ───────────────────────
                  if (!_isEdit) ...[
                    const SizedBox(height: 20),
                    _sectionLabel('Keamanan', Icons.lock_rounded),
                    const SizedBox(height: 12),
                    _buildPasswordField(),
                    const SizedBox(height: 8),
                    _buildPasswordHints(),
                  ],

                  const SizedBox(height: 28),

                  // ── Submit ───────────────────────────────────────────────
                  _buildSubmitButton(),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
          4, MediaQuery.of(context).padding.top + 4, 16, 16),
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              _isEdit ? 'Edit User' : 'Tambah User',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700),
            ),
            Text(
              _isEdit
                  ? 'Perbarui informasi ${widget.user!.namaLengkap}'
                  : 'Isi data untuk membuat akun baru',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75), fontSize: 12),
            ),
          ]),
        ),
      ]),
    );
  }

  // ── Avatar preview (hanya create) ────────────────────────────────────────
  Widget _buildAvatarPreview() {
    return Center(
      child: Column(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: _roleColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(color: _roleColor.withValues(alpha: 0.3), width: 2),
          ),
          child: Center(
            child: Text(
              _initials,
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: _roleColor),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _namaCtrl.text.trim().isEmpty ? 'Nama User' : _namaCtrl.text.trim(),
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
              color: _roleColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20)),
          child: Text(
            _roleOptions.firstWhere((r) => r.$1 == _role).$2,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _roleColor),
          ),
        ),
      ]),
    );
  }

  // ── Section label ─────────────────────────────────────────────────────────
  Widget _sectionLabel(String label, IconData icon) {
    return Row(children: [
      Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 15, color: AppColors.primary),
      ),
      const SizedBox(width: 8),
      Text(label,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary)),
    ]);
  }

  // ── Input field ───────────────────────────────────────────────────────────
  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool enabled = true,
    bool locked = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    int? maxLength,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        inputFormatters: inputFormatters,
        maxLength: maxLength,
        onChanged: onChanged,
        validator: validator,
        style: TextStyle(
            fontSize: 14,
            color: enabled ? AppColors.textPrimary : AppColors.textSecondary),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          hintStyle: const TextStyle(fontSize: 13, color: AppColors.border),
          prefixIcon: Icon(icon,
              size: 20,
              color: enabled ? AppColors.primary : AppColors.textSecondary),
          suffixIcon: locked
              ? const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Icon(Icons.lock_outline_rounded,
                      size: 16, color: AppColors.border),
                )
              : null,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.5)),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.error, width: 1.5)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.error, width: 1.5)),
          filled: true,
          fillColor: enabled ? Colors.white : AppColors.background,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          counterText: maxLength != null ? null : '',
        ),
      ),
    );
  }

  // ── Role selector ─────────────────────────────────────────────────────────
  Widget _buildRoleSelector() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.1,
      ),
      itemCount: _roleOptions.length,
      itemBuilder: (ctx, i) {
        final (value, label, icon, color) = _roleOptions[i];
        final selected = _role == value;

        return GestureDetector(
          onTap: _loading ? null : () => setState(() => _role = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: selected ? color : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? color : AppColors.border.withValues(alpha: 0.6),
                width: selected ? 2 : 1,
              ),
              boxShadow: selected
                  ? [BoxShadow(
                      color: color.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3))]
                  : [BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 1))],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.2)
                        : color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon,
                      size: 18,
                      color: selected ? Colors.white : color),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.textPrimary),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Password field ────────────────────────────────────────────────────────
  Widget _buildPasswordField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: TextFormField(
        controller: _passwordCtrl,
        enabled: !_loading,
        obscureText: _obscure,
        validator: (v) {
          if (v == null || v.isEmpty) return 'Password wajib diisi';
          if (v.length < 8) return 'Minimal 8 karakter';
          if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Harus ada huruf kapital';
          if (!RegExp(r'[0-9]').hasMatch(v)) return 'Harus ada angka';
          return null;
        },
        style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
        decoration: InputDecoration(
          labelText: 'Password',
          hintText: 'Min 8 karakter',
          labelStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          prefixIcon: const Icon(Icons.lock_outline_rounded,
              size: 20, color: AppColors.primary),
          suffixIcon: IconButton(
            icon: Icon(
              _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              size: 20,
              color: AppColors.textSecondary,
            ),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.error, width: 1.5)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.error, width: 1.5)),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  // ── Password hints ────────────────────────────────────────────────────────
  Widget _buildPasswordHints() {
    final pw = _passwordCtrl.text;
    final checks = [
      (pw.length >= 8, 'Minimal 8 karakter'),
      (RegExp(r'[A-Z]').hasMatch(pw), 'Ada huruf kapital'),
      (RegExp(r'[0-9]').hasMatch(pw), 'Ada angka'),
    ];

    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: checks.map((c) {
          final (ok, label) = c;
          return Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
              ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              size: 13,
              color: ok ? AppColors.success : AppColors.border,
            ),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: ok ? AppColors.success : AppColors.textSecondary)),
          ]);
        }).toList(),
      ),
    );
  }

  // ── Submit button ─────────────────────────────────────────────────────────
  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _loading ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 2,
          shadowColor: AppColors.primary.withValues(alpha: 0.3),
        ),
        child: _loading
            ? const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2)),
                SizedBox(width: 10),
                Text('Menyimpan...',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
              ])
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(
                    _isEdit ? Icons.save_rounded : Icons.person_add_rounded,
                    size: 20,
                    color: Colors.white),
                const SizedBox(width: 8),
                Text(
                    _isEdit ? 'Simpan Perubahan' : 'Buat User',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ]),
      ),
    );
  }
}
