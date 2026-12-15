import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/exam_attempt.dart';
import '../../data/models/topic.dart';
import 'exam_controller.dart';

/// Figma E01: exam tab – format, remaining attempts, start, past attempts.
class ExamHubScreen extends ConsumerStatefulWidget {
  const ExamHubScreen({super.key});

  @override
  ConsumerState<ExamHubScreen> createState() => _ExamHubScreenState();
}

class _ExamHubScreenState extends ConsumerState<ExamHubScreen> {
  static const _collapsedCount = 3;
  bool _showAll = false;
  bool _opening = false;

  Future<void> _start(ExamHubData data) async {
    if (_opening) return;
    if (!data.needsPremium) {
      // The session re-checks the gate itself; the attempt is only consumed
      // when it is submitted. Its route is replaced by the results, so the
      // push future is not awaited.
      context.push(Routes.examSession);
      return;
    }
    setState(() => _opening = true);
    try {
      final unlocked = await context.push<bool>(Routes.paywall);
      if (!mounted) return;
      if (unlocked == true) ref.invalidate(examHubProvider);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hub = ref.watch(examHubProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: hub.when(
          skipLoadingOnRefresh: true,
          skipLoadingOnReload: true,
          loading: () => const LoadingView(),
          error: (_, _) =>
              MessageView.error(onRetry: () => ref.invalidate(examHubProvider)),
          data: (data) => RefreshIndicator(
            onRefresh: () => ref.refresh(examHubProvider.future),
            child: _body(context, data),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, ExamHubData data) {
    final c = context.colors;
    final t = context.text;
    final attempts = _showAll
        ? data.attempts
        : data.attempts.take(_collapsedCount).toList();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('exam.title'.tr(), style: t.h1),
        const SizedBox(height: 2),
        Text(
          'exam.hub.subtitle'.tr(),
          style: t.small.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: Space.x16),
        _FormatCard(data: data, onInvite: () => context.push(Routes.invite)),
        const SizedBox(height: Space.x16),
        AppButton(
          label: 'exam.hub.start'.tr(),
          icon: data.needsPremium ? Icons.lock_outline_rounded : null,
          loading: _opening,
          onPressed: () => _start(data),
        ),
        const SizedBox(height: Space.x24),
        SectionHeader(
          title: 'exam.hub.past'.tr(),
          actionLabel: data.attempts.length > _collapsedCount
              ? (_showAll ? 'exam.hub.show_less' : 'exam.hub.see_all').tr()
              : null,
          onAction: () => setState(() => _showAll = !_showAll),
        ),
        const SizedBox(height: Space.x12),
        if (data.attempts.isEmpty)
          AppCard(
            child: Row(
              children: [
                const IconTile(icon: Icons.assignment_outlined),
                const SizedBox(width: Space.x12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('exam.hub.empty_title'.tr(), style: t.bodyStrong),
                      Text(
                        'exam.hub.empty_message'.tr(),
                        style: t.small.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < attempts.length; i++) ...[
                  _AttemptRow(
                    attempt: attempts[i],
                    onTap: () =>
                        context.push(Routes.examResult(attempts[i].id)),
                  ),
                  if (i < attempts.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _FormatCard extends StatelessWidget {
  const _FormatCard({required this.data, required this.onInvite});

  final ExamHubData data;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    const onBrand = Colors.white;
    final String attemptsLabel;
    if (data.isPaid) {
      attemptsLabel = 'exam.hub.unlimited'.tr();
    } else {
      final left = data.attemptsLeft;
      attemptsLabel = left <= 0
          ? 'exam.hub.attempts_none'.tr()
          : left == 1
          ? 'exam.hub.attempts_one'.tr()
          : 'exam.hub.attempts_other'.tr(namedArgs: {'n': '$left'});
    }
    return Container(
      padding: const EdgeInsets.all(Space.x20),
      decoration: BoxDecoration(
        color: c.brandSurface,
        borderRadius: Radii.all(Radii.xl),
        boxShadow: Elevations.raised,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Fact(
                  icon: Icons.description_outlined,
                  value: '${ExamRules.questionCount}',
                  label: 'exam.hub.questions'.tr(),
                ),
              ),
              const SizedBox(width: Space.x8),
              Expanded(
                child: _Fact(
                  icon: Icons.schedule_rounded,
                  value: '${ExamRules.duration.inMinutes}',
                  label: 'exam.hub.minutes'.tr(),
                ),
              ),
              const SizedBox(width: Space.x8),
              Expanded(
                child: _Fact(
                  icon: Icons.track_changes_rounded,
                  value: '${ExamRules.passMark}/${ExamRules.questionCount}',
                  label: 'exam.hub.to_pass'.tr(),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x16),
          Text(
            'exam.hub.note'.tr(),
            style: t.small.copyWith(color: onBrand.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: Space.x16),
          Material(
            color: c.surface,
            borderRadius: Radii.all(Radii.md),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: data.isPaid ? null : onInvite,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.x12,
                    vertical: Space.x8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        data.isPaid
                            ? Icons.all_inclusive_rounded
                            : Icons.auto_awesome_rounded,
                        size: 18,
                        color: c.gold,
                      ),
                      const SizedBox(width: Space.x8),
                      Expanded(
                        child: Text(
                          attemptsLabel,
                          style: t.small.copyWith(color: c.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    const fg = Colors.white;
    return Container(
      padding: const EdgeInsets.all(Space.x12),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.12),
        borderRadius: Radii.all(Radii.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(height: Space.x8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: context.text.h2.copyWith(color: fg)),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.caption.copyWith(
              color: fg.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttemptRow extends StatelessWidget {
  const _AttemptRow({required this.attempt, required this.onTap});

  final ExamAttemptSummary attempt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final passed = attempt.passed;
    final percent = (attempt.ratio * 100).round();
    final date = MaterialLocalizations.of(
      context,
    ).formatShortMonthDay(attempt.finishedAt);
    final minutes = (attempt.duration.inSeconds / 60).ceil();
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              constraints: const BoxConstraints(minWidth: 64),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: passed ? c.successSoft : c.errorSoft,
                borderRadius: Radii.all(Radii.md),
              ),
              child: Text(
                '${attempt.score}/${attempt.total}',
                style: t.small.copyWith(
                  color: passed ? c.success : c.error,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: Space.x12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (passed ? 'exam.hub.passed' : 'exam.hub.failed').tr(
                      namedArgs: {'percent': '$percent'},
                    ),
                    style: t.bodyStrong,
                  ),
                  Text(
                    'exam.hub.meta'.tr(
                      namedArgs: {'date': date, 'minutes': '$minutes'},
                    ),
                    style: t.caption.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(
              context.isRtl
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
              color: c.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
