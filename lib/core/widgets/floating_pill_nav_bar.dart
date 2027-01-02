import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Item destinasi pada [FloatingPillNavBar].
class FloatingNavItem {
  const FloatingNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int badgeCount;
}

/// Bottom navigation bar berbentuk pil melayang bergaya Instagram dengan
/// efek frosted glass, bayangan lembut, dan indikator kapsul aktif yang mulus.
class FloatingPillNavBar extends StatelessWidget {
  const FloatingPillNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<FloatingNavItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;

    final surfaceBase = isDark
        ? const Color(0xFF0E141C)
        : const Color(0xFFDFE7F0);

    final surfaceColor = surfaceBase.withValues(alpha: isDark ? 0.90 : 0.92);

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : AppPalette.lightForeground.withValues(alpha: 0.10);

    final activePillColor = isDark
        ? theme.colorScheme.primary.withValues(alpha: 0.22)
        : const Color(0xFFBCE8E0);

    final activeFg =
        isDark ? theme.colorScheme.primary : colors.accentForeground;

    final inactiveFg =
        isDark ? colors.mutedForeground : const Color(0xFF43505C);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black : AppPalette.lightForeground)
                  .withValues(alpha: isDark ? 0.50 : 0.18),
              blurRadius: 30,
              spreadRadius: -4,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: theme.colorScheme.primary
                  .withValues(alpha: isDark ? 0.10 : 0.08),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor, width: 0.9),
              ),
              child: Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = index == selectedIndex;

                  return Expanded(
                    child: Semantics(
                      selected: isSelected,
                      button: true,
                      label: item.badgeCount > 0
                          ? '${item.label}, ${item.badgeCount} perlu ditindaklanjuti'
                          : item.label,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          splashColor: activePillColor.withValues(alpha: 0.5),
                          highlightColor: Colors.transparent,
                          onTap: () => onSelected(index),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? activePillColor
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedScale(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutBack,
                                  scale: isSelected ? 1.08 : 1.0,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Icon(
                                        isSelected
                                            ? item.selectedIcon
                                            : item.icon,
                                        size: 22,
                                        color: isSelected
                                            ? activeFg
                                            : inactiveFg,
                                      ),
                                      if (item.badgeCount > 0)
                                        Positioned(
                                          right: -8,
                                          top: -5,
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              minWidth: 16,
                                              minHeight: 16,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colors.warningFg,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: surfaceBase,
                                                width: 1.5,
                                              ),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              item.badgeCount > 99
                                                  ? '99+'
                                                  : '${item.badgeCount}',
                                              style: TextStyle(
                                                color: isDark
                                                    ? const Color(0xFF1F1600)
                                                    : Colors.white,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                                height: 1.0,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 200),
                                  style: (theme.textTheme.labelSmall ??
                                          const TextStyle(fontSize: 11))
                                      .copyWith(
                                    fontSize: 10.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected ? activeFg : inactiveFg,
                                    letterSpacing: isSelected ? 0.1 : 0,
                                  ),
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
