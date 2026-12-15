import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/config.dart';
import '../../app/routes.dart';
import '../../app/session.dart';
import '../../app/settings.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/topic.dart';
import '../../data/repositories/stats_repository.dart';
import '../practice/practice_request.dart';
import 'home_controller.dart';
import 'widgets/home_header.dart';
import 'widgets/quick_actions.dart';
import 'widgets/readiness_card.dart';
import 'widgets/refresh_on_visible.dart';
import 'widgets/upsell_banner.dart';

/// Size of the full question bank advertised to free users.
const _bankSize = 854;

/// Home tab (Figma H01).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeSync());
  }

  /// Background cloud import for signed-in users; never blocks the UI.
  void _maybeSync() {
    if (!mounted) return;
    final uid = ref.read(sessionProvider).identity?.uid;
    if (uid != null) {
      unawaited(ref.read(cloudSyncProvider.notifier).syncOnce(uid));
    }
  }

  void _reload() => ref.invalidate(learningSnapshotProvider);

  Future<void> _refresh() async {
    try {
      ref.invalidate(learningSnapshotProvider);
      await ref.read(learningSnapshotProvider.future);
    } catch (_) {
      // The error state is rendered by build().
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      sessionProvider.select((s) => s.identity?.uid),
      (_, _) => _maybeSync(),
    );
    final snapshot = ref.watch(learningSnapshotProvider);
    final Widget body = switch (snapshot) {
      AsyncValue(:final value?) => RefreshIndicator(
        onRefresh: _refresh,
        child: _HomeContent(snapshot: value),
      ),
      AsyncValue(isLoading: true) => const LoadingView(),
      _ => MessageView.error(onRetry: _reload),
    };
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshOnVisible(onVisible: _reload, child: body),
      ),
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({required this.snapshot});

  final LearningSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final session = ref.watch(sessionProvider);
    final daysToExam = ref.watch(settingsProvider.select((s) => s.daysToExam));
    final weakCount = ref.watch(weakReviewCountProvider).value;
    final identity = session.isGuest ? null : session.identity;
    final isFree = !session.isPremium;
    final weakest = snapshot.weakestTopic;
    final ordered = LearningMath.byMastery(snapshot).take(2).toList();
    final target = LearningMath.percent(
      ExamRules.passMark / ExamRules.questionCount,
    );

    void openTopic(Topic topic) => context.push(Routes.topic(topic.slug));

    final reviewMeta = switch (weakCount) {
      null => 'home.review_meta'.tr(),
      0 => 'home.review_none'.tr(),
      final n => 'home.review_due'.tr(namedArgs: {'n': '$n'}),
    };

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        HomeHeader(
          initials: identity == null
              ? null
              : LearningMath.initials(identity.displayName, identity.email),
          firstName: LearningMath.firstName(identity?.displayName),
          daysToExam: daysToExam,
          streakDays: snapshot.streakDays,
          onSettings: () => context.push(Routes.settings),
        ),
        const SizedBox(height: Space.x20),
        ReadinessCard(
          readinessPercent: LearningMath.percent(snapshot.readiness),
          targetPercent: target,
          answeredToday: snapshot.answeredToday,
          dailyGoal: AppConfig.dailyGoal,
          onContinue: weakest == null
              ? () => context.go(Routes.practice)
              : () => openTopic(weakest.topic),
        ),
        const SizedBox(height: Space.x16),
        EqualHeightPair(
          start: QuickActionCard(
            icon: Icons.assignment_turned_in_outlined,
            tint: c.primary,
            tintSoft: c.primarySoft,
            badge: isFree
                ? 'home.mock_badge_free'.tr(
                    namedArgs: {'n': '${ExamRules.freeMockExams}'},
                  )
                : 'home.mock_badge_unlimited'.tr(),
            badgeTone: isFree ? BadgeTone.success : BadgeTone.primary,
            title: 'home.mock_title'.tr(),
            meta: 'home.mock_meta'.tr(
              namedArgs: {
                'n': '${ExamRules.questionCount}',
                'm': '${ExamRules.duration.inMinutes}',
              },
            ),
            onTap: () => context.go(Routes.exam),
          ),
          end: QuickActionCard(
            icon: Icons.autorenew_rounded,
            tint: c.gold,
            tintSoft: c.goldSoft,
            badge: isFree ? 'common.premium'.tr() : null,
            badgeTone: BadgeTone.premium,
            title: 'home.review_title'.tr(),
            meta: reviewMeta,
            onTap: () {
              if (isFree) {
                context.push(Routes.paywall);
              } else if (weakest == null) {
                context.go(Routes.practice);
              } else {
                context.push(
                  Routes.practiceSession,
                  extra: PracticeRequest(
                    mode: PracticeMode.weakSpots,
                    topicSlug: weakest.topic.slug,
                  ),
                );
              }
            },
          ),
        ),
        const SizedBox(height: Space.x24),
        SectionHeader(
          title: 'home.continue_title'.tr(),
          actionLabel: 'common.see_all'.tr(),
          onAction: () => context.go(Routes.practice),
        ),
        const SizedBox(height: Space.x12),
        if (ordered.length == 2)
          EqualHeightPair(
            start: _topicCard(context, ordered[0], openTopic),
            end: _topicCard(context, ordered[1], openTopic),
          )
        else
          for (final s in ordered) _topicCard(context, s, openTopic),
        if (isFree) ...[
          const SizedBox(height: Space.x16),
          UpsellBanner(
            questionCount: _bankSize,
            onTap: () => context.push(Routes.paywall),
          ),
        ],
      ],
    );
  }

  Widget _topicCard(
    BuildContext context,
    TopicStat stat,
    void Function(Topic) open,
  ) {
    final (tint, soft) = stat.topic.colors(context.colors);
    return TopicCard(
      title: stat.topic.titleKey.tr(),
      meta: 'common.questions_count'.tr(namedArgs: {'n': '${stat.total}'}),
      masteryLabel: 'home.mastered_pct'.tr(
        namedArgs: {'n': '${LearningMath.percent(stat.mastery)}'},
      ),
      mastery: stat.mastery,
      icon: stat.topic.icon,
      tint: tint,
      tintSoft: soft,
      onTap: () => open(stat.topic),
    );
  }
}
