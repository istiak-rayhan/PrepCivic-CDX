import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/routes.dart';
import '../../app/session.dart';
import '../../core/widgets/ui.dart';
import 'exam_controller.dart';

/// Figma E05: score ring, pass / not-yet verdict and score by theme.
class ExamResultScreen extends ConsumerWidget {
  const ExamResultScreen({super.key, required this.attemptId});
  final int attemptId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(examReportProvider(attemptId));
    return Scaffold(
      body: SafeArea(
        child: report.when(
          loading: () => const LoadingView(),
          error: (_, _) => MessageView.error(
            onRetry: () => ref.invalidate(examReportProvider(attemptId)),
          ),
          data: (report) => report == null
              ? MessageView(
                  icon: Icons.search_off_rounded,
                  title: 'exam.result.not_found'.tr(),
                  actionLabel: 'exam.result.close'.tr(),
                  onAction: () => context.go(Routes.exam),
                )
              : _ResultBody(report: report),
        ),
      ),
    );
  }
}

class _ResultBody extends ConsumerWidget {
  const _ResultBody({required this.report});

  final ExamReport report;

  void _share(BuildContext context) {
    final a = report.attempt;
    final box = context.findRenderObject() as RenderBox?;
    SharePlus.instance.share(
      ShareParams(
        text: 'exam.result.share_message'.tr(
          namedArgs: {'score': '${a.score}', 'total': '${a.total}'},
        ),
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final a = report.attempt;
    final passed = a.passed;
    final tone = passed ? c.success : c.error;
    final percent = (a.ratio * 100).round();
    final minutes = (a.duration.inSeconds / 60).ceil();
    final name = ref
        .watch(sessionProvider.select((s) => s.identity?.displayName))
        ?.trim()
        .split(RegExp(r'\s+'))
        .first;
    final title = passed
        ? (name == null || name.isEmpty
              ? 'exam.result.passed_title'.tr()
              : 'exam.result.passed_title_named'.tr(namedArgs: {'name': name}))
        : 'exam.result.failed_title'.tr();
    final total = '${a.total}';
    final themes = report.themes;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            children: [
              AppCard(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  children: [
                    Row(
                      children: [
                        AppIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'exam.result.close'.tr(),
                          onPressed: () => context.go(Routes.exam),
                        ),
                        const Spacer(),
                        Builder(
                          builder: (context) => AppIconButton(
                            icon: Icons.share_outlined,
                            tooltip: 'exam.result.share'.tr(),
                            onPressed: () => _share(context),
                          ),
                        ),
                      ],
                    ),
                    ScoreRing(
                      value: a.ratio,
                      color: tone,
                      size: 140,
                      stroke: 12,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('${a.score}/$total', style: t.h1),
                          ),
                          Text(
                            'common.percent'.tr(namedArgs: {'n': '$percent'}),
                            style: t.caption.copyWith(color: c.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Space.x12),
                    AppBadge(
                      (passed ? 'exam.result.passed' : 'exam.result.failed')
                          .tr(),
                      tone: passed ? BadgeTone.success : BadgeTone.error,
                    ),
                    const SizedBox(height: Space.x8),
                    Text(title, textAlign: TextAlign.center, style: t.h1),
                    const SizedBox(height: Space.x8),
                    Text(
                      [
                        'exam.result.summary'.tr(
                          namedArgs: {
                            'score': '${a.score}',
                            'total': total,
                            'minutes': '$minutes',
                          },
                        ),
                        (passed
                                ? 'exam.result.pass_mark_passed'
                                : 'exam.result.pass_mark_failed')
                            .tr(
                              namedArgs: {
                                'mark': '${a.passMark}',
                                'total': total,
                              },
                            ),
                      ].join(' '),
                      textAlign: TextAlign.center,
                      style: t.body.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              if (themes.isNotEmpty) ...[
                const SizedBox(height: Space.x12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('exam.result.by_theme'.tr(), style: t.title),
                      for (final s in themes) ...[
                        const SizedBox(height: Space.x12),
                        _ThemeRow(score: s),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        BottomActions(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final home = AppButton.outline(
                  label: 'exam.result.home'.tr(),
                  onPressed: () => context.go(Routes.home),
                );
                final review = AppButton(
                  label: 'exam.result.review'.tr(),
                  onPressed: () => context.push(Routes.examReview(a.id)),
                );
                // Stack the buttons on narrow phones so labels stay whole.
                if (constraints.maxWidth < 340) {
                  return Column(
                    children: [review, const SizedBox(height: 8), home],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: home),
                    const SizedBox(width: Space.x8),
                    Expanded(child: review),
                  ],
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({required this.score});

  final ThemeScore score;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final perfect = score.total > 0 && score.correct == score.total;
    final label = score.topic?.titleKey.tr() ?? 'exam.other_theme'.tr();
    return Semantics(
      label: '$label ${score.correct}/${score.total}',
      excludeSemantics: true,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: t.small)),
              const SizedBox(width: Space.x8),
              Text(
                '${score.correct}/${score.total}',
                style: t.small.copyWith(color: c.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AppProgressBar(
            value: score.ratio,
            color: perfect ? c.success : c.primary,
          ),
        ],
      ),
    );
  }
}
