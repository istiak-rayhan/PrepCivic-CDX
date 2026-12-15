import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/settings.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/topic.dart';
import 'practice_providers.dart';
import 'practice_question.dart';
import 'practice_request.dart';
import 'practice_store.dart';

/// Bookmarked questions across all themes, with "practise saved".
class SavedQuestionsScreen extends ConsumerWidget {
  const SavedQuestionsScreen({super.key});

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    PracticeQuestion question,
  ) async {
    try {
      await ref.read(practiceStoreProvider).toggleBookmark(question.hash);
      if (context.mounted) {
        showToast(context, 'practice.session.removed_toast'.tr());
      }
    } catch (error) {
      debugPrint('Bookmark removal failed: $error');
      if (context.mounted) {
        showToast(context, 'common.error_message'.tr(), error: true);
      }
    }
    ref.invalidate(savedQuestionsProvider);
    ref.invalidate(practiceOverviewProvider);
  }

  Future<void> _practise(BuildContext context, WidgetRef ref) async {
    await context.push(
      Routes.practiceSession,
      extra: const PracticeRequest(mode: PracticeMode.saved),
    );
    ref.invalidate(savedQuestionsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedQuestionsProvider);
    final language = ref.watch(
      settingsProvider.select(
        (s) => s.showTranslations ? s.translationLanguage : 'fr',
      ),
    );
    final questions = saved.value ?? const <PracticeQuestion>[];

    return Scaffold(
      appBar: AppTopBar(title: 'practice.saved.title'.tr()),
      body: switch (saved) {
        AsyncData(:final value) when value.isEmpty => MessageView(
          icon: Icons.bookmark_border_rounded,
          title: 'practice.saved.empty_title'.tr(),
          message: 'practice.saved.empty_message'.tr(),
        ),
        AsyncData(:final value) => ListView.separated(
          key: const ValueKey('practice-saved-list'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: value.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: Space.x12),
          itemBuilder: (context, i) {
            if (i == 0) {
              return Text(
                'practice.saved.count'.tr(namedArgs: {'n': '${value.length}'}),
                style: context.text.small.copyWith(
                  color: context.colors.textSecondary,
                ),
              );
            }
            final q = value[i - 1];
            return _SavedCard(
              question: q,
              language: language,
              onRemove: () => _remove(context, ref, q),
            );
          },
        ),
        AsyncError() => MessageView.error(
          onRetry: () => ref.invalidate(savedQuestionsProvider),
        ),
        _ => const LoadingView(),
      },
      bottomNavigationBar: questions.isEmpty
          ? null
          : BottomActions(
              children: [
                AppButton(
                  label: 'practice.saved.practise'.tr(),
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => _practise(context, ref),
                ),
              ],
            ),
    );
  }
}

class _SavedCard extends StatelessWidget {
  const _SavedCard({
    required this.question,
    required this.language,
    required this.onRemove,
  });

  final PracticeQuestion question;
  final String language;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final topic = question.category == null
        ? null
        : Topic.byId(question.category!);
    final translation = question.translation(language);
    final (tint, _) = topic?.colors(c) ?? (c.primary, c.primarySoft);
    return AppCard(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (topic != null)
                  Text(
                    topic.titleKey.tr(),
                    style: t.caption.copyWith(
                      color: tint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    question.french,
                    textDirection: TextDirection.ltr,
                    style: t.bodyStrong,
                  ),
                ),
                if (translation != null)
                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      translation,
                      textDirection: isRtlLanguage(language)
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      style: t.small.copyWith(color: c.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: Space.x4),
          AppIconButton(
            icon: Icons.bookmark_remove_outlined,
            tone: IconButtonTone.ghost,
            tooltip: 'practice.saved.remove'.tr(),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
