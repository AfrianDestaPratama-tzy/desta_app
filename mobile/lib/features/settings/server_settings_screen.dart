import 'package:flutter/material.dart';
import '../../core/config/api_config.dart';
import '../../core/services/api_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';

class ServerSettingsScreen extends StatefulWidget {
  const ServerSettingsScreen({super.key});

  @override
  State<ServerSettingsScreen> createState() => _ServerSettingsScreenState();
}

class _ServerSettingsScreenState extends State<ServerSettingsScreen> {
  final _ctrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  String _currentUrl = '';

  static const _presets = [
    ('Flutter Web / Browser', 'http://localhost:8000'),
    ('Android Emulator', 'http://10.0.2.2:8000'),
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrent();
  }

  Future<void> _loadCurrent() async {
    final url = await ApiConfig.getBaseUrl();
    if (!mounted) return;
    setState(() {
      _currentUrl = url;
      _ctrl.text = url;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final url = _ctrl.text.trim();
      await ApiService().updateBaseUrl(url);
      if (!mounted) return;
      setState(() => _currentUrl = url);
      AppAlert.show(context,
          message: 'URL server berhasil disimpan', type: AlertType.success);
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Gagal menyimpan: $e', type: AlertType.error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _test() async {
    setState(() => _loading = true);
    try {
      final api = ApiService();
      await api.get('/');
      if (!mounted) return;
      AppAlert.show(context,
          message: '✓ Koneksi ke server berhasil!', type: AlertType.success);
    } catch (_) {
      if (!mounted) return;
      AppAlert.show(context,
          message: 'Gagal terhubung. Periksa URL dan pastikan backend jalan.',
          type: AlertType.error,
          duration: const Duration(seconds: 4));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Pengaturan Server'),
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
              // Info URL aktif
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.dns_rounded,
                        color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('URL Server Aktif',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary)),
                          Text(
                            _currentUrl.isEmpty ? 'Belum diset' : _currentUrl,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Input URL
              const Text('URL Backend',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _ctrl,
                keyboardType: TextInputType.url,
                autocorrect: false,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'URL tidak boleh kosong';
                  }
                  if (!v.trim().startsWith('http')) {
                    return 'URL harus dimulai dengan http:// atau https://';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  hintText: 'http://192.168.x.x:8000',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
              ),

              const SizedBox(height: 12),

              // Preset buttons
              const Text('Preset Cepat',
                  style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presets.map((p) {
                  final (label, url) = p;
                  return ActionChip(
                    label: Text(label,
                        style: const TextStyle(fontSize: 12)),
                    onPressed: () => setState(() => _ctrl.text = url),
                    backgroundColor: AppColors.background,
                    side: const BorderSide(color: AppColors.border),
                  );
                }).toList(),
              ),

              const SizedBox(height: 8),

              // Cara cari IP PC
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.info_outline_rounded,
                            color: AppColors.warning, size: 14),
                        SizedBox(width: 6),
                        Text('Cara cari IP PC',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.warning)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '1. Buka CMD di PC\n'
                      '2. Ketik: ipconfig\n'
                      '3. Cari "IPv4 Address" di bagian WiFi\n'
                      '4. Masukkan IP tersebut di atas\n'
                      '   Contoh: http://192.168.1.5:8000',
                      style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          height: 1.6),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Tombol test koneksi
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : _test,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.wifi_tethering_rounded, size: 18),
                  label: const Text('Test Koneksi',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),

              const SizedBox(height: 12),

              // Tombol simpan
              ElevatedButton.icon(
                onPressed: _loading ? null : _save,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.save_rounded, size: 18),
                label: Text(_loading ? 'Menyimpan...' : 'Simpan & Terapkan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
