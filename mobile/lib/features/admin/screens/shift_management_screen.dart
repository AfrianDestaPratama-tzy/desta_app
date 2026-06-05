import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../admin_service.dart';

/// Halaman admin — lihat jadwal shift satpam (read-only).
/// Satpam mendaftar shift sendiri melalui aplikasi mereka.
class ShiftManagementScreen extends StatefulWidget {
  const ShiftManagementScreen({super.key});

  @override
  State<ShiftManagementScreen> createState() => _ShiftManagementScreenState();
}

class _ShiftManagementScreenState extends State<ShiftManagementScreen>
    with SingleTickerProviderStateMixin {
  final _service = AdminService();
  final _searchCtrl = TextEditingController();
  late TabController _tab;

  List<Map<String, dynamic>> _shifts = [];       // master shift
  List<Map<String, dynamic>> _schedules = [];    // semua jadwal
  bool _loading = true;
  String _search = '';                           // kata kunci search nama

  static const _shiftColors = {
    'pagi':  Color(0xFFF59E0B),
    'siang': AppColors.primary,
    'malam': Color(0xFF5C35CC),
  };
  static const _shiftIcons = {
    'pagi':  Icons.wb_sunny_rounded,
    'siang': Icons.wb_cloudy_rounded,
    'malam': Icons.nights_stay_rounded,
  };

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tab.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _service.getShifts(),
        _service.getSchedules(),
      ]);
      if (!mounted) return;
      setState(() {
        _shifts    = results[0] as List<Map<String, dynamic>>;
        _schedules = results[1] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat data', type: AlertType.error);
    }
  }

  // Filter jadwal berdasarkan search nama satpam
  List<Map<String, dynamic>> get _filteredSchedules {
    if (_search.isEmpty) return _schedules;
    final q = _search.toLowerCase();
    return _schedules.where((s) {
      final nama = (s['nama_satpam'] as String? ?? '').toLowerCase();
      return nama.contains(q);
    }).toList();
  }

  Color _shiftColor(String kode) =>
      _shiftColors[kode.toLowerCase()] ?? AppColors.textSecondary;

  IconData _shiftIcon(String kode) =>
      _shiftIcons[kode.toLowerCase()] ?? Icons.schedule_rounded;

  String _formatTanggal(String s) {
    try {
      return DateFormat('EEE, d MMM yyyy', 'id_ID').format(DateTime.parse(s));
    } catch (_) {
      return s;
    }
  }

  // Hitung jumlah jadwal per satpam untuk statistik
  Map<String, int> get _jadwalPerSatpam {
    final map = <String, int>{};
    for (final s in _schedules) {
      final nama = s['nama_satpam'] as String? ?? '';
      map[nama] = (map[nama] ?? 0) + 1;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        // ── Header ──────────────────────────────────────────────────────────
        _buildHeader(),

        // ── Content ─────────────────────────────────────────────────────────
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  controller: _tab,
                  children: [
                    _buildScheduleTab(),
                    _buildMasterShiftTab(),
                  ],
                ),
        ),
      ]),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5C35CC), Color(0xFF7C5CE8)],
        ),
      ),
      child: Column(children: [
        // Title row
        Padding(
          padding: EdgeInsets.fromLTRB(
              4, MediaQuery.of(context).padding.top + 4, 8, 8),
          child: Row(children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Jadwal Shift Satpam',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700)),
                Text('Satpam mendaftar shift sendiri',
                    style: TextStyle(color: Colors.white60, fontSize: 11)),
              ]),
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              onPressed: _loadAll,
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
              child: _schedules.isNotEmpty
                  ? Badge(
                      label: Text('${_schedules.length}',
                          style: const TextStyle(
                              fontSize: 9, fontWeight: FontWeight.w800)),
                      backgroundColor: Colors.white.withValues(alpha: 0.9),
                      textColor: const Color(0xFF5C35CC),
                      child: const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.calendar_today_rounded, size: 14),
                          SizedBox(width: 5),
                          Text('Jadwal Aktif'),
                        ]),
                      ),
                    )
                  : const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.calendar_today_rounded, size: 14),
                      SizedBox(width: 5),
                      Text('Jadwal Aktif'),
                    ]),
            ),
            const Tab(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.schedule_rounded, size: 14),
                SizedBox(width: 5),
                Text('Master Shift'),
              ]),
            ),
          ],
        ),
      ]),
    );
  }

  // ── Tab Jadwal Aktif ──────────────────────────────────────────────────────
  Widget _buildScheduleTab() {
    final filtered = _filteredSchedules;

    return Column(children: [
      // Search bar
      _buildSearchBar(),

      // Statistik ringkas
      if (_schedules.isNotEmpty && _search.isEmpty)
        _buildStatsRow(),

      // List jadwal
      Expanded(
        child: filtered.isEmpty
            ? _buildEmpty(
                icon: Icons.event_busy_rounded,
                title: _search.isNotEmpty
                    ? 'Tidak ada jadwal untuk "$_search"'
                    : 'Belum ada jadwal shift',
                subtitle: _search.isNotEmpty
                    ? 'Coba kata kunci lain'
                    : 'Satpam dapat mendaftar shift\nmelalui aplikasi mereka',
              )
            : RefreshIndicator(
                onRefresh: _loadAll,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) => _buildScheduleCard(filtered[i]),
                ),
              ),
      ),
    ]);
  }

  // ── Search Bar ────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: _search.isNotEmpty
                  ? const Color(0xFF5C35CC).withValues(alpha: 0.4)
                  : AppColors.border),
        ),
        child: TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _search = v),
          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: 'Cari nama satpam...',
            hintStyle: const TextStyle(
                color: AppColors.textSecondary, fontSize: 14),
            prefixIcon: const Icon(Icons.search_rounded,
                color: Color(0xFF5C35CC), size: 20),
            suffixIcon: _search.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.textSecondary, size: 18),
                    onPressed: () => setState(() {
                      _searchCtrl.clear();
                      _search = '';
                    }),
                  )
                : null,
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
          ),
        ),
      ),
    );
  }

  // ── Stats Row ─────────────────────────────────────────────────────────────
  Widget _buildStatsRow() {
    final jadwalMap = _jadwalPerSatpam;
    final totalSatpam = jadwalMap.length;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final jadwalHariIni = _schedules
        .where((s) => (s['tanggal'] as String?)?.startsWith(todayStr) == true)
        .length;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(children: [
        _statPill('$totalSatpam satpam', Icons.people_rounded,
            const Color(0xFF5C35CC)),
        const SizedBox(width: 8),
        _statPill('${_schedules.length} jadwal total',
            Icons.calendar_month_rounded, AppColors.primary),
        const SizedBox(width: 8),
        _statPill('$jadwalHariIni hari ini',
            Icons.today_rounded, AppColors.success),
      ]),
    );
  }

  Widget _statPill(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600, color: color)),
      ]),
    );
  }

  // ── Schedule Card ─────────────────────────────────────────────────────────
  Widget _buildScheduleCard(Map<String, dynamic> s) {
    final shift = s['shift'] as Map<String, dynamic>;
    final kode = (shift['kode'] as String? ?? '').toLowerCase();
    final color = _shiftColor(kode);
    final icon = _shiftIcon(kode);
    final jamMulai = (shift['jam_mulai'] as String? ?? '').length >= 5
        ? (shift['jam_mulai'] as String).substring(0, 5) : '--:--';
    final jamSelesai = (shift['jam_selesai'] as String? ?? '').length >= 5
        ? (shift['jam_selesai'] as String).substring(0, 5) : '--:--';
    final tanggal = s['tanggal'] as String? ?? '';
    final isToday = tanggal.startsWith(
        DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final namaSatpam = s['nama_satpam'] as String? ?? '-';

    // Highlight teks pencarian
    final highlightName = _buildHighlightedText(namaSatpam, _search);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isToday
            ? Border.all(color: color.withValues(alpha: 0.4), width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          // Ikon shift
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Nama satpam + badge hari ini
            Row(children: [
              Expanded(child: highlightName),
              if (isToday) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(8)),
                  child: const Text('Hari Ini',
                      style: TextStyle(
                          fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700)),
                ),
              ],
            ]),
            const SizedBox(height: 3),

            // Tanggal
            Row(children: [
              const Icon(Icons.calendar_today_rounded,
                  size: 11, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(_formatTanggal(tanggal),
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
            ]),
            const SizedBox(height: 3),

            // Jam + nama shift
            Row(children: [
              Icon(Icons.access_time_rounded, size: 11, color: color),
              const SizedBox(width: 4),
              Text('$jamMulai – $jamSelesai WIB',
                  style: TextStyle(
                      fontSize: 12,
                      color: color,
                      fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6)),
                child: Text(shift['nama'] as String? ?? kode,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ),
            ]),
          ])),
        ]),
      ),
    );
  }

  // Highlight teks yang cocok dengan query pencarian
  Widget _buildHighlightedText(String text, String query) {
    if (query.isEmpty) {
      return Text(text,
          style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.textPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis);
    }

    final lower = text.toLowerCase();
    final qLower = query.toLowerCase();
    final idx = lower.indexOf(qLower);

    if (idx < 0) {
      return Text(text,
          style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.textPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis);
    }

    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: AppColors.textPrimary),
        children: [
          if (idx > 0) TextSpan(text: text.substring(0, idx)),
          TextSpan(
            text: text.substring(idx, idx + query.length),
            style: const TextStyle(
                color: Color(0xFF5C35CC),
                backgroundColor: Color(0xFFEDE9FE),
                fontWeight: FontWeight.w800),
          ),
          if (idx + query.length < text.length)
            TextSpan(text: text.substring(idx + query.length)),
        ],
      ),
    );
  }

  // ── Tab Master Shift ──────────────────────────────────────────────────────
  Widget _buildMasterShiftTab() {
    if (_shifts.isEmpty) {
      return _buildEmpty(
        icon: Icons.schedule_rounded,
        title: 'Belum ada master shift',
        subtitle: 'Data shift belum dikonfigurasi',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _shifts.length,
      itemBuilder: (ctx, i) => _buildMasterShiftCard(_shifts[i], i),
    );
  }

  Widget _buildMasterShiftCard(Map<String, dynamic> s, int index) {
    final kode = (s['kode'] as String? ?? '').toLowerCase();
    final color = _shiftColor(kode);
    final icon = _shiftIcon(kode);
    final jamMulai = (s['jam_mulai'] as String? ?? '').length >= 5
        ? (s['jam_mulai'] as String).substring(0, 5) : '--:--';
    final jamSelesai = (s['jam_selesai'] as String? ?? '').length >= 5
        ? (s['jam_selesai'] as String).substring(0, 5) : '--:--';
    final durasi = s['durasi_jam'] as String? ?? '8';

    // Hitung berapa satpam yang punya jadwal shift ini
    final countJadwal = _schedules
        .where((sc) => (sc['shift'] as Map?)?['kode'] == s['kode'])
        .length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          // Ikon besar
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(width: 14),

          // Info
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s['nama'] as String? ?? kode,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: color)),
            const SizedBox(height: 6),
            Row(children: [
              _infoChip(Icons.access_time_rounded,
                  '$jamMulai – $jamSelesai', color),
              const SizedBox(width: 8),
              _infoChip(Icons.timer_outlined, '$durasi jam', color),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              _infoChip(Icons.people_rounded,
                  '$countJadwal jadwal terdaftar',
                  AppColors.textSecondary),
            ]),
          ])),

          // Nomor urut
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle),
            child: Center(
              child: Text('${index + 1}',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: color)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, Color color) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: color),
      const SizedBox(width: 4),
      Text(label,
          style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500)),
    ]);
  }

  // ── Empty State ───────────────────────────────────────────────────────────
  Widget _buildEmpty({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
                color: AppColors.border.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(20)),
            child: Icon(icon, size: 36, color: AppColors.border),
          ),
          const SizedBox(height: 16),
          Text(title,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary),
              textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(subtitle,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondary),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
