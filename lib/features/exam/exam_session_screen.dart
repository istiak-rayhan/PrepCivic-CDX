import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/topic.dart';
import 'exam_controller.dart';
import 'exam_logic.dart';
import 'widgets/exam_sheets.dart';

/// Figma E02–E04: the timed 40-question mock exam. Answers stay hidden
/// until the exam is submitted.
class ExamSessionScreen extends ConsumerStatefulWidget {
  const ExamSessionScreen({super.key});

  @override
  ConsumerState<ExamSessionScreen> createState() => _ExamSessionScreenState();
}

class _ExamSessionScreenState extends ConsumerState<ExamSessionScreen> {
  Timer? _ticker;
  late final AppLifecycleListener _lifecycle;
  final _scroll = ScrollController();

  ExamSessionController get _controller =>
      ref.read(examSessionProvider.notifier);

  @override
  void initState() {
    super.initState();
    // The countdown is derived from the start time, so a resume simply
    // recomputes it (and auto-submits if time ran out in the background).
    _lifecycle = AppLifecycleListener(onResume: () => _controller.tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _lifecycle.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _syncTicker(ExamStatus status) {
    if (status == ExamStatus.ready) {
      _ticker ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => _controller.tick(),
      );
    } else if (status != ExamStatus.submitting) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _closeSheets() {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route is! PopupRoute);
  }

  Future<void> _confirmLeave() async {
    final leave = await confirmSheet(
      context,
      icon: Icons.logout_rounded,
      title: 'exam.session.leave_title'.tr(),
      message: 'exam.session.leave_message'.tr(),
      confirmLabel: 'exam.session.leave'.tr(),
      cancelLabel: 'exam.session.keep_going'.tr(),
      destructive: true,
    );
    if (!leave || !mounted) return;
    if (ref.read(examSessionProvider).status != ExamStatus.ready) return;
    _ticker?.cancel();
    Navigator.of(context).pop();
  }

  Future<void> _openOverview() async {
    final action = await showExamOverview(
      context,
      ref.read(examSessionProvider),
    );
    if (!mounted) return;
    switch (action) {
      case JumpTo(:final index):
        _go(index);
      case SubmitRequested():
        await _openSubmit();
      case null:
        break;
    }
  }

  Future<void> _openSubmit() async {
    final state = ref.read(examSessionProvider);
    if (state.status != ExamStatus.ready) return;
    final choice = await showSubmitSheet(context, state);
    if (!mounted) return;
    switch (choice) {
      case SubmitChoice.submit:
        await _controller.submit();
      case SubmitChoice.reviewFlagged:
        final flagged = ref.read(examSessionProvider).flagged.toList()..sort();
        if (flagged.isNotEmpty) _go(flagged.first);
      case SubmitChoice.keepGoing || null:
        break;
    }
  }

  void _go(int index) {
    _controller.goTo(index);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _unlock() async {
    final unlocked = await context.push<bool>(Routes.paywall);
    if (mounted && unlocked == true) await _controller.load();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(examSessionProvider, (previous, next) {
      _syncTicker(next.status);
      if (next.saveFailed && previous?.saveFailed != true) {
        showToast(context, 'exam.session.save_error'.tr(), error: true);
      }
      if (next.status == ExamStatus.submitted &&
          previous?.status != ExamStatus.submitted &&
          next.attemptId != null) {
        _ticker?.cancel();
        _closeSheets();
        context.pushReplacement(Routes.examResult(next.attemptId!));
      }
    });
    final state = ref.watch(examSessionProvider);
    _syncTicker(state.status);

    return PopScope(
      canPop: !state.inProgress,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && state.status == ExamStatus.ready) _confirmLeave();
      },
      child: Scaffold(
        body: switch (state.status) {
          ExamStatus.loading => SafeArea(
            child: LoadingView(message: 'exam.session.loading'.tr()),
          ),
          ExamStatus.error => SafeArea(
            child: Column(
              children: [
                _plainHeader(context),
                Expanded(child: MessageView.error(onRetry: _controller.load)),
              ],
            ),
          ),
          ExamStatus.locked => SafeArea(
            child: Column(
              children: [
                _plainHeader(context),
                Expanded(
                  child: MessageView(
                    icon: Icons.lock_outline_rounded,
                    tone: context.colors.gold,
                    title: 'exam.session.locked_title'.tr(),
                    message: 'exam.session.locked_message'.tr(),
                    actionLabel: 'exam.session.locked_action'.tr(),
                    onAction: _unlock,
                  ),
                ),
              ],
            ),
          ),
          _ => _exam(context, state),
        },
      ),
    );
  }

  Widget _plainHeader(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppIconButton(
        icon: Icons.close_rounded,
        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    ),
  );

