import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/exam_attempt.dart';
import '../../data/models/topic.dart';
import 'exam_controller.dart';

enum _Filter { all, wrong, flagged, unanswered }

/// Figma E06: every answer of an attempt, filterable.
class ExamReviewScreen extends ConsumerStatefulWidget {
  const ExamReviewScreen({super.key, required this.attemptId});
  final int attemptId;

  @override
  ConsumerState<ExamReviewScreen> createState() => _ExamReviewScreenState();
}

class _ExamReviewScreenState extends ConsumerState<ExamReviewScreen> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(examReportProvider(widget.attemptId));
    return Scaffold(
      appBar: AppTopBar(title: 'exam.review.title'.tr()),
      body: report.when(
        loading: () => const LoadingView(),
        error: (_, _) => MessageView.error(
          onRetry: () => ref.invalidate(examReportProvider(widget.attemptId)),
        ),
        data: (report) => report == null
            ? MessageView(
                icon: Icons.search_off_rounded,
                title: 'exam.result.not_found'.tr(),
              )
            : _body(context, report),
      ),
    );
  }

  Widget _body(BuildContext context, ExamReport report) {
    final lists = {
      _Filter.all: report.answers,
      _Filter.wrong: report.wrong.toList(),
      _Filter.flagged: report.flagged.toList(),
      _Filter.unanswered: report.unanswered.toList(),
    };
    final labels = {
      _Filter.all: 'exam.review.all',
      _Filter.wrong: 'exam.review.wrong',
      _Filter.flagged: 'exam.review.flagged',
      _Filter.unanswered: 'exam.review.unanswered',
    };
    final shown = lists[_filter]!;
    final c = context.colors;

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              for (final f in _Filter.values) ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: AppChip(
                      label: labels[f]!.tr(
                        namedArgs: {'n': '${lists[f]!.length}'},
                      ),
                      selected: _filter == f,
                      onTap: () => setState(() => _filter = f),
                    ),
                  ),
                ),
                if (f != _Filter.values.last) const SizedBox(width: Space.x8),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.x32),
                  child: Text(
                    'exam.review.empty'.tr(),
                    textAlign: TextAlign.center,
                    style: context.text.body.copyWith(color: c.textSecondary),
                  ),
                ),
              for (final a in shown) ...[
                _AnswerCard(answer: a),
                const SizedBox(height: Space.x12),
              ],
              const SizedBox(height: Space.x4),
              AppButton.secondary(
                label: 'exam.review.practise'.tr(),
                icon: Icons.menu_book_rounded,
                onPressed: () => context.go(Routes.practice),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.answer});

  final ExamAnswerRecord answer;

  String _option(int? i) =>
      i != null && i >= 0 && i < answer.options.length ? answer.options[i] : '';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final topic = Topic.byExamModule(answer.module);
    final theme = topic?.titleKey.tr() ?? 'exam.other_theme'.tr();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'exam.review.label'
                      .tr(
                        namedArgs: {
                          'n': '${answer.position + 1}',
                          'theme': theme,
                        },
                      )
                      .toUpperCase(),
                  style: t.overline.copyWith(color: c.textTertiary),
                ),
              ),
              if (answer.flagged)
                Tooltip(
                  message: 'exam.review.flagged_hint'.tr(),
                  child: Icon(Icons.flag_rounded, size: 18, color: c.warning),
                ),
            ],
          ),
          const SizedBox(height: Space.x8),
          Text(
            answer.question,
            textDirection: TextDirection.ltr,
            style: t.title,
          ),
          const SizedBox(height: Space.x12),
          if (!answer.isAnswered)
            _AnswerLine(
              icon: Icons.remove_rounded,
              label: 'exam.review.not_answered'.tr(),
              value: '',
              color: c.textSecondary,
              background: c.surfaceAlt,
            )
          else if (!answer.isCorrect)
            _AnswerLine(
              icon: Icons.close_rounded,
              label: 'exam.review.your_answer'.tr(),
              value: _option(answer.selectedIndex),
              color: c.error,
              background: c.errorSoft,
            ),
          const SizedBox(height: Space.x8),
          _AnswerLine(
            icon: Icons.check_rounded,
            label: answer.isCorrect
                ? 'exam.review.your_answer'.tr()
                : 'exam.review.correct_answer'.tr(),
            value: _option(answer.correctIndex),
            color: c.success,
            background: c.successSoft,
          ),
        ],
      ),
    );
  }
}

class _AnswerLine extends StatelessWidget {
  const _AnswerLine({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: Radii.all(Radii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: Space.x8),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: Space.x8,
              children: [
                Text(label, style: t.small.copyWith(color: c.textSecondary)),
                if (value.isNotEmpty)
                  Text(
                    value,
                    textDirection: TextDirection.ltr,
                    style: t.small.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w700,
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
