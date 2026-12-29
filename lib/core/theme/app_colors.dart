import 'package:material_ui/material_ui.dart';

/// Palet warna KaryaHR — diturunkan langsung dari token OKLCH di web
/// (`resources/css/app.css`): **Slate & Ocean Teal** (Light) dan
/// **Midnight Slate** (Dark).
abstract final class AppPalette {
  // Light tokens
  static const Color lightBackground = Color(0xFFF3F6FA);
  static const Color lightForeground = Color(0xFF17202A);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF00796B);
  static const Color lightPrimaryForeground = Color(0xFFF8FDFC);
  static const Color lightSecondary = Color(0xFFE6EEF4);
  static const Color lightSecondaryForeground = Color(0xFF1D2A37);
  static const Color lightMuted = Color(0xFFE9EFF4);
  static const Color lightMutedForeground = Color(0xFF57626D);
  static const Color lightAccent = Color(0xFFD3F1EC);
  static const Color lightAccentForeground = Color(0xFF004038);
  static const Color lightDestructive = Color(0xFFD72630);
  static const Color lightDestructiveForeground = Color(0xFFFCFCFC);
  static const Color lightBorder = Color(0xFFD6DDE4);
  static const Color lightInput = Color(0xFFBBC4CC);
  static const Color lightRing = Color(0xFF009082);

  // Dark tokens (Midnight Slate — tidak hitam pekat)
  static const Color darkBackground = Color(0xFF181F28);
  static const Color darkForeground = Color(0xFFE8EEF3);
  static const Color darkCard = Color(0xFF222934);
  static const Color darkPopover = Color(0xFF252D38);
  static const Color darkPrimary = Color(0xFF31C0AD);
  static const Color darkPrimaryForeground = Color(0xFF04191F);
  static const Color darkSecondary = Color(0xFF2F3743);
  static const Color darkSecondaryForeground = Color(0xFFE3E9EE);
  static const Color darkMuted = Color(0xFF2D353F);
  static const Color darkMutedForeground = Color(0xFFACB5C0);
  static const Color darkAccent = Color(0xFF1D4143);
  static const Color darkAccentForeground = Color(0xFF9FE8DB);
  static const Color darkDestructive = Color(0xFFCD1526);
  static const Color darkDestructiveForeground = Color(0xFFFEFBFA);
  static const Color darkBorder = Color(0xFF3A424D);
  static const Color darkInput = Color(0xFF3D4652);
  static const Color darkRing = Color(0xFF31C0AD);

  // Semantic status colors (kontras AA pada kedua tema)
  static const Color lightSuccessBg = Color(0xFFDFF4EC);
  static const Color lightSuccessFg = Color(0xFF0F5E45);
  static const Color darkSuccessBg = Color(0xFF173A31);
  static const Color darkSuccessFg = Color(0xFF7BE0B8);

  static const Color lightWarningBg = Color(0xFFFEF3D8);
  static const Color lightWarningFg = Color(0xFF8A5508);
  static const Color darkWarningBg = Color(0xFF3E3016);
  static const Color darkWarningFg = Color(0xFFF6C768);

  static const Color lightInfoBg = Color(0xFFE1EFFB);
  static const Color lightInfoFg = Color(0xFF16528A);
  static const Color darkInfoBg = Color(0xFF1B334B);
  static const Color darkInfoFg = Color(0xFF8CC5F8);
}

/// Ekstensi tema untuk token semantik yang tidak tersedia di [ColorScheme].
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.card,
    required this.muted,
    required this.mutedForeground,
    required this.accent,
    required this.accentForeground,
    required this.border,
    required this.inputBorder,
    required this.ring,
    required this.successBg,
    required this.successFg,
    required this.warningBg,
    required this.warningFg,
    required this.infoBg,
    required this.infoFg,
  });

  final Color card;
  final Color muted;
  final Color mutedForeground;
  final Color accent;
  final Color accentForeground;
  final Color border;
  final Color inputBorder;
  final Color ring;
  final Color successBg;
  final Color successFg;
  final Color warningBg;
  final Color warningFg;
  final Color infoBg;
  final Color infoFg;

  static const AppSemanticColors light = AppSemanticColors(
    card: AppPalette.lightCard,
    muted: AppPalette.lightMuted,
    mutedForeground: AppPalette.lightMutedForeground,
    accent: AppPalette.lightAccent,
    accentForeground: AppPalette.lightAccentForeground,
    border: AppPalette.lightBorder,
    inputBorder: AppPalette.lightInput,
    ring: AppPalette.lightRing,
    successBg: AppPalette.lightSuccessBg,
    successFg: AppPalette.lightSuccessFg,
    warningBg: AppPalette.lightWarningBg,
    warningFg: AppPalette.lightWarningFg,
    infoBg: AppPalette.lightInfoBg,
    infoFg: AppPalette.lightInfoFg,
  );

  static const AppSemanticColors dark = AppSemanticColors(
    card: AppPalette.darkCard,
    muted: AppPalette.darkMuted,
    mutedForeground: AppPalette.darkMutedForeground,
    accent: AppPalette.darkAccent,
    accentForeground: AppPalette.darkAccentForeground,
    border: AppPalette.darkBorder,
    inputBorder: AppPalette.darkInput,
    ring: AppPalette.darkRing,
    successBg: AppPalette.darkSuccessBg,
    successFg: AppPalette.darkSuccessFg,
    warningBg: AppPalette.darkWarningBg,
    warningFg: AppPalette.darkWarningFg,
    infoBg: AppPalette.darkInfoBg,
    infoFg: AppPalette.darkInfoFg,
  );

  @override
  AppSemanticColors copyWith({
    Color? card,
    Color? muted,
    Color? mutedForeground,
    Color? accent,
    Color? accentForeground,
    Color? border,
    Color? inputBorder,
    Color? ring,
    Color? successBg,
    Color? successFg,
    Color? warningBg,
    Color? warningFg,
    Color? infoBg,
    Color? infoFg,
  }) {
    return AppSemanticColors(
      card: card ?? this.card,
      muted: muted ?? this.muted,
      mutedForeground: mutedForeground ?? this.mutedForeground,
      accent: accent ?? this.accent,
      accentForeground: accentForeground ?? this.accentForeground,
      border: border ?? this.border,
      inputBorder: inputBorder ?? this.inputBorder,
      ring: ring ?? this.ring,
      successBg: successBg ?? this.successBg,
      successFg: successFg ?? this.successFg,
      warningBg: warningBg ?? this.warningBg,
      warningFg: warningFg ?? this.warningFg,
      infoBg: infoBg ?? this.infoBg,
      infoFg: infoFg ?? this.infoFg,
    );
  }

  @override
  AppSemanticColors lerp(covariant ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      card: Color.lerp(card, other.card, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      mutedForeground: Color.lerp(mutedForeground, other.mutedForeground, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentForeground: Color.lerp(accentForeground, other.accentForeground, t)!,
      border: Color.lerp(border, other.border, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      ring: Color.lerp(ring, other.ring, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      successFg: Color.lerp(successFg, other.successFg, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningFg: Color.lerp(warningFg, other.warningFg, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoFg: Color.lerp(infoFg, other.infoFg, t)!,
    );
  }
}

extension AppThemeContextX on BuildContext {
  AppSemanticColors get colors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
