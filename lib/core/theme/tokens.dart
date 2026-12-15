import 'package:flutter/widgets.dart';

/// Spacing scale (4-pt grid) matching the Figma `space/*` variables.
abstract final class Space {
  static const double x4 = 4;
  static const double x8 = 8;
  static const double x12 = 12;
  static const double x16 = 16;
  static const double x20 = 20;
  static const double x24 = 24;
  static const double x32 = 32;
  static const double x40 = 40;

  /// Horizontal page padding used by every screen.
  static const page = EdgeInsets.symmetric(horizontal: x16);
}

/// Corner radii matching the Figma `radius/*` variables.
abstract final class Radii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 999;

  static BorderRadius all(double r) => BorderRadius.circular(r);
}

/// Shadows matching the Figma effect styles.
abstract final class Elevations {
  static const card = [
    BoxShadow(color: Color(0x0F0F1733), blurRadius: 16, offset: Offset(0, 4)),
  ];
  static const raised = [
    BoxShadow(
      color: Color(0x1F0F1733),
      blurRadius: 32,
      spreadRadius: -4,
      offset: Offset(0, 12),
    ),
  ];
}

/// Durations used for motion so animations feel consistent.
abstract final class Motion {
  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
}
