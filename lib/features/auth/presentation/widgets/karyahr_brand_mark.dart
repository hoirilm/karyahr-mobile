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
    final radius = size * 0.28;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.badge_outlined,
        color: colorScheme.onPrimary,
        size: size * 0.56,
      ),
    );
  }
}
