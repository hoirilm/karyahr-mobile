import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Badge status absensi yang selaras dengan status backend KaryaHR:
/// `present`, `late`, `wfa`, `incomplete`, `leave`, `sick`, `holiday`, `absent`.
class AttendanceStatusBadge extends StatelessWidget {
  const AttendanceStatusBadge({
    super.key,
    required this.status,
  });

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final (label, bg, fg) = switch (status.toLowerCase()) {
      'present' => ('Hadir', colors.successBg, colors.successFg),
      'late' => ('Terlambat', colors.warningBg, colors.warningFg),
      'wfa' => ('WFA', colors.infoBg, colors.infoFg),
      'incomplete' => ('Belum Clock-Out', colors.warningBg, colors.warningFg),
      'leave' => ('Cuti', colors.accent, colors.accentForeground),
      'sick' => ('Sakit', colors.infoBg, colors.infoFg),
      'holiday' => ('Libur', colors.muted, colors.mutedForeground),
      'absent' => (
          'Tidak Hadir',
          theme.colorScheme.error.withValues(alpha: 0.14),
          isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error,
        ),
      _ => (status, colors.muted, colors.mutedForeground),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Badge peringatan ketika record ditandai `needs_review = true`.
class NeedsReviewBadge extends StatelessWidget {
  const NeedsReviewBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.warningBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.flag_rounded,
            size: 12,
            color: colors.warningFg,
          ),
          const SizedBox(width: 4),
          Text(
            'Perlu Tinjauan',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.warningFg,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
