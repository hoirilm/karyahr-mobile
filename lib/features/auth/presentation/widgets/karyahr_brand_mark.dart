import 'package:material_ui/material_ui.dart';

/// Ikon merek minimal KaryaHR yang adaptif terhadap tema Light & Dark.
class KaryaHrBrandMark extends StatelessWidget {
  const KaryaHrBrandMark({
    super.key,
    this.size = 56,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = size * 0.34;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primary,
            colorScheme.primary.withValues(alpha: 0.78),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.badge_outlined,
        color: colorScheme.onPrimary,
        size: size * 0.54,
      ),
    );
  }
}
