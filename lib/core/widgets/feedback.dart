import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/theme_context.dart';
import '../theme/tokens.dart';

enum BadgeTone { primary, success, warning, error, premium }

/// Figma component "Badge" – small uppercase pill.
class AppBadge extends StatelessWidget {
  const AppBadge(this.label, {super.key, this.tone = BadgeTone.primary});

  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color bg, Color fg) = switch (tone) {
      BadgeTone.primary => (c.primarySoft, c.primary),
      BadgeTone.success => (c.successSoft, c.success),
      BadgeTone.warning => (c.warningSoft, c.warning),
      BadgeTone.error => (c.errorSoft, c.error),
      BadgeTone.premium => (c.goldSoft, c.gold),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.all(Radii.full)),
      child: Text(
        label.toUpperCase(),
        style: context.text.overline.copyWith(color: fg),
      ),
    );
  }
}

/// Figma component "Chip" – filter pill.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.primary : c.surface,
        shape: StadiumBorder(
          side: selected ? BorderSide.none : BorderSide(color: c.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: context.text.small.copyWith(
                color: selected ? c.onBrand : c.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma component "Progress Bar".
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.color,
    this.trackColor,
    this.height = 8,
  });

  final double value;
  final Color? color;
  final Color? trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Semantics(
      value: '${(v * 100).round()}%',
      child: ClipRRect(
        borderRadius: Radii.all(Radii.full),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: ColoredBox(color: trackColor ?? c.surfaceAlt),
              ),
              FractionallySizedBox(
                widthFactor: v,
                alignment: AlignmentDirectional.centerStart,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color ?? c.primary,
                    borderRadius: Radii.all(Radii.full),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Figma component "Score Ring" – donut progress with centred content.
class ScoreRing extends StatelessWidget {
  const ScoreRing({
    super.key,
    required this.value,
    this.size = 160,
    this.stroke = 14,
    this.color,
    this.trackColor,
    this.child,
  });

  final double value;
  final double size;
  final double stroke;
  final Color? color;
  final Color? trackColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: Motion.slow,
        curve: Curves.easeOutCubic,
        builder: (context, v, child) => CustomPaint(
          painter: _RingPainter(
            v,
            color ?? c.primary,
            trackColor ?? c.surfaceAlt,
            stroke,
          ),
          child: Center(child: child),
        ),
        child: child,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.track, this.stroke);
  final double value;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (value <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * value, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color || old.track != track;
}

/// Inline status banner (info / success / warning / error).
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.title,
    this.tone = BadgeTone.primary,
    this.icon,
  });

  final String message;
  final String? title;
  final BadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color bg, Color fg, IconData defIcon) = switch (tone) {
      BadgeTone.primary => (c.primarySoft, c.primary, Icons.info_outline),
      BadgeTone.success => (
        c.successSoft,
        c.success,
        Icons.check_circle_outline,
      ),
      BadgeTone.warning => (c.warningSoft, c.warning, Icons.info_outline),
      BadgeTone.error => (c.errorSoft, c.error, Icons.error_outline),
      BadgeTone.premium => (c.goldSoft, c.gold, Icons.workspace_premium),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.all(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? defIcon, size: 20, color: fg),
          const SizedBox(width: Space.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: context.text.bodyStrong.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                Text(
                  message,
                  style: context.text.small.copyWith(
                    color: title == null ? c.textPrimary : c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small numeric stat tile ("62 Mastered").
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.color,
    this.background,
    this.icon,
  });

  final String value;
  final String label;
  final Color? color;
  final Color? background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background ?? c.surface,
        borderRadius: Radii.all(Radii.lg),
        border: background == null ? Border.all(color: c.border) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: color ?? c.primary),
            const SizedBox(height: 6),
          ],
          Text(
            value,
            style: context.text.h3.copyWith(color: color ?? c.textPrimary),
          ),
          Text(
            label,
            style: context.text.caption.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
