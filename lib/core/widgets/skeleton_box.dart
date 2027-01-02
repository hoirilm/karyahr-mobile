import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Placeholder shimmer ringan tanpa package eksternal untuk menggantikan
/// `CircularProgressIndicator` pada daftar & kartu utama.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 10,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnim) {
      _controller.stop();
      _controller.value = 0.0;
    } else if (!_started) {
      _started = true;
      // Denyut finite (2× pulang-pergi) agar hemat baterai dan ramah pumpAndSettle().
      _runFinitePulse();
    }
  }

  Future<void> _runFinitePulse() async {
    for (var i = 0; i < 2; i++) {
      if (!mounted) return;
      await _controller.forward();
      if (!mounted) return;
      await _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : context.colors.border.withValues(alpha: 0.55);
    final highlightColor = isDark
        ? Colors.white.withValues(alpha: 0.13)
        : context.colors.muted;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(baseColor, highlightColor, _controller.value);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Placeholder daftar kartu seragam saat memuat data API.
class SkeletonCardList extends StatelessWidget {
  const SkeletonCardList({
    super.key,
    this.itemCount = 4,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 28),
    this.showSummaryCard = false,
    this.shrinkWrap = false,
  });

  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool showSummaryCard;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: shrinkWrap,
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      children: [
        if (showSummaryCard) ...[
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(child: SkeletonBox(height: 54, borderRadius: 12)),
                  SizedBox(width: 8),
                  Expanded(child: SkeletonBox(height: 54, borderRadius: 12)),
                  SizedBox(width: 8),
                  Expanded(child: SkeletonBox(height: 54, borderRadius: 12)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        for (var i = 0; i < itemCount; i++) ...[
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: SkeletonBox(height: 14, width: 140)),
                      SizedBox(width: 12),
                      SkeletonBox(height: 22, width: 78, borderRadius: 999),
                    ],
                  ),
                  SizedBox(height: 10),
                  SkeletonBox(height: 12, width: 200),
                  SizedBox(height: 8),
                  SkeletonBox(height: 12),
                ],
              ),
            ),
          ),
          if (i < itemCount - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}
