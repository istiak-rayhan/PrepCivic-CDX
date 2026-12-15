import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prepcivic_app/data/models/topic.dart';
import 'package:prepcivic_app/data/repositories/quiz_repository.dart';
import 'package:prepcivic_app/features/exam/exam_controller.dart';
import 'package:prepcivic_app/features/exam/exam_logic.dart';

import '../../support/fakes.dart';
import 'exam_fakes.dart';

Future<void> settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('selectBalancedExam', () {
    final modules = [for (final t in Topic.all) t.examModule];

    test('spreads forty questions evenly across the six modules', () {
      for (var seed = 0; seed < 20; seed++) {
        final picked = selectBalancedExam(
          bank({for (final m in modules) m: 30}),
          random: Random(seed),
        );
        expect(picked, hasLength(ExamRules.questionCount));
        expect(picked.map((q) => q.id).toSet(), hasLength(40));
        final counts = <String?, int>{};
        for (final q in picked) {
          counts[q.module] = (counts[q.module] ?? 0) + 1;
        }
        expect(counts.keys.toSet(), modules.toSet());
        for (final n in counts.values) {
          expect(n, inInclusiveRange(6, 7));
        }
      }
    });

    test('tops up a short module from the others', () {
      final picked = selectBalancedExam(
        bank({for (final m in modules) m: m == 'histoire' ? 2 : 30, null: 5}),
        random: Random(1),
      );
      expect(picked, hasLength(40));
      expect(picked.where((q) => q.module == 'histoire'), hasLength(2));
      expect(picked.where((q) => q.module == null), isEmpty);
      for (final m in modules.where((m) => m != 'histoire')) {
        expect(picked.where((q) => q.module == m).length, greaterThan(6));
      }
    });

    test('uses untagged questions and never exceeds the bank', () {
      expect(selectBalancedExam(bank({null: 60})), hasLength(40));
      expect(selectBalancedExam(bank({'valeurs': 3, null: 4})), hasLength(7));
      expect(selectBalancedExam(const []), isEmpty);
    });
  });

  group('ExamCountdown', () {
    final start = DateTime(2026, 12, 15, 10);
    final countdown = ExamCountdown(
      startedAt: start,
      duration: ExamRules.duration,
    );

    test('formats mm:ss', () {
      expect(ExamCountdown.format(const Duration(minutes: 45)), '45:00');
      expect(ExamCountdown.format(const Duration(seconds: 61)), '01:01');
      expect(ExamCountdown.format(Duration.zero), '00:00');
      expect(ExamCountdown.format(const Duration(seconds: -5)), '00:00');
    });

    test('derives the time left from the clock', () {
      expect(countdown.remaining(start), ExamRules.duration);
      expect(
        countdown.remaining(
          start.add(
            const Duration(minutes: 44, seconds: 59, milliseconds: 200),
          ),
        ),
        const Duration(seconds: 1),
      );
      expect(countdown.isExpired(start.add(ExamRules.duration)), isTrue);
      expect(
        countdown.remaining(start.add(const Duration(hours: 3))),
        Duration.zero,
      );
      expect(
        countdown.finishedAt(start.add(const Duration(hours: 3))),
        countdown.deadline,
      );
    });

    test('warns under five minutes', () {
      expect(ExamCountdown.isWarning(const Duration(minutes: 5)), isFalse);
      expect(
        ExamCountdown.isWarning(const Duration(minutes: 4, seconds: 59)),
        isTrue,
      );
    });
  });

  group('ExamSessionController', () {
    late ExamWorld world;
    late ProviderContainer container;

    setUp(() async {
      world = ExamWorld();
      container = ProviderContainer(overrides: world.overrides.cast());
      addTearDown(container.dispose);
      // Not awaited: the stream has no listener when no screen reads the session.
      addTearDown(() => unawaited(world.sessions.changes.close()));
      container.listen(examSessionProvider, (_, _) {});
      await settle();
    });

    ExamSessionController controller() =>
        container.read(examSessionProvider.notifier);
    ExamSessionState state() => container.read(examSessionProvider);

    test('loads forty questions with a full clock', () {
      expect(state().status, ExamStatus.ready);
      expect(state().total, 40);
      expect(state().remaining, ExamRules.duration);
      expect(world.quiz.loads, 1);
    });

    test('auto-submits once when the time runs out', () async {
      for (var i = 0; i < 33; i++) {
        controller()
          ..goTo(i)
          ..select(i < 32 ? 0 : 1);
      }
      controller().toggleFlag();

      world.clock.advance(const Duration(minutes: 44, seconds: 59));
      controller().tick();
      expect(state().remaining, const Duration(seconds: 1));
      expect(state().status, ExamStatus.ready);

      world.clock.advance(const Duration(seconds: 1));
      controller().tick();
      await settle();
      expect(state().status, ExamStatus.submitted);
      expect(world.store.saves, 1);
      expect(world.quiz.saves, 1);

      final attempt = world.stats.attempts.single;
      expect(attempt.score, 32);
      expect(attempt.total, 40);
      expect(attempt.passed, isTrue);
      expect(attempt.duration, ExamRules.duration);
      final records = world.stats.answers[attempt.id]!;
      expect(records.where((r) => !r.isAnswered), hasLength(7));
      expect(records[32].flagged, isTrue);

      world.clock.advance(const Duration(minutes: 1));
      controller().tick();
      await settle();
      expect(world.store.saves, 1);
    });

    test('caps the duration after a long background pause', () async {
      world.clock.advance(const Duration(hours: 2));
      controller().tick();
      await settle();
      expect(state().status, ExamStatus.submitted);
      expect(world.stats.attempts.single.duration, ExamRules.duration);
    });

    test('a failed save keeps the exam open and records nothing', () async {
      world.store.fail = true;
      expect(await controller().submit(), isNull);
      expect(state().status, ExamStatus.ready);
      expect(state().saveFailed, isTrue);
      expect(world.quiz.saves, 0);
      world.store.fail = false;
      expect(await controller().submit(), 1);
      expect(world.quiz.saves, 1);
    });

    test('the free attempt gate locks the exam without loading', () async {
      world.quiz.state = const QuizAccess('free', hasTakenFreeMock: true);
      await controller().load();
      expect(state().status, ExamStatus.locked);
      expect(world.quiz.loads, 1);
    });
  });

  test('bonus attempts and paid tiers are not locked', () {
    expect(
      const QuizAccess(
        'free',
        hasTakenFreeMock: true,
        bonusMocks: 1,
      ).needsPremium,
      isFalse,
    );
    expect(
      const ExamHubData(
        access: QuizAccess('free', hasTakenFreeMock: true, bonusMocks: 2),
        attempts: [],
      ).attemptsLeft,
      2,
    );
    expect(
      const ExamHubData(access: QuizAccess('free'), attempts: []).attemptsLeft,
      1,
    );
    expect(MemoryQuiz().state.needsPremium, isFalse);
  });
}
