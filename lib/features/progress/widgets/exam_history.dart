import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';
import '../../../data/models/exam_attempt.dart';
import '../progress_format.dart';

/// One finished mock exam in the history list.
class ExamHistoryRow extends StatelessWidget {
  const ExamHistoryRow({super.key, required this.attempt, required this.onTap});

  final ExamAttemptSummary attempt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final passed = attempt.passed;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              IconTile(
                icon: passed
                    ? Icons.verified_outlined
                    : Icons.assignment_outlined,
                size: 40,
                color: passed ? c.success : c.primary,
                background: passed ? c.successSoft : c.primarySoft,
              ),
              const SizedBox(width: Space.x12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ProgressFormat.score(attempt), style: t.bodyStrong),
                    Text(
                      '${ProgressFormat.longDate(context, attempt.finishedAt)}'
                      ' · ${ProgressFormat.duration(attempt.duration)}',
                      style: t.small.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.x8),
              AppBadge(
                passed ? 'progress.passed'.tr() : 'progress.not_yet'.tr(),
                tone: passed ? BadgeTone.success : BadgeTone.warning,
              ),
              const SizedBox(width: Space.x4),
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
