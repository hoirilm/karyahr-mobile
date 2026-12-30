import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Bar tombol aksi utama yang menempel di bawah layar (*thumb-zone*) pada
/// seluruh halaman form agar pengguna selalu bisa submit tanpa scroll jauh.
class StickyFormBar extends StatelessWidget {
  const StickyFormBar({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(
          top: BorderSide(color: colors.border.withValues(alpha: 0.55)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark
                  ? 0.25
                  : 0.05,
            ),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 12, 20, 14),
        child: child,
      ),
    );
  }
}
