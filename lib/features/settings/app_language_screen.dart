import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/languages.dart';
import '../../core/widgets/ui.dart';

/// Localised name of a language ("Anglais" when the UI is French).
String languageName(AppLanguage language) =>
    'settings.languages.${language.code}'.tr();

/// Figma R03. Switches the UI locale in place – no onboarding restart and no
/// change to the question translation language (that is set separately).
class AppLanguageScreen extends StatelessWidget {
  const AppLanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final current = context.locale.languageCode;
    final c = context.colors;
    return Scaffold(
      appBar: AppTopBar(title: 'settings.app_language_screen.title'.tr()),
      body: PageBody(
        spacing: Space.x12,
        children: [
          Text(
            'settings.app_language_screen.subtitle'.tr(),
            style: context.text.small.copyWith(color: c.textSecondary),
          ),
          for (final language in AppLanguage.all)
            SelectableOption(
              code: language.code.toUpperCase(),
              title: language.nativeName,
              subtitle: language.rtl
                  ? '${languageName(language)} · '
                        '${'settings.app_language_screen.rtl'.tr()}'
                  : languageName(language),
              selected: current == language.code,
              onTap: () {
                if (current != language.code) {
                  context.setLocale(language.locale);
                }
              },
            ),
          InfoBanner(
            icon: Icons.translate_rounded,
            message: 'settings.app_language_screen.note'.tr(),
          ),
        ],
      ),
    );
  }
}
