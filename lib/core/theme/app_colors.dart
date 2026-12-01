import 'package:flutter/material.dart';

/// RxEdge Design System Color Palette
///
/// Follows strict flat design guidelines:
/// - 90% white / neutral dominance
/// - Deep teal primary for main actions, active states, and key data
/// - Amber accent strictly for rewards, streaks, and badges
/// - Semantic colors for status indication
class RxColors extends ThemeExtension<RxColors> {
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color primary;
  final Color primaryPressed;
  final Color primarySoft;
  final Color accent;
  final Color accentSoft;
  final Color brandRed;
  final Color brandRedSoft;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color error;
  final Color errorSoft;
  final Color info;
  final Color infoSoft;

  const RxColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.primary,
    required this.primaryPressed,
    required this.primarySoft,
    required this.accent,
    required this.accentSoft,
    this.brandRed = const Color(0xFFE62134),
    this.brandRedSoft = const Color(0xFFFDE9EB),
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorSoft,
    required this.info,
    required this.infoSoft,
  });

  /// Light Color Tokens (Official Mentholatum Corporate Palette: #005CA8 Blue & #E62134 Red)
  static const light = RxColors(
    background: Color(0xFFF4F7FA), // Ice Light Clinical Canvas
    surface: Color(0xFFFFFFFF), // Pure White card/list surfaces
    surfaceMuted: Color(0xFFEAF1F7), // Muted Ice Blue for grouped headers & chips
    border: Color(0xFFD4E2EE), // Crisp 1px Ice Blue separation
    textPrimary: Color(0xFF142433), // Deep Charcoal Navy text
    textSecondary: Color(0xFF455C72), // Medium Slate Navy metadata
    textTertiary: Color(0xFF859CB0), // Muted Ice Slate captions & subtle hints
    primary: Color(0xFF005CA8), // Official Mentholatum Corporate Blue (#005CA8)
    primaryPressed: Color(0xFF004987),
    primarySoft: Color(0xFFE6F0F8),
    accent: Color(0xFFE62134), // Mentholatum Red (#E62134) - Strictly no yellow in UI
    accentSoft: Color(0xFFFDE9EB),
    brandRed: Color(0xFFE62134), // Official Mentholatum Red (#E62134 from logo)
    brandRedSoft: Color(0xFFFDE9EB),
    success: Color(0xFF16803D), // Emerald 700
    successSoft: Color(0xFFDCFCE7),
    warning: Color(0xFFE62134), // Brand Red (No yellow/amber)
    warningSoft: Color(0xFFFDE9EB),
    error: Color(0xFFE62134), // Mentholatum Red for critical alerts
    errorSoft: Color(0xFFFDE9EB),
    info: Color(0xFF005CA8), // Corporate Brand Blue
    infoSoft: Color(0xFFE6F0F8),
  );

  /// Dark Color Tokens (Figma v2 "Dark screens 18-22", frames 38-x)
  ///
  /// Deep navy canvas with ice-blue text. Brand blue is lifted from #005CA8
  /// to #1272C4 so actions stay legible on the navy canvas; brand red is
  /// lifted to #E84048 for the same reason. Still zero yellow/amber.
  static const dark = RxColors(
    background: Color(0xFF0F1B2A), // Deep Navy Canvas (bottom of backdrop gradient)
    surface: Color(0xFF172A3F), // Card / pill / option surfaces
    surfaceMuted: Color(0xFF20344A), // Elevated sections & progress tracks
    border: Color(0xFF27405A), // Hairline separation on navy
    textPrimary: Color(0xFFEAF2FA), // Near-white Ice text
    textSecondary: Color(0xFF9FB4C8), // Muted Ice Slate metadata
    textTertiary: Color(0xFF6E8196), // Dim captions & inactive tabs
    primary: Color(0xFF1272C4), // Corporate Blue lifted for dark canvas
    primaryPressed: Color(0xFF0E6DBC),
    primarySoft: Color(0xFF12324D),
    accent: Color(0xFFE84048), // Mentholatum Red lifted for dark canvas
    accentSoft: Color(0xFF3A1D25),
    brandRed: Color(0xFFE84048),
    brandRedSoft: Color(0xFF3A1D25),
    success: Color(0xFF2FAE85),
    successSoft: Color(0xFF16382F),
    warning: Color(0xFFE84048), // Brand Red (No yellow/amber)
    warningSoft: Color(0xFF3A1D25),
    error: Color(0xFFE84048),
    errorSoft: Color(0xFF3A1D25),
    info: Color(0xFF1272C4),
    infoSoft: Color(0xFF12324D),
  );

  @override
  ThemeExtension<RxColors> copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? primary,
    Color? primaryPressed,
    Color? primarySoft,
    Color? accent,
    Color? accentSoft,
    Color? brandRed,
    Color? brandRedSoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? error,
    Color? errorSoft,
    Color? info,
    Color? infoSoft,
  }) {
    return RxColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      primarySoft: primarySoft ?? this.primarySoft,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      brandRed: brandRed ?? this.brandRed,
      brandRedSoft: brandRedSoft ?? this.brandRedSoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      error: error ?? this.error,
      errorSoft: errorSoft ?? this.errorSoft,
      info: info ?? this.info,
      infoSoft: infoSoft ?? this.infoSoft,
    );
  }

  @override
  ThemeExtension<RxColors> lerp(
    covariant ThemeExtension<RxColors>? other,
    double t,
  ) {
    if (other is! RxColors) return this;
    return RxColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryPressed: Color.lerp(primaryPressed, other.primaryPressed, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      brandRed: Color.lerp(brandRed, other.brandRed, t)!,
      brandRedSoft: Color.lerp(brandRedSoft, other.brandRedSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSoft: Color.lerp(infoSoft, other.infoSoft, t)!,
    );
  }
}

/// Convenience context extension to easily access theme colors
extension RxColorsExtension on BuildContext {
  RxColors get rxColors {
    return Theme.of(this).extension<RxColors>() ?? RxColors.light;
  }
}
