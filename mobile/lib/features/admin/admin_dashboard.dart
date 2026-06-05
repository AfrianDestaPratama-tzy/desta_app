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

// ── Rekap + Keterlambatan ─────────────────────────────────────────────────────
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
    // Tidak pakai AppBar sendiri — header ada di masing-masing child screen
    // Tapi perlu TabBar di atas untuk navigasi antar tab
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        // Tab bar di atas (tanpa AppBar duplikat)
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, AppColors.primaryLight],
            ),
          ),
          child: Column(children: [
            // Safe area top
            SizedBox(height: MediaQuery.of(context).padding.top),
            // Title
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(children: [
                Icon(Icons.analytics_rounded, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Rekap & Laporan',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700)),
              ]),
            ),
            // Tab bar
            TabBar(
              controller: _tab,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white54,
              labelStyle: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600),
              unselectedLabelStyle: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w500),
              tabs: const [
                Tab(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.bar_chart_rounded, size: 16),
                    SizedBox(width: 6),
                    Text('Kehadiran'),
                  ]),
                ),
                Tab(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.access_time_rounded, size: 16),
                    SizedBox(width: 6),
                    Text('Keterlambatan'),
                  ]),
                ),
              ],
            ),
          ]),
        ),

        // Content — masing-masing screen punya header navigasi bulan sendiri
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: const [
              _RekapBody(),
              _KeterlambatanBody(),
            ],
          ),
        ),
      ]),
    );
  }
}

// Wrapper tanpa AppBar (header bulan ada di dalam screen)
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

// ── Dashboard Home Widget (terpisah agar reactive) ────────────────────────────
class _AdminHomeTab extends StatelessWidget {
  final String nama;
  final int totalUsers;
  final int pendingLeave;
  final bool loadingStats;
  final VoidCallback onRefresh;
  final ValueChanged<int> onNavTap;

  const _AdminHomeTab({
    required this.nama,
    required this.totalUsers,
    required this.pendingLeave,
    required this.loadingStats,
    required this.onRefresh,
    required this.onNavTap,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Selamat Pagi'
        : now.hour < 15
            ? 'Selamat Siang'
            : now.hour < 18
                ? 'Selamat Sore'
                : 'Selamat Malam';

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: CustomScrollView(
        slivers: [
          // ── App Bar ──────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 160,
            pinned: true,
            backgroundColor: AppColors.primary,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.download_rounded, color: Colors.white),
                tooltip: 'Export Excel',
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const ExportScreen())),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                onPressed: onRefresh,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primaryLight],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('$greeting,',
                                  style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.75),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w400)),
                              const SizedBox(height: 4),
                              nama.isEmpty
                                  ? Container(
                                      width: 140,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    )
                                  : Text(
                                      nama,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.3),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.shield_rounded,
                                        color: Colors.white, size: 12),
                                    SizedBox(width: 4),
                                    Text('Administrator',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(DateFormat('EEEE', 'id_ID').format(now),
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.75),
                                    fontSize: 12)),
                            const SizedBox(height: 2),
                            Text(DateFormat('d MMM yyyy', 'id_ID').format(now),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Stat Cards ──────────────────────────────────────────────
                _buildStatRow(context),
                const SizedBox(height: 24),

                // ── Menu Admin ──────────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Menu Admin',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('6 menu',
                          style: TextStyle(
                              fontSize: 11,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildMenuGrid(context),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(BuildContext context) {
    return Row(children: [
      Expanded(
        child: _StatCard(
          icon: Icons.people_rounded,
          label: 'Total User',
          value: loadingStats ? null : '$totalUsers',
          color: AppColors.primary,
          onTap: () => onNavTap(1),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: _StatCard(
          icon: Icons.pending_actions_rounded,
          label: 'Menunggu\nPersetujuan',
          value: loadingStats ? null : '$pendingLeave',
          color: pendingLeave > 0 ? AppColors.warning : AppColors.success,
          onTap: () => onNavTap(2),
          badge: pendingLeave > 0 ? '$pendingLeave' : null,
        ),
      ),
    ]);
  }

  Widget _buildMenuGrid(BuildContext context) {
    final menus = [
      _MenuItem(
        icon: Icons.manage_accounts_rounded,
        label: 'Kelola User',
        color: AppColors.primary,
        onTap: () => onNavTap(1),
      ),
      _MenuItem(
        icon: Icons.approval_rounded,
        label: 'Persetujuan\nPengajuan',
        color: const Color(0xFFF59E0B),
        badge: pendingLeave > 0 ? '$pendingLeave' : null,
        onTap: () => onNavTap(2),
      ),
      _MenuItem(
        icon: Icons.bar_chart_rounded,
        label: 'Rekap &\nLaporan',
        color: AppColors.accent,
        onTap: () => onNavTap(3),
      ),
      _MenuItem(
        icon: Icons.table_chart_rounded,
        label: 'Export\nExcel',
        color: AppColors.success,
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ExportScreen())),
      ),
      _MenuItem(
        icon: Icons.schedule_rounded,
        label: 'Jadwal\nShift',
        color: const Color(0xFF5C35CC),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ShiftManagementScreen())),
      ),
      _MenuItem(
        icon: Icons.face_retouching_natural_rounded,
        label: 'Enroll\nWajah',
        color: const Color(0xFF0EA5E9),
        onTap: () => onNavTap(1),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.95,
      ),
      itemCount: menus.length,
      itemBuilder: (ctx, i) => _MenuCard(item: menus[i]),
    );
  }
}

// ── Stat Card Widget ──────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value; // null = loading
  final Color color;
  final VoidCallback onTap;
  final String? badge;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: color.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 22),
              ),
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 12, color: AppColors.textSecondary.withValues(alpha: 0.5)),
            ],
          ),
          const SizedBox(height: 14),
          value == null
              ? Container(
                  width: 48,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: color),
                    ),
                  ),
                )
              : Text(value!,
                  style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: color,
                      height: 1)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.3)),
        ]),
      ),
    );
  }
}

// ── Menu Item Data ────────────────────────────────────────────────────────────
class _MenuItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final String? badge;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.badge,
  });
}

// ── Menu Card Widget ──────────────────────────────────────────────────────────
class _MenuCard extends StatelessWidget {
  final _MenuItem item;
  const _MenuCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(clipBehavior: Clip.none, children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(item.icon, color: item.color, size: 22),
                ),
                if (item.badge != null)
                  Positioned(
                    right: -5,
                    top: -5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5)),
                      child: Text(item.badge!,
                          style: const TextStyle(
                              fontSize: 9,
                              color: Colors.white,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
              ]),
              const Spacer(),
              Text(item.label,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.35)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Admin Dashboard (root) ────────────────────────────────────────────────────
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

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    // Load nama dari storage
    final nama = await _storage.read(key: 'user_name');
    if (mounted) setState(() => _nama = nama ?? '');
    // Load stats dari API
    await _loadStats();
  }

  Future<void> _loadStats() async {
    if (!mounted) return;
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

    // Screens statis (tidak berubah)
    final staticScreens = [
      const UserManagementScreen(),
      const LeaveApprovalScreen(),
      const _RekapLaporanScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          // Tab 0: Dashboard — dibangun ulang setiap setState agar data terbaru
          _AdminHomeTab(
            nama: _nama,
            totalUsers: _totalUsers,
            pendingLeave: _pendingLeave,
            loadingStats: _loadingStats,
            onRefresh: _loadStats,
            onNavTap: (i) => setState(() => _currentIndex = i),
          ),
          ...staticScreens,
        ],
      ),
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
}
