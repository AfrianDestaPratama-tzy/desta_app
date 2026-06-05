import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_alert.dart';
import '../../core/utils/validators.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/api_service.dart';
import 'auth_service.dart';
import '../attendance/home_screen.dart';
import '../admin/admin_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  final _authService = AuthService();

  bool _loading = false;
  bool _obscurePassword = true;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    ));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _showForgotPasswordDialog() async {
    final emailCtrl = TextEditingController(
      text: _emailController.text.trim(),
    );
    bool sending = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(children: [
            Icon(Icons.lock_reset_rounded, color: AppColors.primary, size: 22),
            SizedBox(width: 8),
            Text('Lupa Password',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
          ]),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
              'Masukkan email akun Anda. Kami akan mengirimkan link untuk membuat password baru.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Email',
                hintText: 'contoh@email.com',
                prefixIcon: const Icon(Icons.email_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: sending
                  ? null
                  : () async {
                      final email = emailCtrl.text.trim();
                      if (email.isEmpty) return;
                      setS(() => sending = true);
                      try {
                        final api = ApiService();
                        await api.dio.post(
                          '/auth/forgot-password',
                          data: {'email': email},
                        );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (!mounted) return;
                        AppAlert.show(
                          context,
                          message:
                              'Link reset password telah dikirim ke $email. Periksa inbox Anda.',
                          type: AlertType.success,
                          duration: const Duration(seconds: 6),
                        );
                      } catch (_) {
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (!mounted) return;
                        // Tetap tampilkan pesan sukses (security: jangan bocorkan info akun)
                        AppAlert.show(
                          context,
                          message:
                              'Jika email terdaftar, link reset password telah dikirim.',
                          type: AlertType.info,
                          duration: const Duration(seconds: 5),
                        );
                      }
                    },
              child: sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Kirim Link'),
            ),
          ],
        ),
      ),
    );
  }



  Future<void> _login() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      await _authService.login(
        _emailController.text.trim(),
        _passwordController.text,
      );

      if (!mounted) return;
      AppAlert.show(
        context,
        message: 'Login berhasil! Selamat datang.',
        type: AlertType.success,
      );

      await Future.delayed(const Duration(milliseconds: 300));

      if (!mounted) return;
      // Init FCM setelah login berhasil
      NotificationService.init(context).catchError((_) {});

      final role = await _authService.getUserRole();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              role == 'admin' ? const AdminDashboard() : const HomeScreen(),
        ),
      );
    } on LoginException catch (e) {
      if (!mounted) return;
      AppAlert.show(
        context,
        message: e.message,
        type: AlertType.error,
        duration: const Duration(seconds: 4),
      );
    } catch (_) {
      if (!mounted) return;
      AppAlert.show(
        context,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi internet.',
        type: AlertType.error,
        duration: const Duration(seconds: 4),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            height: MediaQuery.of(context).size.height * 0.42,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryLight],
              ),
            ),
          ),

          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 48),

                      // Logo & judul
                      Center(
                        child: Column(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: const _FaceIdIcon(size: 52),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'DESTA',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Data Elektronik Sistem\nTerpadu Absensi',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                height: 1.4,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 40),

                      // Card form
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.10),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Masuk',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Gunakan akun yang diberikan admin',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Email field
                              TextFormField(
                                controller: _emailController,
                                focusNode: _emailFocus,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                enabled: !_loading,
                                onFieldSubmitted: (_) => FocusScope.of(context)
                                    .requestFocus(_passwordFocus),
                                validator: Validators.email,
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  hintText: 'contoh@email.com',
                                  prefixIcon: Icon(
                                    Icons.email_outlined,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Password field
                              TextFormField(
                                controller: _passwordController,
                                focusNode: _passwordFocus,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                enabled: !_loading,
                                onFieldSubmitted: (_) => _login(),
                                validator: Validators.password,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  hintText: '••••••••',
                                  prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                    color: AppColors.textSecondary,
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: AppColors.textSecondary,
                                    ),
                                    onPressed: () => setState(
                                      () => _obscurePassword =
                                          !_obscurePassword,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 28),

                              // Tombol login
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: _loading
                                    ? Container(
                                        key: const ValueKey('loading'),
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.7),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Center(
                                          child: SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5,
                                            ),
                                          ),
                                        ),
                                      )
                                    : ElevatedButton.icon(
                                        key: const ValueKey('button'),
                                        onPressed: _login,
                                        icon: const Icon(
                                          Icons.login_rounded,
                                          size: 20,
                                        ),
                                        label: const Text('Masuk'),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Tombol Lupa Password
                      Center(
                        child: TextButton(
                          onPressed: _showForgotPasswordDialog,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            backgroundColor: Colors.white.withValues(alpha: 0.14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                          ),
                          child: const Text(
                            'Lupa Password?',
                            style: TextStyle(
                              color: Color(0xFF90CAF9),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                              decorationColor: Color(0xFF90CAF9),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Widget Face ID animasi — corner brackets + mata + hidung J + mulut
/// Animasi: noleh kanan-kiri + ekspresi senyum/datar bergantian
class _FaceIdIcon extends StatefulWidget {
  final double size;
  const _FaceIdIcon({required this.size});

  @override
  State<_FaceIdIcon> createState() => _FaceIdIconState();
}

class _FaceIdIconState extends State<_FaceIdIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  // -1 = kiri, 0 = tengah, 1 = kanan
  double _lookDir = 0;
  // true = senyum, false = datar
  bool _isSmiling = true;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this);
    _runSequence();
  }

  Future<void> _runSequence() async {
    while (mounted) {
      // Diam sebentar (senyum, tengah)
      await Future.delayed(const Duration(milliseconds: 1800));
      if (!mounted) return;

      // Noleh kanan
      setState(() => _lookDir = 1);
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;

      // Kembali tengah
      setState(() => _lookDir = 0);
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;

      // Noleh kiri
      setState(() => _lookDir = -1);
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;

      // Kembali tengah
      setState(() => _lookDir = 0);
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;

      // Ekspresi datar
      setState(() => _isSmiling = false);
      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;

      // Kembali senyum
      setState(() => _isSmiling = true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: CustomPaint(
        key: ValueKey('$_lookDir-$_isSmiling'),
        size: Size(widget.size, widget.size),
        painter: _FaceIdPainter(
          lookDir: _lookDir,
          isSmiling: _isSmiling,
        ),
      ),
    );
  }
}

class _FaceIdPainter extends CustomPainter {
  final double lookDir; // -1 kiri, 0 tengah, 1 kanan
  final bool isSmiling;

  const _FaceIdPainter({required this.lookDir, required this.isSmiling});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final r = w * 0.18; // corner radius
    final bl = w * 0.28; // bracket arm length
    final pad = w * 0.04; // padding dari tepi

    // ── 4 Corner Brackets ────────────────────────────────────
    // Kiri atas
    _drawCorner(canvas, p, pad, pad, bl, r, 0);
    // Kanan atas
    _drawCorner(canvas, p, w - pad, pad, bl, r, 1);
    // Kiri bawah
    _drawCorner(canvas, p, pad, h - pad, bl, r, 2);
    // Kanan bawah
    _drawCorner(canvas, p, w - pad, h - pad, bl, r, 3);

    // ── Mata (2 titik/dash) ───────────────────────────────────
    final eyeY = cy - h * 0.10;
    final eyeOff = w * 0.18;
    final eyeLen = h * 0.10;
    // Pupil bergeser sesuai arah lirik
    final pupilShift = lookDir * w * 0.06;

    final eyePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round;

    // Mata kiri
    canvas.drawLine(
      Offset(cx - eyeOff + pupilShift, eyeY - eyeLen / 2),
      Offset(cx - eyeOff + pupilShift, eyeY + eyeLen / 2),
      eyePaint,
    );
    // Mata kanan
    canvas.drawLine(
      Offset(cx + eyeOff + pupilShift, eyeY - eyeLen / 2),
      Offset(cx + eyeOff + pupilShift, eyeY + eyeLen / 2),
      eyePaint,
    );

    // ── Hidung (bentuk J) ─────────────────────────────────────
    final noseX = cx + w * 0.04;
    final noseTopY = cy - h * 0.04;
    final noseBotY = cy + h * 0.10;
    final noseR = w * 0.07;

    final nosePath = Path()
      ..moveTo(noseX, noseTopY)
      ..lineTo(noseX, noseBotY - noseR)
      ..arcToPoint(
        Offset(noseX - noseR, noseBotY),
        radius: Radius.circular(noseR),
        clockwise: false,
      );

    canvas.drawPath(nosePath, p..strokeWidth = w * 0.07);

    // ── Mulut ─────────────────────────────────────────────────
    final mouthY = cy + h * 0.26;
    final mouthW = w * 0.34;
    final mouthPath = Path();

    if (isSmiling) {
      // Senyum — kurva ke bawah
      mouthPath.moveTo(cx - mouthW / 2, mouthY);
      mouthPath.quadraticBezierTo(
        cx, mouthY + h * 0.10,
        cx + mouthW / 2, mouthY,
      );
    } else {
      // Datar — garis lurus
      mouthPath.moveTo(cx - mouthW / 2, mouthY + h * 0.04);
      mouthPath.lineTo(cx + mouthW / 2, mouthY + h * 0.04);
    }

    canvas.drawPath(mouthPath, p..strokeWidth = w * 0.075);
  }

  /// Gambar satu corner bracket
  /// [corner]: 0=kiri-atas, 1=kanan-atas, 2=kiri-bawah, 3=kanan-bawah
  void _drawCorner(Canvas canvas, Paint p, double x, double y,
      double armLen, double r, int corner) {
    final dx = (corner == 0 || corner == 2) ? 1.0 : -1.0; // arah horizontal
    final dy = (corner == 0 || corner == 1) ? 1.0 : -1.0; // arah vertikal

    final path = Path()
      // Ujung vertikal
      ..moveTo(x, y + dy * armLen)
      // Turun ke sudut
      ..lineTo(x, y + dy * r)
      // Arc sudut
      ..arcToPoint(
        Offset(x + dx * r, y),
        radius: Radius.circular(r),
        clockwise: dy * dx < 0,
      )
      // Ke ujung horizontal
      ..lineTo(x + dx * armLen, y);

    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_FaceIdPainter old) =>
      old.lookDir != lookDir || old.isSmiling != isSmiling;
}
