import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/storage/app_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_controller.dart';
import '../providers/auth_controller.dart';
import '../widgets/karyahr_brand_mark.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _formError;
  String? _serverEmailError;
  String? _serverPasswordError;

  static const List<({String label, String email})> _demoAccounts = [
    (label: 'Karyawan', email: 'dimas@nusantaradigital.test'),
    (label: 'Admin BDG', email: 'admin.bdg@nusantaradigital.test'),
    (label: 'HR Admin', email: 'hr@nusantaradigital.test'),
    (label: 'Finance', email: 'finance@nusantaradigital.test'),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(_restoreLastEmail);
  }

  Future<void> _restoreLastEmail() async {
    final savedEmail = await ref.read(appPreferencesProvider).readLastEmail();
    if (!mounted || savedEmail == null) return;
    if (_emailController.text.trim().isEmpty) {
      _emailController.text = savedEmail;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _formError = null;
      _serverEmailError = null;
      _serverPasswordError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) return;

    ref.read(authControllerProvider.notifier).clearNotice();
    setState(() => _isSubmitting = true);

    final email = _emailController.text.trim();
    try {
      await ref.read(authControllerProvider.notifier).login(
            email: email,
            password: _passwordController.text,
          );
      TextInput.finishAutofillContext(shouldSave: true);
      await ref.read(appPreferencesProvider).writeLastEmail(email);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _serverEmailError = e.firstFieldError('email');
        _serverPasswordError = e.firstFieldError('password');
        _formError =
            (_serverEmailError == null && _serverPasswordError == null)
                ? e.message
                : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _formError = 'Tidak dapat memproses login saat ini. Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _fillDemoAccount(String email) {
    setState(() {
      _emailController.text = email;
      _passwordController.text = 'password123';
      _formError = null;
      _serverEmailError = null;
      _serverPasswordError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final authState = ref.watch(authControllerProvider);
    final sessionNotice = authState.sessionNotice;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: () => ref
                        .read(themeModeProvider.notifier)
                        .toggle(theme.brightness),
                    tooltip: isDark ? 'Gunakan mode terang' : 'Gunakan mode gelap',
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Column(
                            children: [
                              const KaryaHrBrandMark(size: 64),
                              const SizedBox(height: 16),
                              Text(
                                'Masuk ke ${AppConfig.appName}',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Kelola absensi, pengajuan cuti, dan hak karyawan Anda dari satu aplikasi.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.mutedForeground,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (sessionNotice != null) ...[
                          _StatusBanner(
                            icon: Icons.info_outline_rounded,
                            message: sessionNotice,
                            backgroundColor: colors.warningBg,
                            foregroundColor: colors.warningFg,
                            onDismiss: () => ref
                                .read(authControllerProvider.notifier)
                                .clearNotice(),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_formError != null) ...[
                          _StatusBanner(
                            icon: Icons.error_outline_rounded,
                            message: _formError!,
                            backgroundColor:
                                theme.colorScheme.error.withValues(alpha: 0.12),
                            foregroundColor: isDark
                                ? const Color(0xFFFF9CA3)
                                : theme.colorScheme.error,
                          ),
                          const SizedBox(height: 14),
                        ],
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: AutofillGroup(
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Email Kantor',
                                      style:
                                          theme.textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _emailController,
                                      enabled: !_isSubmitting,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autocorrect: false,
                                      autofillHints: const [
                                        AutofillHints.email,
                                        AutofillHints.username,
                                      ],
                                      decoration: InputDecoration(
                                        hintText: 'nama@perusahaan.co.id',
                                        prefixIcon: const Icon(
                                          Icons.mail_outline_rounded,
                                        ),
                                        errorText: _serverEmailError,
                                      ),
                                      onChanged: (_) {
                                        if (_serverEmailError != null) {
                                          setState(
                                            () => _serverEmailError = null,
                                          );
                                        }
                                      },
                                      validator: (value) {
                                        final text = (value ?? '').trim();
                                        if (text.isEmpty) {
                                          return 'Email wajib diisi.';
                                        }
                                        if (!text.contains('@') ||
                                            !text.contains('.')) {
                                          return 'Format email belum valid.';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Kata Sandi',
                                      style:
                                          theme.textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _passwordController,
                                      enabled: !_isSubmitting,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [
                                        AutofillHints.password,
                                      ],
                                      onFieldSubmitted: (_) => _submit(),
                                      decoration: InputDecoration(
                                        hintText: 'Masukkan kata sandi',
                                        prefixIcon: const Icon(
                                          Icons.lock_outline_rounded,
                                        ),
                                        errorText: _serverPasswordError,
                                        suffixIcon: IconButton(
                                          onPressed: () => setState(
                                            () => _obscurePassword =
                                                !_obscurePassword,
                                          ),
                                          tooltip: _obscurePassword
                                              ? 'Tampilkan kata sandi'
                                              : 'Sembunyikan kata sandi',
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                          ),
                                        ),
                                      ),
                                      onChanged: (_) {
                                        if (_serverPasswordError != null) {
                                          setState(
                                            () => _serverPasswordError = null,
                                          );
                                        }
                                      },
                                      validator: (value) {
                                        if ((value ?? '').isEmpty) {
                                          return 'Kata sandi wajib diisi.';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 22),
                                    FilledButton(
                                      onPressed: _isSubmitting ? null : _submit,
                                      child: _isSubmitting
                                          ? SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.4,
                                                color:
                                                    theme.colorScheme.onPrimary,
                                              ),
                                            )
                                          : const Text('Masuk'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (kDebugMode) ...[
                          const SizedBox(height: 16),
                          Card(
                            color: colors.muted,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.science_outlined,
                                        size: 16,
                                        color: colors.mutedForeground,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Akun Demo (Mode Debug)',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: colors.mutedForeground,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: _demoAccounts
                                        .map(
                                          (account) => ActionChip(
                                            label: Text(account.label),
                                            onPressed: _isSubmitting
                                                ? null
                                                : () => _fillDemoAccount(
                                                      account.email,
                                                    ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colors.muted,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.dns_outlined,
                                  size: 14,
                                  color: colors.mutedForeground,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    AppConfig.apiHost,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.mutedForeground,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.icon,
    required this.message,
    required this.backgroundColor,
    required this.foregroundColor,
    this.onDismiss,
  });

  final IconData icon;
  final String message;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: foregroundColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: foregroundColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: foregroundColor,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              icon: Icon(Icons.close_rounded, size: 16, color: foregroundColor),
            ),
        ],
      ),
    );
  }
}
