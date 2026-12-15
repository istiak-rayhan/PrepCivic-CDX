
import 'package:flutter/material.dart';

/// Type scale from the Figma text styles (Plus Jakarta Sans).
///
/// The bundled fonts are variable fonts, so every style sets both
/// [TextStyle.fontWeight] and the matching `wght` [FontVariation].
/// Arabic-script (ar, ur, ps) and Bengali text fall back to Noto Sans Arabic
/// and Hind Siliguri automatically.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.display,
    required this.h1,
    required this.h2,
    required this.h3,
    required this.title,
    required this.body,
    required this.bodyStrong,
    required this.small,
    required this.caption,
    required this.overline,
    required this.button,
  });

  final TextStyle display;
  final TextStyle h1;
  final TextStyle h2;
  final TextStyle h3;
  final TextStyle title;
  final TextStyle body;
  final TextStyle bodyStrong;
  final TextStyle small;
  final TextStyle caption;

  /// Uppercase section label. Call `.toUpperCase()` on the string.
  final TextStyle overline;
  final TextStyle button;

  static const family = 'PlusJakartaSans';
  static const fallback = ['NotoSansArabic', 'HindSiliguri'];

  static TextStyle style(
    double size,
    double height,
    FontWeight weight, {
    double letterSpacing = 0,
    Color? color,
  }) => TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: size,
    height: height / size,
    fontWeight: weight,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    letterSpacing: letterSpacing,
    color: color,
  );

  factory AppTypography.withColor(Color color) => AppTypography(
    display: style(32, 40, FontWeight.w800, letterSpacing: -0.5, color: color),
    h1: style(26, 32, FontWeight.w700, letterSpacing: -0.3, color: color),
    h2: style(22, 28, FontWeight.w700, letterSpacing: -0.2, color: color),
    h3: style(18, 24, FontWeight.w700, color: color),
    title: style(16, 22, FontWeight.w600, color: color),
    body: style(15, 22, FontWeight.w400, color: color),
    bodyStrong: style(15, 22, FontWeight.w600, color: color),
    small: style(13, 18, FontWeight.w500, color: color),
    caption: style(12, 16, FontWeight.w500, color: color),
    overline: style(11, 14, FontWeight.w700, letterSpacing: 0.8, color: color),
    button: style(16, 20, FontWeight.w700, color: color),
  );

  @override
  AppTypography copyWith() => this;

  @override
  AppTypography lerp(ThemeExtension<AppTypography>? other, double t) {
    if (other is! AppTypography) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTypography(
      display: l(display, other.display),
      h1: l(h1, other.h1),
      h2: l(h2, other.h2),
      h3: l(h3, other.h3),
      title: l(title, other.title),
      body: l(body, other.body),
      bodyStrong: l(bodyStrong, other.bodyStrong),
      small: l(small, other.small),
      caption: l(caption, other.caption),
      overline: l(overline, other.overline),
      button: l(button, other.button),
    );
  }
}
