import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prepcivic_app/app/providers.dart';
import 'package:prepcivic_app/app/settings.dart';
import 'package:prepcivic_app/core/widgets/ui.dart';
import 'package:prepcivic_app/data/repositories/practice_repository.dart';
import 'package:prepcivic_app/data/repositories/session_repository.dart';
import 'package:prepcivic_app/features/practice/practice_request.dart';
import 'package:prepcivic_app/features/practice/practice_session_screen.dart';
import 'package:prepcivic_app/features/practice/practice_store.dart';
import 'package:prepcivic_app/features/practice/saved_questions_screen.dart';
import 'package:prepcivic_app/features/practice/topic_detail_screen.dart';
import 'package:prepcivic_app/features/practice/topics_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';
import '../../support/pump_app.dart';
import 'practice_fakes.dart';

const _quick = PracticeRequest(mode: PracticeMode.quick, topicSlug: 'republic');

List _overrides({
  required String access,
  required PracticeRepository practice,
  required MemoryStore store,
}) {
  final sessions = MemorySessions(
    const SessionIdentity('user', emailVerified: true),
    access: access,
  );
  // Not awaited: close() never completes if no screen listened to sessions.
  addTearDown(() => unawaited(sessions.changes.close()));
  return [
    sessionRepositoryProvider.overrideWithValue(sessions),
    practiceRepositoryProvider.overrideWithValue(practice),
    practiceStoreProvider.overrideWithValue(store),
    statsRepositoryProvider.overrideWithValue(const MemoryStats()),
  ];
}

Finder _inAnswers(IconData icon) =>
    find.descendant(of: find.byType(AnswerOption), matching: find.byIcon(icon));

Future<void> _scrollTo(WidgetTester tester, String text, String listKey) =>
    tester.scrollUntilVisible(
      find.text(text),
      150,
      scrollable: find
          .descendant(
            of: find.byKey(ValueKey(listKey)),
            matching: find.byType(Scrollable),
          )
          .first,
    );

