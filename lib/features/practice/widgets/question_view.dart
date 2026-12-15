import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';
import '../practice_question.dart';
import '../practice_session_controller.dart';

/// Figma H04/H05/H07 – one practice question with answers, feedback and the
/// bottom action row. Pure view: every action is a callback.
class PracticeQuestionView extends StatelessWidget {
  const PracticeQuestionView({
    super.key,
    required this.state,
    required this.topicTitle,
    required this.language,
    required this.showTranslations,
    required this.onClose,
    required this.onToggleTranslations,
    required this.onSelect,
    required this.onCheck,
    required this.onNext,
    required this.onPrevious,
    required this.onBookmark,
  });

  final PracticeSessionState state;
  final String topicTitle;

  /// Translation language code ('fr' = none).
  final String language;
  final bool showTranslations;
  final VoidCallback onClose;
  final VoidCallback onToggleTranslations;
  final ValueChanged<int> onSelect;
  final VoidCallback onCheck;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onBookmark;

  bool get _translating => language != 'fr' && showTranslations;

  AnswerState _stateFor(PracticeOption option) {
    final chosen = state.answers[state.index];
    final revealed = state.currentChecked;
    if (!revealed) {
      return state.pending == option.id
          ? AnswerState.selected
          : AnswerState.idle;
    }
    if (option.isCorrect) return AnswerState.correct;
    if (option.id == chosen) return AnswerState.wrong;
    return AnswerState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final question = state.current!;
    final rtl = isRtlLanguage(language);
    final translation = _translating ? question.translation(language) : null;
    final chosen = question.optionById(state.answers[state.index]);
    final showCorrection =
        state.currentChecked && chosen != null && !chosen.isCorrect;

    return SafeArea(
      child: Column(
        children: [
          _Header(
            state: state,
            topicTitle: topicTitle,
            language: language,
            showTranslations: showTranslations,
            onClose: onClose,
            onToggleTranslations: onToggleTranslations,
          ),
          Expanded(
            child: ListView(
              key: const ValueKey('practice-question-scroll'),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                // French content stays left-to-right even in RTL locales;
                // translations carry their own direction.
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        question.french,
                        textDirection: TextDirection.ltr,
                        style: context.text.h2,
                      ),
                      if (translation != null) ...[
                        const SizedBox(height: Space.x12),
                        TranslationBox(text: translation, rtl: rtl),
                      ],
                      const SizedBox(height: Space.x16),
                      for (var i = 0; i < question.options.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Space.x12),
                          child: AnswerOption(
                            letter: String.fromCharCode(65 + i),
                            text: question.options[i].french,
                            translation: _translating
                                ? question.options[i].translation(language)
                                : null,
                            translationRtl: rtl,
                            state: _stateFor(question.options[i]),
                            onTap: state.reviewing || state.currentChecked
                                ? null
                                : () => onSelect(question.options[i].id),
                          ),
                        ),
                    ],
                  ),
                ),
                if (showCorrection && question.correctOption != null)
                  _CorrectAnswerCard(
                    option: question.correctOption!,
                    translation: _translating
                        ? question.correctOption!.translation(language)
                        : null,
                    rtl: rtl,
                  ),
              ],
            ),
          ),
          _Actions(
            state: state,
            onCheck: onCheck,
            onNext: onNext,
            onPrevious: onPrevious,
            onBookmark: onBookmark,
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.state,
    required this.topicTitle,
    required this.language,
    required this.showTranslations,
    required this.onClose,
    required this.onToggleTranslations,
  });

  final PracticeSessionState state;
  final String topicTitle;
  final String language;
  final bool showTranslations;
  final VoidCallback onClose;
  final VoidCallback onToggleTranslations;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final args = {'n': '${state.index + 1}', 'total': '${state.total}'};
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          AppIconButton(
            icon: Icons.close_rounded,
            tooltip: state.reviewing
                ? 'practice.session.back_to_summary'.tr()
                : 'practice.session.close'.tr(),
            onPressed: onClose,
          ),
          const SizedBox(width: Space.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        (state.reviewing
                                ? 'practice.session.review_of'
                                : 'practice.session.question_of')
                            .tr(namedArgs: args),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.caption.copyWith(color: c.textSecondary),
                      ),
                    ),
                    const SizedBox(width: Space.x8),
                    Expanded(
                      child: Text(
                        topicTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: t.caption.copyWith(
                          color: c.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                AppProgressBar(
                  value: state.total == 0 ? 0 : (state.index + 1) / state.total,
                  height: 6,
                ),
              ],
            ),
          ),
          if (language != 'fr') ...[
            const SizedBox(width: Space.x12),
            TranslationToggle(
              code: language,
              active: showTranslations,
              onTap: onToggleTranslations,
            ),
          ],
        ],
      ),
    );
  }
}

