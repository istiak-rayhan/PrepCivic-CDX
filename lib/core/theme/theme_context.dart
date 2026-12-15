import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Short, typed access to design tokens: `context.colors.primary`,
/// `context.text.h1`.
extension ThemeContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  AppTypography get text => Theme.of(this).extension<AppTypography>()!;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  bool get isRtl => Directionality.of(this) == TextDirection.rtl;
}
