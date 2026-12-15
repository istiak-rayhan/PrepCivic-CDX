import 'package:flutter/material.dart';

import '../theme/theme_context.dart';
import '../theme/tokens.dart';

enum AnswerState { idle, selected, correct, wrong }

/// Figma component "Answer Option". French answer with optional translation
/// underneath; correct/wrong states show a trailing status icon.
class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.letter,
    required this.text,
    this.translation,
    this.translationRtl = false,
    this.state = AnswerState.idle,
    this.onTap,
  });

  final String letter;
  final String text;
  final String? translation;
  final bool translationRtl;
  final AnswerState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final (Color bg, Color border, Color badge, Color badgeFg, IconData? icon) =
        switch (state) {
          AnswerState.idle => (
            c.surface,
            c.border,
            c.surfaceAlt,
            c.textSecondary,
            null,
          ),
          AnswerState.selected => (
            c.primarySoft,
            c.primary,
            c.primary,
            c.onBrand,
            null,
          ),
          AnswerState.correct => (
            c.successSoft,
            c.success,
            c.success,
            Colors.white,
            Icons.check_rounded,
          ),
          AnswerState.wrong => (
            c.errorSoft,
            c.error,
            c.error,
            Colors.white,
            Icons.close_rounded,
          ),
        };
    return Semantics(
      button: onTap != null,
      selected: state == AnswerState.selected,
      label: '$letter. $text',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: Motion.fast,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: Radii.all(Radii.lg),
          border: Border.all(
            color: border,
            width: state == AnswerState.idle ? 1.5 : 2,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: Radii.all(Radii.lg),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(Space.x16),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badge,
                      borderRadius: Radii.all(10),
                    ),
                    child: Text(
                      letter,
                      style: t.bodyStrong.copyWith(color: badgeFg),
                    ),
                  ),
                  const SizedBox(width: Space.x12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text,
                          textDirection: TextDirection.ltr,
                          style: t.bodyStrong.copyWith(color: c.textPrimary),
                        ),
                        if (translation != null &&
                            translation!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          SizedBox(
                            width: double.infinity,
                            child: Text(
                              translation!,
                              textDirection: translationRtl
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              style: t.small.copyWith(color: c.textSecondary),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (icon != null) ...[
                    const SizedBox(width: Space.x8),
                    Icon(icon, color: border, size: 22),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma component "Selectable Option" – radio row used by the language,
/// goal and other pickers.
class SelectableOption extends StatelessWidget {
  const SelectableOption({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.code,
    this.leading,
  });

  final String title;
  final String? subtitle;

  /// Short code shown in the leading tile (e.g. "FR"); ignored if [leading].
  final String? code;
  final Widget? leading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: Motion.fast,
        decoration: BoxDecoration(
          color: selected ? c.primarySoft : c.surface,
          borderRadius: Radii.all(Radii.lg),
          border: Border.all(
            color: selected ? c.primary : c.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: Radii.all(Radii.lg),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  if (leading != null)
                    leading!
                  else if (code != null)
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? c.surface : c.surfaceAlt,
                        borderRadius: Radii.all(Radii.md),
                      ),
                      child: Text(
                        code!,
                        style: t.bodyStrong.copyWith(
                          color: selected ? c.primary : c.textSecondary,
                        ),
                      ),
                    ),
                  if (leading != null || code != null)
                    const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: t.bodyStrong.copyWith(color: c.textPrimary),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: t.small.copyWith(color: c.textSecondary),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.x8),
                  AnimatedContainer(
                    duration: Motion.fast,
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? c.primary : Colors.transparent,
                      border: selected
                          ? null
                          : Border.all(color: c.borderStrong, width: 2),
                    ),
                    child: selected
                        ? Icon(Icons.check_rounded, size: 16, color: c.onBrand)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft box that shows the translation of a question.
class TranslationBox extends StatelessWidget {
  const TranslationBox({super.key, required this.text, this.rtl = false});

  final String text;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: Radii.all(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        children: [
          Icon(Icons.translate_rounded, size: 18, color: c.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              style: context.text.body.copyWith(color: c.primaryStrong),
            ),
          ),
        ],
      ),
    );
  }
}
