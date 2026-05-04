import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../profile/profile_screen.dart';
import 'admin_service.dart';
import 'screens/user_management_screen.dart';
import 'screens/leave_approval_screen.dart';
import 'screens/export_screen.dart';
import 'screens/shift_management_screen.dart';
import 'screens/rekap_admin_screen.dart';
import 'screens/keterlambatan_screen.dart';

/// Screen gabungan Rekap + Keterlambatan
class _RekapLaporanScreen extends StatefulWidget {
  const _RekapLaporanScreen();
  @override
  State<_RekapLaporanScreen> createState() => _RekapLaporanScreenState();
}

class _RekapLaporanScreenState extends State<_RekapLaporanScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rekap & Laporan'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tab,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          tabs: const [
            Tab(text: 'Rekap Kehadiran'),
            Tab(text: 'Keterlambatan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: const [
          _RekapBody(),
          _KeterlambatanBody(),
        ],
      ),
    );
  }
}

// Wrapper agar RekapAdminScreen & KeterlambatanScreen bisa dipakai tanpa AppBar
class _RekapBody extends StatelessWidget {
  const _RekapBody();
  @override
  Widget build(BuildContext context) => const RekapAdminScreen();
}

class _KeterlambatanBody extends StatelessWidget {
  const _KeterlambatanBody();
  @override
  Widget build(BuildContext context) => const KeterlambatanScreen();
}

// ─────────────────────────────────────────────────────────────────────────────

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _storage = const FlutterSecureStorage();
  final _service = AdminService();

  int _currentIndex = 0;
  String _nama = '';
  int _totalUsers = 0;
  int _pendingLeave = 0;
  bool _loadingStats = true;

  // 5 screens: Dashboard | User | Persetujuan | Rekap&Laporan | Profil
  late final List<Widget> _screens = [
    _buildHome(),
    const UserManagementScreen(),
    const LeaveApprovalScreen(),
    const _RekapLaporanScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    final nama = await _storage.read(key: 'user_name');
    if (mounted) setState(() => _nama = nama ?? 'Admin');
    await _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _loadingStats = true);
    try {
      final results = await Future.wait([
        _service.getUsers(),
        _service.getLeaveRequests(status: 'pending', limit: 100),
      ]);
      if (!mounted) return;
      setState(() {
        _totalUsers = (results[0] as List).length;
        _pendingLeave = (results[1] as List).length;
        _loadingStats = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: [
          const NavItem(
            activeIcon: Icons.dashboard_rounded,
            inactiveIcon: Icons.dashboard_outlined,
            label: 'Dashboard',
          ),
          const NavItem(
            activeIcon: Icons.people_rounded,
            inactiveIcon: Icons.people_outline_rounded,
            label: 'User',
          ),
          NavItem(
            activeIcon: Icons.approval_rounded,
            inactiveIcon: Icons.approval_outlined,
            label: 'Persetujuan',
            badgeCount: _pendingLeave,
          ),
          const NavItem(
            activeIcon: Icons.bar_chart_rounded,
            inactiveIcon: Icons.bar_chart_outlined,
            label: 'Rekap',
          ),
          const NavItem(
            activeIcon: Icons.person_rounded,
            inactiveIcon: Icons.person_outline_rounded,
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildHome() {
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Selamat Pagi'
        : now.hour < 15
            ? 'Selamat Siang'
            : now.hour < 18
                ? 'Selamat Sore'
                : 'Selamat Malam';

    return RefreshIndicator(
      onRefresh: _loadStats,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 130,
            pinned: true,
            backgroundColor: AppColors.primary,
            actions: [
              IconButton(
                icon: const Icon(Icons.download_rounded, color: Colors.white),
                tooltip: 'Export Excel',
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const ExportScreen())),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                onPressed: _loadStats,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primaryLight],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$greeting,',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 13)),
                          const SizedBox(height: 2),
                          Text(_nama.isEmpty ? '...' : _nama,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('Administrator',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(DateFormat('EEEE', 'id_ID').format(now),
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 12)),
                        Text(DateFormat('d MMM yyyy', 'id_ID').format(now),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Stats
                Row(children: [
                  Expanded(
                    child: _statCard(
                      icon: Icons.people_rounded,
                      label: 'Total User',
                      value: _loadingStats ? '...' : '$_totalUsers',
                      color: AppColors.primary,
                      onTap: () => setState(() => _currentIndex = 1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      icon: Icons.pending_actions_rounded,
                      label: 'Menunggu Persetujuan',
                      value: _loadingStats ? '...' : '$_pendingLeave',
                      color: _pendingLeave > 0 ? AppColors.warning : AppColors.success,
                      onTap: () => setState(() => _currentIndex = 2),
                    ),
                  ),
                ]),

                const SizedBox(height: 20),
                const Text('Menu Admin',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 12),

                // Grid menu — 4 item, tanpa Shift (satpam atur sendiri)
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [
                    _menuCard(
                      icon: Icons.person_add_rounded,
                      label: 'Kelola User',
                      color: AppColors.primary,
                      onTap: () => setState(() => _currentIndex = 1),
                    ),
                    _menuCard(
                      icon: Icons.approval_rounded,
                      label: 'Persetujuan\nPengajuan',
                      color: AppColors.warning,
                      badge: _pendingLeave > 0 ? '$_pendingLeave' : null,
                      onTap: () => setState(() => _currentIndex = 2),
                    ),
                    _menuCard(
                      icon: Icons.bar_chart_rounded,
                      label: 'Rekap &\nLaporan',
                      color: AppColors.accent,
                      onTap: () => setState(() => _currentIndex = 3),
                    ),
                    _menuCard(
                      icon: Icons.table_chart_rounded,
                      label: 'Export\nExcel',
                      color: AppColors.success,
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ExportScreen())),
                    ),
                    // Jadwal shift satpam — hanya lihat, tidak assign
                    _menuCard(
                      icon: Icons.schedule_rounded,
                      label: 'Lihat Jadwal\nShift',
                      color: const Color(0xFF5C35CC),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ShiftManagementScreen())),
                    ),
                    _menuCard(
                      icon: Icons.face_rounded,
                      label: 'Enroll\nWajah',
                      color: AppColors.primary,
                      onTap: () => setState(() => _currentIndex = 1),
                    ),
                  ],
                ),

                const SizedBox(height: 80),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.1), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 40, height: 40,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20)),
          const SizedBox(height: 12),
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3)),
        ]),
      ),
    );
  }

  Widget _menuCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    String? badge,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(width: 44, height: 44,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 22)),
            if (badge != null)
              Positioned(right: -4, top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(10)),
                  child: Text(badge, style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700)))),
          ]),
          const Spacer(),
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.3)),
        ]),
      ),
    );
  }
}
