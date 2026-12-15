import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prepcivic_app/app/providers.dart';
import 'package:prepcivic_app/data/repositories/session_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';
import '../support/pump_app.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('first launch opens the language picker', (tester) async {
    final sessions = MemorySessions(null);
    addTearDown(sessions.changes.close);
    await pumpApp(
      tester,
      overrides: [sessionRepositoryProvider.overrideWithValue(sessions)],
    );
    expect(find.text('Choose your language'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
  });

  testWidgets('returning signed-out visitor lands on the auth hub', (
    tester,
  ) async {
    final sessions = MemorySessions(null);
    addTearDown(sessions.changes.close);
    await pumpApp(
      tester,
      prefs: {'onboarding_done': true},
      overrides: [sessionRepositoryProvider.overrideWithValue(sessions)],
    );
    expect(find.text('Create your free account'), findsOneWidget);
    expect(find.text('Continue as guest'), findsOneWidget);
  });

  testWidgets('verified account opens the tab shell', (tester) async {
    final sessions = MemorySessions(
      const SessionIdentity('user', emailVerified: true),
    );
    addTearDown(sessions.changes.close);
    await pumpApp(
      tester,
      overrides: [sessionRepositoryProvider.overrideWithValue(sessions)],
    );
    for (final tab in ['Home', 'Practice', 'Exam', 'Progress', 'Profile']) {
      expect(find.text(tab), findsWidgets);
    }
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
