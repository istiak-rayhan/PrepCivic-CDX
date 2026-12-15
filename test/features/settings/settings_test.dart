import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:prepcivic_app/app/providers.dart';
import 'package:prepcivic_app/app/settings.dart';
import 'package:prepcivic_app/data/repositories/session_repository.dart';
import 'package:prepcivic_app/features/settings/app_language_screen.dart';
import 'package:prepcivic_app/features/settings/delete_account_sheet.dart';
import 'package:prepcivic_app/features/settings/settings_providers.dart';
import 'package:prepcivic_app/features/settings/settings_screen.dart';
import 'package:prepcivic_app/features/settings/translation_language_screen.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../support/fakes.dart';
import '../../support/pump_app.dart';

const _account = SessionIdentity(
  'user-1',
  emailVerified: true,
  email: 'amina@example.com',
  displayName: 'Amina Rahman',
);

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'PrepCivic',
      packageName: 'com.prepcivic',
      version: '2.0.0',
      buildNumber: '11',
      buildSignature: '',
    );
  });

  testWidgets('guests see Create account instead of log out and delete', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const SettingsScreen(),
      overrides: [
        sessionRepositoryProvider.overrideWithValue(
          MemorySessions(null, guest: true),
        ),
        billingClientProvider.overrideWithValue(
          MemoryBilling(const Offerings({})),
        ),
      ],
    );
    await tester.scrollUntilVisible(find.text('Create account'), 200);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Log out'), findsNothing);
    expect(find.text('Delete account'), findsNothing);
    expect(find.text('Daily reminder'), findsNothing);
    await tester.scrollUntilVisible(
      find.textContaining('PrepCivic 2.0.0'),
      200,
    );
    expect(
      find.text('PrepCivic 2.0.0 (11) · Independent study app'),
      findsOneWidget,
    );
  });

  testWidgets('accounts see log out and delete; plan shows the paid tier', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const SettingsScreen(),
      overrides: [
        sessionRepositoryProvider.overrideWithValue(
          MemorySessions(_account, access: '10_years'),
        ),
      ],
    );
    expect(find.text('10-year card'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Delete account'), 200);
    expect(find.text('Log out'), findsOneWidget);
    expect(find.text('Create account'), findsNothing);
  });

  testWidgets('restore in settings applies the restored tier', (tester) async {
    final billing = MemoryBilling(const Offerings({}))
      ..info = customer('access_max');
    await pumpScreen(
      tester,
      const SettingsScreen(),
      overrides: [
        sessionRepositoryProvider.overrideWithValue(
          MemorySessions(null, guest: true),
        ),
        billingClientProvider.overrideWithValue(billing),
      ],
    );
    expect(find.text('Free'), findsOneWidget);
    await tester.tap(find.text('Restore purchases'));
    await tester.pumpAndSettle();
    expect(billing.mirroredTier, 'nationality');
    expect(find.text('Nationality'), findsOneWidget);
    expect(
      find.text('Purchases restored. Premium is unlocked.'),
      findsOneWidget,
    );
  });

  testWidgets('appearance sheet changes the theme mode', (tester) async {
    await pumpScreen(
      tester,
      const SettingsScreen(),
      overrides: [
        sessionRepositoryProvider.overrideWithValue(
          MemorySessions(null, guest: true),
        ),
      ],
    );
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    expect(container.read(settingsProvider).themeMode, ThemeMode.dark);
    expect(find.text('Dark'), findsOneWidget);
  });

  testWidgets('changing the app language updates the locale in place', (
    tester,
  ) async {
    await pumpScreen(tester, const AppLanguageScreen());
    expect(find.text('App language'), findsOneWidget);
    await tester.tap(find.text('Français'));
    await tester.pumpAndSettle();
    expect(
      tester.element(find.byType(AppLanguageScreen)).locale,
      const Locale('fr'),
    );
    expect(find.text('Langue de l’application'), findsOneWidget);
    expect(find.text('Anglais'), findsOneWidget);
  });

  testWidgets('translation language can be turned off or changed', (
    tester,
  ) async {
    await pumpScreen(tester, const TranslationLanguageScreen());
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TranslationLanguageScreen)),
    );
    expect(container.read(settingsProvider).translationLanguage, 'en');
    await tester.tap(find.text('French only'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).translationLanguage, 'fr');
    await tester.scrollUntilVisible(find.text('বাংলা'), 200);
    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).translationLanguage, 'bn');
  });

  group('delete account sheet', () {
    Future<List<String>> openSheet(
      WidgetTester tester,
      Future<void> Function(String) deleter,
    ) async {
      final attempts = <String>[];
      await pumpScreen(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showDeleteAccountSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        overrides: [
          accountDeleterProvider.overrideWithValue((String password) {
            attempts.add(password);
            return deleter(password);
          }),
        ],
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return attempts;
    }

    testWidgets('requires a password and maps a wrong password', (
      tester,
    ) async {
      final attempts = await openSheet(
        tester,
        (_) async => throw FirebaseAuthException(code: 'wrong-password'),
      );
      expect(find.text('Delete your account?'), findsOneWidget);
      await tester.tap(find.text('Delete permanently'));
      await tester.pumpAndSettle();
      expect(attempts, isEmpty);
      await tester.enterText(find.byType(TextField), 'secret');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete permanently'));
      await tester.pumpAndSettle();
      expect(attempts, ['secret']);
      expect(
        find.text('Incorrect password. Nothing was deleted.'),
        findsOneWidget,
      );
      expect(find.text('Delete your account?'), findsOneWidget);
    });

    testWidgets('closes after a successful deletion', (tester) async {
      final attempts = await openSheet(tester, (_) async {});
      await tester.enterText(find.byType(TextField), 'secret');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete permanently'));
      await tester.pumpAndSettle();
      expect(attempts, ['secret']);
      expect(find.text('Delete your account?'), findsNothing);
    });
  });

  test('deletion errors map to friendly keys', () {
    expect(
      DeleteAccountError.from(
        FirebaseAuthException(code: 'invalid-credential'),
      ),
      DeleteAccountError.wrongPassword,
    );
    expect(
      DeleteAccountError.from(
        FirebaseAuthException(code: 'requires-recent-login'),
      ),
      DeleteAccountError.reauth,
    );
    expect(
      DeleteAccountError.from(
        FirebaseAuthException(code: 'network-request-failed'),
      ),
      DeleteAccountError.network,
    );
    expect(DeleteAccountError.from(StateError('x')), DeleteAccountError.failed);
  });

  testWidgets('settings screens fit a small screen with large text', (
    tester,
  ) async {
    for (final screen in const [
      SettingsScreen(),
      AppLanguageScreen(),
      TranslationLanguageScreen(),
    ]) {
      await pumpScreen(
        tester,
        screen,
        size: const Size(320, 568),
        textScale: 1.3,
        dark: true,
        overrides: [
          sessionRepositoryProvider.overrideWithValue(
            MemorySessions(_account, access: 'nationality'),
          ),
        ],
      );
      expect(tester.takeException(), isNull);
    }
  });
}
