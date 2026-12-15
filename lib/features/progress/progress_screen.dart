import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/widgets/ui.dart';
import '../../data/repositories/stats_repository.dart';
import '../home/home_controller.dart';
import '../home/widgets/refresh_on_visible.dart';
import 'progress_format.dart';
import 'widgets/exam_history.dart';
import 'widgets/mastery_card.dart';
import 'widgets/score_chart.dart';

/// Window used by the summary tiles ("Last 30 days").
const _windowDays = 30;

/// Progress tab (Figma P01).
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void reload() => ref.invalidate(learningSnapshotProvider);
    Future<void> refresh() async {
      try {
        ref.invalidate(learningSnapshotProvider);
        await ref.read(learningSnapshotProvider.future);
      } catch (_) {
        // The error state is rendered below.
      }
    }

    final snapshot = ref.watch(learningSnapshotProvider);
    final Widget body = switch (snapshot) {
      AsyncValue(:final value?) => RefreshIndicator(
        onRefresh: refresh,
        child: _ProgressContent(snapshot: value),
      ),
      AsyncValue(isLoading: true) => const LoadingView(),
      _ => MessageView.error(onRetry: reload),
    };
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshOnVisible(onVisible: reload, child: body),
      ),
    );
  }
}

class _ProgressContent extends StatelessWidget {
  const _ProgressContent({required this.snapshot});

  final LearningSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final attempts = ProgressFormat.newestFirst(snapshot.attempts);
    final recent = ProgressFormat.within(attempts, _windowDays);
    final average = recent.isEmpty
        ? null
        : recent.fold<double>(0, (a, e) => a + e.ratio) / recent.length;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('progress.title'.tr(), style: t.h1),
        Text(
          'progress.period'.tr(namedArgs: {'n': '$_windowDays'}),
          style: t.small.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: Space.x16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatTile(
                  icon: Icons.assignment_turned_in_outlined,
                  value: '${recent.length}',
                  label: 'progress.stat_exams'.tr(),
                ),
              ),
              const SizedBox(width: Space.x8),
              Expanded(
                child: StatTile(
                  icon: Icons.track_changes_rounded,
                  color: c.success,
                  value: average == null
                      ? '–'
                      : 'common.percent'.tr(
                          namedArgs: {
                            'n': '${LearningMath.percent(average)}',
                          },
                        ),
                  label: 'progress.stat_average'.tr(),
                ),
              ),
              const SizedBox(width: Space.x8),
              Expanded(
                child: StatTile(
                  icon: Icons.local_fire_department_rounded,
                  color: c.warning,
                  value: '${snapshot.streakDays}',
                  label: 'progress.stat_streak'.tr(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.x16),
        ScoreChartCard(
          attempts: attempts,
          onTakeExam: () => context.go(Routes.exam),
        ),
        const SizedBox(height: Space.x16),
        MasteryCard(
          snapshot: snapshot,
          onTopic: (topic) => context.push(Routes.topic(topic.slug)),
        ),
        if (attempts.isNotEmpty) ...[
          const SizedBox(height: Space.x24),
          SectionHeader(title: 'progress.history_title'.tr()),
          const SizedBox(height: Space.x12),
          AppListGroup(
            children: [
              for (final a in attempts)
                ExamHistoryRow(
                  attempt: a,
                  onTap: () => context.push(Routes.examResult(a.id)),
                ),
            ],
          ),
        ],
        const SizedBox(height: Space.x16),
        InfoBanner(
          title: 'progress.readiness_title'.tr(),
          message: 'progress.readiness_info'.tr(),
        ),
      ],
    );
  }
}
