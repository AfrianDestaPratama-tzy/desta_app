import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';
import '../../core/widgets/status_badge.dart';
import 'attendance_service.dart';
import 'models/attendance_model.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _service = AttendanceService();
  final _scrollController = ScrollController();

  List<AttendanceRecord> _records = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 1;
  String? _filterStatus;

  static const _statuses = [
    (null, 'Semua'),
    ('hadir', 'Hadir'),
    ('terlambat', 'Terlambat'),
    ('tidak_hadir', 'Tidak Hadir'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_loadingMore &&
        _hasMore) {
      _loadMore();
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _records = [];
        _page = 1;
        _hasMore = true;
        _loading = true;
      });
    }

    try {
      final data = await _service.getHistory(
        status: _filterStatus,
        page: _page,
        limit: 20,
      );
      if (!mounted) return;
      setState(() {
        _records.addAll(data);
        _hasMore = data.length == 20;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppAlert.show(context, message: 'Gagal memuat riwayat', type: AlertType.error);
    }
  }

  Future<void> _loadMore() async {
    setState(() {
      _loadingMore = true;
      _page++;
    });
    await _load();
    if (mounted) setState(() => _loadingMore = false);
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '--:--';
    return DateFormat('HH:mm').format(dt);
  }

  String _formatDate(DateTime dt) {
    return DateFormat('EEE, d MMM yyyy', 'id_ID').format(dt);
  }

  String _formatDuration(Duration? d) {
    if (d == null) return '-';
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return '${h}j ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Riwayat Kehadiran'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Filter chips — tambah padding atas agar tidak menempel AppBar
          Container(
            color: AppColors.primary,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Row(
                children: _statuses.map((s) {
                  final (value, label) = s;
                  final selected = _filterStatus == value;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) {
                        setState(() => _filterStatus = value);
                        _load(reset: true);
                      },
                      selectedColor: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.15),
                      labelStyle: TextStyle(
                        color: selected ? AppColors.primary : Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      checkmarkColor: AppColors.primary,
                      side: BorderSide(
                        color: selected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.4),
                        width: 1,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _records.isEmpty
                    ? _buildEmpty()
                    : RefreshIndicator(
                        onRefresh: () => _load(reset: true),
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: _records.length + (_loadingMore ? 1 : 0),
                          itemBuilder: (ctx, i) {
                            if (i == _records.length) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16),
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            return _buildCard(_records[i]);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_busy_rounded, size: 64, color: AppColors.border),
          const SizedBox(height: 12),
          const Text(
            'Belum ada riwayat kehadiran',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(AttendanceRecord r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tanggal + status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDate(r.checkIn ?? r.createdAt),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                StatusBadge.attendance(r.status),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),

            // Waktu masuk & pulang
            Row(
              children: [
                Expanded(
                  child: _buildTimeInfo(
                    icon: Icons.login_rounded,
                    label: 'Masuk',
                    time: _formatTime(r.checkIn),
                    color: AppColors.success,
                  ),
                ),
                Container(width: 1, height: 40, color: AppColors.border),
                Expanded(
                  child: _buildTimeInfo(
                    icon: Icons.logout_rounded,
                    label: 'Pulang',
                    time: _formatTime(r.checkOut),
                    color: r.checkOut != null
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
                Container(width: 1, height: 40, color: AppColors.border),
                Expanded(
                  child: _buildTimeInfo(
                    icon: Icons.timer_outlined,
                    label: 'Durasi',
                    time: _formatDuration(r.durasi),
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),

            if (r.keterangan != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.notes_rounded,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      r.keterangan!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTimeInfo({
    required IconData icon,
    required String label,
    required String time,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 4),
        Text(
          time,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
