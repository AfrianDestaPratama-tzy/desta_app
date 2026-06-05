import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// Pose wajah yang dibutuhkan
enum FacePose { depan, kanan, kiri }

extension FacePoseExt on FacePose {
  String get label {
    return switch (this) {
      FacePose.depan => 'Depan',
      FacePose.kanan => 'Kanan',
      FacePose.kiri => 'Kiri',
    };
  }

  String get instruction {
    return switch (this) {
      FacePose.depan => 'Hadapkan wajah lurus ke depan',
      FacePose.kanan => 'Putar wajah ke kanan (±30°)',
      FacePose.kiri => 'Putar wajah ke kiri (±30°)',
    };
  }

  IconData get icon {
    return switch (this) {
      FacePose.depan => Icons.face_rounded,
      FacePose.kanan => Icons.arrow_forward_rounded,
      FacePose.kiri => Icons.arrow_back_rounded,
    };
  }
}

/// Screen kamera realtime dengan deteksi pose wajah.
/// [requiredPose] menentukan pose yang harus dipenuhi sebelum capture.
/// Kembalikan path file foto atau null jika dibatalkan.
class FaceCameraScreen extends StatefulWidget {
  final String title;
  final FacePose requiredPose;

  const FaceCameraScreen({
    super.key,
    this.title = 'Scan Wajah',
    this.requiredPose = FacePose.depan,
  });

  @override
  State<FaceCameraScreen> createState() => _FaceCameraScreenState();
}

