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
  final _alasanCtrl = TextEditingController();
  final _service = LeaveService();

  String _jenis = 'cuti';
  DateTime? _tanggalMulai;
  DateTime? _tanggalSelesai;
  bool _loading = false;

  static const _jenisOptions = <(String, String, IconData, Color)>[
    ('cuti', 'Cuti', Icons.beach_access_rounded, Color(0xFF0EA5E9)),
    ('izin', 'Izin', Icons.assignment_rounded, AppColors.primary),
    ('sakit', 'Sakit', Icons.local_hospital_rounded, AppColors.error),
    ('dinas_luar_kota', 'Dinas Luar Kota', Icons.flight_takeoff_rounded, Color(0xFFF59E0B)),
  ];

  @override
  void dispose() {
    _alasanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isMulai) async {
    final now = DateTime.now();
    // Sakit boleh hari ini, jenis lain minimal besok (H-1)
    final minDate = _jenis == 'sakit'
        ? now.subtract(const Duration(days: 30))
        : now.add(const Duration(days: 1));

    final picked = await showDatePicker(
      context: context,
      initialDate: isMulai
          ? (_tanggalMulai ?? (minDate.isAfter(now) ? minDate : now))
          : (_tanggalSelesai ?? _tanggalMulai ?? minDate),
      firstDate: minDate,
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
    try {
      await _service.buatPengajuan(
        jenis: _jenis,
        tanggalMulai: DateFormat('yyyy-MM-dd').format(_tanggalMulai!),
        tanggalSelesai: DateFormat('yyyy-MM-dd').format(_tanggalSelesai!),
        alasan: _alasanCtrl.text.trim(),
      );
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Pengajuan berhasil dikirim ✓', type: AlertType.success);
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Gagal mengirim pengajuan', type: AlertType.error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color get _jenisColor {
    for (final o in _jenisOptions) {
      if (o.$1 == _jenis) return o.$4;
    }
    return AppColors.primary;
  }

  int get _jumlahHari {
    if (_tanggalMulai == null || _tanggalSelesai == null) return 0;
    return _tanggalSelesai!.difference(_tanggalMulai!).inDays + 1;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        _buildHeader(context),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            child: Form(
              key: _formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Jenis pengajuan
                _sectionLabel('Jenis Pengajuan', Icons.category_rounded),
                const SizedBox(height: 10),
                _buildJenisPicker(),
                const SizedBox(height: 20),

                // Tanggal
                _sectionLabel('Tanggal', Icons.date_range_rounded),
                const SizedBox(height: 8),
                if (_jenis != 'sakit')
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.2)),
                    ),
                    child: const Row(children: [
                      Icon(Icons.info_outline_rounded, size: 13, color: Color(0xFFF59E0B)),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Pengajuan harus diajukan minimal 1 hari sebelumnya (H-1)',
                          style: TextStyle(fontSize: 11, color: Color(0xFFB45309), height: 1.4),
                        ),
                      ),
                    ]),
                  ),
                _buildDatePicker(),
                const SizedBox(height: 20),

                // Alasan
                _sectionLabel('Alasan', Icons.notes_rounded),
                const SizedBox(height: 10),
                _buildAlasanField(),
                const SizedBox(height: 28),

                // Submit
                _buildSubmitButton(),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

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
        const Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Buat Pengajuan',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
            Text('Cuti, izin, sakit, atau dinas luar kota',
                style: TextStyle(color: Colors.white60, fontSize: 11)),
          ]),
        ),
      ]),
    );
  }

  Widget _sectionLabel(String label, IconData icon) {
    return Row(children: [
      Container(
        width: 28, height: 28,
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

  Widget _buildJenisPicker() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.2,
      ),
      itemCount: _jenisOptions.length,
      itemBuilder: (ctx, i) {
        final (value, label, icon, color) = _jenisOptions[i];
        final selected = _jenis == value;
        return GestureDetector(
          onTap: () => setState(() => _jenis = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: selected ? color : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: selected ? color : AppColors.border.withValues(alpha: 0.6)),
              boxShadow: selected
                  ? [BoxShadow(
                      color: color.withValues(alpha: 0.25),
                      blurRadius: 6, offset: const Offset(0, 2))]
                  : [BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 4, offset: const Offset(0, 1))],
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.2)
                        : color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8)),
                child: Icon(icon,
                    size: 16,
                    color: selected ? Colors.white : color),
              ),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.textPrimary)),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildDatePicker() {
    final fmt = DateFormat('d MMM yyyy', 'id_ID');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: _datePill(
          label: 'Mulai',
          value: _tanggalMulai != null ? fmt.format(_tanggalMulai!) : null,
          onTap: () => _pickDate(true),
        )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Icon(Icons.arrow_forward_rounded,
              size: 16, color: AppColors.textSecondary.withValues(alpha: 0.5)),
        ),
        Expanded(child: _datePill(
          label: 'Selesai',
          value: _tanggalSelesai != null ? fmt.format(_tanggalSelesai!) : null,
          onTap: () => _pickDate(false),
        )),
      ]),

      if (_jumlahHari > 0) ...[
        const SizedBox(height: 8),
        Row(children: [
          const Icon(Icons.info_outline_rounded,
              size: 13, color: AppColors.primary),
          const SizedBox(width: 6),
          Text('$_jumlahHari hari pengajuan',
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600)),
        ]),
      ],
    ]);
  }

  Widget _datePill({
    required String label,
    required String? value,
    required VoidCallback onTap,
  }) {
    final hasValue = value != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: hasValue
              ? AppColors.primary.withValues(alpha: 0.06)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: hasValue
                  ? AppColors.primary.withValues(alpha: 0.3)
                  : AppColors.border),
          boxShadow: [BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4, offset: const Offset(0, 1))],
        ),
        child: Row(children: [
          Icon(Icons.calendar_today_rounded,
              size: 15,
              color: hasValue ? AppColors.primary : AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value ?? label,
              style: TextStyle(
                  fontSize: 12,
                  color: hasValue ? AppColors.primary : AppColors.textSecondary,
                  fontWeight: hasValue ? FontWeight.w600 : FontWeight.normal),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildAlasanField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: TextFormField(
        controller: _alasanCtrl,
        maxLines: 5,
        maxLength: 1000,
        validator: (v) {
          if (v == null || v.trim().length < 10) {
            return 'Alasan minimal 10 karakter';
          }
          return null;
        },
        style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Jelaskan alasan pengajuan Anda...',
          hintStyle: const TextStyle(
              color: AppColors.textSecondary, fontSize: 13),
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
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.all(14),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _loading ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: _jenisColor,
          disabledBackgroundColor: _jenisColor.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 2,
          shadowColor: _jenisColor.withValues(alpha: 0.3),
        ),
        child: _loading
            ? const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2)),
                SizedBox(width: 10),
                Text('Mengirim...',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
              ])
            : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.send_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text('Kirim Pengajuan',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ]),
      ),
    );
  }
}
