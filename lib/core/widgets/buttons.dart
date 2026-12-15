import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme_context.dart';
import '../theme/tokens.dart';

enum AppButtonVariant { primary, secondary, outline, ghost, premium, danger }

/// Figma component "Button". 56 px tall, radius 16, full width by default.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.outline({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : variant = AppButtonVariant.outline;

  const AppButton.ghost({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : variant = AppButtonVariant.ghost;

  const AppButton.premium({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : variant = AppButtonVariant.premium;

  const AppButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : variant = AppButtonVariant.danger;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null && !loading;
    final (Color bg, Color fg, Color? border) = switch (variant) {
      AppButtonVariant.primary => (c.primary, c.onBrand, null),
      AppButtonVariant.secondary => (c.primarySoft, c.primary, null),
      AppButtonVariant.outline => (c.surface, c.textPrimary, c.borderStrong),
      AppButtonVariant.ghost => (Colors.transparent, c.primary, null),
      AppButtonVariant.premium => (c.gold, Colors.white, null),
      AppButtonVariant.danger => (c.error, Colors.white, null),
    };
    final effectiveBg = enabled || variant == AppButtonVariant.ghost
        ? bg
        : c.surfaceAlt;
    final effectiveFg = enabled ? fg : c.textTertiary;

    final child = loading
        ? SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: effectiveFg),
                const SizedBox(width: Space.x8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.button.copyWith(color: effectiveFg),
                ),
              ),
            ],
          );

    final button = Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: effectiveBg,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.all(Radii.lg),
          side: border == null
              ? BorderSide.none
              : BorderSide(color: border, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  onPressed!();
                }
              : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.x24,
                vertical: Space.x12,
              ),
              child: Center(widthFactor: 1, child: child),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

enum IconButtonTone { surface, soft, ghost, onBrand }

/// Figma component "Icon Button". 44 px square, radius 14.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.tone = IconButtonTone.surface,
    this.size = 44,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final IconButtonTone tone;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color bg, Color fg, Color? border) = switch (tone) {
      IconButtonTone.surface => (c.surface, c.textPrimary, c.border),
      IconButtonTone.soft => (c.primarySoft, c.primary, null),
      IconButtonTone.ghost => (Colors.transparent, c.textPrimary, null),
      IconButtonTone.onBrand => (
        Colors.white.withValues(alpha: 0.16),
        Colors.white,
        null,
      ),
    };
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.all(14),
          side: border == null ? BorderSide.none : BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, size: size * 0.5, color: color ?? fg),
          ),
        ),
      ),
    );
  }
}

enum SocialProvider { apple, google }

/// Figma component "Social Button" (Sign in with Apple / Google).
class SocialButton extends StatelessWidget {
  const SocialButton({
    super.key,
    required this.provider,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final SocialProvider provider;
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final apple = provider == SocialProvider.apple;
    final bg = apple ? c.textPrimary : c.surface;
    final fg = apple ? c.canvas : c.textPrimary;
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.all(Radii.lg),
          side: apple
              ? BorderSide.none
              : BorderSide(color: c.borderStrong, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: loading ? null : onPressed,
          child: SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading)
                  SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  )
                else
                  Icon(
                    apple ? Icons.apple : Icons.g_mobiledata_rounded,
                    color: fg,
                    size: apple ? 22 : 30,
                  ),
                const SizedBox(width: Space.x8),
                Text(label, style: context.text.button.copyWith(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Inline text action ("Forgot password?", "Log in").
class LinkText extends StatelessWidget {
  const LinkText(this.label, {super.key, required this.onTap, this.style});

  final String label;
  final VoidCallback? onTap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: Radii.all(Radii.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Text(
          label,
          style:
              style ??
              context.text.small.copyWith(
                color: context.colors.primary,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}