class _FaceCameraScreenState extends State<FaceCameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;

  final _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: false,
      enableLandmarks: false,
      enableContours: false,
      performanceMode: FaceDetectorMode.fast,
    ),
  );

  bool _isDetecting = false;
  bool _poseOk = false;
  bool _capturing = false;
  String _statusMsg = 'Menginisialisasi kamera...';
  String _validationMsg = '';
  int _countdown = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _controller?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _statusMsg = 'Kamera tidak tersedia');
        return;
      }

      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );

      await _controller!.initialize();
      if (!mounted) return;

      setState(() => _statusMsg = widget.requiredPose.instruction);
      _startDetection();
    } catch (e) {
      if (mounted) setState(() => _statusMsg = 'Gagal membuka kamera: $e');
    }
  }

  void _startDetection() {
    _controller?.startImageStream((image) async {
      if (_isDetecting || _capturing) return;
      _isDetecting = true;

      try {
        final inputImage = _buildInputImage(image);
        if (inputImage == null) {
          _isDetecting = false;
          return;
        }

        final faces = await _faceDetector.processImage(inputImage);
        if (!mounted) {
          _isDetecting = false;
          return;
        }

        _evaluateFaces(faces);
      } catch (_) {
        // ignore
      }

      _isDetecting = false;
    });
  }

  void _evaluateFaces(List<Face> faces) {
    if (faces.isEmpty) {
      _setPoseState(false, 'Wajah tidak terdeteksi', '');
      return;
    }

    if (faces.length > 1) {
      _setPoseState(false, 'Hanya 1 wajah yang diizinkan', '');
      return;
    }

    final face = faces.first;
    final angleY = face.headEulerAngleY ?? 0; // kiri(-) / kanan(+)
    final angleX = face.headEulerAngleX ?? 0; // atas(-) / bawah(+)
    final angleZ = face.headEulerAngleZ ?? 0; // miring

    // Validasi kemiringan kepala (tidak boleh terlalu miring ke samping)
    if (angleZ.abs() > 20) {
      _setPoseState(false, 'Tegakkan kepala, jangan miring', '⚠ Kepala miring ${angleZ.toStringAsFixed(0)}°');
      return;
    }

    // Validasi pitch (tidak boleh terlalu menunduk/mendongak)
    if (angleX.abs() > 20) {
      final dir = angleX < 0 ? 'mendongak' : 'menunduk';
      _setPoseState(false, 'Jangan $dir, hadap lurus ke kamera', '⚠ Kepala $dir');
      return;
    }

    // Validasi pose sesuai yang diminta
    switch (widget.requiredPose) {
      case FacePose.depan:
        if (angleY.abs() > 15) {
          // Kamera depan mirror: angleY positif = user mengarah ke kiri, negatif = ke kanan
          final dir = angleY > 0 ? 'kiri' : 'kanan';
          _setPoseState(false, 'Hadapkan wajah lurus ke depan', '⚠ Wajah mengarah ke $dir (${angleY.toStringAsFixed(0)}°)');
        } else {
          _setPoseState(true, '✓ Pose depan terdeteksi', '');
        }
        break;

      case FacePose.kanan:
        // Kamera depan mirror: user putar ke kanan → angleY negatif
        if (angleY > -20) {
          _setPoseState(false, 'Putar wajah lebih ke kanan', '⚠ Sudut saat ini: ${angleY.toStringAsFixed(0)}° (butuh ≤-20°)');
        } else if (angleY < -50) {
          _setPoseState(false, 'Terlalu jauh ke kanan, kurangi sedikit', '⚠ Sudut: ${angleY.toStringAsFixed(0)}° (maks -50°)');
        } else {
          _setPoseState(true, '✓ Pose kanan terdeteksi', '');
        }
        break;

      case FacePose.kiri:
        // Kamera depan mirror: user putar ke kiri → angleY positif
        if (angleY < 20) {
          _setPoseState(false, 'Putar wajah lebih ke kiri', '⚠ Sudut saat ini: ${angleY.toStringAsFixed(0)}° (butuh ≥20°)');
        } else if (angleY > 50) {
          _setPoseState(false, 'Terlalu jauh ke kiri, kurangi sedikit', '⚠ Sudut: ${angleY.toStringAsFixed(0)}° (maks 50°)');
        } else {
          _setPoseState(true, '✓ Pose kiri terdeteksi', '');
        }
        break;
    }
  }

  void _setPoseState(bool ok, String status, String validation) {
    if (_poseOk == ok && _statusMsg == status) return;
    setState(() {
      _poseOk = ok;
      _statusMsg = status;
      _validationMsg = validation;
      if (!ok) _countdown = 0;
    });

    if (ok && _countdown == 0) {
      _startCountdown();
    }
  }

  void _startCountdown() async {
    for (int i = 3; i >= 1; i--) {
      if (!mounted || !_poseOk || _capturing) return;
      setState(() => _countdown = i);
      await Future.delayed(const Duration(seconds: 1));
    }
    if (mounted && _poseOk && !_capturing) {
      _capture();
    }
  }

  Future<void> _capture() async {
    if (_capturing || _controller == null) return;
    setState(() {
      _capturing = true;
      _statusMsg = 'Mengambil foto...';
    });

    try {
      await _controller!.stopImageStream();
      final file = await _controller!.takePicture();
      if (!mounted) return;
      Navigator.pop(context, file.path);
    } catch (e) {
      if (mounted) {
        setState(() {
          _capturing = false;
          _statusMsg = widget.requiredPose.instruction;
        });
        _startDetection();
      }
    }
  }

  InputImage? _buildInputImage(CameraImage image) {
    if (_controller == null) return null;
    final rotation = InputImageRotationValue.fromRawValue(
      _controller!.description.sensorOrientation,
    );
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Kamera — fix aspect ratio agar tidak lonjong ──────────
          if (_controller != null && _controller!.value.isInitialized)
            Positioned.fill(
              child: OverflowBox(
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: screenSize.width,
                    height: screenSize.width *
                        _controller!.value.aspectRatio,
                    child: CameraPreview(_controller!),
                  ),
                ),
              ),
            )
          else
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),

          // ── Overlay oval wajah ────────────────────────────────────
          Positioned.fill(
            child: CustomPaint(
              painter: _FaceOvalPainter(poseOk: _poseOk),
            ),
          ),

          // ── Header ───────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white, size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  // Pose indicator
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _poseOk
                          ? Colors.green.withValues(alpha: 0.8)
                          : Colors.black45,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.requiredPose.icon,
                            color: Colors.white, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          widget.requiredPose.label,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Panduan pose di tengah ────────────────────────────────
          Center(
            child: Padding(
              padding: EdgeInsets.only(
                  top: screenSize.height * 0.62),
              child: _buildPoseGuide(),
            ),
          ),

          // ── Status + countdown di bawah ───────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.85),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Column(
                children: [
                  // Countdown
                  if (_countdown > 0 && _poseOk)
                    Container(
                      width: 56,
                      height: 56,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$_countdown',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                  // Pesan validasi (merah jika ada masalah)
                  if (_validationMsg.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _validationMsg,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center,
                      ),
                    ),

                  // Status utama
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _poseOk
                            ? Icons.check_circle_rounded
                            : Icons.face_rounded,
                        color: _poseOk ? Colors.green : Colors.white70,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _statusMsg,
                          style: TextStyle(
                            color: _poseOk ? Colors.green : Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Tombol manual
                  if (!_capturing)
                    TextButton.icon(
                      onPressed: _capture,
                      icon: const Icon(Icons.camera_alt_rounded,
                          color: Colors.white54, size: 16),
                      label: const Text(
                        'Ambil Manual',
                        style:
                            TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Loading overlay
          if (_capturing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text('Memproses...',
                        style:
                            TextStyle(color: Colors.white, fontSize: 16)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPoseGuide() {
    // Panah arah sesuai pose
    return switch (widget.requiredPose) {
      FacePose.depan => const SizedBox.shrink(),
      FacePose.kanan => _arrowGuide(
          icon: Icons.arrow_forward_rounded,
          label: 'Putar ke kanan',
        ),
      FacePose.kiri => _arrowGuide(
          icon: Icons.arrow_back_rounded,
          label: 'Putar ke kiri',
        ),
    };
  }

  Widget _arrowGuide({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 20),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
        ],
      ),
    );
  }
}

/// Oval overlay — lebih natural untuk wajah dibanding lingkaran
class _FaceOvalPainter extends CustomPainter {
  final bool poseOk;

  _FaceOvalPainter({required this.poseOk});

  @override
  void paint(Canvas canvas, Size size) {
    // Oval proporsional untuk wajah
    final centerX = size.width / 2;
    final centerY = size.height * 0.40;
    final ovalW = size.width * 0.68;
    final ovalH = ovalW * 1.35; // lebih tinggi dari lebar

    final ovalRect = Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: ovalW,
      height: ovalH,
    );

    // Overlay gelap di luar oval
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(ovalRect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.6),
    );

    // Border oval
    final borderColor = poseOk ? Colors.green : Colors.white;
    canvas.drawOval(
      ovalRect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Corner markers di 4 titik oval
    final markerPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    const markerLen = 20.0;
    final points = [
      // Atas
      [Offset(centerX - markerLen / 2, centerY - ovalH / 2),
       Offset(centerX + markerLen / 2, centerY - ovalH / 2)],
      // Bawah
      [Offset(centerX - markerLen / 2, centerY + ovalH / 2),
       Offset(centerX + markerLen / 2, centerY + ovalH / 2)],
      // Kiri
      [Offset(centerX - ovalW / 2, centerY - markerLen / 2),
       Offset(centerX - ovalW / 2, centerY + markerLen / 2)],
      // Kanan
      [Offset(centerX + ovalW / 2, centerY - markerLen / 2),
       Offset(centerX + ovalW / 2, centerY + markerLen / 2)],
    ];

    for (final pair in points) {
      canvas.drawLine(pair[0], pair[1], markerPaint);
    }
  }

  @override
  bool shouldRepaint(_FaceOvalPainter old) => old.poseOk != poseOk;
}
