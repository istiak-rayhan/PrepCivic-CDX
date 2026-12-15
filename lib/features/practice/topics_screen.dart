import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/topic.dart';
import 'practice_providers.dart';

enum TopicFilter { all, inProgress, weak, mastered }

/// Figma H02 – Practice tab: overall mastery, filters and the theme grid.
class PracticeTopicsScreen extends ConsumerStatefulWidget {
  const PracticeTopicsScreen({super.key});

  @override
  ConsumerState<PracticeTopicsScreen> createState() =>
      _PracticeTopicsScreenState();
}

class _PracticeTopicsScreenState extends ConsumerState<PracticeTopicsScreen> {
  TopicFilter _filter = TopicFilter.all;
  bool _searching = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(String location) async {
    await context.push(location);
    // Progress may have changed while practising.
    if (mounted) ref.invalidate(practiceOverviewProvider);
  }

  bool _matches(Topic topic, PracticeOverview data) {
    final stat = data.statFor(topic);
    final mastery = stat?.mastery ?? 0;
    final passesFilter = switch (_filter) {
      TopicFilter.all => true,
      TopicFilter.inProgress =>
        (stat?.seen ?? 0) > 0 && mastery < masteredThreshold,
      TopicFilter.weak => (data.weakCounts[topic.id] ?? 0) > 0,
      TopicFilter.mastered =>
        (stat?.total ?? 0) > 0 && mastery >= masteredThreshold,
    };
    final query = _search.text.trim().toLowerCase();
    return passesFilter &&
        (query.isEmpty || topic.titleKey.tr().toLowerCase().contains(query));
  }

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(practiceOverviewProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: switch (overview) {
          AsyncData(:final value) => _content(value),
          AsyncError() => MessageView.error(
            onRetry: () => ref.invalidate(practiceOverviewProvider),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }

  Widget _content(PracticeOverview data) {
    final c = context.colors;
    final t = context.text;
    final topics = [
      for (final topic in Topic.all)
        if (_matches(topic, data)) topic,
    ];
    final mastered = data.snapshot.masteredQuestions;
    final total = data.totalQuestions;
    final percent = (data.snapshot.mastery * 100).round();

    return RefreshIndicator(
      onRefresh: () => ref.refresh(practiceOverviewProvider.future),
      child: ListView(
        key: const ValueKey('practice-topics-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('practice.topics.title'.tr(), style: t.h1),
                    Text(
                      'practice.topics.subtitle'.tr(
                        namedArgs: {'n': '$total', 't': '${Topic.all.length}'},
                      ),
                      style: t.small.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.x12),
              AppIconButton(
                icon: _searching ? Icons.close_rounded : Icons.search_rounded,
                tooltip: _searching
                    ? 'practice.topics.close_search'.tr()
                    : 'practice.topics.search'.tr(),
                onPressed: () => setState(() {
                  _searching = !_searching;
                  if (!_searching) _search.clear();
                }),
              ),
            ],
          ),
          if (_searching) ...[
            const SizedBox(height: Space.x12),
            TextField(
              controller: _search,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'practice.topics.search_hint'.tr(),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ],
          const SizedBox(height: Space.x16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('practice.topics.overall'.tr(), style: t.title),
                          Text(
                            'practice.topics.overall_detail'.tr(
                              namedArgs: {'m': '$mastered', 'n': '$total'},
                            ),
                            style: t.caption.copyWith(color: c.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.x8),
                    Text(
                      'common.percent'.tr(namedArgs: {'n': '$percent'}),
                      style: t.h2.copyWith(color: c.primary),
                    ),
                  ],
                ),
                const SizedBox(height: Space.x12),
                AppProgressBar(value: data.snapshot.mastery),
              ],
            ),
          ),
          const SizedBox(height: Space.x16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (f, key) in [
                  (TopicFilter.all, 'practice.topics.filter_all'),
                  (TopicFilter.inProgress, 'practice.topics.filter_progress'),
                  (TopicFilter.weak, 'practice.topics.filter_weak'),
                  (TopicFilter.mastered, 'practice.topics.filter_mastered'),
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: Space.x8),
                    child: AppChip(
                      label: key.tr(),
                      selected: _filter == f,
                      onTap: () => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.x16),
          if (topics.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.x24),
              child: Text(
                'practice.topics.empty_filter'.tr(),
                textAlign: TextAlign.center,
                style: t.body.copyWith(color: c.textSecondary),
              ),
            )
          else
            _TopicGrid(
              topics: topics,
              data: data,
              onOpen: (topic) => _open(Routes.topic(topic.slug)),
            ),
          const SizedBox(height: Space.x16),
          AppListGroup(
            children: [
              AppListRow(
                icon: Icons.bookmark_border_rounded,
                label: 'practice.topics.saved'.tr(),
                description: 'practice.topics.saved_count'.tr(
                  namedArgs: {'n': '${data.bookmarkCount}'},
                ),
                onTap: () => _open(Routes.saved),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Two-column grid whose rows size to their tallest card, so enlarged text
/// never overflows a fixed aspect ratio.
class _TopicGrid extends StatelessWidget {
  const _TopicGrid({
    required this.topics,
    required this.data,
    required this.onOpen,
  });

  final List<Topic> topics;
  final PracticeOverview data;
  final ValueChanged<Topic> onOpen;

  Widget _card(BuildContext context, Topic topic) {
    final (tint, soft) = topic.colors(context.colors);
    final stat = data.statFor(topic);
    final mastery = stat?.mastery ?? 0;
    return TopicCard(
      title: topic.titleKey.tr(),
      meta: 'common.questions_count'.tr(
        namedArgs: {'n': '${stat?.total ?? 0}'},
      ),
      masteryLabel: 'practice.topics.mastered_label'.tr(
        namedArgs: {'n': '${(mastery * 100).round()}'},
      ),
      mastery: mastery,
      icon: topic.icon,
      tint: tint,
      tintSoft: soft,
      onTap: () => onOpen(topic),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < topics.length; i += 2) {
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _card(context, topics[i])),
              const SizedBox(width: Space.x12),
              Expanded(
                child: i + 1 < topics.length
                    ? _card(context, topics[i + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          rows[i],
          if (i < rows.length - 1) const SizedBox(height: Space.x12),
        ],
      ],
    );
  }
}
