import 'package:flutter/material.dart';

import '../theme/theme_context.dart';
import '../theme/tokens.dart';
import 'feedback.dart';
import 'layout.dart';

/// Figma component "Topic Card" – practice theme tile for a 2-column grid.
class TopicCard extends StatelessWidget {
  const TopicCard({
    super.key,
    required this.title,
    required this.meta,
    required this.masteryLabel,
    required this.mastery,
    required this.icon,
    required this.tint,
    required this.tintSoft,
    this.locked = false,
    this.onTap,
  });

  final String title;
  final String meta;
  final String masteryLabel;
  final double mastery;
  final IconData icon;
  final Color tint;
  final Color tintSoft;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: icon, color: tint, background: tintSoft),
              const Spacer(),
              if (locked)
                Icon(Icons.lock_outline_rounded, size: 18, color: c.textTertiary),
            ],
          ),
          const SizedBox(height: Space.x12),
          Text(title, maxLines: 2, style: t.title),
          const SizedBox(height: 2),
          Text(meta, style: t.caption.copyWith(color: c.textSecondary)),
          const SizedBox(height: Space.x12),
          AppProgressBar(value: mastery, color: tint),
          const SizedBox(height: 6),
          Text(masteryLabel, style: t.caption.copyWith(color: tint)),
        ],
      ),
    );
  }
}
