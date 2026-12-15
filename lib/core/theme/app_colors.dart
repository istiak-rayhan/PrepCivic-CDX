import 'package:flutter/material.dart';

/// Semantic colour tokens. Values mirror the Figma "Color" variable
/// collection (Light / Dark modes) one-to-one, so a token renamed in Figma
/// should be renamed here too.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.primaryStrong,
    required this.primarySoft,
    required this.accent,
    required this.accentSoft,
    required this.gold,
    required this.goldSoft,
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.brandSurface,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.onBrand,
    required this.border,
    required this.borderStrong,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorSoft,
  });

  final Color primary;
  final Color primaryStrong;
  final Color primarySoft;
  final Color accent;
  final Color accentSoft;
  final Color gold;
  final Color goldSoft;
  final Color canvas;
  final Color surface;
  final Color surfaceAlt;

  /// Deep brand surface used for hero cards; stays dark blue in dark mode
  /// so white text keeps its contrast.
  final Color brandSurface;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// Foreground on [primary] fills (white in light, near-black in dark).
  final Color onBrand;
  final Color border;
  final Color borderStrong;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color error;
  final Color errorSoft;

  static const light = AppColors(
    primary: Color(0xFF1F3A93),
    primaryStrong: Color(0xFF142A6E),
    primarySoft: Color(0xFFE8EDFB),
    accent: Color(0xFFE1323C),
    accentSoft: Color(0xFFFDECEC),
    gold: Color(0xFFC8962E),
    goldSoft: Color(0xFFFBF3E2),
    canvas: Color(0xFFF6F7FB),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEEF1F7),
    brandSurface: Color(0xFF1F3A93),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF5B6478),
    textTertiary: Color(0xFF8A93A8),
    onBrand: Color(0xFFFFFFFF),
    border: Color(0xFFE3E7EF),
    borderStrong: Color(0xFFC9D0DE),
    success: Color(0xFF16A34A),
    successSoft: Color(0xFFE7F6EC),
    warning: Color(0xFFF59E0B),
    warningSoft: Color(0xFFFEF4E2),
    error: Color(0xFFDC2626),
    errorSoft: Color(0xFFFDECEC),
  );

  static const dark = AppColors(
    primary: Color(0xFF8FA8FF),
    primaryStrong: Color(0xFFB8C7FF),
    primarySoft: Color(0xFF1C2650),
    accent: Color(0xFFFF6B73),
    accentSoft: Color(0xFF3A1A1E),
    gold: Color(0xFFE8B95A),
    goldSoft: Color(0xFF2A2314),
    canvas: Color(0xFF0B0F1A),
    surface: Color(0xFF141A29),
    surfaceAlt: Color(0xFF1C2336),
    brandSurface: Color(0xFF1A2B66),
    textPrimary: Color(0xFFF1F4FA),
    textSecondary: Color(0xFFA3ACC2),
    textTertiary: Color(0xFF6E7891),
    onBrand: Color(0xFF0B0F1A),
    border: Color(0xFF262E44),
    borderStrong: Color(0xFF3A4560),
    success: Color(0xFF4ADE80),
    successSoft: Color(0xFF13291C),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF2E2414),
    error: Color(0xFFF87171),
    errorSoft: Color(0xFF331A1A),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      primary: l(primary, other.primary),
      primaryStrong: l(primaryStrong, other.primaryStrong),
      primarySoft: l(primarySoft, other.primarySoft),
      accent: l(accent, other.accent),
      accentSoft: l(accentSoft, other.accentSoft),
      gold: l(gold, other.gold),
      goldSoft: l(goldSoft, other.goldSoft),
      canvas: l(canvas, other.canvas),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      brandSurface: l(brandSurface, other.brandSurface),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      onBrand: l(onBrand, other.onBrand),
      border: l(border, other.border),
      borderStrong: l(borderStrong, other.borderStrong),
      success: l(success, other.success),
      successSoft: l(successSoft, other.successSoft),
      warning: l(warning, other.warning),
      warningSoft: l(warningSoft, other.warningSoft),
      error: l(error, other.error),
      errorSoft: l(errorSoft, other.errorSoft),
    );
  }
}
