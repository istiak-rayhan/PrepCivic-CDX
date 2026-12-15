import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prepcivic_app/app/routes.dart';
import 'package:prepcivic_app/data/repositories/quiz_repository.dart';
import 'package:prepcivic_app/features/exam/exam_hub_screen.dart';
import 'package:prepcivic_app/features/exam/exam_result_screen.dart';
import 'package:prepcivic_app/features/exam/exam_review_screen.dart';
import 'package:prepcivic_app/features/exam/exam_session_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';
import '../../support/pump_app.dart';
import 'exam_fakes.dart';

const small = Size(320, 568);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  late ExamWorld world;
  setUp(() {
    world = ExamWorld();
    // Not awaited: the stream has no listener when no screen reads the session.
    addTearDown(() => unawaited(world.sessions.changes.close()));
  });

  /// Unmounts the screen so its ticker is cancelled before the test ends.
  Future<void> unmount(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  group('session', () {
    testWidgets(
      'mock loads forty questions and starts without Firebase question access',
      (tester) async {
        await pumpScreen(
          tester,
          const ExamSessionScreen(),
          overrides: world.overrides,
        );
        expect(find.text('Question 1 of 40'), findsOneWidget);
        expect(find.textContaining('Mock question '), findsOneWidget);
        expect(find.text('45:00'), findsOneWidget);
        expect(find.text('Try again'), findsNothing);
        expect(world.quiz.loads, 1);
        await unmount(tester);
      },
    );

    testWidgets('mock retries an actual bank error and recovers', (
      tester,
    ) async {
      world.quiz.fail = true;
      await pumpScreen(
        tester,
        const ExamSessionScreen(),
        overrides: world.overrides,
      );
      expect(find.text('Try again'), findsOneWidget);
      world.quiz.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 40'), findsOneWidget);
      expect(world.quiz.loads, 2);
      await unmount(tester);
    });

    testWidgets('used free attempt shows the locked state', (tester) async {
      world.quiz.state = const QuizAccess('free', hasTakenFreeMock: true);
      await pumpScreen(
        tester,
        const ExamSessionScreen(),
        overrides: world.overrides,
      );
      expect(find.text("You've used your free mock exam"), findsOneWidget);
      expect(find.text('See plans'), findsOneWidget);
      expect(world.quiz.loads, 0);
      await unmount(tester);
    });

    testWidgets('select, flag, navigate and submit opens the results', (
      tester,
    ) async {
      await pumpRouted(
        tester,
        initial: Routes.examSession,
        overrides: world.overrides,
      );
      // Answers are never revealed during the exam.
      await tester.tap(find.text('Right'));
      await tester.pump();
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      await tester.tap(find.text('Flag for review'));
      await tester.pump();
      expect(find.text('Flagged'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Question 2 of 40'), findsOneWidget);
      await tester.tap(find.text('Previous'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 40'), findsOneWidget);

      await tester.tap(find.byTooltip('Question overview'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 40 answered'), findsOneWidget);
      await tester.tap(find.text('Submit exam'));
      await tester.pumpAndSettle();
      expect(find.text('Submit your exam?'), findsOneWidget);
      expect(find.text('39'), findsOneWidget); // unanswered
      await tester.tap(find.text('Submit exam'));
      await tester.pumpAndSettle();

      expect(world.store.saves, 1);
      expect(world.quiz.saves, 1);
      expect(find.text('1/40'), findsWidgets);
      expect(find.text('NOT YET'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('system back asks before leaving', (tester) async {
      final router = await pumpRouted(
        tester,
        initial: Routes.exam,
        overrides: world.overrides,
      );
      router.push(Routes.examSession);
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 40'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Leave the exam?'), findsOneWidget);
      await tester.tap(find.text('Keep going'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 40'), findsOneWidget);

      await tester.tap(find.byTooltip('Leave the exam'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(find.text('Start mock exam'), findsOneWidget);
      expect(world.store.saves, 0);
      expect(world.quiz.saves, 0);
      await unmount(tester);
    });

    testWidgets('no overflow at 320x568 with 1.3x text, sheets included', (
      tester,
    ) async {
      await pumpRouted(
        tester,
        initial: Routes.examSession,
        overrides: world.overrides,
        size: small,
        textScale: 1.3,
      );
      expect(find.text('Question 1 of 40'), findsOneWidget);
      await tester.tap(find.byTooltip('Question overview'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit exam'));
      await tester.pumpAndSettle();
      expect(find.text('Submit your exam?'), findsOneWidget);
      await tester.ensureVisible(find.text('Keep going'));
      await tester.pump();
      await tester.tap(find.text('Keep going'));
      await tester.pumpAndSettle();
      await unmount(tester);
    });
  });

  group('hub', () {
    testWidgets('free plan shows the remaining attempt and starts the exam', (
      tester,
    ) async {
      await pumpRouted(
        tester,
        initial: Routes.exam,
        overrides: world.overrides,
      );
      expect(find.text('40'), findsOneWidget);
      expect(find.text('32/40'), findsOneWidget);
      expect(
        find.text('1 free attempt left · invite friends for more'),
        findsOneWidget,
      );
      expect(find.text('No attempts yet'), findsOneWidget);
      await tester.tap(find.text('Start mock exam'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 40'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('used free attempt opens the paywall instead', (tester) async {
      world.quiz.state = const QuizAccess('free', hasTakenFreeMock: true);
      seedAttempt(world.stats, id: 1, score: 34);
      seedAttempt(world.stats, id: 2, score: 28);
      await pumpRouted(
        tester,
        initial: Routes.exam,
        overrides: world.overrides,
      );
      expect(
        find.text('No free attempts left · unlock unlimited exams'),
        findsOneWidget,
      );
      // Newest first.
      final failed = tester.getTopLeft(find.text('Not yet · 70%'));
      final passed = tester.getTopLeft(find.text('Passed · 85%'));
      expect(failed.dy, lessThan(passed.dy));

      await tester.tap(find.text('Start mock exam'));
      await tester.pumpAndSettle();
      expect(find.text('PAYWALL'), findsOneWidget);
      expect(world.quiz.loads, 0);
      await unmount(tester);
    });

    testWidgets('paid plan is unlimited', (tester) async {
      world.quiz.state = const QuizAccess('nationality');
      await pumpScreen(
        tester,
        const ExamHubScreen(),
        overrides: world.overrides,
      );
      expect(find.text('Unlimited mock exams with your plan'), findsOneWidget);
    });

    testWidgets('no overflow at 320x568 with 1.3x text', (tester) async {
      for (var i = 1; i <= 5; i++) {
        seedAttempt(world.stats, id: i, score: 20 + i * 3);
      }
      await pumpScreen(
        tester,
        const ExamHubScreen(),
        overrides: world.overrides,
        size: small,
        textScale: 1.3,
      );
      await tester.scrollUntilVisible(find.text('See all'), 200);
      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();
      expect(find.text('Show less'), findsOneWidget);
      // The oldest attempt (id 1: 23/40) is listed last.
      await tester.scrollUntilVisible(find.text('23/40'), 200);
      expect(find.text('Not yet · 57%'), findsOneWidget);
    });
  });

  group('results', () {
    testWidgets('passed attempt', (tester) async {
      seedAttempt(world.stats, id: 7, score: 34);
      await pumpScreen(
        tester,
        const ExamResultScreen(attemptId: 7),
        overrides: world.overrides,
      );
      expect(find.text('34/40'), findsOneWidget);
      expect(find.text('PASSED'), findsOneWidget);
      expect(find.text('Excellent!'), findsOneWidget);
      expect(
        find.textContaining('You scored 34/40 in 38 minutes.'),
        findsOneWidget,
      );
      expect(find.text('Score by theme'), findsOneWidget);
      expect(find.text('La République'), findsOneWidget);
      expect(find.text('Review answers'), findsOneWidget);
    });

    testWidgets('failed attempt', (tester) async {
      seedAttempt(world.stats, id: 8, score: 20);
      await pumpScreen(
        tester,
        const ExamResultScreen(attemptId: 8),
        overrides: world.overrides,
      );
      expect(find.text('20/40'), findsOneWidget);
      expect(find.text('NOT YET'), findsOneWidget);
      expect(find.text('Not quite yet'), findsOneWidget);
      expect(find.textContaining('You need 32/40 to pass'), findsOneWidget);
    });

    testWidgets('empty attempt and missing attempt are safe', (tester) async {
      seedAttempt(world.stats, id: 9, score: 0, total: 0);
      await pumpScreen(
        tester,
        const ExamResultScreen(attemptId: 9),
        overrides: world.overrides,
      );
      expect(find.text('0/0'), findsOneWidget);
      expect(find.text('Score by theme'), findsNothing);

      await pumpScreen(
        tester,
        const ExamResultScreen(attemptId: 404),
        overrides: world.overrides,
      );
      expect(find.text('This attempt could not be found.'), findsOneWidget);
    });

    testWidgets('no overflow at 320x568 with 1.3x text', (tester) async {
      seedAttempt(world.stats, id: 7, score: 34);
      await pumpScreen(
        tester,
        const ExamResultScreen(attemptId: 7),
        overrides: world.overrides,
        size: small,
        textScale: 1.3,
      );
      await tester.drag(find.byType(ListView), const Offset(0, -800));
      await tester.pumpAndSettle();
      expect(find.text('Institutions'), findsOneWidget);
    });

    testWidgets('review answers opens from the results', (tester) async {
      seedAttempt(world.stats, id: 3, score: 30, unanswered: 4, flagged: 2);
      await pumpRouted(
        tester,
        initial: Routes.examResult(3),
        overrides: world.overrides,
      );
      await tester.tap(find.text('Review answers'));
      await tester.pumpAndSettle();
      expect(find.byType(ExamReviewScreen), findsOneWidget);
      await unmount(tester);
    });
  });

  group('review', () {
    testWidgets('filters wrong, flagged and unanswered answers', (
      tester,
    ) async {
      seedAttempt(world.stats, id: 3, score: 30, unanswered: 4, flagged: 2);
      await pumpScreen(
        tester,
        const ExamReviewScreen(attemptId: 3),
        overrides: world.overrides,
      );
      expect(find.text('All 40'), findsOneWidget);
      expect(find.text('Wrong 6'), findsOneWidget);
      expect(find.text('Flagged 2'), findsOneWidget);
      expect(find.text('Unanswered 4'), findsOneWidget);

      await tester.ensureVisible(find.text('Wrong 6'));
      await tester.pump();
      await tester.tap(find.text('Wrong 6'));
      await tester.pumpAndSettle();
      expect(find.text('Question 35 ?'), findsOneWidget);
      expect(find.text('Question 1 ?'), findsNothing);
      expect(find.text('Your answer'), findsWidgets);
      expect(find.text('Mauvaise réponse'), findsWidgets);

      await tester.ensureVisible(find.text('Unanswered 4'));
      await tester.pump();
      await tester.tap(find.text('Unanswered 4'));
      await tester.pumpAndSettle();
      expect(find.text('Not answered'), findsWidgets);
      expect(find.text('Question 31 ?'), findsOneWidget);
    });

    testWidgets('no overflow at 320x568 with 1.3x text', (tester) async {
      seedAttempt(world.stats, id: 3, score: 30, unanswered: 4, flagged: 2);
      await pumpScreen(
        tester,
        const ExamReviewScreen(attemptId: 3),
        overrides: world.overrides,
        size: small,
        textScale: 1.3,
      );
      await tester.ensureVisible(find.text('Wrong 6'));
      await tester.pump();
      await tester.tap(find.text('Wrong 6'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(find.text('Practise these questions'), findsOneWidget);
    });
  });

  test('MemoryQuiz still offers the free attempt', () {
    expect(MemoryQuiz().state.needsPremium, isFalse);
  });
}
