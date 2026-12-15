import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prepcivic_app/app/providers.dart';
import 'package:prepcivic_app/data/repositories/session_repository.dart';
import 'package:prepcivic_app/features/home/home_controller.dart';
import 'package:prepcivic_app/features/progress/progress_format.dart';
import 'package:prepcivic_app/features/progress/progress_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';
import '../../support/pump_app.dart';
import '../home/home_fakes.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  late FakeStats stats;

  setUp(() => stats = FakeStats(snapshotWith()));

  Future<void> pumpProgress(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    bool dark = false,
    Locale locale = const Locale('en'),
  }) async {
    final sessions = MemorySessions(
      const SessionIdentity('user-1', emailVerified: true),
    );
    addTearDown(sessions.changes.close);
    await pumpScreen(
      tester,
      const ProgressScreen(),
      size: size,
      textScale: textScale,
      dark: dark,
      locale: locale,
      overrides: [
        sessionRepositoryProvider.overrideWithValue(sessions),
        statsRepositoryProvider.overrideWithValue(stats),
        homeServicesProvider.overrideWithValue(FakeHomeServices()),
      ],
    );
  }

  Future<void> scrollToEnd(WidgetTester tester) async {
    await tester.drag(find.byType(ListView), const Offset(0, -5000));
    await tester.pumpAndSettle();
  }

  testWidgets('empty state invites a first mock exam', (tester) async {
    await pumpProgress(tester);

    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Last 30 days'), findsOneWidget);
    expect(find.text('No mock exams yet'), findsOneWidget);
    expect(find.text('Take a mock exam'), findsOneWidget);
    expect(find.text('Pass 32'), findsNothing);
    expect(find.text('–'), findsOneWidget); // no average yet
    await scrollToEnd(tester);
    expect(find.text('Exam history'), findsNothing);
    expect(find.text('How readiness works'), findsOneWidget);
  });

  testWidgets('shows recent attempts, pass line, trend and history', (
    tester,
  ) async {
    stats.data = snapshotWith(scoresNewestFirst: [34, 31, 25, 28, 26, 22, 30]);
    await pumpProgress(tester);

    expect(find.text('Mock exam scores'), findsOneWidget);
    expect(find.text('Pass 32'), findsOneWidget);
    expect(find.text('+3 PTS'), findsOneWidget);
    // Only the six most recent attempts are charted (30 is the 7th).
    expect(find.text('34'), findsOneWidget);
    expect(find.text('22'), findsOneWidget);
    expect(find.text('30'), findsNothing);
    // Stat tiles: 7 exams in the window, streak 5.
    expect(find.text('7'), findsOneWidget);
    expect(find.text('Mastery by theme'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Exam history'), 200);
    await tester.scrollUntilVisible(find.text('31/40'), 100);
    expect(find.text('Exam history'), findsOneWidget);
    expect(find.text('34/40'), findsOneWidget);
    expect(find.text('PASSED'), findsOneWidget); // only 34 >= 32
    expect(find.text('NOT YET'), findsWidgets);
  });

  testWidgets('mastery card lists all six themes', (tester) async {
    await pumpProgress(tester);
    await tester.scrollUntilVisible(find.text('Institutions'), 200);

    for (final title in [
      'La République',
      'Histoire de France',
      'Valeurs et principes',
      'Situations pratiques',
      'Société et culture',
      'Institutions',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('35%'), findsOneWidget); // overall mastery
  });

  testWidgets('no overflow at 320x568 with 1.3x text', (tester) async {
    stats.data = snapshotWith(scoresNewestFirst: [34, 31, 25, 28, 26, 22]);
    await pumpProgress(tester, size: const Size(320, 568), textScale: 1.3);

    expect(tester.takeException(), isNull);
    await scrollToEnd(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty state fits at 320x568 with 1.3x text', (tester) async {
    await pumpProgress(tester, size: const Size(320, 568), textScale: 1.3);

    expect(tester.takeException(), isNull);
    await scrollToEnd(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark theme renders', (tester) async {
    stats.data = snapshotWith(scoresNewestFirst: [34, 31]);
    await pumpProgress(tester, dark: true);

    expect(tester.takeException(), isNull);
    expect(find.text('Pass 32'), findsOneWidget);
  });

  testWidgets('French strings load', (tester) async {
    stats.data = snapshotWith(scoresNewestFirst: [34, 31]);
    await pumpProgress(tester, locale: const Locale('fr'));

    expect(find.text('Progression'), findsOneWidget);
    expect(find.text('Réussite 32'), findsOneWidget);
  });

  test('30-day window excludes older attempts', () {
    final now = DateTime(2026, 12, 15);
    final data = snapshotWith(scoresNewestFirst: List.filled(12, 30), now: now);
    // Attempts every 3 days: 0, 3, ... 27 are inside, 30+ are outside.
    expect(ProgressFormat.within(data.attempts, 30, now: now), hasLength(10));
  });
}
