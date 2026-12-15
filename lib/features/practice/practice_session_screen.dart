import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/session.dart';
import '../../app/settings.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/topic.dart';
import 'practice_request.dart';
import 'practice_session_controller.dart';
import 'widgets/free_limit_sheet.dart';
import 'widgets/question_view.dart';
import 'widgets/summary_view.dart';

/// Full-screen practice route: questions, feedback, summary and review.
class PracticeSessionScreen extends ConsumerWidget {
  const PracticeSessionScreen({super.key, required this.request});
  final PracticeRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The tier decides which questions load, so wait for the session.
    final resolving = ref.watch(
      sessionProvider.select((s) => s.status == SessionStatus.loading),
    );
    if (resolving) {
      return const Scaffold(body: LoadingView());
    }
    return _SessionBody(request: request);
  }
}

class _SessionBody extends ConsumerWidget {
  const _SessionBody({required this.request});
  final PracticeRequest request;

  String _topicTitle() {
    final slug = request.topicSlug;
    final topic = slug == null ? null : Topic.bySlug(slug);
    return topic == null ? 'practice.saved.title'.tr() : topic.titleKey.tr();
  }

  void _leave(BuildContext context) => Navigator.of(context).maybePop();

  Future<void> _confirmQuit(BuildContext context) async {
    final quit = await confirmSheet(
      context,
      icon: Icons.logout_rounded,
      title: 'practice.session.quit_title'.tr(),
      message: 'practice.session.quit_message'.tr(),
      confirmLabel: 'practice.session.quit_confirm'.tr(),
      cancelLabel: 'practice.session.quit_cancel'.tr(),
    );
    // pop() bypasses the PopScope guard that asked for confirmation.
    if (quit && context.mounted) Navigator.of(context).pop();
  }

  Future<void> _more(BuildContext context, WidgetRef ref) async {
    final tier = ref.read(sessionProvider).tier;
    if (request.mode == PracticeMode.quick && !tier.isPaid) {
      final wantsPlans = await showFreeLimitSheet(context);
      if (wantsPlans && context.mounted) context.push(Routes.paywall);
      return;
    }
    await ref.read(practiceSessionProvider(request).notifier).load();
  }

  Future<void> _bookmark(BuildContext context, WidgetRef ref) async {
    final saved = await ref
        .read(practiceSessionProvider(request).notifier)
        .toggleBookmark();
    if (saved == null || !context.mounted) return;
    showToast(
      context,
      saved
          ? 'practice.session.saved_toast'.tr()
          : 'practice.session.removed_toast'.tr(),
    );
  }

  String _emptyMessage() => switch (request.mode) {
    PracticeMode.quick => 'practice.session.empty_quick',
    PracticeMode.weakSpots => 'practice.session.empty_weak',
    PracticeMode.unseen => 'practice.session.empty_unseen',
    PracticeMode.saved => 'practice.session.empty_saved',
  }.tr();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = practiceSessionProvider(request);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final settings = ref.watch(settingsProvider);
    final isPaid = ref.watch(sessionProvider.select((s) => s.tier.isPaid));
    final title = _topicTitle();

    final Widget body = switch (state.phase) {
      PracticePhase.loading => const LoadingView(),
      PracticePhase.error => _Framed(
        title: title,
        child: MessageView.error(onRetry: controller.load),
      ),
      PracticePhase.empty => _Framed(
        title: title,
        child: MessageView(
          icon: Icons.task_alt_rounded,
          title: 'practice.session.empty_title'.tr(),
          message: _emptyMessage(),
          actionLabel: 'practice.session.back'.tr(),
          onAction: () => _leave(context),
        ),
      ),
      PracticePhase.question => PracticeQuestionView(
        state: state,
        topicTitle: title,
        language: settings.translationLanguage,
        showTranslations: settings.showTranslations,
        onClose: () {
          if (state.reviewing) {
            controller.exitReview();
          } else if (state.inProgress) {
            _confirmQuit(context);
          } else {
            _leave(context);
          }
        },
        onToggleTranslations: () => ref
            .read(settingsProvider.notifier)
            .setShowTranslations(!settings.showTranslations),
        onSelect: controller.select,
        onCheck: controller.check,
        onNext: controller.next,
        onPrevious: controller.previous,
        onBookmark: () => _bookmark(context, ref),
      ),
      PracticePhase.summary => PracticeSummaryView(
        state: state,
        topicTitle: title,
        lockedMore: request.mode == PracticeMode.quick && !isPaid,
        onClose: () => _leave(context),
        onMore: () => _more(context, ref),
        onReview: controller.review,
        onBack: () => _leave(context),
      ),
    };

    return PopScope(
      canPop: !state.inProgress && !state.reviewing,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (state.reviewing) {
          controller.exitReview();
        } else {
          _confirmQuit(context);
        }
      },
      child: Scaffold(body: body),
    );
  }
}

/// Top bar + body for the non-question states (error, empty).
class _Framed extends StatelessWidget {
  const _Framed({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AppTopBar(
        title: title,
        backIcon: Icons.close_rounded,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      Expanded(child: child),
    ],
  );
}
