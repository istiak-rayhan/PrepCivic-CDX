import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';
import '../practice_session_controller.dart';

/// Figma H06 – end-of-set summary inside the practice session route.
class PracticeSummaryView extends StatelessWidget {
  const PracticeSummaryView({
    super.key,
    required this.state,
    required this.topicTitle,
    required this.lockedMore,
    required this.onClose,
    required this.onMore,
    required this.onReview,
    required this.onBack,
  });

  final PracticeSessionState state;
  final String topicTitle;

  /// Free plan: "Practise 10 more" opens the upsell instead of loading.
  final bool lockedMore;
  final VoidCallback onClose;
  final VoidCallback onMore;
  final ValueChanged<int> onReview;
  final VoidCallback onBack;

  static String formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final score = state.score;
    final total = state.total;
    final ratio = total == 0 ? 0.0 : score / total;
    final percent = (ratio * 100).round();
    final (Color ringColor, String titleKey) = switch (ratio) {
      >= 0.9 => (c.success, 'practice.summary.title_excellent'),
      >= 0.7 => (c.success, 'practice.summary.title_great'),
      >= 0.5 => (c.warning, 'practice.summary.title_good'),
      _ => (c.error, 'practice.summary.title_keep'),
    };
    final mistakes = state.mistakes;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AppIconButton(
                icon: Icons.close_rounded,
                tooltip: 'practice.summary.close'.tr(),
                onPressed: onClose,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              key: const ValueKey('practice-summary-scroll'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                Center(
                  child: ScoreRing(
                    value: ratio,
                    color: ringColor,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'practice.summary.score'.tr(
                                namedArgs: {
                                  'score': '$score',
                                  'total': '$total',
                                },
                              ),
                              style: t.h1,
                            ),
                            Text(
                              'practice.summary.percent_correct'.tr(
                                namedArgs: {'n': '$percent'},
                              ),
                              style: t.small.copyWith(color: c.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.x20),
                Text(titleKey.tr(), textAlign: TextAlign.center, style: t.h2),
                const SizedBox(height: Space.x8),
                Text(
                  'practice.summary.message'.tr(
                    namedArgs: {
                      'score': '$score',
                      'total': '$total',
                      'topic': topicTitle,
                    },
                  ),
                  textAlign: TextAlign.center,
                  style: t.body.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: Space.x20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: StatTile(
                        value: '$score',
                        label: 'practice.summary.correct'.tr(),
                        color: c.success,
                      ),
                    ),
                    const SizedBox(width: Space.x8),
                    Expanded(
                      child: StatTile(
                        value: '${mistakes.length}',
                        label: 'practice.summary.wrong'.tr(),
                        color: c.error,
                      ),
                    ),
                    const SizedBox(width: Space.x8),
                    Expanded(
                      child: StatTile(
                        value: formatDuration(state.elapsed),
                        label: 'practice.summary.time'.tr(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.x16),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: Space.x12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.x16,
                          vertical: Space.x4,
                        ),
                        child: Text(
                          'practice.summary.mistakes'.tr(),
                          style: t.title,
                        ),
                      ),
                      if (mistakes.isEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                          child: Text(
                            'practice.summary.no_mistakes'.tr(),
                            style: t.small.copyWith(color: c.textSecondary),
                          ),
                        ),
                      for (final i in mistakes)
                        _MistakeRow(
                          text: state.questions[i].french,
                          onTap: () => onReview(i),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.x20),
                if (lockedMore)
                  AppButton.premium(
                    label: 'practice.summary.more'.tr(),
                    icon: Icons.workspace_premium_outlined,
                    onPressed: onMore,
                  )
                else
                  AppButton(
                    label: 'practice.summary.more'.tr(),
                    onPressed: onMore,
                  ),
                const SizedBox(height: Space.x8),
                AppButton.outline(
                  label: 'practice.summary.review'.tr(),
                  icon: Icons.history_rounded,
                  onPressed: () => onReview(0),
                ),
                const SizedBox(height: Space.x8),
                AppButton.ghost(
                  label: 'practice.summary.back'.tr(),
                  onPressed: onBack,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MistakeRow extends StatelessWidget {
  const _MistakeRow({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              IconTile(
                icon: Icons.close_rounded,
                size: 28,
                color: c.error,
                background: c.errorSoft,
              ),
              const SizedBox(width: Space.x12),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: context.text.small.copyWith(color: c.textPrimary),
                ),
              ),
              Icon(
                context.isRtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 20,
                color: c.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
