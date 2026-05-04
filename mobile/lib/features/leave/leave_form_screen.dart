import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';
import 'leave_service.dart';

class LeaveFormScreen extends StatefulWidget {
  const LeaveFormScreen({super.key});

  @override
  State<LeaveFormScreen> createState() => _LeaveFormScreenState();
}

class _LeaveFormScreenState extends State<LeaveFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _alasanController = TextEditingController();
  final _service = LeaveService();

  String _jenis = 'cuti';
  DateTime? _tanggalMulai;
  DateTime? _tanggalSelesai;
  bool _loading = false;

  static const _jenisOptions = [
    ('cuti', 'Cuti', Icons.beach_access_rounded),
    ('izin', 'Izin', Icons.assignment_rounded),
    ('sakit', 'Sakit', Icons.local_hospital_rounded),
    ('dinas_luar_kota', 'Dinas Luar Kota', Icons.flight_takeoff_rounded),
  ];

  @override
  void dispose() {
    _alasanController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isMulai) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isMulai
          ? (_tanggalMulai ?? now)
          : (_tanggalSelesai ?? _tanggalMulai ?? now),
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isMulai) {
        _tanggalMulai = picked;
        if (_tanggalSelesai != null && _tanggalSelesai!.isBefore(picked)) {
          _tanggalSelesai = picked;
        }
      } else {
        _tanggalSelesai = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_tanggalMulai == null || _tanggalSelesai == null) {
      AppAlert.show(context,
          message: 'Pilih tanggal mulai dan selesai', type: AlertType.warning);
      return;
    }

    setState(() => _loading = true);
    final fmt = DateFormat('yyyy-MM-dd');

    try {
      await _service.buatPengajuan(
        jenis: _jenis,
        tanggalMulai: fmt.format(_tanggalMulai!),
        tanggalSelesai: fmt.format(_tanggalSelesai!),
        alasan: _alasanController.text.trim(),
      );
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Pengajuan berhasil dikirim', type: AlertType.success);
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Gagal mengirim pengajuan: $e', type: AlertType.error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM yyyy', 'id_ID');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Buat Pengajuan'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pilih jenis
              const Text(
                'Jenis Pengajuan',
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
                childAspectRatio: 2.8,
                children: _jenisOptions.map((opt) {
                  final (value, label, icon) = opt;
                  final selected = _jenis == value;
                  return GestureDetector(
                    onTap: () => setState(() => _jenis = value),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon,
                              size: 18,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 13,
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

              const SizedBox(height: 20),

              // Tanggal
              const Text(
                'Tanggal',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildDatePicker(
                      label: 'Mulai',
                      value: _tanggalMulai != null
                          ? fmt.format(_tanggalMulai!)
                          : null,
                      onTap: () => _pickDate(true),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward_rounded,
                        color: AppColors.textSecondary, size: 18),
                  ),
                  Expanded(
                    child: _buildDatePicker(
                      label: 'Selesai',
                      value: _tanggalSelesai != null
                          ? fmt.format(_tanggalSelesai!)
                          : null,
                      onTap: () => _pickDate(false),
                    ),
                  ),
                ],
              ),

              if (_tanggalMulai != null && _tanggalSelesai != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${_tanggalSelesai!.difference(_tanggalMulai!).inDays + 1} hari',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Alasan
              const Text(
                'Alasan',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _alasanController,
                maxLines: 4,
                maxLength: 1000,
                validator: (v) {
                  if (v == null || v.trim().length < 10) {
                    return 'Alasan minimal 10 karakter';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  hintText: 'Jelaskan alasan pengajuan...',
                  alignLabelWithHint: true,
                ),
              ),

              const SizedBox(height: 28),

              ElevatedButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(_loading ? 'Mengirim...' : 'Kirim Pengajuan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDatePicker({
    required String label,
    required String? value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_rounded,
                size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value ?? label,
                style: TextStyle(
                  fontSize: 13,
                  color: value != null
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontWeight:
                      value != null ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