Future<void> _tapInList(
  WidgetTester tester,
  String text,
  String listKey,
) async {
  await tester.scrollUntilVisible(
    find.text(text),
    150,
    scrollable: find
        .descendant(
          of: find.byKey(ValueKey(listKey)),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// Answers ten questions: the first wrong, the rest right.
Future<void> _completeSet(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.tap(find.text(i == 0 ? 'Incorrect' : 'Correct'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(i == 9 ? 'See results' : 'Next question'));
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets(
    'review starts at question one, retains answers and cannot rescore',
    (tester) async {
      final repository = MemoryPractice('free');
      final store = MemoryStore();
      await pumpScreen(
        tester,
        const PracticeSessionScreen(request: _quick),
        overrides: _overrides(
          access: 'free',
          practice: repository,
          store: store,
        ),
      );
      expect(find.text('Question 1 of 10'), findsOneWidget);
      await _completeSet(tester);

      expect(find.text('9/10'), findsOneWidget);
      expect(store.results, [(9, 10, 'practice:La République')]);

      await _tapInList(tester, 'Review answers', 'practice-summary-scroll');
      expect(find.text('Review · 1 of 10'), findsOneWidget);
      expect(_inAnswers(Icons.close_rounded), findsOneWidget);
      expect(_inAnswers(Icons.check_rounded), findsOneWidget);

      // Tapping another answer neither changes nor rescores it.
      await tester.tap(find.text('Correct').first);
      await tester.pumpAndSettle();
      expect(_inAnswers(Icons.close_rounded), findsOneWidget);
      expect(repository.saves, 10);
      expect(repository.loads, 1);

      // Walk to the end and return to the summary without a second save.
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.text('Next question'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Review · 10 of 10'), findsOneWidget);
      await tester.tap(find.text('Back to summary'));
      await tester.pumpAndSettle();
      expect(find.text('9/10'), findsOneWidget);
      expect(store.results, hasLength(1));
      expect(repository.saves, 10);
    },
  );

  testWidgets(
    'paid continuation resets the score and excludes prior questions',
    (tester) async {
      final repository = MemoryPractice('2_years');
      final store = MemoryStore();
      await pumpScreen(
        tester,
        const PracticeSessionScreen(request: _quick),
        overrides: _overrides(
          access: '2_years',
          practice: repository,
          store: store,
        ),
      );
      await _completeSet(tester);
      await _tapInList(tester, 'Practise 10 more', 'practice-summary-scroll');

      expect(repository.loads, 2);
      expect(repository.excluded.length, 10);
      expect(repository.excluded, contains('1-0'));
      expect(find.text('Question 1 of 10'), findsOneWidget);
      expect(find.text('Question 2-1 ?'), findsOneWidget);
      expect(_inAnswers(Icons.check_rounded), findsNothing);
      expect(_inAnswers(Icons.close_rounded), findsNothing);

      // The new set is scored from zero and saved once more.
      await _completeSet(tester);
      expect(find.text('9/10'), findsOneWidget);
      expect(store.results, hasLength(2));
    },
  );

  testWidgets('free user sees the upsell sheet at the end', (tester) async {
    final repository = MemoryPractice('free');
    await pumpScreen(
      tester,
      const PracticeSessionScreen(request: _quick),
      overrides: _overrides(
        access: 'free',
        practice: repository,
        store: MemoryStore(),
      ),
    );
    await _completeSet(tester);
    await _tapInList(tester, 'Practise 10 more', 'practice-summary-scroll');

    expect(find.text("You've used your free questions"), findsOneWidget);
    expect(find.text('See lifetime plans'), findsOneWidget);
    expect(repository.loads, 1);

    await tester.tap(find.text('Maybe later'));
    await tester.pumpAndSettle();
    expect(find.text("You've used your free questions"), findsNothing);
    expect(find.text('9/10'), findsOneWidget);
  });

  testWidgets('wrong answer shows the correct answer card', (tester) async {
    await pumpScreen(
      tester,
      const PracticeSessionScreen(request: _quick),
      overrides: _overrides(
        access: 'free',
        practice: MemoryPractice('free'),
        store: MemoryStore(),
      ),
    );
    expect(find.text('Check answer'), findsOneWidget);
    await tester.tap(find.text('Incorrect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('practice-correct-answer')),
      findsOneWidget,
    );
    expect(find.text('Correct answer'), findsOneWidget);
  });

  testWidgets('bookmark toggles the saved state', (tester) async {
    final store = MemoryStore();
    await pumpScreen(
      tester,
      const PracticeSessionScreen(request: _quick),
      overrides: _overrides(
        access: 'free',
        practice: MemoryPractice('free'),
        store: store,
      ),
    );
    await tester.tap(find.byTooltip('Save question'));
    await tester.pumpAndSettle();
    expect(store.bookmarks, {'1-0'});
    expect(find.byTooltip('Remove from saved'), findsOneWidget);
  });

  testWidgets('RTL translation renders for Arabic', (tester) async {
    await pumpScreen(
      tester,
      const PracticeSessionScreen(request: _quick),
      locale: const Locale('ar'),
      prefs: {'selectedLanguage': 'ar'},
      overrides: _overrides(
        access: 'free',
        practice: ArabicPractice(),
        store: MemoryStore(),
      ),
    );
    final box = find.byType(TranslationBox);
    expect(box, findsOneWidget);
    expect(tester.widget<TranslationBox>(box).rtl, isTrue);
    final translated = tester.widget<Text>(
      find.text('ما هو شعار الجمهورية الفرنسية؟'),
    );
    expect(translated.textDirection, TextDirection.rtl);
    final french = tester.widget<Text>(
      find.text('Quelle est la devise de la République française ?'),
    );
    expect(french.textDirection, TextDirection.ltr);
    final option = tester.widget<AnswerOption>(find.byType(AnswerOption).first);
    expect(option.translation, 'الحرية، المساواة، الأخوة');
    expect(option.translationRtl, isTrue);
    expect(find.text('AR'), findsOneWidget);

    // The language chip hides translations.
    await tester.tap(find.text('AR'));
    await tester.pumpAndSettle();
    expect(find.byType(TranslationBox), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PracticeSessionScreen)),
    );
    expect(container.read(settingsProvider).showTranslations, isFalse);
  });

  testWidgets('topic detail marks premium modes for free users', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const TopicDetailScreen(slug: 'republic'),
      overrides: _overrides(
        access: 'free',
        practice: MemoryPractice('free'),
        store: MemoryStore(weakCount: 14, bookmarks: {'a', 'b', 'c'}),
      ),
    );
    expect(find.text('La République'), findsOneWidget);
    expect(find.text('Questions you got wrong (14)'), findsOneWidget);
    expect(find.text('3 bookmarked'), findsOneWidget);
    expect(find.text('PREMIUM'), findsNWidgets(2));
    expect(find.text('Start quick practice'), findsOneWidget);
  });

  testWidgets('saved questions list removes a bookmark', (tester) async {
    final store = MemoryStore(
      bookmarks: {'s-1'},
      rows: [
        {
          'hash_id': 's-1',
          'category': 'Histoire',
          'text_fr': 'En quelle année a débuté la Révolution française ?',
          'options': [
            {'id': 1, 'text_fr': '1789', 'is_correct': 1},
          ],
        },
      ],
    );
    await pumpScreen(
      tester,
      const SavedQuestionsScreen(),
      overrides: _overrides(
        access: 'free',
        practice: MemoryPractice('free'),
        store: store,
      ),
    );
    expect(
      find.text('En quelle année a débuté la Révolution française ?'),
      findsOneWidget,
    );
    expect(find.text('Practise saved questions'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove from saved'));
    await tester.pumpAndSettle();
    expect(store.bookmarks, isEmpty);
    expect(find.text('No saved questions yet'), findsOneWidget);
  });

  group('no overflow at 320×568 with 1.3× text', () {
    const small = Size(320, 568);

    testWidgets('session question, feedback and summary', (tester) async {
      await pumpScreen(
        tester,
        const PracticeSessionScreen(request: _quick),
        size: small,
        textScale: 1.3,
        prefs: {'selectedLanguage': 'bn'},
        overrides: _overrides(
          access: 'free',
          practice: MemoryPractice('free'),
          store: MemoryStore(),
        ),
      );
      expect(find.byType(TranslationBox), findsOneWidget);
      await tester.tap(find.text('Incorrect'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check answer'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.text('Next question'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Correct').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Check answer'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('See results'));
      await tester.pumpAndSettle();
      expect(find.text('9/10'), findsOneWidget);
      await _tapInList(tester, 'Practise 10 more', 'practice-summary-scroll');
      expect(find.text('See lifetime plans'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('topics tab', (tester) async {
      await pumpScreen(
        tester,
        const PracticeTopicsScreen(),
        size: small,
        textScale: 1.3,
        overrides: _overrides(
          access: 'free',
          practice: MemoryPractice('free'),
          store: MemoryStore(weakCount: 2),
        ),
      );
      expect(find.text('Practice'), findsOneWidget);
      expect(find.text('Overall mastery'), findsOneWidget);
      await tester.ensureVisible(find.text('Weak spots'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weak spots'));
      await tester.pumpAndSettle();
      expect(find.text('La République'), findsOneWidget);
      await _scrollTo(tester, 'Saved questions', 'practice-topics-scroll');
      expect(find.text('Saved questions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('topic detail', (tester) async {
      await pumpScreen(
        tester,
        const TopicDetailScreen(slug: 'situations'),
        size: small,
        textScale: 1.3,
        overrides: _overrides(
          access: '2_years',
          practice: MemoryPractice('2_years'),
          store: MemoryStore(weakCount: 3),
        ),
      );
      expect(find.text('PREMIUM'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