  Widget _exam(BuildContext context, ExamSessionState state) {
    final c = context.colors;
    final t = context.text;
    final q = state.current!;
    final topic = Topic.byExamModule(q.module);
    final busy = state.status != ExamStatus.ready;
    const letters = 'ABCDEFGH';

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                AppIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'exam.session.close'.tr(),
                  onPressed: busy ? null : _confirmLeave,
                ),
                const SizedBox(width: Space.x8),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        'exam.title'.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.title,
                      ),
                      Text(
                        'exam.session.counter'.tr(
                          namedArgs: {
                            'n': '${state.index + 1}',
                            'total': '${state.total}',
                          },
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.caption.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.x8),
                _TimerPill(remaining: state.remaining),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AppProgressBar(
              value: state.total == 0 ? 0 : (state.index + 1) / state.total,
              height: 6,
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              children: [
                Row(
                  children: [
                    if (topic != null)
                      Flexible(child: AppBadge(topic.titleKey.tr())),
                    const Spacer(),
                    _FlagToggle(
                      flagged: state.isFlagged,
                      onTap: busy ? null : _controller.toggleFlag,
                    ),
                  ],
                ),
                const SizedBox(height: Space.x12),
                Text(
                  q.questionText ?? '',
                  textDirection: TextDirection.ltr,
                  style: t.h2,
                ),
                const SizedBox(height: Space.x16),
                for (var i = 0; i < q.options.length; i++) ...[
                  AnswerOption(
                    letter: i < letters.length ? letters[i] : '${i + 1}',
                    text: q.options[i],
                    state: state.currentAnswer == i
                        ? AnswerState.selected
                        : AnswerState.idle,
                    onTap: busy ? null : () => _controller.select(i),
                  ),
                  const SizedBox(height: Space.x12),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: c.textTertiary,
                    ),
                    const SizedBox(width: Space.x8),
                    Expanded(
                      child: Text(
                        'exam.session.note'.tr(),
                        style: t.caption.copyWith(color: c.textTertiary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _BottomBar(
            state: state,
            onOverview: busy ? null : _openOverview,
            onPrevious: busy || state.isFirst
                ? null
                : () => _go(state.index - 1),
            onNext: busy
                ? null
                : state.isLast
                ? _openSubmit
                : () => _go(state.index + 1),
          ),
        ],
      ),
    );
  }
}

class _TimerPill extends StatelessWidget {
  const _TimerPill({required this.remaining});

  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final warning = ExamCountdown.isWarning(remaining);
    final fg = warning ? c.warning : c.primary;
    final time = ExamCountdown.format(remaining);
    return Semantics(
      label: 'exam.session.time_left'.tr(namedArgs: {'time': time}),
      excludeSemantics: true,
      child: AnimatedContainer(
        key: const ValueKey('exam-timer'),
        duration: Motion.medium,
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: warning ? c.warningSoft : c.primarySoft,
          borderRadius: Radii.all(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule_rounded, size: 18, color: fg),
            const SizedBox(width: 6),
            Text(
              time,
              style: context.text.bodyStrong.copyWith(
                color: fg,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlagToggle extends StatelessWidget {
  const _FlagToggle({required this.flagged, required this.onTap});

  final bool flagged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = flagged ? c.warning : c.textSecondary;
    return Semantics(
      button: true,
      toggled: flagged,
      label: 'exam.session.flag'.tr(),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.all(Radii.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  flagged ? Icons.flag_rounded : Icons.outlined_flag_rounded,
                  size: 20,
                  color: color,
                ),
                const SizedBox(width: 6),
                Text(
                  flagged
                      ? 'exam.session.flagged'.tr()
                      : 'exam.session.flag'.tr(),
                  style: context.text.small.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.state,
    required this.onOverview,
    required this.onPrevious,
    required this.onNext,
  });

  final ExamSessionState state;
  final VoidCallback? onOverview;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // On narrow phones "Previous" collapses to an icon button so the
          // primary action keeps a readable label.
          final compact = constraints.maxWidth < 340;
          return Row(
            children: [
              AppIconButton(
                icon: Icons.tune_rounded,
                tooltip: 'exam.session.overview'.tr(),
                size: 56,
                onPressed: onOverview,
              ),
              const SizedBox(width: Space.x8),
              if (compact)
                AppIconButton(
                  icon: context.isRtl
                      ? Icons.chevron_right_rounded
                      : Icons.chevron_left_rounded,
                  tooltip: 'exam.session.previous'.tr(),
                  size: 56,
                  onPressed: onPrevious,
                )
              else
                Expanded(
                  child: AppButton.outline(
                    label: 'exam.session.previous'.tr(),
                    onPressed: onPrevious,
                  ),
                ),
              const SizedBox(width: Space.x8),
              Expanded(
                child: AppButton(
                  label: state.isLast
                      ? 'exam.session.finish'.tr()
                      : 'exam.session.next'.tr(),
                  loading: state.status == ExamStatus.submitting,
                  onPressed: onNext,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
