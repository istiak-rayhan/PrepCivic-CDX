import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prepcivic_app/app/providers.dart';
import 'package:prepcivic_app/data/repositories/session_repository.dart';
import 'package:prepcivic_app/features/home/home_controller.dart';
import 'package:prepcivic_app/features/home/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';
import '../../support/pump_app.dart';
import 'home_fakes.dart';

const _amina = SessionIdentity(
  'user-1',
  emailVerified: true,
  email: 'amina@example.com',
  displayName: 'Amina Diallo',
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  late FakeStats stats;
  late FakeHomeServices services;

  setUp(() {
    stats = FakeStats(snapshotWith(scoresNewestFirst: [34, 31, 25]));
    services = FakeHomeServices();
  });

  Future<MemorySessions> pumpHome(
    WidgetTester tester, {
    SessionIdentity? identity = _amina,
    bool guest = false,
    String access = 'free',
    Map<String, Object> prefs = const {},
    Size size = const Size(390, 844),
    double textScale = 1,
    bool dark = false,
  }) async {
    final sessions = MemorySessions(identity, guest: guest, access: access);
    addTearDown(sessions.changes.close);
    await pumpScreen(
      tester,
      const HomeScreen(),
      size: size,
      textScale: textScale,
      dark: dark,
      prefs: prefs,
      overrides: [
        sessionRepositoryProvider.overrideWithValue(sessions),
        statsRepositoryProvider.overrideWithValue(stats),
        homeServicesProvider.overrideWithValue(services),
      ],
    );
    return sessions;
  }

  Future<void> scrollToEnd(WidgetTester tester) async {
    await tester.drag(find.byType(ListView), const Offset(0, -4000));
    await tester.pumpAndSettle();
  }

  testWidgets('renders greeting, readiness and weakest topics', (tester) async {
    await pumpHome(tester);

    expect(find.text('Bonjour, Amina'), findsOneWidget);
    expect(find.text('AD'), findsOneWidget);
    // 0.75 recent mock average * 0.6 + 0.35 mastery * 0.4 = 59 %.
    expect(find.text('59%'), findsOneWidget);
    expect(find.textContaining("You're 21 points away"), findsOneWidget);
    expect(find.text("Today's goal · 7 of 10 questions"), findsOneWidget);
    expect(find.text('5'), findsOneWidget); // streak pill
    expect(find.text('Institutions'), findsOneWidget);
    expect(find.text('Société et culture'), findsOneWidget);
    expect(find.text('10% mastered'), findsOneWidget);
    // Signed-in users import cloud progress once, in the background.
    expect(services.syncs, 1);
    expect(stats.loads, greaterThanOrEqualTo(1));
  });

  testWidgets('free user sees the upsell and premium badges', (tester) async {
    await pumpHome(tester);

    expect(find.text('1 FREE'), findsOneWidget);
    expect(find.text('PREMIUM'), findsOneWidget);
    await scrollToEnd(tester);
    expect(find.text('Unlock all 854 questions'), findsOneWidget);
  });

  testWidgets('premium user does not see the upsell', (tester) async {
    await pumpHome(tester, access: '2_years');

    expect(find.text('UNLIMITED'), findsOneWidget);
    expect(find.text('PREMIUM'), findsNothing);
    expect(find.text('18 due today'), findsOneWidget);
    await scrollToEnd(tester);
    expect(find.text('Unlock all 854 questions'), findsNothing);
  });

  testWidgets('guest gets a generic greeting and no cloud sync', (
    tester,
  ) async {
    await pumpHome(tester, identity: null, guest: true);

    expect(find.text('Bonjour!'), findsOneWidget);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
    expect(
      find.text('A little practice every day goes a long way.'),
      findsOneWidget,
    );
    expect(services.syncs, 0);
  });

  testWidgets('shows the exam countdown when an exam date is set', (
    tester,
  ) async {
    final date = DateUtils.dateOnly(
      DateTime.now(),
    ).add(const Duration(days: 94));
    await pumpHome(tester, prefs: {'exam_date': date.toIso8601String()});

    expect(find.text('Exam in 94 days'), findsOneWidget);
  });

  testWidgets('says ready once readiness reaches the pass level', (
    tester,
  ) async {
    stats.data = snapshotWith(
      mastered: [90, 90, 90, 90, 90, 90],
      scoresNewestFirst: [38, 37, 36],
    );
    await pumpHome(tester);

    expect(find.textContaining("You're ready"), findsOneWidget);
  });

  testWidgets('reloads when the tab becomes visible again', (tester) async {
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    final sessions = MemorySessions(_amina);
    addTearDown(sessions.changes.close);
    await pumpScreen(
      tester,
      ValueListenableBuilder<bool>(
        valueListenable: visible,
        builder: (_, on, child) => TickerMode(enabled: on, child: child!),
        child: const HomeScreen(),
      ),
      overrides: [
        sessionRepositoryProvider.overrideWithValue(sessions),
        statsRepositoryProvider.overrideWithValue(stats),
        homeServicesProvider.overrideWithValue(services),
      ],
    );
    final before = stats.loads;

    visible.value = false; // another tab selected
    await tester.pumpAndSettle();
    expect(stats.loads, before);
    stats.data = snapshotWith(scoresNewestFirst: [40, 40, 40]);
    visible.value = true; // back on Home
    await tester.pumpAndSettle();
    expect(stats.loads, before + 1);
    // 1.0 * 0.6 + 0.35 * 0.4 = 74 %.
    expect(find.text('74%'), findsOneWidget);
  });

  testWidgets('load errors offer a retry', (tester) async {
    stats.fail = true;
    await pumpHome(tester);

    expect(find.text('Something went wrong'), findsOneWidget);
    stats.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('59%'), findsOneWidget);
  });

  testWidgets('no overflow at 320x568 with 1.3x text', (tester) async {
    await pumpHome(tester, size: const Size(320, 568), textScale: 1.3);

    expect(tester.takeException(), isNull);
    await scrollToEnd(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Unlock all 854 questions'), findsOneWidget);
  });

  testWidgets('dark theme renders', (tester) async {
    await pumpHome(tester, dark: true, access: '10_years');

    expect(tester.takeException(), isNull);
    expect(find.text('59%'), findsOneWidget);
  });

  testWidgets('French strings load', (tester) async {
    final sessions = MemorySessions(_amina);
    addTearDown(sessions.changes.close);
    await pumpScreen(
      tester,
      const HomeScreen(),
      locale: const Locale('fr'),
      overrides: [
        sessionRepositoryProvider.overrideWithValue(sessions),
        statsRepositoryProvider.overrideWithValue(stats),
        homeServicesProvider.overrideWithValue(services),
      ],
    );

    expect(find.text('PRÉPARATION À L\'EXAMEN'), findsOneWidget);
    expect(find.text('Continuer l\'entraînement'), findsOneWidget);
  });
}
