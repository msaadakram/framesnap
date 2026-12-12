import 'package:material_ui/material_ui.dart';

/// Design tokens (brief §6): dark-first cinematic palette, a fully designed
/// light counterpart, 4-point spacing and 12/16/24 corner radii.
@immutable
final class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.surfaceHigh,
    required this.outline,
    required this.mutedText,
    required this.captureAccent,
    required this.success,
    required this.onPrimary,
    required this.primaryGradient,
  });

  /// Raised card / sheet surface.
  final Color surfaceHigh;

  /// Hairline borders and dividers.
  final Color outline;

  /// Secondary text.
  final Color mutedText;

  /// Amber accent reserved for capture actions.
  final Color captureAccent;

  final Color success;

  /// Text/icons on top of the primary fill.
  final Color onPrimary;

  /// Used sparingly: primary button + progress surfaces only.
  final LinearGradient primaryGradient;

  static const dark = AppPalette(
    surfaceHigh: Color(0xFF1D2230),
    outline: Color(0xFF2A3042),
    mutedText: Color(0xFF9AA3B5),
    captureAccent: Color(0xFFFFB020),
    success: Color(0xFF2ECC8F),
    onPrimary: Color(0xFFFFFFFF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF5B9BFF), Color(0xFF3D7BEB)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  static const light = AppPalette(
    surfaceHigh: Color(0xFFE8ECF3),
    outline: Color(0xFFCBD2E0),
    mutedText: Color(0xFF5B6474),
    captureAccent: Color(0xFFB97A08),
    success: Color(0xFF12805C),
    onPrimary: Color(0xFFFFFFFF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF3D7BEB), Color(0xFF2F66D6)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// Convenience accessor: `AppPalette.of(context)`.
  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? dark;

  @override
  ThemeExtension<AppPalette> copyWith({
    Color? surfaceHigh,
    Color? outline,
    Color? mutedText,
    Color? captureAccent,
    Color? success,
    Color? onPrimary,
    LinearGradient? primaryGradient,
  }) => AppPalette(
    surfaceHigh: surfaceHigh ?? this.surfaceHigh,
    outline: outline ?? this.outline,
    mutedText: mutedText ?? this.mutedText,
    captureAccent: captureAccent ?? this.captureAccent,
    success: success ?? this.success,
    onPrimary: onPrimary ?? this.onPrimary,
    primaryGradient: primaryGradient ?? this.primaryGradient,
  );

  @override
  ThemeExtension<AppPalette> lerp(
    covariant ThemeExtension<AppPalette>? other,
    double t,
  ) {
    if (other is! AppPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      surfaceHigh: mix(surfaceHigh, other.surfaceHigh),
      outline: mix(outline, other.outline),
      mutedText: mix(mutedText, other.mutedText),
      captureAccent: mix(captureAccent, other.captureAccent),
      success: mix(success, other.success),
      onPrimary: mix(onPrimary, other.onPrimary),
      primaryGradient: LinearGradient.lerp(
        primaryGradient,
        other.primaryGradient,
        t,
      )!,
    );
  }
}

/// 4-point spacing grid.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

/// Corner radii scale.
abstract final class AppRadii {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;

  static BorderRadius get small => BorderRadius.circular(sm);
  static BorderRadius get medium => BorderRadius.circular(md);
  static BorderRadius get large => BorderRadius.circular(lg);
}

/// Minimum touch target (brief §6 accessibility).
const double kMinTouchTarget = 48;
