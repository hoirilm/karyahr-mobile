import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Filter chip status horizontal yang ringkas dan seragam untuk semua layar
/// riwayat pengajuan (Cuti, Lembur, Reimbursement, dan Kasbon).
class StatusFilterBar extends StatelessWidget {
  const StatusFilterBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
  });

  final List<({String value, String label, int count})> options;
  final String selected;
  final ValueChanged<String> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final opt = options[index];
          final active = opt.value == selected;
          return ChoiceChip(
            selected: active,
            showCheckmark: false,
            label: Text(
              opt.count > 0 && opt.value != 'all'
                  ? '${opt.label} (${opt.count})'
                  : opt.label,
            ),
            labelStyle: theme.textTheme.labelSmall?.copyWith(
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active
                  ? theme.colorScheme.onPrimary
                  : colors.mutedForeground,
            ),
            selectedColor: theme.colorScheme.primary,
            backgroundColor: colors.card,
            side: BorderSide(
              color: active
                  ? theme.colorScheme.primary
                  : colors.border.withValues(alpha: 0.65),
            ),
            shape: const StadiumBorder(),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onSelected: (_) => onSelected(opt.value),
          );
        },
      ),
    );
  }
}
