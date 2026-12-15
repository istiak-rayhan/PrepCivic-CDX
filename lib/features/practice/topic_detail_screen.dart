import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/session.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/topic.dart';
import 'practice_providers.dart';
import 'practice_request.dart';

/// Figma H03 – one theme: progress hero and the practice modes.
class TopicDetailScreen extends ConsumerWidget {
  const TopicDetailScreen({super.key, required this.slug});
  final String slug;

  Future<void> _push(
    BuildContext context,
    WidgetRef ref,
    String location, {
    Object? extra,
  }) async {
    await context.push(location, extra: extra);
    ref.invalidate(practiceOverviewProvider);
  }

  void _start(BuildContext context, WidgetRef ref, PracticeMode mode) => _push(
    context,
    ref,
    Routes.practiceSession,
    extra: PracticeRequest(mode: mode, topicSlug: slug),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topic = Topic.bySlug(slug);
    if (topic == null) {
      return Scaffold(
        appBar: const AppTopBar(),
        body: MessageView(
          icon: Icons.search_off_rounded,
          title: 'practice.topic.not_found'.tr(),
        ),
      );
    }
    final overview = ref.watch(practiceOverviewProvider);
    final isPaid = ref.watch(sessionProvider.select((s) => s.tier.isPaid));

    return Scaffold(
      appBar: AppTopBar(
        title: topic.titleKey.tr(),
        action: AppIconButton(
          icon: Icons.bookmark_border_rounded,
          tooltip: 'practice.topic.saved_tooltip'.tr(),
          onPressed: () => _push(context, ref, Routes.saved),
        ),
      ),
      body: switch (overview) {
        AsyncData(:final value) => _Body(
          topic: topic,
          data: value,
          isPaid: isPaid,
          onMode: (mode) {
            final premium =
                mode == PracticeMode.weakSpots || mode == PracticeMode.unseen;
            if (premium && !isPaid) {
              context.push(Routes.paywall);
            } else if (mode == PracticeMode.saved) {
              _push(context, ref, Routes.saved);
            } else {
              _start(context, ref, mode);
            }
          },
        ),
        AsyncError() => MessageView.error(
          onRetry: () => ref.invalidate(practiceOverviewProvider),
        ),
        _ => const LoadingView(),
      },
      bottomNavigationBar: BottomActions(
        children: [
          AppButton(
            label: 'practice.topic.start'.tr(),
            onPressed: () => _start(context, ref, PracticeMode.quick),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.topic,
    required this.data,
    required this.isPaid,
    required this.onMode,
  });

  final Topic topic;
  final PracticeOverview data;
  final bool isPaid;
  final ValueChanged<PracticeMode> onMode;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final (tint, soft) = topic.colors(c);
    final stat = data.statFor(topic);
    final weak = data.weakCounts[topic.id] ?? 0;
    final premiumLabel = 'practice.topic.premium'.tr().toUpperCase();

    AppListRow mode(
      PracticeMode m,
      IconData icon,
      String label,
      String description, {
      bool premium = false,
    }) {
      final locked = premium && !isPaid;
      return AppListRow(
        icon: icon,
        label: label,
        description: description,
        trailing: locked ? ListRowTrailing.value : ListRowTrailing.chevron,
        value: locked ? premiumLabel : null,
        valueColor: locked ? c.gold : null,
        onTap: () => onMode(m),
      );
    }

    return PageBody(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(
                    icon: topic.icon,
                    size: 56,
                    color: tint,
                    background: soft,
                  ),
                  const SizedBox(width: Space.x16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'common.questions_count'.tr(
                            namedArgs: {'n': '${stat?.total ?? 0}'},
                          ),
                          style: t.title,
                        ),
                        Text(
                          topic.descriptionKey.tr(),
                          style: t.small.copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.x16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: StatTile(
                      value: '${stat?.mastered ?? 0}',
                      label: 'practice.topic.mastered'.tr(),
                      color: c.success,
                      background: c.successSoft,
                    ),
                  ),
                  const SizedBox(width: Space.x8),
                  Expanded(
                    child: StatTile(
                      value: '${stat?.learning ?? 0}',
                      label: 'practice.topic.learning'.tr(),
                      color: c.warning,
                      background: c.warningSoft,
                    ),
                  ),
                  const SizedBox(width: Space.x8),
                  Expanded(
                    child: StatTile(
                      value: '${stat?.unseen ?? 0}',
                      label: 'practice.topic.new'.tr(),
                      color: c.primary,
                      background: c.primarySoft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.x16),
              Semantics(
                label: 'practice.topic.success'.tr(
                  namedArgs: {'n': '${((stat?.mastery ?? 0) * 100).round()}'},
                ),
                child: AppProgressBar(
                  value: stat?.mastery ?? 0,
                  color: c.success,
                ),
              ),
            ],
          ),
        ),
        Text('practice.topic.choose_mode'.tr(), style: t.h3),
        AppListGroup(
          children: [
            mode(
              PracticeMode.quick,
              Icons.bolt_rounded,
              'practice.topic.quick'.tr(),
              'practice.topic.quick_desc'.tr(),
            ),
            mode(
              PracticeMode.weakSpots,
              Icons.track_changes_rounded,
              'practice.topic.weak'.tr(),
              'practice.topic.weak_desc'.tr(namedArgs: {'n': '$weak'}),
              premium: true,
            ),
            mode(
              PracticeMode.unseen,
              Icons.auto_awesome_outlined,
              'practice.topic.unseen'.tr(),
              'practice.topic.unseen_desc'.tr(),
              premium: true,
            ),
            mode(
              PracticeMode.saved,
              Icons.bookmark_border_rounded,
              'practice.topic.saved'.tr(),
              'practice.topic.saved_desc'.tr(
                namedArgs: {'n': '${data.bookmarkCount}'},
              ),
            ),
          ],
        ),
      ],
    );
  }
}
