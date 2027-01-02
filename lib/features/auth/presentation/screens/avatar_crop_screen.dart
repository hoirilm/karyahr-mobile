import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Membuka editor crop foto profil rasio **1×1** (geser, cubit/slider zoom)
/// sebelum diunggah ke `/api/v1/auth/avatar`. Mengembalikan path file PNG
/// hasil potongan, atau `null` jika dibatalkan.
Future<String?> showAvatarCropScreen(
  BuildContext context, {
  required String sourcePath,
}) async {
  final bytes = await File(sourcePath).readAsBytes();
  if (!context.mounted) return null;

  return Navigator.of(context, rootNavigator: true).push<String>(
    PageRouteBuilder<String>(
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, _, _) => _AvatarCropScreen(imageBytes: bytes),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        ),
        child: child,
      ),
    ),
  );
}

class _AvatarCropScreen extends StatefulWidget {
  const _AvatarCropScreen({required this.imageBytes});

  final Uint8List imageBytes;

  @override
  State<_AvatarCropScreen> createState() => _AvatarCropScreenState();
}

class _AvatarCropScreenState extends State<_AvatarCropScreen> {
  final _cropKey = GlobalKey();
  final _transformController = TransformationController();
  double _zoom = 1.0;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_syncZoomFromMatrix);
  }

  @override
  void dispose() {
    _transformController.removeListener(_syncZoomFromMatrix);
    _transformController.dispose();
    super.dispose();
  }

  void _syncZoomFromMatrix() {
    final scale = _transformController.value.getMaxScaleOnAxis().clamp(1.0, 4.0);
    if ((scale - _zoom).abs() > 0.02 && mounted) {
      setState(() => _zoom = scale);
    }
  }

  void _setZoom(double nextZoom) {
    final clamped = nextZoom.clamp(1.0, 4.0);
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    final currentTx = _transformController.value.getTranslation().x;
    final currentTy = _transformController.value.getTranslation().y;
    final ratio = currentScale > 0 ? clamped / currentScale : 1.0;

    final next = Matrix4.diagonal3Values(clamped, clamped, 1)
      ..setTranslationRaw(currentTx * ratio, currentTy * ratio, 0);
    _transformController.value = next;
    setState(() => _zoom = clamped);
  }

  void _reset() {
    HapticFeedback.selectionClick();
    _transformController.value = Matrix4.identity();
    setState(() => _zoom = 1.0);
  }

  Future<void> _confirmCrop() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final boundary =
          _cropKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Area crop belum siap.');
      }
      final pixelRatio = 512 / boundary.size.width;
      final image = await boundary.toImage(
        pixelRatio: pixelRatio.clamp(1.5, 4.0),
      );
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) {
        throw StateError('Gagal merender hasil potongan.');
      }

      final tempFile = File(
        '${Directory.systemTemp.path}/karyahr_avatar_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await tempFile.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      if (!mounted) return;
      Navigator.of(context).pop(tempFile.path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memotong foto. Silakan coba lagi.'),
        ),
      );
      setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final cropSize = (screenWidth - 48).clamp(220.0, 340.0);

    return Scaffold(
      backgroundColor: const Color(0xFF0E141C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Atur Foto Profil'),
        actions: [
          TextButton(
            onPressed: _exporting ? null : _reset,
            child: const Text(
              'Reset',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Center(
              child: SizedBox(
                width: cropSize,
                height: cropSize,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: RepaintBoundary(
                        key: _cropKey,
                        child: Container(
                          color: const Color(0xFF18222F),
                          child: InteractiveViewer(
                            transformationController: _transformController,
                            minScale: 1.0,
                            maxScale: 4.0,
                            boundaryMargin: EdgeInsets.all(cropSize * 0.5),
                            clipBehavior: Clip.hardEdge,
                            child: Image.memory(
                              widget.imageBytes,
                              width: cropSize,
                              height: cropSize,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const IgnorePointer(
                      child: CustomPaint(
                        painter: _CircularCropMaskPainter(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Geser atau cubit untuk memposisikan wajah di dalam lingkaran.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Row(
                children: [
                  const Icon(
                    Icons.zoom_out_rounded,
                    color: Colors.white70,
                    size: 20,
                  ),
                  Expanded(
                    child: Semantics(
                      label: 'Zoom foto profil',
                      child: Slider(
                        value: _zoom,
                        min: 1.0,
                        max: 4.0,
                        activeColor: const Color(0xFF5DC7BA),
                        inactiveColor: Colors.white24,
                        onChanged: _exporting ? null : _setZoom,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.zoom_in_rounded,
                    color: Colors.white70,
                    size: 20,
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white30),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: _exporting
                          ? null
                          : () => Navigator.of(context).pop(null),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0D7C72),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: _exporting ? null : _confirmCrop,
                      child: Text(_exporting ? 'Memproses…' : 'Gunakan Foto'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircularCropMaskPainter extends CustomPainter {
  const _CircularCropMaskPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.shortestSide * 0.46;

    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(20)))
      ..addOval(Rect.fromCircle(center: center, radius: radius));

    canvas.drawPath(
      path,
      Paint()..color = const Color(0x880E141C),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
