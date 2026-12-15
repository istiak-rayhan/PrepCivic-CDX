import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';

/// One quick-action tile (Mock exam, Smart review).
class QuickActionCard extends StatelessWidget {
  const QuickActionCard({
    super.key,
    required this.icon,
    required this.tint,
    required this.tintSoft,
    this.badge,
    this.badgeTone = BadgeTone.primary,
    required this.title,
    required this.meta,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final Color tintSoft;
  final String? badge;
  final BadgeTone badgeTone;
  final String title;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Semantics(
      button: true,
      child: AppCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wrap lets the badge drop below the icon on narrow screens.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Space.x8,
              runSpacing: Space.x8,
              children: [
                IconTile(icon: icon, color: tint, background: tintSoft),
                if (badge != null) AppBadge(badge!, tone: badgeTone),
              ],
            ),
            const SizedBox(height: Space.x12),
            Text(title, style: t.title),
            const SizedBox(height: 2),
            Text(meta, style: t.caption.copyWith(color: c.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Two children side by side with equal heights.
class EqualHeightPair extends StatelessWidget {
  const EqualHeightPair({super.key, required this.start, required this.end});

  final Widget start;
  final Widget end;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: start),
        const SizedBox(width: Space.x12),
        Expanded(child: end),
      ],
    ),
  );
}
