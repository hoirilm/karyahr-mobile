import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../attendance/data/device_sensors.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../auth/presentation/widgets/user_avatar.dart';
import '../../../payslips/presentation/providers/payslip_controller.dart';

/// Halaman Pengaturan terpisah: tema, keamanan (ganti kata sandi & sesi),
/// privasi slip gaji, izin perangkat, info aplikasi, dan logout.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isLoggingOut = false;

  Future<void> _confirmLogout({required bool allDevices}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          allDevices ? 'Keluar dari Semua Perangkat?' : 'Keluar dari KaryaHR?',
        ),
        content: Text(
          allDevices
              ? 'Semua sesi aktif Anda di perangkat lain akan langsung dicabut dan perlu login ulang.'
              : 'Sesi Anda pada perangkat ini akan diakhiri.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 44),
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(allDevices ? 'Cabut Semua' : 'Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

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
    final colors = context.colors;
    final themeMode = ref.watch(themeModeProvider);
    final payslipVisible = ref.watch(payslipVisibilityProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
        children: [
          const _GroupLabel('Tampilan'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tema Aplikasi',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('Sistem'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Terang'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Gelap'),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (selection) => ref
                          .read(themeModeProvider.notifier)
                          .setMode(selection.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const _GroupLabel('Akun & Keamanan'),
          Card(
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 4,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  leading: _IconPill(
                    icon: Icons.account_circle_outlined,
                    bg: colors.infoBg,
                    fg: colors.infoFg,
                  ),
                  title: const Text(
                    'Foto Profil',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Ganti atau hapus foto akun Anda'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showAvatarPickerSheet(context, ref),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 4,
                  ),
                  leading: _IconPill(
                    icon: Icons.lock_reset_rounded,
                    bg: colors.accent,
                    fg: colors.accentForeground,
                  ),
                  title: const Text(
                    'Ganti Kata Sandi',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Perbarui kata sandi login Anda'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.settingsPassword),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 4,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(24)),
                  ),
                  leading: _IconPill(
                    icon: Icons.phonelink_erase_rounded,
                    bg: theme.colorScheme.error.withValues(alpha: 0.12),
                    fg: theme.brightness == Brightness.dark
                        ? const Color(0xFFFF9CA3)
                        : theme.colorScheme.error,
                  ),
                  title: const Text(
                    'Keluar dari Semua Perangkat',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Cabut seluruh sesi token Sanctum aktif'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _isLoggingOut
                      ? null
                      : () => _confirmLogout(allDevices: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _GroupLabel('Privasi & Perangkat'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 2,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  secondary: _IconPill(
                    icon: Icons.visibility_off_outlined,
                    bg: colors.infoBg,
                    fg: colors.infoFg,
                  ),
                  title: const Text(
                    'Sembunyikan Nominal Gaji',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Sensor angka pada layar slip gaji'),
                  value: !payslipVisible,
                  onChanged: (hide) => ref
                      .read(payslipVisibilityProvider.notifier)
                      .setVisible(!hide),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 4,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(24)),
                  ),
                  leading: _IconPill(
                    icon: Icons.admin_panel_settings_outlined,
                    bg: colors.muted,
                    fg: theme.colorScheme.primary,
                  ),
                  title: const Text(
                    'Izin Lokasi & Kamera',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Buka pengaturan izin aplikasi di HP'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () =>
                      ref.read(locationServiceProvider).openAppSettings(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _GroupLabel('Tentang'),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Column(
                children: [
                  _AboutRow(label: 'Aplikasi', value: '${AppConfig.appName} Mobile'),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(),
                  ),
                  const _AboutRow(label: 'Versi', value: '1.0.0'),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(),
                  ),
                  _AboutRow(label: 'Server API', value: AppConfig.apiHost),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(
                color: theme.colorScheme.error.withValues(alpha: 0.45),
              ),
            ),
            onPressed:
                _isLoggingOut ? null : () => _confirmLogout(allDevices: false),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar dari Perangkat Ini'),
          ),
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: context.colors.mutedForeground,
            ),
      ),
    );
  }
}

class _IconPill extends StatelessWidget {
  const _IconPill({
    required this.icon,
    required this.bg,
    required this.fg,
  });

  final IconData icon;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: fg, size: 20),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Row(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.mutedForeground,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
