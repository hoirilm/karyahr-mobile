import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Fisika scroll pegas agar tarikan *pull-to-refresh* terasa kenyal dan mulus
/// di Android maupun iOS, termasuk saat konten lebih pendek dari layar.
const ScrollPhysics appRefreshPhysics = BouncingScrollPhysics(
  parent: AlwaysScrollableScrollPhysics(),
);

/// Pembungkus [RefreshIndicator] seragam mengikuti tema KaryaHR (Ocean Teal /
/// Midnight Slate) dengan umpan balik haptic halus dan durasi minimum agar
/// animasi indikator tidak berkedip hilang terlalu cepat saat data berasal
/// dari cache.
class AppRefreshIndicator extends StatelessWidget {
  const AppRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.displacement = 28,
    this.edgeOffset = 0,
    this.minDuration = const Duration(milliseconds: 450),
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final double displacement;
  final double edgeOffset;
  final Duration minDuration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return RefreshIndicator(
      color: theme.colorScheme.primary,
      backgroundColor: colors.card,
      strokeWidth: 2.5,
      displacement: displacement,
      edgeOffset: edgeOffset,
      triggerMode: RefreshIndicatorTriggerMode.anywhere,
      onRefresh: () async {
        HapticFeedback.lightImpact();
        await Future.wait<void>([
          onRefresh(),
          if (minDuration > Duration.zero) Future<void>.delayed(minDuration),
        ]);
      },
      child: child,
    );
  }
}
