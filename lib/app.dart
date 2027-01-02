import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/security/app_lock_controller.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'core/widgets/confirm_bottom_sheet.dart';
import 'features/auth/presentation/providers/auth_controller.dart';
import 'features/auth/presentation/widgets/karyahr_brand_mark.dart';

/// Root widget aplikasi KaryaHR Mobile.
class KaryaHrApp extends ConsumerStatefulWidget {
  const KaryaHrApp({super.key});

  @override
  ConsumerState<KaryaHrApp> createState() => _KaryaHrAppState();
}

class _KaryaHrAppState extends ConsumerState<KaryaHrApp>
    with WidgetsBindingObserver {
  bool _promptedColdStart = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lockNotifier = ref.read(appLockControllerProvider.notifier);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      lockNotifier.markBackgrounded();
    } else if (state == AppLifecycleState.resumed) {
      final isAuth = ref.read(authControllerProvider).isAuthenticated;
      lockNotifier.handleResumed(isAuthenticated: isAuth);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final authState = ref.watch(authControllerProvider);
    final lockState = ref.watch(appLockControllerProvider);

    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.unauthenticated) {
        ref.read(appLockControllerProvider.notifier).clearLockState();
      }
    });

    final showLockOverlay =
        authState.isAuthenticated && lockState.enabled && lockState.isLocked;

    if (showLockOverlay && !_promptedColdStart) {
      _promptedColdStart = true;
      Future.microtask(() {
        if (mounted) {
          ref.read(appLockControllerProvider.notifier).unlock();
        }
      });
    } else if (!showLockOverlay && _promptedColdStart) {
      _promptedColdStart = false;
    }

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        return Stack(
          children: [
            if (child != null)
              ExcludeSemantics(
                excluding: showLockOverlay,
                child: IgnorePointer(
                  ignoring: showLockOverlay,
                  child: child,
                ),
              ),
            if (showLockOverlay)
              Positioned.fill(
                child: _AppLockOverlay(
                  userName: authState.user?.displayName ?? 'Pengguna',
                  isAuthenticating: lockState.isAuthenticating,
                  onUnlock: () =>
                      ref.read(appLockControllerProvider.notifier).unlock(),
                  onLogout: () async {
                    final ok = await showConfirmBottomSheet(
                      context,
                      title: 'Keluar dari akun?',
                      message:
                          'Anda perlu masuk kembali menggunakan email dan kata sandi.',
                      confirmLabel: 'Keluar',
                      isDestructive: true,
                    );
                    if (ok && mounted) {
                      await ref.read(authControllerProvider.notifier).logout();
                    }
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AppLockOverlay extends StatelessWidget {
  const _AppLockOverlay({
    required this.userName,
    required this.isAuthenticating,
    required this.onUnlock,
    required this.onLogout,
  });

  final String userName;
  final bool isAuthenticating;
  final VoidCallback onUnlock;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final firstName = userName.split(' ').first;

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            children: [
              const Spacer(),
              const KaryaHrBrandMark(size: 68),
              const SizedBox(height: 20),
              Text(
                'Aplikasi Terkunci',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Halo, $firstName. Verifikasi sidik jari, wajah, atau PIN perangkat untuk melanjutkan.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.mutedForeground,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: isAuthenticating ? null : onUnlock,
                icon: isAuthenticating
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : const Icon(Icons.fingerprint_rounded, size: 22),
                label: Text(
                  isAuthenticating ? 'Memverifikasi…' : 'Buka Kunci',
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: isAuthenticating ? null : onLogout,
                child: Text(
                  'Keluar Akun',
                  style: TextStyle(color: colors.mutedForeground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
