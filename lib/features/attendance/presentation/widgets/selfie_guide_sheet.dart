import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Panduan framing wajah & pengecekan cepat sebelum membuka kamera depan
/// agar foto selfie absensi jelas, terang, dan mudah diverifikasi HR.
Future<bool> showSelfieGuideSheet(BuildContext context) async {
  final proceed = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: context.colors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => const _SelfieGuideSheet(),
  );
  return proceed == true;
}

class _SelfieGuideSheet extends StatelessWidget {
  const _SelfieGuideSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Panduan Foto Selfie',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Ikuti bingkai berikut agar wajah terverifikasi dengan jelas.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 156,
                height: 196,
                decoration: BoxDecoration(
                  color: colors.muted,
                  borderRadius: BorderRadius.circular(22),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 112,
                  height: 146,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.all(
                      Radius.elliptical(56, 73),
                    ),
                    border: Border.all(
                      color: theme.colorScheme.primary,
                      width: 2.5,
                    ),
                  ),
                  child: Icon(
                    Icons.face_retouching_natural_rounded,
                    size: 56,
                    color: theme.colorScheme.primary.withValues(alpha: 0.72),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const _GuideTipRow(
              icon: Icons.wb_sunny_outlined,
              text: 'Pastikan pencahayaan terang dan tidak membelakangi lampu.',
            ),
            const SizedBox(height: 8),
            const _GuideTipRow(
              icon: Icons.center_focus_weak_rounded,
              text: 'Posisikan seluruh wajah menghadap lurus ke kamera.',
            ),
            const SizedBox(height: 8),
            const _GuideTipRow(
              icon: Icons.visibility_outlined,
              text: 'Lepas masker, kacamata hitam, atau penutup wajah lainnya.',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.camera_front_rounded),
              label: const Text('Buka Kamera Depan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideTipRow extends StatelessWidget {
  const _GuideTipRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: colors.accent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 16, color: colors.accentForeground),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

/// Overlay oval tipis pada pratinjau hasil selfie untuk memastikan wajah
/// berada di tengah bingkai verifikasi.
class SelfieOvalOverlay extends StatelessWidget {
  const SelfieOvalOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Center(
            child: FractionallySizedBox(
              widthFactor: 0.48,
              heightFactor: 0.72,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(
                    Radius.elliptical(120, 160),
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.8),
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF005A50).withValues(alpha: 0.86),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_rounded, size: 14, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Siap Dikirim',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
