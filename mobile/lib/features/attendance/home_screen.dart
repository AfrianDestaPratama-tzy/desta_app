import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/services/notification_service.dart';
import '../leave/leave_screen.dart';
import '../profile/profile_screen.dart';
import 'attendance_service.dart';
import 'history_screen.dart';
import 'rekap_screen.dart';
import 'shift_picker_screen.dart';
import 'models/attendance_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = AttendanceService();
  final _storage = const FlutterSecureStorage();
  int _currentIndex = 0;
  String _nama = '';
  String _role = '';
  AttendanceRecord? _todayAttendance;
  List<AttendanceRecord> _recentHistory = [];
  bool _loadingDashboard = true;
  bool _actionLoading = false;
  bool _fcmInitialized = false;
  Map<String, dynamic>? _todayShift;
  bool _wfaHariIni = false;
  Map<String, dynamic>? _izinHariIni;

  static const _roleLabels = {
    'admin': 'Administrator', 'pegawai': 'Pegawai', 'magang': 'Magang',
    'satpam': 'Satpam', 'supir': 'Supir', 'office_boy': 'Office Boy',
  };

  @override
  void initState() { super.initState(); _loadAll(); }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_fcmInitialized) {
      _fcmInitialized = true;
      NotificationService.init(context).catchError((_) {});
    }
  }

  Future<void> _loadAll() async {
    setState(() => _loadingDashboard = true);
    await Future.wait([_loadProfile(), _loadDashboard()]);
    if (mounted) setState(() => _loadingDashboard = false);
  }

  Future<void> _loadProfile() async {
    final nama = await _storage.read(key: 'user_name');
    final role = await _storage.read(key: 'user_role');
    if (!mounted) return;
    setState(() { _nama = nama ?? ''; _role = role ?? ''; });
  }

  Future<void> _loadDashboard() async {
    try {
      final results = await Future.wait([_service.getTodayAttendance(), _service.getHistory(limit: 5)]);
      if (!mounted) return;
      setState(() {
        _todayAttendance = results[0] as AttendanceRecord?;
        _recentHistory = results[1] as List<AttendanceRecord>;
      });
      // Cek status WFA dari server
      try {
        final status = await _service.getStatusHariIni();
        if (!mounted) return;
        setState(() {
          _wfaHariIni = status['wfa_hari_ini'] as bool? ?? false;
          _izinHariIni = status['izin_hari_ini'] as Map<String, dynamic>?;
        });
      } catch (_) {}
      if (_role == 'satpam') {
        try {
          final shifts = await _service.getMyShift();
          if (!mounted) return;
          setState(() => _todayShift = shifts.isNotEmpty ? shifts.first : null);
        } catch (_) {}
      }
    } catch (_) {}
  }

  String _parseError(Object e) {
    // Coba ambil detail dari DioException response body
    try {
      final dioErr = e as dynamic;
      final data = dioErr.response?.data;
      if (data is Map && data['detail'] != null) {
        return data['detail'].toString();
      }
    } catch (_) {}
    final msg = e.toString();
    final match = RegExp(r'"detail"\s*:\s*"([^"]+)"').firstMatch(msg);
    if (match != null) return match.group(1)!;
    if (msg.startsWith('Exception: ')) return msg.replaceFirst('Exception: ', '');
    if (msg.contains('GPS') || msg.contains('lokasi') || msg.contains('Foto')) {
      return msg.replaceFirst('Exception: ', '');
    }
    return 'Terjadi kesalahan. Coba lagi.';
  }

  Future<void> _doCheckIn() async {
    String? alasanTerlambat;
    try {
      final status = await _service.getStatusHariIni();

      // Validasi waktu shift satpam SEBELUM buka kamera
      if (_role == 'satpam') {
        final shiftInfo = status['shift_hari_ini'] as Map<String, dynamic>?;
        if (shiftInfo != null) {
          final bisaCheckin = shiftInfo['bisa_checkin'] as bool? ?? true;
          if (!bisaCheckin) {
            final batas = shiftInfo['batas_checkin'] as String? ?? '';
            final menitTunggu = shiftInfo['menit_menunggu'] as int? ?? 0;
            final shiftNama = shiftInfo['nama'] as String? ?? 'Shift';
            final jamMulai = shiftInfo['jam_mulai'] as String? ?? '';
            if (!mounted) return;
            AppAlert.show(
              context,
              message: 'Belum waktunya check-in.\n'
                  '$shiftNama dimulai pukul $jamMulai.\n'
                  'Check-in dibuka pukul $batas'
                  '${menitTunggu > 0 ? ' (${menitTunggu} menit lagi)' : ''}.'.replaceAll("'", "'"),
              type: AlertType.warning,
              duration: const Duration(seconds: 5),
            );
            return;
          }
        }
      }

      final terlambat = status['terlambat_sekarang'] as bool? ?? false;
      final menit = status['menit_terlambat'] as int? ?? 0;
      final jamMasuk = status['jam_masuk_standar'] as String? ?? '07:30';
      if (terlambat) {
        if (!mounted) return;
        alasanTerlambat = await _showAlasanTerlambatDialog(menit, jamMasuk);
        if (alasanTerlambat == null) return;
      }
    } catch (_) {}
    setState(() => _actionLoading = true);
    try {
      final result = await _service.checkIn(context: context, alasanTerlambat: alasanTerlambat);
      if (!mounted) return;
      final terlambat = result['terlambat'] as bool? ?? false;
      AppAlert.show(context,
          message: result['message']?.toString() ?? 'Check-in berhasil!',
          type: terlambat ? AlertType.warning : AlertType.success,
          duration: const Duration(seconds: 4));
      await _loadDashboard();
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context, message: _parseError(e), type: AlertType.error, duration: const Duration(seconds: 5));
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _doCheckinIzin() async {
    setState(() => _actionLoading = true);
    try {
      final result = await _service.checkinIzin();
      if (!mounted) return;
      AppAlert.show(context,
          message: result['message']?.toString() ?? 'Presensi berhasil!',
          type: AlertType.success,
          duration: const Duration(seconds: 4));
      await _loadDashboard();
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context, message: _parseError(e), type: AlertType.error,
          duration: const Duration(seconds: 4));
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _doCheckOut() async {
    final confirm = await AppAlert.confirm(context, title: 'Konfirmasi Check-Out',
        message: 'Apakah Anda yakin ingin melakukan check-out sekarang?', confirmText: 'Check-Out', type: AlertType.info);
    if (confirm != true) return;
    setState(() => _actionLoading = true);
    try {
      final result = await _service.checkOut(context: context);
      if (!mounted) return;
      AppAlert.show(context, message: result['message']?.toString() ?? 'Check-out berhasil!', type: AlertType.success);
      await _loadDashboard();
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context, message: _parseError(e), type: AlertType.error, duration: const Duration(seconds: 4));
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<String?> _showAlasanTerlambatDialog(int menit, String jamMasuk) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context, barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.warning_amber_rounded, color: Color(0xFFFFA726), size: 20)),
          const SizedBox(width: 10),
          const Expanded(child: Text('Keterlambatan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17))),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              const Icon(Icons.access_time_rounded, color: Color(0xFFFFA726), size: 18), const SizedBox(width: 8),
              Expanded(child: Text('Anda terlambat $menit menit dari jam $jamMasuk WIB',
                style: const TextStyle(fontSize: 13, color: Color(0xFFE65100), fontWeight: FontWeight.w500))),
            ])),
          const SizedBox(height: 14),
          const Text('Alasan Keterlambatan *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          TextField(controller: ctrl, maxLines: 3, maxLength: 200, autofocus: true,
            decoration: InputDecoration(hintText: 'Jelaskan alasan keterlambatan...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), contentPadding: const EdgeInsets.all(12))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal', style: TextStyle(color: Color(0xFF6B7280)))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A5F),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), minimumSize: const Size(80, 40)),
            onPressed: () { if (ctrl.text.trim().isEmpty) return; Navigator.pop(ctx, ctrl.text.trim()); },
            child: const Text('Kirim')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.light));
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _currentIndex, children: [
        _buildDashboard(), const HistoryScreen(), const LeaveScreen(), const RekapScreen(), const ProfileScreen(),
      ]),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          NavItem(activeIcon: Icons.home_rounded, inactiveIcon: Icons.home_outlined, label: 'Beranda'),
          NavItem(activeIcon: Icons.history_rounded, inactiveIcon: Icons.history_rounded, label: 'Riwayat'),
          NavItem(activeIcon: Icons.event_note_rounded, inactiveIcon: Icons.event_note_outlined, label: 'Pengajuan'),
          NavItem(activeIcon: Icons.bar_chart_rounded, inactiveIcon: Icons.bar_chart_outlined, label: 'Rekap'),
          NavItem(activeIcon: Icons.person_rounded, inactiveIcon: Icons.person_outline_rounded, label: 'Profil'),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return RefreshIndicator(onRefresh: _loadAll, child: CustomScrollView(slivers: [
      _buildAppBar(),
      SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverList(delegate: SliverChildListDelegate([
        _buildAttendanceCard(), const SizedBox(height: 12),
        if (_role == 'satpam') ...[_buildShiftCard(), const SizedBox(height: 12)],
        _buildQuickActions(), const SizedBox(height: 20),
        SectionHeader(title: 'Kehadiran Terakhir', actionLabel: 'Lihat Semua', onAction: () => setState(() => _currentIndex = 1)),
        const SizedBox(height: 12), _buildRecentHistory(), const SizedBox(height: 80),
      ]))),
    ]));
  }

  SliverAppBar _buildAppBar() {
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'Selamat Pagi' : now.hour < 15 ? 'Selamat Siang' : now.hour < 18 ? 'Selamat Sore' : 'Selamat Malam';
    return SliverAppBar(expandedHeight: 140, pinned: true, backgroundColor: AppColors.primary,
      flexibleSpace: FlexibleSpaceBar(background: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.primary, AppColors.primaryLight])),
        padding: const EdgeInsets.fromLTRB(20, 60, 20, 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$greeting,', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 14)),
            const SizedBox(height: 2),
            Text(_nama.isEmpty ? '...' : _nama, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
              child: Text(_roleLabels[_role] ?? _role, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500))),
          ])),
          Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(DateFormat('EEEE', 'id_ID').format(now), style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
            Text(DateFormat('d MMM yyyy', 'id_ID').format(now), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          ]),
        ]),
      )),
    );
  }

  Widget _buildAttendanceCard() {
    final a = _todayAttendance;
    final fmt = DateFormat('HH:mm');
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4))]),
      child: Column(children: [
        Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16))),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [
              const Text('Kehadiran Hari Ini', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
              if (_wfaHariIni) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF0EA5E9).withValues(alpha: 0.3)),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.home_work_rounded, size: 11, color: Color(0xFF0EA5E9)),
                    SizedBox(width: 4),
                    Text('WFA', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF0EA5E9))),
                  ]),
                ),
              ],
            ]),
            if (a != null) StatusBadge.attendance(a.status),
          ])),
        Padding(padding: const EdgeInsets.all(16), child: _loadingDashboard
          ? const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
          : Column(children: [
              Row(children: [
                Expanded(child: _buildTimeBox(label: 'Masuk', time: a?.checkIn != null ? fmt.format(a!.checkIn!) : '--:--', icon: Icons.login_rounded, color: AppColors.success, filled: a?.checkIn != null)),
                const SizedBox(width: 12),
                Expanded(child: _buildTimeBox(label: 'Pulang', time: a?.checkOut != null ? fmt.format(a!.checkOut!) : '--:--', icon: Icons.logout_rounded, color: AppColors.primary, filled: a?.checkOut != null)),
              ]),
              const SizedBox(height: 16), _buildActionButton(),
            ])),
      ]),
    );
  }

  Widget _buildTimeBox({required String label, required String time, required IconData icon, required Color color, required bool filled}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(color: filled ? color.withValues(alpha: 0.08) : AppColors.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: filled ? color.withValues(alpha: 0.3) : AppColors.border)),
      child: Row(children: [
        Icon(icon, size: 20, color: filled ? color : AppColors.textSecondary), const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          Text(time, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: filled ? color : AppColors.textSecondary)),
        ]),
      ]),
    );
  }

  Widget _buildActionButton() {
    final a = _todayAttendance;
    final sudahCheckIn = a?.sudahCheckIn ?? false;
    final sudahCheckOut = a?.sudahCheckOut ?? false;

    if (sudahCheckOut) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3))),
        child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
          SizedBox(width: 8),
          Text('Kehadiran hari ini selesai',
              style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600, fontSize: 14)),
        ]));
    }

    // Satpam: cek apakah sudah waktunya check-in (30 menit sebelum shift)
    if (_role == 'satpam' && !sudahCheckIn) {
      if (_todayShift == null) {
        // Belum ada shift — arahkan ke ShiftPickerScreen
        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ShiftPickerScreen()),
          ).then((_) => _loadDashboard()),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.3))),
            child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.schedule_rounded, color: AppColors.warning, size: 20),
              SizedBox(width: 8),
              Text('Daftar shift dulu untuk presensi',
                  style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.w600, fontSize: 14)),
            ]),
          ),
        );
      }

      // Ada shift — cek apakah sudah dalam window check-in (30 menit sebelum)
      final bisaCheckin = _todayShift!['bisa_checkin'] as bool? ?? true;
      final batasCheckin = _todayShift!['batas_checkin'] as String? ?? '';
      final menitMenunggu = _todayShift!['menit_menunggu'] as int? ?? 0;

      if (!bisaCheckin) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
              color: AppColors.border.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border)),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.lock_clock_rounded, color: AppColors.textSecondary, size: 18),
              const SizedBox(width: 8),
              Text(
                batasCheckin.isNotEmpty
                    ? 'Check-in dibuka pukul $batasCheckin'
                    : 'Belum waktunya check-in',
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14),
              ),
            ]),
            if (menitMenunggu > 0) ...[  
              const SizedBox(height: 4),
              Text(
                'Tunggu $menitMenunggu menit lagi',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ]),
        );
      }
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _actionLoading ? null : sudahCheckIn ? _doCheckOut : _doCheckIn,
        style: ElevatedButton.styleFrom(
            backgroundColor: sudahCheckIn ? AppColors.error : AppColors.primary,
            minimumSize: const Size(double.infinity, 50)),
        icon: _actionLoading
            ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Icon(sudahCheckIn ? Icons.logout_rounded : Icons.login_rounded, size: 20),
        label: Text(
            _actionLoading ? 'Memproses...' : sudahCheckIn ? 'Check-Out Sekarang' : 'Check-In Sekarang',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildShiftCard() {
    if (_todayShift == null) {
      return GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ShiftPickerScreen()),
        ).then((_) => _loadDashboard()),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.warning.withValues(alpha: 0.3))),
          child: const Row(children: [
            Icon(Icons.event_available_rounded, color: AppColors.warning, size: 20),
            SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Belum Ada Jadwal Shift',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.warning)),
              SizedBox(height: 2),
              Text('Tap di sini untuk daftar shift hari ini.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ])),
            Icon(Icons.chevron_right_rounded, color: AppColors.warning, size: 20),
          ]),
        ),
      );
    }
    final shift = _todayShift!['shift'] as Map<String, dynamic>? ?? _todayShift!;
    final kode = (shift['kode'] as String? ?? '').toLowerCase();
    final nama = shift['nama'] as String? ?? 'Shift';
    final jamMulai = (shift['jam_mulai'] as String? ?? '').length >= 5 ? (shift['jam_mulai'] as String).substring(0, 5) : '--:--';
    final jamSelesai = (shift['jam_selesai'] as String? ?? '').length >= 5 ? (shift['jam_selesai'] as String).substring(0, 5) : '--:--';
    final tanggal = _todayShift!['tanggal']?.toString() ?? '';
    final shiftColors = {'pagi': AppColors.warning, 'siang': AppColors.primary, 'malam': const Color(0xFF5C35CC)};
    final shiftIcons = {'pagi': Icons.wb_sunny_rounded, 'siang': Icons.wb_cloudy_rounded, 'malam': Icons.nights_stay_rounded};
    final color = shiftColors[kode] ?? AppColors.primary;
    final icon = shiftIcons[kode] ?? Icons.schedule_rounded;
    return Container(padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withValues(alpha: 0.25))),
      child: Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 22)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Jadwal Shift Hari Ini', style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(nama, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 2),
          Row(children: [Icon(Icons.access_time_rounded, size: 12, color: color), const SizedBox(width: 4), Text('$jamMulai - $jamSelesai WIB', style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500))]),
        ])),
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShiftPickerScreen())),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.edit_calendar_rounded, size: 12, color: AppColors.primary),
              SizedBox(width: 4),
              Text('Kelola', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary)),
            ])),
        ),
        if (tanggal.isNotEmpty) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
          child: Text(tanggal.length >= 10 ? tanggal.substring(5).replaceAll('-', '/') : tanggal, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color))),
      ]));
  }

  Widget _buildQuickActions() {
    final actions = [
      (Icons.event_note_rounded, 'Pengajuan\nCuti/Izin', AppColors.accent, () => setState(() => _currentIndex = 2)),
      (Icons.history_rounded, 'Riwayat\nKehadiran', AppColors.primary, () => setState(() => _currentIndex = 1)),
      (Icons.bar_chart_rounded, 'Rekap\nBulanan', AppColors.warning, () => setState(() => _currentIndex = 3)),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHeader(title: 'Menu Cepat'), const SizedBox(height: 12),
      Row(children: List.generate(actions.length, (i) {
        final (icon, label, color, onTap) = actions[i];
        return Expanded(child: Padding(padding: EdgeInsets.only(right: i < actions.length - 1 ? 10 : 0),
          child: GestureDetector(onTap: onTap, child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))]),
            child: Column(children: [
              Container(width: 44, height: 44, decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 22)),
              const SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.3)),
            ]),
          )),
        ));
      })),
    ]);
  }

  Widget _buildRecentHistory() {
    if (_loadingDashboard) return const Center(child: CircularProgressIndicator());
    if (_recentHistory.isEmpty) {
      return Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: const Center(child: Text('Belum ada riwayat kehadiran', style: TextStyle(color: AppColors.textSecondary, fontSize: 14))));
    }
    final fmt = DateFormat('EEE, d MMM', 'id_ID');
    final timeFmt = DateFormat('HH:mm');
    return Column(children: _recentHistory.map((r) {
      final dt = r.checkIn ?? r.createdAt;
      return Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2))]),
        child: Row(children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(DateFormat('d').format(dt), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primary)),
              Text(DateFormat('MMM', 'id_ID').format(dt), style: const TextStyle(fontSize: 10, color: AppColors.primary)),
            ])),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(fmt.format(dt), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textPrimary)),
            const SizedBox(height: 2),
            Text(r.checkIn != null ? 'Masuk ${timeFmt.format(r.checkIn!)}${r.checkOut != null ? '  -  Pulang ${timeFmt.format(r.checkOut!)}' : ''}' : '-',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ])),
          StatusBadge.attendance(r.status),
        ]));
    }).toList());
  }
}

