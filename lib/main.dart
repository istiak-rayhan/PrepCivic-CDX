import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/providers.dart';
import 'core/l10n/languages.dart';
import 'core/l10n/module_asset_loader.dart';

Future<void> main() async {
  final boot = await Bootstrap.run();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(boot.preferences),
      ],
      child: EasyLocalization(
        supportedLocales: AppLanguage.locales,
        path: 'assets/translations',
        assetLoader: const ModuleAssetLoader(),
        fallbackLocale: AppLanguage.french.locale,
        useFallbackTranslations: true,
        child: const PrepCivicApp(),
      ),
    ),
  );
}
