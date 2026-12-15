import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';
import '../../../data/models/topic.dart';
import '../../../data/repositories/stats_repository.dart';
import '../../home/home_controller.dart';

/// "Mastery by theme": overall mastery and one bar per topic.
class MasteryCard extends StatelessWidget {
  const MasteryCard({
    super.key,
    required this.snapshot,
    required this.onTopic,
  });

  final LearningSnapshot snapshot;
  final ValueChanged<Topic> onTopic;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('progress.mastery_title'.tr(), style: t.h3),
              ),
              Text(
                'common.percent'.tr(
                  namedArgs: {'n': '${LearningMath.percent(snapshot.mastery)}'},
                ),
                style: t.h3.copyWith(color: c.primary),
              ),
            ],
          ),
          const SizedBox(height: Space.x8),
          for (final stat in snapshot.topics)
            _TopicRow(stat: stat, onTap: () => onTopic(stat.topic)),
        ],
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.stat, required this.onTap});

  final TopicStat stat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final pct = 'common.percent'.tr(
      namedArgs: {'n': '${LearningMath.percent(stat.mastery)}'},
    );
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.all(Radii.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.x8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(stat.topic.titleKey.tr(), style: t.body),
                    ),
                    const SizedBox(width: Space.x8),
                    Text(pct, style: t.small.copyWith(color: c.textSecondary)),
                  ],
                ),
                const SizedBox(height: 6),
                AppProgressBar(value: stat.mastery, color: c.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
