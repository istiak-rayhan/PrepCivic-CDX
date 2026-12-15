import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings.dart';
import '../../core/l10n/languages.dart';
import '../../core/widgets/ui.dart';
import 'app_language_screen.dart';

/// Language shown under each French question. 'fr' means no translation.
class TranslationLanguageScreen extends ConsumerWidget {
  const TranslationLanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(
      settingsProvider.select((s) => s.translationLanguage),
    );
    final settings = ref.read(settingsProvider.notifier);
    final c = context.colors;
    return Scaffold(
      appBar: AppTopBar(title: 'settings.translation_screen.title'.tr()),
      body: PageBody(
        spacing: Space.x12,
        children: [
          Text(
            'settings.translation_screen.subtitle'.tr(),
            style: context.text.small.copyWith(color: c.textSecondary),
          ),
          SelectableOption(
            code: 'FR',
            title: 'settings.translation_screen.none_title'.tr(),
            subtitle: 'settings.translation_screen.none_sub'.tr(),
            selected: current == AppLanguage.french.code,
            onTap: () =>
                settings.setTranslationLanguage(AppLanguage.french.code),
          ),
          for (final language in AppLanguage.all)
            if (language != AppLanguage.french)
              SelectableOption(
                code: language.code.toUpperCase(),
                title: language.nativeName,
                subtitle: languageName(language),
                selected: current == language.code,
                onTap: () => settings.setTranslationLanguage(language.code),
              ),
        ],
      ),
    );
  }
}
