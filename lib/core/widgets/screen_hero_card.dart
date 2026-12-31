import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Kartu ringkasan *hero* bergaya Ocean Teal / Midnight Slate dengan gradasi
/// 3 warna, ornamen lingkaran ambient, dan *watermark* ikon miring yang lembut.
/// Dipakai seragam di halaman Cuti, Lembur, Kasbon, dan Slip Gaji.
class ScreenHeroCard extends StatelessWidget {
  const ScreenHeroCard({
    super.key,
    required this.watermarkIcon,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final IconData watermarkIcon;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      builder: (context, anim, builtChild) {
        return Opacity(
          opacity: anim,
          child: Transform.translate(
            offset: Offset(0, (1.0 - anim) * 10),
            child: builtChild,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF1A5A56),
                    Color(0xFF143C42),
                    Color(0xFF0E2530),
                  ]
                : const [
                    Color(0xFF009688),
                    Color(0xFF00776A),
                    Color(0xFF005148),
                  ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.20),
            width: 0.85,
          ),
          boxShadow: [
            BoxShadow(
              color: (isDark ? const Color(0xFF071B20) : const Color(0xFF005D52))
                  .withValues(alpha: isDark ? 0.40 : 0.26),
              blurRadius: 24,
              spreadRadius: -4,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27.2),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -34,
                child: IgnorePointer(
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          Colors.white.withValues(alpha: isDark ? 0.06 : 0.10),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: -14,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: -0.20,
                    child: Icon(
                      watermarkIcon,
                      size: 88,
                      color:
                          Colors.white.withValues(alpha: isDark ? 0.07 : 0.10),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: padding,
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tile statistik kaca transparan untuk bagian dalam [ScreenHeroCard].
class HeroStatChip extends StatelessWidget {
  const HeroStatChip({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Wrapper animasi masuk bertahap (*staggered lift & fade*) untuk daftar kartu.
class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delayMs = (index * 45).clamp(0, 270);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 320 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, anim, builtChild) {
        return Opacity(
          opacity: anim.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - anim) * 12),
            child: builtChild,
          ),
        );
      },
      child: child,
    );
  }
}

/// Chip metadata kecil untuk tanggal, durasi, delegasi, atau metode pencairan.
class MetaPill extends StatelessWidget {
  const MetaPill({
    super.key,
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: colors.mutedForeground),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.mutedForeground,
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Wrapper tekan lembut (`scale 0.985`) agar kartu terasa responsif saat disentuh.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.pressedScale = 0.985,
  });

  final Widget child;
  final double pressedScale;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Kartu *empty state* yang proporsional dan seimbang secara visual, dilengkapi
/// ikon berlapis lembut, judul + keterangan singkat, serta panduan alur 3 langkah
/// opsional (tanpa menduplikasi tombol FAB `+ Ajukan`).
class BalancedEmptyCard extends StatelessWidget {
  const BalancedEmptyCard({
    super.key,
    required this.icon,
    required this.tintBg,
    required this.tintFg,
    required this.title,
    required this.description,
    this.steps,
  });

  final IconData icon;
  final Color tintBg;
  final Color tintFg;
  final String title;
  final String description;
  final List<String>? steps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(
                tintBg.withValues(alpha: isDark ? 0.16 : 0.24),
                colors.card,
              ),
              colors.card,
            ],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tintBg.withValues(alpha: isDark ? 0.35 : 0.45),
                shape: BoxShape.circle,
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tintBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: tintFg),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.mutedForeground,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            if (steps != null && steps!.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: colors.muted.withValues(alpha: isDark ? 0.45 : 0.65),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: List.generate(steps!.length * 2 - 1, (index) {
                    if (index.isOdd) {
                      return Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: colors.mutedForeground.withValues(alpha: 0.6),
                      );
                    }
                    final stepIdx = index ~/ 2;
                    return Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: tintBg,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${stepIdx + 1}',
                              style: TextStyle(
                                color: tintFg,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            steps![stepIdx],
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.mutedForeground,
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
