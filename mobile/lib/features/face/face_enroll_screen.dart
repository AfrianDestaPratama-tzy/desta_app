import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';
import '../../core/widgets/face_camera_screen.dart';
import '../admin/models/admin_models.dart';
import 'face_service.dart';

class FaceEnrollScreen extends StatefulWidget {
  final UserModel user;
  const FaceEnrollScreen({super.key, required this.user});

  @override
  State<FaceEnrollScreen> createState() => _FaceEnrollScreenState();
}

class _FaceEnrollScreenState extends State<FaceEnrollScreen> {
  final _service = FaceService();

  FaceStatus? _status;
  bool _loading = true;
  bool _enrolling = false;

  // Urutan pose yang harus diselesaikan
  static const _poses = [FacePose.depan, FacePose.kanan, FacePose.kiri];

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() => _loading = true);
    try {
      final s = await _service.getStatus(widget.user.id);
      if (!mounted) return;
      setState(() {
        _status = s;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat status', type: AlertType.error);
    }
  }

  /// Pose berikutnya yang belum dienroll
  FacePose? get _nextPose {
    final done = _status?.totalEncoding ?? 0;
    if (done >= _poses.length) return null; // sudah semua
    return _poses[done];
  }

  Future<void> _enrollNext() async {
    final pose = _nextPose;
    if (pose == null) return;

    setState(() => _enrolling = true);
    try {
      final total = await _service.enrollFromCamera(
          widget.user.id, context, pose);
      if (!mounted) return;

      AppAlert.show(
        context,
        message: total >= _poses.length
            ? '✓ Enrollment selesai! Semua pose terdaftar.'
            : '✓ Pose ${pose.label} berhasil! Lanjut ke pose berikutnya.',
        type: AlertType.success,
        duration: const Duration(seconds: 3),
      );
      await _loadStatus();
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      String error = 'Gagal enroll wajah';
      if (msg.contains('Wajah tidak terdeteksi')) {
        error = 'Wajah tidak terdeteksi. Pastikan pencahayaan cukup.';
      } else if (msg.contains('lebih dari 1 wajah')) {
        error = 'Terdeteksi lebih dari 1 wajah.';
      } else if (msg.contains('blur')) {
        error = 'Foto blur. Tahan kamera dengan stabil.';
      } else if (msg.contains('Foto tidak diambil')) {
        error = 'Foto tidak diambil.';
      }
      AppAlert.show(context, message: error, type: AlertType.error,
          duration: const Duration(seconds: 4));
    } finally {
      if (mounted) setState(() => _enrolling = false);
    }
  }

  Future<void> _deleteEncoding(FaceEncodingInfo enc, int index) async {
    final confirm = await AppAlert.confirm(
      context,
      title: 'Hapus Foto #$index',
      message: 'Hapus data wajah ini? Urutan enrollment akan diulang dari pose ini.',
      confirmText: 'Hapus',
      type: AlertType.warning,
    );
    if (confirm != true) return;
    try {
      await _service.deleteEncoding(enc.id);
      if (!mounted) return;
      AppAlert.show(context, message: 'Foto #$index dihapus', type: AlertType.success);
      _loadStatus();
    } catch (_) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Gagal menghapus', type: AlertType.error);
    }
  }

  Future<void> _resetAll() async {
    final confirm = await AppAlert.confirm(
      context,
      title: 'Reset Semua Wajah',
      message: 'Hapus SEMUA data wajah ${widget.user.namaLengkap}?\nUser tidak bisa absen sampai dienroll ulang.',
      confirmText: 'Reset',
      type: AlertType.error,
    );
    if (confirm != true) return;
    try {
      await _service.resetFace(widget.user.id);
      if (!mounted) return;
      AppAlert.show(context, message: 'Data wajah direset', type: AlertType.success);
      _loadStatus();
    } catch (_) {
      if (!mounted) return;
      AppAlert.show(context, message: 'Gagal reset', type: AlertType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Enroll Wajah'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_status != null && _status!.sudahEnroll)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              tooltip: 'Reset semua',
              onPressed: _resetAll,
            ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadStatus,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildUserCard(),
                  const SizedBox(height: 20),
                  _buildPoseProgress(),
                  const SizedBox(height: 20),
                  _buildGuideCard(),
                  const SizedBox(height: 20),
                  if (_status != null && _status!.encodings.isNotEmpty) ...[
                    _buildEncodingList(),
                    const SizedBox(height: 20),
                  ],
                  _buildActionButton(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildUserCard() {
    final roleColors = {
      'admin': AppColors.error, 'pegawai': AppColors.primary,
      'magang': AppColors.accent, 'satpam': AppColors.warning,
      'supir': AppColors.warning, 'office_boy': AppColors.warning,
    };
    final color = roleColors[widget.user.role] ?? AppColors.primary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 8, offset: const Offset(0, 2),
        )],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Text(widget.user.namaLengkap[0].toUpperCase(),
                style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.user.namaLengkap,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
                Text(widget.user.email,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(widget.user.roleLabel,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          ),
        ],
      ),
    );
  }

  Widget _buildPoseProgress() {
    final done = _status?.totalEncoding ?? 0;
    final isComplete = done >= _poses.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isComplete
              ? [AppColors.success, const Color(0xFF2E7D32)]
              : [AppColors.primary, AppColors.primaryLight],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Progress Enrollment',
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isComplete ? '✓ Selesai' : '$done/${_poses.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3 pose cards
          Row(
            children: _poses.asMap().entries.map((entry) {
              final i = entry.key;
              final pose = entry.value;
              final isDone = i < done;
              final isCurrent = i == done;

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < _poses.length - 1 ? 8 : 0),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isDone
                          ? Colors.white
                          : isCurrent
                              ? Colors.white.withValues(alpha: 0.3)
                              : Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: isCurrent
                          ? Border.all(color: Colors.white, width: 2)
                          : null,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          isDone ? Icons.check_circle_rounded : pose.icon,
                          color: isDone
                              ? AppColors.success
                              : isCurrent
                                  ? Colors.white
                                  : Colors.white38,
                          size: 24,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          pose.label,
                          style: TextStyle(
                            color: isDone
                                ? AppColors.success
                                : isCurrent
                                    ? Colors.white
                                    : Colors.white38,
                            fontSize: 12,
                            fontWeight: isCurrent ? FontWeight.w700 : FontWeight.normal,
                          ),
                        ),
                        if (isCurrent)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text('Sekarang',
                                style: TextStyle(fontSize: 9, color: AppColors.primary, fontWeight: FontWeight.w700)),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          if (!isComplete && _nextPose != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Colors.white, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _nextPose!.instruction,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGuideCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 16),
              SizedBox(width: 6),
              Text('Panduan Enrollment 3 Pose',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 10),
          _guideRow('1', Icons.face_rounded, 'Pose Depan', 'Hadap lurus ke kamera, wajah tegak'),
          _guideRow('2', Icons.arrow_forward_rounded, 'Pose Kanan', 'Putar kepala ke kanan ±30°'),
          _guideRow('3', Icons.arrow_back_rounded, 'Pose Kiri', 'Putar kepala ke kiri ±30°'),
          const SizedBox(height: 8),
          const Text('💡 Pastikan pencahayaan cukup dan hanya 1 wajah dalam frame',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.4)),
        ],
      ),
    );
  }

  Widget _guideRow(String num, IconData icon, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 24, height: 24,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(child: Text(num,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary))),
          ),
          const SizedBox(width: 8),
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                Text(desc, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEncodingList() {
    final s = _status!;
    final fmt = DateFormat('d MMM, HH:mm', 'id_ID');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Foto Terdaftar',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(height: 10),
        ...s.encodings.asMap().entries.map((entry) {
          final i = entry.key;
          final enc = entry.value;
          final pose = i < _poses.length ? _poses[i] : null;

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6, offset: const Offset(0, 2),
              )],
            ),
            child: Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    pose?.icon ?? Icons.face_rounded,
                    color: AppColors.success, size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pose != null ? 'Pose ${pose.label}' : 'Foto #${i + 1}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textPrimary),
                      ),
                      Text(fmt.format(enc.createdAt),
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 16),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 18),
                  onPressed: () => _deleteEncoding(enc, i + 1),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildActionButton() {
    final s = _status!;
    // Gunakan _poses.length (3) sebagai batas, bukan s.maxEncoding
    final isComplete = s.totalEncoding >= _poses.length;
    final next = _nextPose;

    if (isComplete) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
        ),
        child: const Column(
          children: [
            Icon(Icons.verified_rounded, color: AppColors.success, size: 36),
            SizedBox(height: 8),
            Text('Enrollment Selesai!',
                style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w700, fontSize: 16)),
            SizedBox(height: 4),
            Text('Semua 3 pose wajah sudah terdaftar.\nUser siap melakukan absensi.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4)),
          ],
        ),
      );
    }

    // Nomor pose berikutnya (1-based)
    final nextNum = s.totalEncoding + 1;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _enrolling || next == null ? null : _enrollNext,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: _enrolling
            ? const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
            : Icon(next?.icon ?? Icons.camera_alt_rounded, size: 22),
        label: Text(
          _enrolling
              ? 'Memproses...'
              : 'Ambil Foto — Pose ${next?.label ?? ''} ($nextNum/${_poses.length})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
