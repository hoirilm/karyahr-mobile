import 'dart:math' as math;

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

class _LoginScreenState extends ConsumerState<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  late final AnimationController _entranceController;
  late final AnimationController _shakeController;
  late final AnimationController _logoBounceController;

  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _isFieldFocused = false;
  String? _selectedDemoEmail;
  String? _formError;
  String? _serverEmailError;
  String? _serverPasswordError;

  static const List<({String label, IconData icon, String email})>
      _demoAccounts = [
    (
      label: 'Karyawan',
      icon: Icons.badge_outlined,
      email: 'dimas@nusantaradigital.test',
    ),
    (
      label: 'Admin BDG',
      icon: Icons.store_outlined,
      email: 'admin.bdg@nusantaradigital.test',
    ),
    (
      label: 'HR Admin',
      icon: Icons.groups_outlined,
      email: 'hr@nusantaradigital.test',
    ),
    (
      label: 'Finance',
      icon: Icons.payments_outlined,
      email: 'finance@nusantaradigital.test',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    )..forward();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _logoBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );

    _emailFocus.addListener(_onFocusChange);
    _passwordFocus.addListener(_onFocusChange);
    Future.microtask(_restoreLastEmail);
  }

  void _onFocusChange() {
    final focused = _emailFocus.hasFocus || _passwordFocus.hasFocus;
    if (focused != _isFieldFocused && mounted) {
      setState(() => _isFieldFocused = focused);
    }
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
    _emailFocus.removeListener(_onFocusChange);
    _passwordFocus.removeListener(_onFocusChange);
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _entranceController.dispose();
    _shakeController.dispose();
    _logoBounceController.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat pagi';
    if (hour >= 11 && hour < 15) return 'Selamat siang';
    if (hour >= 15 && hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  void _triggerErrorFeedback() {
    HapticFeedback.heavyImpact();
    _shakeController.forward(from: 0);
  }

  void _bounceLogo() {
    HapticFeedback.selectionClick();
    _logoBounceController.forward(from: 0);
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _formError = null;
      _serverEmailError = null;
      _serverPasswordError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      _triggerErrorFeedback();
      return;
    }

    HapticFeedback.lightImpact();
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
      _triggerErrorFeedback();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _formError = 'Tidak dapat memproses login saat ini. Silakan coba lagi.';
      });
      _triggerErrorFeedback();
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _fillDemoAccount(String email) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDemoEmail = email;
      _emailController.text = email;
      _passwordController.text = 'password123';
      _formError = null;
      _serverEmailError = null;
      _serverPasswordError = null;
    });
  }

  Widget _stagger(double start, double end, Widget child) {
    final anim = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(anim),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final authState = ref.watch(authControllerProvider);
    final sessionNotice = authState.sessionNotice;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // Ambient gradient wash & soft glowing orbs
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.42, 1.0],
                  colors: isDark
                      ? [
                          const Color(0xFF133339),
                          theme.scaffoldBackgroundColor,
                          theme.scaffoldBackgroundColor,
                        ]
                      : [
                          const Color(0xFFD9F0EC),
                          theme.scaffoldBackgroundColor,
                          theme.scaffoldBackgroundColor,
                        ],
                ),
              ),
            ),
          ),
          Positioned(
            top: -80,
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primary
                      .withValues(alpha: isDark ? 0.14 : 0.12),
                ),
              ),
            ),
          ),
          Positioned(
            top: 90,
            left: -90,
            child: IgnorePointer(
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (isDark
                          ? const Color(0xFF4FD1C5)
                          : const Color(0xFF00897B))
                      .withValues(alpha: isDark ? 0.08 : 0.08),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 16, 0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.card.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: colors.border.withValues(alpha: 0.35),
                            width: 0.7,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.wb_sunny_outlined,
                              size: 13,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _greeting(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: colors.card.withValues(alpha: 0.78),
                          foregroundColor: theme.colorScheme.onSurface,
                          minimumSize: const Size(40, 40),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          ref
                              .read(themeModeProvider.notifier)
                              .toggle(theme.brightness);
                        },
                        tooltip: isDark
                            ? 'Gunakan mode terang'
                            : 'Gunakan mode gelap',
                        icon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (child, anim) =>
                              RotationTransition(
                            turns:
                                Tween<double>(begin: 0.75, end: 1).animate(anim),
                            child: FadeTransition(opacity: anim, child: child),
                          ),
                          child: Icon(
                            isDark
                                ? Icons.light_mode_outlined
                                : Icons.dark_mode_outlined,
                            key: ValueKey(isDark),
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _stagger(
                              0.0,
                              0.55,
                              Center(
                                child: Column(
                                  children: [
                                    GestureDetector(
                                      onTap: _bounceLogo,
                                      child: AnimatedBuilder(
                                        animation: _logoBounceController,
                                        builder: (context, child) {
                                          final t = _logoBounceController.value;
                                          final scale = 1.0 +
                                              math.sin(t * math.pi) * 0.12;
                                          return Transform.scale(
                                            scale: scale,
                                            child: child,
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: theme.colorScheme.primary
                                                    .withValues(
                                                  alpha: isDark ? 0.30 : 0.22,
                                                ),
                                                blurRadius: 24,
                                                offset: const Offset(0, 8),
                                              ),
                                            ],
                                          ),
                                          child:
                                              const KaryaHrBrandMark(size: 64),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Masuk ke ${AppConfig.appName}',
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Kelola absensi, pengajuan cuti, dan hak karyawan Anda dari satu aplikasi.',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colors.mutedForeground,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 14),
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        _FeaturePill(
                                          icon: Icons.location_on_outlined,
                                          label: 'Absensi GPS',
                                        ),
                                        _FeaturePill(
                                          icon: Icons.event_available_outlined,
                                          label: 'Cuti & Lembur',
                                        ),
                                        _FeaturePill(
                                          icon: Icons.payments_outlined,
                                          label: 'Slip Gaji',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              child: Column(
                                children: [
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
                                      backgroundColor: theme.colorScheme.error
                                          .withValues(alpha: 0.12),
                                      foregroundColor: isDark
                                          ? const Color(0xFFFF9CA3)
                                          : theme.colorScheme.error,
                                    ),
                                    const SizedBox(height: 14),
                                  ],
                                ],
                              ),
                            ),
                            _stagger(
                              0.22,
                              0.78,
                              AnimatedBuilder(
                                animation: _shakeController,
                                builder: (context, child) {
                                  final t = _shakeController.value;
                                  final dx = math.sin(t * math.pi * 4) *
                                      (1.0 - t) *
                                      9.0;
                                  return Transform.translate(
                                    offset: Offset(dx, 0),
                                    child: child,
                                  );
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOutCubic,
                                  decoration: BoxDecoration(
                                    color: colors.card,
                                    borderRadius: BorderRadius.circular(26),
                                    border: Border.all(
                                      color: _isFieldFocused
                                          ? theme.colorScheme.primary
                                              .withValues(alpha: 0.55)
                                          : colors.border.withValues(
                                              alpha: isDark ? 0.45 : 0.35,
                                            ),
                                      width: _isFieldFocused ? 1.3 : 0.8,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: (_isFieldFocused
                                                ? theme.colorScheme.primary
                                                : Colors.black)
                                            .withValues(
                                          alpha: _isFieldFocused
                                              ? (isDark ? 0.22 : 0.12)
                                              : (isDark ? 0.22 : 0.06),
                                        ),
                                        blurRadius: _isFieldFocused ? 26 : 18,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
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
                                              style: theme.textTheme.labelLarge
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            TextFormField(
                                              controller: _emailController,
                                              focusNode: _emailFocus,
                                              enabled: !_isSubmitting,
                                              keyboardType:
                                                  TextInputType.emailAddress,
                                              textInputAction:
                                                  TextInputAction.next,
                                              autocorrect: false,
                                              autofillHints: const [
                                                AutofillHints.email,
                                                AutofillHints.username,
                                              ],
                                              decoration: InputDecoration(
                                                hintText:
                                                    'nama@perusahaan.co.id',
                                                prefixIcon: const Icon(
                                                  Icons.mail_outline_rounded,
                                                ),
                                                errorText: _serverEmailError,
                                              ),
                                              onChanged: (_) {
                                                if (_serverEmailError != null ||
                                                    _selectedDemoEmail !=
                                                        null) {
                                                  setState(() {
                                                    _serverEmailError = null;
                                                    _selectedDemoEmail = null;
                                                  });
                                                }
                                              },
                                              validator: (value) {
                                                final text =
                                                    (value ?? '').trim();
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
                                              style: theme.textTheme.labelLarge
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            TextFormField(
                                              controller: _passwordController,
                                              focusNode: _passwordFocus,
                                              enabled: !_isSubmitting,
                                              obscureText: _obscurePassword,
                                              textInputAction:
                                                  TextInputAction.done,
                                              autofillHints: const [
                                                AutofillHints.password,
                                              ],
                                              onFieldSubmitted: (_) =>
                                                  _submit(),
                                              decoration: InputDecoration(
                                                hintText: 'Masukkan kata sandi',
                                                prefixIcon: const Icon(
                                                  Icons.lock_outline_rounded,
                                                ),
                                                errorText: _serverPasswordError,
                                                suffixIcon: IconButton(
                                                  onPressed: () {
                                                    HapticFeedback
                                                        .selectionClick();
                                                    setState(
                                                      () => _obscurePassword =
                                                          !_obscurePassword,
                                                    );
                                                  },
                                                  tooltip: _obscurePassword
                                                      ? 'Tampilkan kata sandi'
                                                      : 'Sembunyikan kata sandi',
                                                  icon: AnimatedSwitcher(
                                                    duration: const Duration(
                                                      milliseconds: 180,
                                                    ),
                                                    child: Icon(
                                                      _obscurePassword
                                                          ? Icons
                                                              .visibility_outlined
                                                          : Icons
                                                              .visibility_off_outlined,
                                                      key: ValueKey(
                                                        _obscurePassword,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              onChanged: (_) {
                                                if (_serverPasswordError !=
                                                    null) {
                                                  setState(
                                                    () => _serverPasswordError =
                                                        null,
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
                                              style: FilledButton.styleFrom(
                                                minimumSize:
                                                    const Size.fromHeight(52),
                                              ),
                                              onPressed:
                                                  _isSubmitting ? null : _submit,
                                              child: AnimatedSwitcher(
                                                duration: const Duration(
                                                  milliseconds: 200,
                                                ),
                                                child: _isSubmitting
                                                    ? Row(
                                                        key: const ValueKey(
                                                          'loading',
                                                        ),
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          SizedBox(
                                                            width: 18,
                                                            height: 18,
                                                            child:
                                                                CircularProgressIndicator(
                                                              strokeWidth: 2.2,
                                                              color: theme
                                                                  .colorScheme
                                                                  .onPrimary,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 10,
                                                          ),
                                                          const Text(
                                                            'Memproses…',
                                                          ),
                                                        ],
                                                      )
                                                    : const Row(
                                                        key: ValueKey('idle'),
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Text('Masuk'),
                                                          SizedBox(width: 6),
                                                          Icon(
                                                            Icons
                                                                .arrow_forward_rounded,
                                                            size: 18,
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
                              ),
                            ),
                            if (kDebugMode) ...[
                              const SizedBox(height: 18),
                              _stagger(
                                0.42,
                                0.96,
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: 6,
                                        bottom: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.science_outlined,
                                            size: 14,
                                            color: colors.mutedForeground,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Akun Demo Cepat (Mode Debug)',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color: colors.mutedForeground,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: _demoAccounts.map((account) {
                                        final selected =
                                            _selectedDemoEmail == account.email;
                                        return Material(
                                          color: selected
                                              ? colors.accent
                                              : colors.card,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          clipBehavior: Clip.antiAlias,
                                          child: InkWell(
                                            onTap: _isSubmitting
                                                ? null
                                                : () => _fillDemoAccount(
                                                      account.email,
                                                    ),
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 180,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 8,
                                              ),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: selected
                                                      ? theme.colorScheme.primary
                                                          .withValues(
                                                          alpha: 0.6,
                                                        )
                                                      : colors.border
                                                          .withValues(
                                                          alpha: 0.45,
                                                        ),
                                                  width: 0.9,
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    account.icon,
                                                    size: 14,
                                                    color: selected
                                                        ? colors.accentForeground
                                                        : colors.mutedForeground,
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    account.label,
                                                    style: theme
                                                        .textTheme.labelSmall
                                                        ?.copyWith(
                                                      fontWeight: selected
                                                          ? FontWeight.w800
                                                          : FontWeight.w600,
                                                      color: selected
                                                          ? colors
                                                              .accentForeground
                                                          : theme.colorScheme
                                                              .onSurface,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            _stagger(
                              0.56,
                              1.0,
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.muted.withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.dns_outlined,
                                        size: 13,
                                        color: colors.mutedForeground,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          AppConfig.apiHost,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colors.mutedForeground,
                                            fontSize: 10.5,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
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
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.card.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: colors.border.withValues(alpha: 0.35),
          width: 0.7,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: theme.colorScheme.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
        ],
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
        borderRadius: BorderRadius.circular(16),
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
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              padding: EdgeInsets.zero,
              tooltip: 'Tutup pesan',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: Icon(Icons.close_rounded, size: 16, color: foregroundColor),
            ),
        ],
      ),
    );
  }
}
