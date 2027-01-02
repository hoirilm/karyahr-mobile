import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/security/app_lock_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/widgets/confirm_bottom_sheet.dart';
import '../../../attendance/data/device_sensors.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../help/presentation/widgets/help_faq_sheet.dart';

/// Halaman Pengaturan dengan pola *Inset Grouped List* modern (iOS / Material 3
/// Expressive / Telegram): baris satu tingkat yang tenang, divider menjorok
/// sejajar teks, trailing nilai aktif, bottom sheet pemilih tema visual, dan
/// grup aksi keluar yang terpisah rapi di bagian bawah.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isLoggingOut = false;
  bool _isTogglingLock = false;

  Future<void> _toggleAppLock(bool nextValue) async {
    if (_isTogglingLock) return;
    setState(() => _isTogglingLock = true);
    try {
      final result = await ref
          .read(appLockControllerProvider.notifier)
          .setEnabled(nextValue);
      if (!mounted) return;
      if (result == AppLockToggleResult.unavailable) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Perangkat belum mendukung biometrik atau kunci layar.',
            ),
          ),
        );
      } else if (result == AppLockToggleResult.updated) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              nextValue
                  ? 'Kunci Aplikasi diaktifkan.'
                  : 'Kunci Aplikasi dinonaktifkan.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isTogglingLock = false);
      }
    }
  }

  String _themeLabel(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => 'Sistem',
      ThemeMode.light => 'Terang',
      ThemeMode.dark => 'Gelap',
    };
  }

  Future<void> _openThemeSheet(ThemeMode currentMode) async {
    final picked = await showModalBottomSheet<ThemeMode>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Tema',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _ThemeOptionCard(
                        label: 'Sistem',
                        mode: ThemeMode.system,
                        selected: currentMode == ThemeMode.system,
                        onTap: () => Navigator.of(context).pop(ThemeMode.system),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ThemeOptionCard(
                        label: 'Terang',
                        mode: ThemeMode.light,
                        selected: currentMode == ThemeMode.light,
                        onTap: () => Navigator.of(context).pop(ThemeMode.light),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ThemeOptionCard(
                        label: 'Gelap',
                        mode: ThemeMode.dark,
                        selected: currentMode == ThemeMode.dark,
                        onTap: () => Navigator.of(context).pop(ThemeMode.dark),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      ref.read(themeModeProvider.notifier).setMode(picked);
    }
  }

  Future<void> _confirmLogout({required bool allDevices}) async {
    final confirmed = await showConfirmBottomSheet(
      context,
      title: allDevices ? 'Akhiri Semua Sesi?' : 'Keluar dari KaryaHR?',
      message: allDevices
          ? 'Semua sesi login Anda di perangkat lain akan langsung dicabut.'
          : 'Sesi Anda pada perangkat ini akan diakhiri.',
      confirmLabel: allDevices ? 'Akhiri Semua' : 'Keluar',
      cancelLabel: 'Batal',
    );

    if (!confirmed || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      if (allDevices) {
        await ref.read(authControllerProvider.notifier).logoutAll();
      } else {
        await ref.read(authControllerProvider.notifier).logout();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final themeMode = ref.watch(themeModeProvider);
    final appLock = ref.watch(appLockControllerProvider);
    final destructiveColor =
        isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          const _SectionHeader('PREFERENSI'),
          _GroupedCard(
            children: [
              _SettingsRow(
                icon: isDark
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                label: 'Tema',
                trailingText: _themeLabel(themeMode),
                showChevron: true,
                onTap: () => _openThemeSheet(themeMode),
              ),
              const _IndentedDivider(),
              _SettingsRow(
                icon: Icons.admin_panel_settings_outlined,
                label: 'Izin Lokasi & Kamera',
                trailingText: 'Atur',
                showChevron: true,
                onTap: () =>
                    ref.read(locationServiceProvider).openAppSettings(),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const _SectionHeader('KEAMANAN & SESI'),
          _GroupedCard(
            children: [
              _SettingsRow(
                icon: Icons.fingerprint_rounded,
                label: 'Kunci Aplikasi',
                trailingWidget: Switch.adaptive(
                  value: appLock.enabled,
                  onChanged: _isTogglingLock ? null : _toggleAppLock,
                ),
                onTap:
                    _isTogglingLock ? null : () => _toggleAppLock(!appLock.enabled),
              ),
              const _IndentedDivider(),
              _SettingsRow(
                icon: Icons.lock_outline_rounded,
                label: 'Ganti Kata Sandi',
                showChevron: true,
                onTap: () => context.push(AppRoutes.settingsPassword),
              ),
              const _IndentedDivider(),
              _SettingsRow(
                icon: Icons.devices_outlined,
                label: 'Akhiri Semua Sesi',
                showChevron: true,
                onTap: _isLoggingOut
                    ? null
                    : () => _confirmLogout(allDevices: true),
              ),
            ],
          ),
          const _SectionFooter(
            'Kunci Aplikasi melindungi akses setelah jeda 30 detik. Mengakhiri semua sesi mencabut token login di perangkat lain.',
          ),
          const SizedBox(height: 22),
          const _SectionHeader('TENTANG'),
          _GroupedCard(
            children: [
              const _SettingsRow(
                icon: Icons.info_outline_rounded,
                label: 'Versi Aplikasi',
                trailingText: '1.0.0',
              ),
              const _IndentedDivider(),
              _SettingsRow(
                icon: Icons.dns_outlined,
                label: 'Server API',
                trailingText: AppConfig.apiHost,
              ),
              const _IndentedDivider(),
              _SettingsRow(
                icon: Icons.help_outline_rounded,
                label: 'Bantuan & FAQ',
                showChevron: true,
                onTap: () => showHelpFaqSheet(context),
              ),
            ],
          ),
          const SizedBox(height: 28),
          _GroupedCard(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _isLoggingOut
                    ? null
                    : () => _confirmLogout(allDevices: false),
                child: SizedBox(
                  height: 54,
                  child: Center(
                    child: _isLoggingOut
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: destructiveColor,
                            ),
                          )
                        : Text(
                            'Keluar',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: destructiveColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.colors.mutedForeground,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              fontSize: 11,
            ),
      ),
    );
  }
}

class _SectionFooter extends StatelessWidget {
  const _SectionFooter(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.colors.mutedForeground,
              fontSize: 11.5,
              height: 1.35,
            ),
      ),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  const _GroupedCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(20),
        border: isDark
            ? Border.all(
                color: context.colors.border.withValues(alpha: 0.42),
                width: 0.75,
              )
            : null,
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _IndentedDivider extends StatelessWidget {
  const _IndentedDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 0.8,
      thickness: 0.8,
      indent: 52,
      endIndent: 16,
      color: context.colors.border.withValues(alpha: 0.55),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    this.trailingText,
    this.trailingWidget,
    this.showChevron = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? trailingText;
  final Widget? trailingWidget;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Icon(
                  icon,
                  size: 18,
                  color: colors.mutedForeground,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
              ),
              if (trailingWidget != null)
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: trailingWidget!,
                )
              else if (trailingText != null)
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160),
                    child: Text(
                      trailingText!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                        fontSize: 12.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ),
              if (showChevron) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.mutedForeground.withValues(alpha: 0.75),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.label,
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final ThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    final previewBg = switch (mode) {
      ThemeMode.light => AppPalette.lightBackground,
      ThemeMode.dark => AppPalette.darkBackground,
      ThemeMode.system => colors.muted,
    };

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected ? colors.accent.withValues(alpha: 0.35) : colors.muted,
          border: Border.all(
            color: selected ? theme.colorScheme.primary : Colors.transparent,
            width: 1.8,
          ),
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 52,
                width: double.infinity,
                child: mode == ThemeMode.system
                    ? Row(
                        children: const [
                          Expanded(
                            child: ColoredBox(color: AppPalette.lightBackground),
                          ),
                          Expanded(
                            child: ColoredBox(color: AppPalette.darkBackground),
                          ),
                        ],
                      )
                    : Container(
                        color: previewBg,
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 8,
                              width: 28,
                              decoration: BoxDecoration(
                                color: mode == ThemeMode.dark
                                    ? AppPalette.darkPrimary
                                    : AppPalette.lightPrimary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 16,
                              decoration: BoxDecoration(
                                color: mode == ThemeMode.dark
                                    ? AppPalette.darkCard
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
