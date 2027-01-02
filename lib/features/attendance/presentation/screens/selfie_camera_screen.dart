import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Hasil layar kamera selfie in-app.
class SelfieCameraResult {
  const SelfieCameraResult.captured(this.path) : useSystemFallback = false;
  const SelfieCameraResult.fallbackSystem()
      : path = null,
        useSystemFallback = true;

  final String? path;
  final bool useSystemFallback;
}

/// Layar kamera selfie in-app (CameraX) dengan **bingkai wajah oval langsung
/// di atas live viewfinder** beserta cutout scrim, panduan pencahayaan, dan
/// pratinjau `Ulangi` / `Gunakan Foto`.
class SelfieCameraScreen extends StatefulWidget {
  const SelfieCameraScreen({super.key});

  static Future<SelfieCameraResult?> open(BuildContext context) {
    return Navigator.of(context).push<SelfieCameraResult>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const SelfieCameraScreen(),
      ),
    );
  }

  @override
  State<SelfieCameraScreen> createState() => _SelfieCameraScreenState();
}

class _SelfieCameraScreenState extends State<SelfieCameraScreen>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = const [];
  int _selectedCameraIndex = 0;
  CameraController? _controller;
  bool _isInitializing = true;
  bool _isCapturing = false;
  String? _errorMessage;
  String? _capturedPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCameras();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed &&
        _capturedPath == null &&
        _cameras.isNotEmpty) {
      _startController(_cameras[_selectedCameraIndex]);
    }
  }

  Future<void> _initCameras() async {
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Tidak ada kamera yang terdeteksi pada perangkat.';
        });
        return;
      }

      _cameras = cameras;
      final frontIndex = cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      _selectedCameraIndex = frontIndex >= 0 ? frontIndex : 0;
      await _startController(cameras[_selectedCameraIndex]);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = e.code == 'CameraAccessDenied' ||
                e.code == 'CameraAccessDeniedWithoutPrompt'
            ? 'Izin kamera belum diaktifkan. Aktifkan izin kamera pada pengaturan perangkat.'
            : 'Gagal mengakses kamera (${e.description ?? e.code}).';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Gagal menyiapkan kamera selfie.';
      });
    }
  }

  Future<void> _startController(CameraDescription description) async {
    final previous = _controller;
    _controller = null;
    await previous?.dispose();

    final controller = CameraController(
      description,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _isInitializing = false;
        _errorMessage = null;
      });
    } on CameraException catch (e) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = e.code == 'CameraAccessDenied' ||
                e.code == 'CameraAccessDeniedWithoutPrompt'
            ? 'Izin kamera belum diaktifkan. Aktifkan izin kamera pada pengaturan perangkat.'
            : 'Gagal menyalakan pratinjau kamera (${e.description ?? e.code}).';
      });
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Gagal menyalakan pratinjau kamera.';
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isInitializing || _isCapturing) return;
    setState(() => _isInitializing = true);
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _startController(_cameras[_selectedCameraIndex]);
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isCapturing) {
      return;
    }

    setState(() => _isCapturing = true);
    try {
      HapticFeedback.mediumImpact();
      final xFile = await controller.takePicture();
      if (!mounted) return;
      setState(() {
        _capturedPath = xFile.path;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto (${e.description ?? e.code}).'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasCaptured = _capturedPath != null;
    final canSwitch = _cameras.length > 1 && !hasCaptured;

    return Scaffold(
      backgroundColor: const Color(0xFF071117),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (hasCaptured)
            Image.file(
              File(_capturedPath!),
              fit: BoxFit.cover,
            )
          else if (_controller != null && _controller!.value.isInitialized)
            _FullBleedCameraPreview(controller: _controller!)
          else if (_isInitializing)
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          else
            _ErrorView(
              message: _errorMessage ?? 'Kamera tidak tersedia.',
              onRetry: _initCameras,
              onFallback: () => Navigator.of(context).pop(
                const SelfieCameraResult.fallbackSystem(),
              ),
            ),

          // Live oval cutout overlay directly over viewfinder & review
          if ((_controller != null && _controller!.value.isInitialized) ||
              hasCaptured)
            IgnorePointer(
              child: CustomPaint(
                painter: SelfieFaceCutoutPainter(
                  borderColor: hasCaptured
                      ? const Color(0xFF34D399)
                      : const Color(0xFF5EEAD4),
                ),
              ),
            ),

          // Top bar
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.45),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Tutup',
                      icon: const Icon(Icons.close_rounded),
                    ),
                    const Expanded(
                      child: Text(
                        'Selfie Verifikasi',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (canSwitch)
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.45),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _switchCamera,
                        tooltip: 'Ganti kamera',
                        icon: const Icon(Icons.cameraswitch_rounded),
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),

          // Bottom controls (thumb-zone)
          if ((_controller != null && _controller!.value.isInitialized) ||
              hasCaptured)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          hasCaptured
                              ? 'Pastikan wajah terlihat jelas di dalam bingkai'
                              : 'Posisikan wajah di dalam bingkai oval • Lepas masker',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (hasCaptured)
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white70),
                                  minimumSize: const Size.fromHeight(52),
                                ),
                                onPressed: () =>
                                    setState(() => _capturedPath = null),
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Ulangi'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF00796B),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(52),
                                ),
                                onPressed: () => Navigator.of(context).pop(
                                  SelfieCameraResult.captured(_capturedPath!),
                                ),
                                icon: const Icon(Icons.check_rounded),
                                label: const Text('Gunakan Foto'),
                              ),
                            ),
                          ],
                        )
                      else
                        GestureDetector(
                          onTap: _isCapturing ? null : _capture,
                          child: Container(
                            width: 78,
                            height: 78,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 4,
                              ),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: _isCapturing
                                    ? Colors.white60
                                    : Colors.white,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: _isCapturing
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Color(0xFF005A50),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.camera_alt_rounded,
                                      color: Color(0xFF005A50),
                                      size: 28,
                                    ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FullBleedCameraPreview extends StatelessWidget {
  const _FullBleedCameraPreview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    var scale = size.aspectRatio * controller.value.aspectRatio;
    if (scale < 1) scale = 1 / scale;

    return ClipRect(
      child: Transform.scale(
        scale: scale,
        child: Center(
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onRetry,
    required this.onFallback,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onFallback;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              color: Colors.white70,
              size: 48,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
              ),
              onPressed: onFallback,
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Gunakan Kamera Sistem'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Painter overlay bingkai wajah oval dengan scrim gelap semi-transparan di luar
/// area wajah dan aksen sudut tipis.
class SelfieFaceCutoutPainter extends CustomPainter {
  const SelfieFaceCutoutPainter({
    this.borderColor = const Color(0xFF5EEAD4),
  });

  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final ovalWidth = size.width * 0.68;
    final ovalHeight = ovalWidth * 1.32;
    final maxOvalHeight = size.height * 0.56;
    final finalHeight = ovalHeight > maxOvalHeight ? maxOvalHeight : ovalHeight;
    final finalWidth = ovalHeight > maxOvalHeight
        ? maxOvalHeight / 1.32
        : ovalWidth;

    final center = Offset(size.width / 2, size.height * 0.44);
    final ovalRect = Rect.fromCenter(
      center: center,
      width: finalWidth,
      height: finalHeight,
    );

    final backgroundPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(ovalRect);

    final scrimPaint = Paint()
      ..color = const Color(0x9E071117)
      ..style = PaintingStyle.fill;
    canvas.drawPath(backgroundPath, scrimPaint);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawOval(ovalRect, borderPaint);

    // Subtle outer corner brackets
    final bracketPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final padded = ovalRect.inflate(14);
    const arm = 22.0;

    // Top-left
    canvas.drawLine(
      Offset(padded.left, padded.top + arm),
      Offset(padded.left, padded.top),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(padded.left, padded.top),
      Offset(padded.left + arm, padded.top),
      bracketPaint,
    );
    // Top-right
    canvas.drawLine(
      Offset(padded.right - arm, padded.top),
      Offset(padded.right, padded.top),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(padded.right, padded.top),
      Offset(padded.right, padded.top + arm),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawLine(
      Offset(padded.left, padded.bottom - arm),
      Offset(padded.left, padded.bottom),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(padded.left, padded.bottom),
      Offset(padded.left + arm, padded.bottom),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawLine(
      Offset(padded.right - arm, padded.bottom),
      Offset(padded.right, padded.bottom),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(padded.right, padded.bottom),
      Offset(padded.right, padded.bottom - arm),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant SelfieFaceCutoutPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}
