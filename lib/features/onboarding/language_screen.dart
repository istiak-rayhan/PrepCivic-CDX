import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/settings.dart';
import '../../core/l10n/languages.dart';
import '../../core/widgets/ui.dart';

/// First-launch step 1: pick the app language. The UI switches immediately,
/// so the rest of onboarding is already localised. Question translations
/// default to the same language (English for French speakers).
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = context.locale.languageCode;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageBody(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                children: [
                  const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: BrandLockup(),
                  ),
                  const SizedBox(height: Space.x8),
                  Text('onboarding.language.title'.tr(), style: context.text.h1),
                  Text(
                    'onboarding.language.subtitle'.tr(),
                    style: context.text.body.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
                  for (final lang in AppLanguage.all)
                    SelectableOption(
                      code: lang.code.toUpperCase(),
                      title: lang.nativeName,
                      subtitle: lang.rtl
                          ? '${lang.englishName} · ${'onboarding.language.rtl'.tr()}'
                          : lang.englishName,
                      selected: current == lang.code,
                      onTap: () async {
                        await context.setLocale(lang.locale);
                        await ref
                            .read(settingsProvider.notifier)
                            .setTranslationLanguage(
                              lang.code == 'fr' ? 'en' : lang.code,
                            );
                      },
                    ),
                ],
              ),
            ),
            BottomActions(
              children: [
                AppButton(
                  label: 'common.continue'.tr(),
                  onPressed: () => context.go(Routes.intro),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