/// Pill showing the translation language code; toggles translations.
class TranslationToggle extends StatelessWidget {
  const TranslationToggle({
    super.key,
    required this.code,
    required this.active,
    required this.onTap,
  });

  final String code;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = active ? c.primary : c.textTertiary;
    return Tooltip(
      message: active
          ? 'practice.session.hide_translation'.tr()
          : 'practice.session.show_translation'.tr(),
      child: Semantics(
        button: true,
        toggled: active,
        child: Material(
          color: active ? c.primarySoft : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.all(14),
            side: active ? BorderSide.none : BorderSide(color: c.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      active
                          ? Icons.translate_rounded
                          : Icons.g_translate_outlined,
                      size: 18,
                      color: fg,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      code.toUpperCase(),
                      style: context.text.small.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown after a wrong answer. Explanations are not in the data yet, so it
/// only restates the correct answer (with its translation).
class _CorrectAnswerCard extends StatelessWidget {
  const _CorrectAnswerCard({
    required this.option,
    required this.translation,
    required this.rtl,
  });

  final PracticeOption option;
  final String? translation;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return AppCard(
      key: const ValueKey('practice-correct-answer'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, size: 20, color: c.gold),
              const SizedBox(width: Space.x8),
              Expanded(
                child: Text(
                  'practice.session.correct_answer'.tr(),
                  style: t.bodyStrong,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x8),
          SizedBox(
            width: double.infinity,
            child: Text(
              option.french,
              textDirection: TextDirection.ltr,
              style: t.body.copyWith(color: c.success),
            ),
          ),
          if (translation != null)
            SizedBox(
              width: double.infinity,
              child: Text(
                translation!,
                textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                style: t.small.copyWith(color: c.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.state,
    required this.onCheck,
    required this.onNext,
    required this.onPrevious,
    required this.onBookmark,
  });

  final PracticeSessionState state;
  final VoidCallback onCheck;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final bookmarked = state.isBookmarked;
    final bookmark = AppIconButton(
      icon: bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
      color: bookmarked ? context.colors.primary : null,
      size: 56,
      tooltip: bookmarked
          ? 'practice.session.unbookmark'.tr()
          : 'practice.session.bookmark'.tr(),
      onPressed: onBookmark,
    );

    final String label;
    final VoidCallback? action;
    if (state.reviewing) {
      label = state.isLast
          ? 'practice.session.back_to_summary'.tr()
          : 'practice.session.next'.tr();
      action = onNext;
    } else if (state.currentChecked) {
      label = state.isLast
          ? 'practice.session.finish'.tr()
          : 'practice.session.next'.tr();
      action = onNext;
    } else {
      label = 'practice.session.check'.tr();
      action = state.pending == null ? null : onCheck;
    }

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: Space.x8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          children: [
            if (state.reviewing) ...[
              AppIconButton(
                icon: Icons.arrow_back_rounded,
                size: 56,
                tooltip: 'practice.session.previous'.tr(),
                onPressed: state.index > 0 ? onPrevious : null,
              ),
              const SizedBox(width: Space.x8),
            ],
            bookmark,
            const SizedBox(width: Space.x12),
            Expanded(
              child: AppButton(label: label, onPressed: action),
            ),
          ],
        ),
      ),
    );
  }
}
