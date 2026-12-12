import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// Builds the dark (primary) and light [ThemeData]s from [AppPalette]
/// tokens. Screens must consume tokens/components from here, never raw
/// `ColorScheme.fromSeed` defaults.
abstract final class AppTheme {
  static const String fontFamily = 'Inter';

  static ThemeData dark() => _build(Brightness.dark);
  static ThemeData light() => _build(Brightness.light);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;

    final background = isDark
        ? const Color(0xFF0D0F14)
        : const Color(0xFFF4F6FA);
    final surface = isDark ? const Color(0xFF151922) : const Color(0xFFFFFFFF);
    final text = isDark ? const Color(0xFFEEF1F7) : const Color(0xFF14181F);
    final primary = isDark ? const Color(0xFF4C8DFF) : const Color(0xFF2F66D6);
    final error = isDark ? const Color(0xFFFF5C6C) : const Color(0xFFC92A36);

    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: palette.onPrimary,
      primaryContainer: isDark
          ? const Color(0xFF1B3358)
          : const Color(0xFFDCE9FF),
      onPrimaryContainer: text,
      secondary: palette.captureAccent,
      onSecondary: isDark ? const Color(0xFF14181F) : const Color(0xFFFFFFFF),
      secondaryContainer: palette.surfaceHigh,
      onSecondaryContainer: text,
      error: error,
      onError: const Color(0xFFFFFFFF),
      errorContainer: isDark
          ? const Color(0xFF3D1C22)
          : const Color(0xFFFDE3E6),
      onErrorContainer: text,
      surface: surface,
      onSurface: text,
      surfaceContainerLowest: background,
      surfaceContainerLow: surface,
      surfaceContainer: palette.surfaceHigh,
      surfaceContainerHigh: palette.surfaceHigh,
      surfaceContainerHighest: palette.surfaceHigh,
      onSurfaceVariant: palette.mutedText,
      outline: palette.outline,
      outlineVariant: palette.outline.withValues(alpha: 0.6),
      inverseSurface: text,
      onInverseSurface: background,
    );

    const tabular = [FontFeature.tabularFigures()];

    TextStyle style(
      double size,
      FontWeight weight,
      Color color, {
      double? height,
      double letterSpacing = 0,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: tabular,
    );

    final textTheme = TextTheme(
      displaySmall: style(
        32,
        FontWeight.w700,
        text,
        height: 1.15,
        letterSpacing: -0.5,
      ),
      headlineMedium: style(
        26,
        FontWeight.w700,
        text,
        height: 1.2,
        letterSpacing: -0.4,
      ),
      headlineSmall: style(22, FontWeight.w600, text, height: 1.25),
      titleLarge: style(20, FontWeight.w600, text, height: 1.3),
      titleMedium: style(16, FontWeight.w600, text, height: 1.35),
      titleSmall: style(14, FontWeight.w600, text, height: 1.35),
      bodyLarge: style(16, FontWeight.w400, text, height: 1.45),
      bodyMedium: style(14, FontWeight.w400, text, height: 1.45),
      bodySmall: style(12, FontWeight.w400, palette.mutedText, height: 1.4),
      labelLarge: style(15, FontWeight.w600, text, height: 1.2),
      labelMedium: style(13, FontWeight.w500, text, height: 1.2),
      labelSmall: style(
        11,
        FontWeight.w500,
        palette.mutedText,
        height: 1.2,
        letterSpacing: 0.2,
      ),
    );

    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.medium,
          side: BorderSide(color: palette.outline),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.large),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.lg),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: text,
        contentTextStyle: style(14, FontWeight.w500, background),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.small),
        behavior: SnackBarBehavior.floating,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: palette.outline,
        thumbColor: primary,
        overlayColor: primary.withValues(alpha: 0.16),
        valueIndicatorColor: primary,
        valueIndicatorTextStyle: style(12, FontWeight.w600, palette.onPrimary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: primary.withValues(alpha: 0.18),
        side: BorderSide(color: palette.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.onPrimary
              : palette.mutedText,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : palette.outline.withValues(alpha: 0.4),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        circularTrackColor: palette.outline.withValues(alpha: 0.35),
      ),
      iconTheme: IconThemeData(color: text, size: 22),
      dividerTheme: DividerThemeData(
        color: palette.outline.withValues(alpha: 0.55),
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.mutedText,
        textColor: text,
        titleTextStyle: textTheme.bodyLarge,
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          color: palette.mutedText,
        ),
      ),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          TargetPlatform.android: const FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: const FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
