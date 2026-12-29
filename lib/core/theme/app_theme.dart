import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Builder [ThemeData] Light dan Dark untuk KaryaHR Mobile.
abstract final class AppTheme {
  static const double _radiusLg = 14;
  static const double _radiusMd = 12;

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
    final baseText = brightness == Brightness.light
        ? Typography.material2021().black
        : Typography.material2021().white;

    final textTheme = baseText.apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );

    final borderSide = BorderSide(color: semantic.border, width: 1);
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_radiusMd),
      borderSide: BorderSide(color: semantic.inputBorder, width: 1),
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
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: semantic.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusLg),
          side: borderSide,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: semantic.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.light
            ? AppPalette.lightCard
            : AppPalette.darkBackground,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          borderSide: BorderSide(color: semantic.ring, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          borderSide: BorderSide(color: colorScheme.error, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMd),
          borderSide: BorderSide(color: colorScheme.error, width: 1.8),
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
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radiusMd),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: semantic.border),
          foregroundColor: colorScheme.onSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radiusMd),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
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
          borderRadius: BorderRadius.circular(_radiusMd),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: semantic.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusLg),
          side: borderSide,
        ),
      ),
    );
  }
}
