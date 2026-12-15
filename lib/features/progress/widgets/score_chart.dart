import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';
import '../../../data/models/exam_attempt.dart';
import '../../../data/models/topic.dart';
import '../progress_format.dart';

/// "Mock exam scores" card: bar chart of up to six recent attempts with the
/// pass-mark line, or an empty state.
class ScoreChartCard extends StatelessWidget {
  const ScoreChartCard({
    super.key,
    required this.attempts,
    required this.onTakeExam,
  });

  /// Most recent first.
  final List<ExamAttemptSummary> attempts;
  final VoidCallback onTakeExam;

  static const maxBars = 6;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final shown = attempts.take(maxBars).toList().reversed.toList();
    Widget? trend;
    if (attempts.length >= 2) {
      final diff = attempts[0].score - attempts[1].score;
      trend = AppBadge(
        'progress.trend_points'.tr(
          namedArgs: {'n': diff > 0 ? '+$diff' : '$diff'},
        ),
        tone: diff > 0
            ? BadgeTone.success
            : diff < 0
            ? BadgeTone.error
            : BadgeTone.primary,
      );
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('progress.chart_title'.tr(), style: t.h3),
              ),
              if (trend != null) trend,
            ],
          ),
          const SizedBox(height: Space.x16),
          if (shown.isEmpty)
            _EmptyChart(onTakeExam: onTakeExam)
          else
            ScoreBars(attempts: shown),
        ],
      ),
    );
  }
}

class _EmptyChart extends StatelessWidget {
  const _EmptyChart({required this.onTakeExam});

  final VoidCallback onTakeExam;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Center(
      child: Column(
        children: [
          const IconTile(icon: Icons.bar_chart_rounded, size: 56),
          const SizedBox(height: Space.x12),
          Text(
            'progress.empty_title'.tr(),
            textAlign: TextAlign.center,
            style: t.title,
          ),
          const SizedBox(height: Space.x4),
          Text(
            'progress.empty_message'.tr(
              namedArgs: {'n': '${ExamRules.questionCount}'},
            ),
            textAlign: TextAlign.center,
            style: t.small.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: Space.x16),
          AppButton(
            label: 'progress.empty_action'.tr(),
            icon: Icons.assignment_outlined,
            onPressed: onTakeExam,
          ),
        ],
      ),
    );
  }
}

/// Bars (oldest → newest) with score labels, a dashed pass line and dates.
class ScoreBars extends StatelessWidget {
  const ScoreBars({super.key, required this.attempts});

  /// Oldest first.
  final List<ExamAttemptSummary> attempts;

  static const _plotHeight = 120.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final scaler = MediaQuery.textScalerOf(context);
    // Room above the tallest bar for its score label.
    final labelHeight = scaler.scale(t.caption.fontSize!) *
            (t.caption.height ?? 1.3) +
        6;
    const passRatio = ExamRules.passMark / ExamRules.questionCount;
    const lineBottom = passRatio * _plotHeight;
    final semantics = 'progress.chart_semantics'.tr(
      namedArgs: {
        'count': '${attempts.length}',
        'scores': attempts.map(ProgressFormat.score).join(', '),
        'pass': '${ExamRules.passMark}',
      },
    );

    return Semantics(
      container: true,
      label: semantics,
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: _plotHeight + labelHeight,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final a in attempts)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  '${a.score}',
                                  maxLines: 1,
                                  style: t.caption.copyWith(
                                    color: c.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  height: math.max(4, a.ratio * _plotHeight),
                                  decoration: BoxDecoration(
                                    color: a.passed ? c.success : c.primary,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(Radii.sm),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: lineBottom,
                  child: SizedBox(
                    height: 1.5,
                    child: CustomPaint(painter: _DashPainter(c.error)),
                  ),
                ),
                PositionedDirectional(
                  start: 0,
                  bottom: lineBottom + 3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    color: c.surface.withValues(alpha: 0.85),
                    child: Text(
                      'progress.pass_line'.tr(
                        namedArgs: {'n': '${ExamRules.passMark}'},
                      ),
                      style: t.caption.copyWith(color: c.error),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: c.border),
          const SizedBox(height: Space.x8),
          Row(
            children: [
              for (final a in attempts)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      ProgressFormat.shortDate(context, a.finishedAt),
                      maxLines: 1,
                      style: t.caption.copyWith(color: c.textTertiary),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height;
    const dash = 5.0, gap = 4.0;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dash, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
