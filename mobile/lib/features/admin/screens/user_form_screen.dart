import 'package:flutter/material.dart';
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
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _noHpController = TextEditingController();
  final _nikController = TextEditingController();
  final _passwordController = TextEditingController();
  final _service = AdminService();

  String _role = 'pegawai';
  bool _loading = false;
  bool _obscurePassword = true;

  bool get isEdit => widget.user != null;

  static const _roleOptions = [
    ('pegawai', 'Pegawai', Icons.work_rounded),
    ('magang', 'Magang', Icons.school_rounded),
    ('satpam', 'Satpam', Icons.security_rounded),
    ('supir', 'Supir', Icons.local_shipping_rounded),
    ('office_boy', 'Office Boy', Icons.cleaning_services_rounded),
    ('admin', 'Administrator', Icons.admin_panel_settings_rounded),
  ];

  @override
  void initState() {
    super.initState();
    if (isEdit) {
      final u = widget.user!;
      _namaController.text = u.namaLengkap;
      _emailController.text = u.email;
      _noHpController.text = u.noHp;
      _nikController.text = u.nik;
      _role = u.role;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    _nikController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      if (isEdit) {
        await _service.updateUser(
          widget.user!.id,
          namaLengkap: _namaController.text.trim(),
          noHp: _noHpController.text.trim(),
          role: _role,
        );
      } else {
        await _service.createUser(
          namaLengkap: _namaController.text.trim(),
          email: _emailController.text.trim(),
          noHp: _noHpController.text.trim(),
          nik: _nikController.text.trim(),
          role: _role,
          password: _passwordController.text,
        );
      }
      if (!mounted) return;
      AppAlert.show(context,
          message: isEdit ? 'User berhasil diupdate' : 'User berhasil dibuat',
          type: AlertType.success);
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      String error = 'Gagal menyimpan user';
      if (msg.contains('Email sudah terdaftar')) {
        error = 'Email sudah digunakan';
      } else if (msg.contains('NIK sudah terdaftar')) {
        error = 'NIK sudah terdaftar';
      } else if (msg.contains('Nomor HP sudah')) {
        error = 'Nomor HP sudah digunakan';
      }
      AppAlert.show(context, message: error, type: AlertType.error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? 'Edit User' : 'Tambah User'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nama
              TextFormField(
                controller: _namaController,
                enabled: !_loading,
                validator: (v) => Validators.required(v, label: 'Nama lengkap'),
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 16),

              // Email (readonly saat edit)
              TextFormField(
                controller: _emailController,
                enabled: !isEdit && !_loading,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email_outlined),
                  suffixIcon: isEdit
                      ? const Icon(Icons.lock_outline_rounded,
                          size: 18, color: AppColors.textSecondary)
                      : null,
                ),
              ),
              const SizedBox(height: 16),

              // No HP
              TextFormField(
                controller: _noHpController,
                enabled: !_loading,
                keyboardType: TextInputType.phone,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'No HP wajib diisi';
                  if (!RegExp(r'^(\+?62|08)[0-9]{8,13}$').hasMatch(v.trim())) {
                    return 'Format: 08xxx atau +62xxx';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  labelText: 'No HP',
                  hintText: '08123456789',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 16),

              // NIK (readonly saat edit)
              TextFormField(
                controller: _nikController,
                enabled: !isEdit && !_loading,
                keyboardType: TextInputType.number,
                maxLength: 16,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'NIK wajib diisi';
                  if (v.trim().length != 16) return 'NIK harus 16 digit';
                  if (!RegExp(r'^[0-9]{16}$').hasMatch(v.trim())) {
                    return 'NIK hanya boleh angka';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'NIK',
                  hintText: '16 digit',
                  prefixIcon: const Icon(Icons.badge_outlined),
                  suffixIcon: isEdit
                      ? const Icon(Icons.lock_outline_rounded,
                          size: 18, color: AppColors.textSecondary)
                      : null,
                ),
              ),
              const SizedBox(height: 16),

              // Role
              const Text(
                'Role',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.5,
                children: _roleOptions.map((opt) {
                  final (value, label, icon) = opt;
                  final selected = _role == value;
                  return GestureDetector(
                    onTap: _loading ? null : () => setState(() => _role = value),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon,
                              size: 16,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

              if (!isEdit) ...[
                const SizedBox(height: 20),
                // Password (hanya saat create)
                TextFormField(
                  controller: _passwordController,
                  enabled: !_loading,
                  obscureText: _obscurePassword,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Password wajib diisi';
                    if (v.length < 8) return 'Password minimal 8 karakter';
                    if (!RegExp(r'[A-Z]').hasMatch(v)) {
                      return 'Harus ada huruf kapital';
                    }
                    if (!RegExp(r'[0-9]').hasMatch(v)) {
                      return 'Harus ada angka';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Min 8 karakter, ada kapital & angka',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 28),

              // Submit button
              ElevatedButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : Icon(isEdit ? Icons.save_rounded : Icons.person_add_rounded,
                        size: 20),
                label: Text(_loading
                    ? 'Menyimpan...'
                    : isEdit
                        ? 'Simpan Perubahan'
                        : 'Buat User'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
