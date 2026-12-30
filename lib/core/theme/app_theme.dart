import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Builder [ThemeData] Light dan Dark untuk KaryaHR Mobile.
///
/// Mengusung estetika modern, lembut, dan airy (bukan kotak-kotak):
/// - Card bersudut besar (24dp) dengan kontras surface & bayangan halus tanpa border keras.
/// - Tombol berbentuk pil penuh (`StadiumBorder` / radius 999).
/// - Input filled lembut (16dp) tanpa garis tegas saat idle.
abstract final class AppTheme {
  static const double radiusCard = 24;
  static const double radiusInner = 16;
  static const double radiusPill = 999;

  static ThemeData get light => _build(
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: AppPalette.lightPrimary,
          onPrimary: AppPalette.lightPrimaryForeground,
          primaryContainer: AppPalette.lightAccent,
          onPrimaryContainer: AppPalette.lightAccentForeground,
          secondary: AppPalette.lightSecondary,
          onSecondary: AppPalette.lightSecondaryForeground,
          error: AppPalette.lightDestructive,
          onError: AppPalette.lightDestructiveForeground,
          surface: AppPalette.lightCard,
          onSurface: AppPalette.lightForeground,
          surfaceContainerLowest: AppPalette.lightCard,
          surfaceContainerLow: AppPalette.lightBackground,
          surfaceContainer: AppPalette.lightMuted,
          surfaceContainerHigh: AppPalette.lightSecondary,
          outline: AppPalette.lightInput,
          outlineVariant: AppPalette.lightBorder,
        ),
        scaffoldBg: AppPalette.lightBackground,
        semantic: AppSemanticColors.light,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: AppPalette.darkPrimary,
          onPrimary: AppPalette.darkPrimaryForeground,
          primaryContainer: AppPalette.darkAccent,
          onPrimaryContainer: AppPalette.darkAccentForeground,
          secondary: AppPalette.darkSecondary,
          onSecondary: AppPalette.darkSecondaryForeground,
          error: AppPalette.darkDestructive,
          onError: AppPalette.darkDestructiveForeground,
          surface: AppPalette.darkCard,
          onSurface: AppPalette.darkForeground,
          surfaceContainerLowest: AppPalette.darkBackground,
          surfaceContainerLow: AppPalette.darkCard,
          surfaceContainer: AppPalette.darkPopover,
          surfaceContainerHigh: AppPalette.darkSecondary,
          outline: AppPalette.darkInput,
          outlineVariant: AppPalette.darkBorder,
        ),
        scaffoldBg: AppPalette.darkBackground,
        semantic: AppSemanticColors.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme colorScheme,
    required Color scaffoldBg,
    required AppSemanticColors semantic,
  }) {
    final isDark = brightness == Brightness.dark;
    final baseText =
        isDark ? Typography.material2021().white : Typography.material2021().black;

    final textTheme = baseText.apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );

    final fillInputColor =
        isDark ? AppPalette.darkBackground.withValues(alpha: 0.72) : AppPalette.lightMuted;

    final idleInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusInner),
      borderSide: BorderSide.none,
    );

    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusCard),
      side: isDark
          ? BorderSide(
              color: semantic.border.withValues(alpha: 0.42),
              width: 0.75,
            )
          : BorderSide.none,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: textTheme,
      extensions: [semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: semantic.card,
        elevation: isDark ? 0 : 1.5,
        shadowColor: Colors.black.withValues(alpha: isDark ? 0.0 : 0.08),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: cardShape,
      ),
      dividerTheme: DividerThemeData(
        color: semantic.border.withValues(alpha: isDark ? 0.5 : 0.65),
        thickness: 0.8,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fillInputColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        border: idleInputBorder,
        enabledBorder: idleInputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInner),
          borderSide: BorderSide(color: semantic.ring, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInner),
          borderSide: BorderSide(color: colorScheme.error, width: 1.3),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInner),
          borderSide: BorderSide(color: colorScheme.error, width: 1.6),
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: semantic.mutedForeground,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: semantic.mutedForeground,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: const StadiumBorder(),
          elevation: 0,
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(
            color: semantic.border.withValues(alpha: isDark ? 0.7 : 0.9),
          ),
          foregroundColor: colorScheme.onSurface,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        shape: StadiumBorder(),
        elevation: 3,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: const StadiumBorder(),
          side: BorderSide(
            color: semantic.border.withValues(alpha: 0.5),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: semantic.muted,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: semantic.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: semantic.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
