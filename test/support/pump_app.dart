import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prepcivic_app/app/app.dart';
import 'package:prepcivic_app/app/providers.dart';
import 'package:prepcivic_app/core/l10n/languages.dart';
import 'package:prepcivic_app/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// Pumps the full app (router, theme, translations) with overrides.
Future<void> pumpApp(
  WidgetTester tester, {
  List overrides = const [],
  Map<String, Object> prefs = const {},
  Locale locale = const Locale('en'),
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        ...overrides.cast(),
      ],
      child: EasyLocalization(
        supportedLocales: AppLanguage.locales,
        path: 'assets/translations',
        assetLoader: const FileTranslations(),
        startLocale: locale,
        fallbackLocale: const Locale('fr'),
        useFallbackTranslations: true,
        saveLocale: false,
        child: const PrepCivicApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Pumps a single screen inside the themed, localised shell (no router).
Future<void> pumpScreen(
  WidgetTester tester,
  Widget child, {
  List overrides = const [],
  Map<String, Object> prefs = const {},
  Locale locale = const Locale('en'),
  Size size = const Size(390, 844),
  double textScale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues(prefs);
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        ...overrides.cast(),
      ],
      child: EasyLocalization(
        supportedLocales: AppLanguage.locales,
        path: 'assets/translations',
        assetLoader: const FileTranslations(),
        startLocale: locale,
        fallbackLocale: const Locale('fr'),
        useFallbackTranslations: true,
        saveLocale: false,
        child: Builder(
          builder: (context) => MaterialApp(
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            builder: (context, c) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: c!,
            ),
            home: child,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
