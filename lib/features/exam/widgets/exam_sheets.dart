import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';
import '../exam_controller.dart';
import '../exam_logic.dart';

/// What the learner chose in the question overview.
sealed class OverviewAction {
  const OverviewAction();
}

class JumpTo extends OverviewAction {
  const JumpTo(this.index);
  final int index;
}

class SubmitRequested extends OverviewAction {
  const SubmitRequested();
}

/// Figma E03: 7-column grid of every question with its status.
Future<OverviewAction?> showExamOverview(
  BuildContext context,
  ExamSessionState state,
) => showAppSheet<OverviewAction>(
  context,
  builder: (_) => _OverviewSheet(state: state),
);

class _OverviewSheet extends StatelessWidget {
  const _OverviewSheet({required this.state});

  final ExamSessionState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: Space.x8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Space.x8,
                  runSpacing: Space.x4,
                  children: [
                    Text('exam.overview.title'.tr(), style: t.h3),
                    Text(
                      'exam.overview.answered_count'.tr(
                        namedArgs: {
                          'n': '${state.answeredCount}',
                          'total': '${state.total}',
                        },
                      ),
                      style: t.small.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: Space.x12),
                Wrap(
                  spacing: Space.x16,
                  runSpacing: Space.x8,
                  children: [
                    _Legend(
                      fill: c.primary,
                      label: 'exam.overview.answered'.tr(),
                    ),
                    _Legend(
                      fill: c.warningSoft,
                      border: c.warning,
                      label: 'exam.overview.flagged'.tr(),
                    ),
                    _Legend(
                      fill: c.surface,
                      border: c.primary,
                      label: 'exam.overview.current'.tr(),
                    ),
                    _Legend(
                      fill: c.surfaceAlt,
                      label: 'exam.overview.unanswered'.tr(),
                    ),
                  ],
                ),
                const SizedBox(height: Space.x16),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: Space.x8,
                  crossAxisSpacing: Space.x8,
                  children: [
                    for (var i = 0; i < state.total; i++)
                      _Cell(
                        number: i + 1,
                        answered: state.answers[i] != null,
                        flagged: state.flagged.contains(i),
                        current: i == state.index,
                        onTap: () => Navigator.pop(context, JumpTo(i)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.x20),
        AppButton(
          label: 'exam.overview.submit'.tr(),
          onPressed: () => Navigator.pop(context, const SubmitRequested()),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.fill, required this.label, this.border});

  final Color fill;
  final Color? border;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: Radii.all(3),
          border: border == null ? null : Border.all(color: border!, width: 2),
        ),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: context.text.caption.copyWith(
          color: context.colors.textSecondary,
        ),
      ),
    ],
  );
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.number,
    required this.answered,
    required this.flagged,
    required this.current,
    required this.onTap,
  });

  final int number;
  final bool answered;
  final bool flagged;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color bg, Color fg, Color? border) = flagged
        ? (c.warningSoft, c.warning, c.warning)
        : current
        ? (c.surface, c.primary, c.primary)
        : answered
        ? (c.primary, c.onBrand, null)
        : (c.surfaceAlt, c.textTertiary, null);
    final status = [
      if (answered) 'exam.overview.answered'.tr(),
      if (flagged) 'exam.overview.flagged'.tr(),
      if (current) 'exam.overview.current'.tr(),
      if (!answered) 'exam.overview.unanswered'.tr(),
    ].join(', ');
    return Semantics(
      button: true,
      label:
          '${'exam.overview.question'.tr(namedArgs: {'n': '$number'})}, '
          '$status',
      excludeSemantics: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.all(Radii.md),
          side: border == null
              ? BorderSide.none
              : BorderSide(color: border, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$number',
                style: context.text.small.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum SubmitChoice { submit, reviewFlagged, keepGoing }

/// Figma E04: confirmation with answered / unanswered / flagged counts.
Future<SubmitChoice?> showSubmitSheet(
  BuildContext context,
  ExamSessionState state,
) {
  final c = context.colors;
  final unanswered = state.unansweredCount;
  final message = [
    'exam.submit.time_left'.tr(
      namedArgs: {'time': ExamCountdown.format(state.remaining)},
    ),
    if (unanswered > 0) 'exam.submit.unanswered_note'.tr(),
  ].join(' ');
  return showAppSheet<SubmitChoice>(
    context,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.only(top: Space.x8),
      child: SheetContent(
        icon: Icons.flag_outlined,
        iconColor: c.warning,
        iconBackground: c.warningSoft,
        title: 'exam.submit.title'.tr(),
        message: message,
        extra: Row(
          children: [
            Expanded(
              child: _Count(
                value: state.answeredCount,
                label: 'exam.submit.answered'.tr(),
                color: c.primary,
                background: c.primarySoft,
              ),
            ),
            const SizedBox(width: Space.x8),
            Expanded(
              child: _Count(
                value: unanswered,
                label: 'exam.submit.unanswered'.tr(),
                color: c.error,
                background: c.errorSoft,
              ),
            ),
            const SizedBox(width: Space.x8),
            Expanded(
              child: _Count(
                value: state.flaggedCount,
                label: 'exam.submit.flagged'.tr(),
                color: c.warning,
                background: c.warningSoft,
              ),
            ),
          ],
        ),
        actions: [
          AppButton(
            label: 'exam.submit.confirm'.tr(),
            onPressed: () => Navigator.pop(context, SubmitChoice.submit),
          ),
          if (state.flaggedCount > 0)
            AppButton.ghost(
              label: 'exam.submit.review_flagged'.tr(),
              onPressed: () =>
                  Navigator.pop(context, SubmitChoice.reviewFlagged),
            )
          else
            AppButton.ghost(
              label: 'exam.submit.keep_going'.tr(),
              onPressed: () => Navigator.pop(context, SubmitChoice.keepGoing),
            ),
        ],
      ),
    ),
  );
}

class _Count extends StatelessWidget {
  const _Count({
    required this.value,
    required this.label,
    required this.color,
    required this.background,
  });

  final int value;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
    decoration: BoxDecoration(
      color: background,
      borderRadius: Radii.all(Radii.md),
    ),
    child: Column(
      children: [
        Text('$value', style: context.text.h3.copyWith(color: color)),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.text.caption.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
      ],
    ),
  );
}
