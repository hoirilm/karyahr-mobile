import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Badge status alur persetujuan bersama (Cuti, Lembur, Reimbursement, Kasbon).
class RequestStatusBadge extends StatelessWidget {
  const RequestStatusBadge({
    super.key,
    required this.status,
  });

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;
    final errorBg = theme.colorScheme.error.withValues(alpha: 0.14);

    final (label, bg, fg) = switch (status.toLowerCase()) {
      'pending_manager' => ('Menunggu Atasan', colors.warningBg, colors.warningFg),
      'pending_hr' => ('Menunggu HR', colors.infoBg, colors.infoFg),
      'pending_finance' => ('Menunggu Finance', colors.infoBg, colors.infoFg),
      'pending' => ('Menunggu', colors.warningBg, colors.warningFg),
      'approved' => ('Disetujui', colors.successBg, colors.successFg),
      'paid' => ('Dibayar', colors.successBg, colors.successFg),
      'finalized' => ('Final', colors.accent, colors.accentForeground),
      'active' => ('Aktif', colors.infoBg, colors.infoFg),
      'completed' => ('Lunas', colors.successBg, colors.successFg),
      'deducted' => ('Terpotong', colors.successBg, colors.successFg),
      'scheduled' => ('Terjadwal', colors.muted, colors.mutedForeground),
      'rejected' => ('Ditolak', errorBg, errorFg),
      'cancelled' => ('Dibatalkan', colors.muted, colors.mutedForeground),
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
