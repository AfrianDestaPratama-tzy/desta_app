import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Hasil pilihan bulan
class MonthYear {
  final int bulan;
  final int tahun;
  const MonthYear(this.bulan, this.tahun);
}

/// Dialog popup pemilih bulan & tahun
/// Tampil sebagai bottom sheet dengan grid 12 bulan + navigasi tahun
Future<MonthYear?> showMonthPicker({
  required BuildContext context,
  required int initialBulan,
  required int initialTahun,
  Color accentColor = AppColors.primary,
  int? minTahun,
  int? maxTahun,
}) {
  return showModalBottomSheet<MonthYear>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MonthPickerSheet(
      initialBulan: initialBulan,
      initialTahun: initialTahun,
      accentColor: accentColor,
      minTahun: minTahun ?? initialTahun - 5,
      maxTahun: maxTahun ?? DateTime.now().year,
    ),
  );
}

class _MonthPickerSheet extends StatefulWidget {
  final int initialBulan;
  final int initialTahun;
  final Color accentColor;
  final int minTahun;
  final int maxTahun;

  const _MonthPickerSheet({
    required this.initialBulan,
    required this.initialTahun,
    required this.accentColor,
    required this.minTahun,
    required this.maxTahun,
  });

  @override
  State<_MonthPickerSheet> createState() => _MonthPickerSheetState();
}

class _MonthPickerSheetState extends State<_MonthPickerSheet> {
  late int _tahun;
  late int _bulan;
  final _now = DateTime.now();

  static const _bulanLabels = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  static const _bulanLabelsFull = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  @override
  void initState() {
    super.initState();
    _tahun = widget.initialTahun;
    _bulan = widget.initialBulan;
  }

  bool _isDisabled(int bulan, int tahun) {
    final dt = DateTime(tahun, bulan);
    final now = DateTime(_now.year, _now.month);
    return dt.isAfter(now) || tahun < widget.minTahun;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: widget.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.calendar_month_rounded,
                    color: widget.accentColor, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Pilih Bulan',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  Text('Tap bulan untuk memilih periode',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ]),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                onPressed: () => Navigator.pop(context),
              ),
            ]),
          ),

          const Divider(height: 1),

          // Navigasi tahun
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              // Tombol tahun sebelumnya
              _yearNavBtn(
                icon: Icons.chevron_left_rounded,
                onTap: _tahun > widget.minTahun
                    ? () => setState(() => _tahun--)
                    : null,
              ),

              // Tahun saat ini (bisa tap untuk pilih cepat)
              Expanded(
                child: GestureDetector(
                  onTap: _showYearPicker,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: widget.accentColor.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('$_tahun',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800,
                              color: widget.accentColor)),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_drop_down_rounded,
                          color: widget.accentColor, size: 20),
                    ]),
                  ),
                ),
              ),

              // Tombol tahun berikutnya
              _yearNavBtn(
                icon: Icons.chevron_right_rounded,
                onTap: _tahun < widget.maxTahun
                    ? () => setState(() => _tahun++)
                    : null,
              ),
            ]),
          ),

          // Grid 12 bulan
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.6,
              ),
              itemCount: 12,
              itemBuilder: (ctx, i) {
                final bulan = i + 1;
                final disabled = _isDisabled(bulan, _tahun);
                final isActive = bulan == _bulan;
                final isCurrentMonth = bulan == _now.month && _tahun == _now.year;

                return GestureDetector(
                  onTap: disabled ? null : () {
                    setState(() => _bulan = bulan);
                    // Langsung konfirmasi
                    Navigator.pop(context, MonthYear(bulan, _tahun));
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      color: isActive && !disabled
                          ? widget.accentColor
                          : isCurrentMonth
                              ? widget.accentColor.withValues(alpha: 0.08)
                              : AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isActive && !disabled
                            ? widget.accentColor
                            : isCurrentMonth
                                ? widget.accentColor.withValues(alpha: 0.3)
                                : AppColors.border.withValues(alpha: 0.5),
                        width: isActive ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _bulanLabels[i],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: disabled
                                ? AppColors.border
                                : isActive
                                    ? Colors.white
                                    : AppColors.textPrimary,
                          ),
                        ),
                        if (isCurrentMonth && !isActive)
                          Container(
                            width: 4, height: 4,
                            margin: const EdgeInsets.only(top: 2),
                            decoration: BoxDecoration(
                              color: widget.accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Label bulan yang dipilih
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: widget.accentColor.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: widget.accentColor.withValues(alpha: 0.2)),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.event_rounded, color: widget.accentColor, size: 16),
                const SizedBox(width: 8),
                Text(
                  'Dipilih: ${_bulanLabelsFull[_bulan - 1]} $_tahun',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600,
                      color: widget.accentColor),
                ),
              ]),
            ),
          ),

          // Safe area bottom
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }

  Widget _yearNavBtn({required IconData icon, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: onTap != null ? AppColors.background : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: onTap != null ? AppColors.border : Colors.transparent),
        ),
        child: Icon(icon,
            color: onTap != null ? AppColors.textPrimary : AppColors.border,
            size: 24),
      ),
    );
  }

  void _showYearPicker() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Pilih Tahun',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        content: SizedBox(
          width: 280,
          height: 200,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.8,
            ),
            itemCount: widget.maxTahun - widget.minTahun + 1,
            itemBuilder: (ctx, i) {
              final tahun = widget.maxTahun - i;
              final isSelected = tahun == _tahun;
              return GestureDetector(
                onTap: () {
                  setState(() => _tahun = tahun);
                  Navigator.pop(ctx);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? widget.accentColor
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: isSelected
                            ? widget.accentColor
                            : AppColors.border.withValues(alpha: 0.5)),
                  ),
                  child: Center(
                    child: Text('$tahun',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? Colors.white
                                : AppColors.textPrimary)),
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}
