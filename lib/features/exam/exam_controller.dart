import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../data/models/exam_attempt.dart';
import '../../data/models/question_model.dart';
import '../../data/models/topic.dart';
import '../../data/repositories/quiz_repository.dart';
import 'exam_logic.dart';
import 'exam_store.dart';

Duration? _noRetry(int count, Object error) => null;

/// Mock-exam access for the signed-in user. Paid access only ever comes from
/// the RevenueCat tier held by the session; the quiz repository supplies the
/// free-attempt and bonus counters (and the legacy tier as a fallback).
Future<QuizAccess> resolveMockAccess(Ref ref) async {
  final tier = ref.read(sessionProvider).tier;
  final access = await ref.read(quizRepositoryProvider).access(true);
  if (tier.isPaid && access.tier == 'free') return QuizAccess(tier.id);
  return access;
}

// ---------------------------------------------------------------------------
// Hub
// ---------------------------------------------------------------------------

@immutable
class ExamHubData {
  const ExamHubData({required this.access, required this.attempts});

  final QuizAccess access;

  /// Newest first.
  final List<ExamAttemptSummary> attempts;

  bool get isPaid => access.tier != 'free';
  bool get needsPremium => access.needsPremium;

  /// Free attempts still available on the free plan (unused free attempt
  /// plus bonus attempts earned by inviting friends).
  int get attemptsLeft =>
      (access.hasTakenFreeMock ? 0 : ExamRules.freeMockExams) +
      access.bonusMocks.clamp(0, 1000000);
}

final examHubProvider = FutureProvider.autoDispose<ExamHubData>((ref) async {
  // Rebuild after a purchase or restore changes the RevenueCat tier.
  ref.watch(sessionProvider.select((s) => s.tier));
  final (access, snapshot) = await (
    resolveMockAccess(ref),
    ref.read(statsRepositoryProvider).snapshot(),
  ).wait;
  final attempts = [...snapshot.attempts]
    ..sort((a, b) {
      final byDate = b.finishedAt.compareTo(a.finishedAt);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
  return ExamHubData(access: access, attempts: attempts);
}, retry: _noRetry);

// ---------------------------------------------------------------------------
// Results & review
// ---------------------------------------------------------------------------

@immutable
class ThemeScore {
  const ThemeScore({this.topic, required this.correct, required this.total});

  /// Null for questions without a known exam module.
  final Topic? topic;
  final int correct;
  final int total;

  double get ratio => total == 0 ? 0 : correct / total;
}

@immutable
class ExamReport {
  const ExamReport({required this.attempt, required this.answers});

  final ExamAttemptSummary attempt;
  final List<ExamAnswerRecord> answers;

  List<ThemeScore> get themes {
    final correct = <Topic?, int>{};
    final total = <Topic?, int>{};
    for (final a in answers) {
      final t = Topic.byExamModule(a.module);
      total[t] = (total[t] ?? 0) + 1;
      if (a.isCorrect) correct[t] = (correct[t] ?? 0) + 1;
    }
    return [
      for (final t in [...Topic.all, null])
        if ((total[t] ?? 0) > 0)
          ThemeScore(topic: t, correct: correct[t] ?? 0, total: total[t]!),
    ];
  }

  Iterable<ExamAnswerRecord> get wrong =>
      answers.where((a) => a.isAnswered && !a.isCorrect);
  Iterable<ExamAnswerRecord> get flagged => answers.where((a) => a.flagged);
  Iterable<ExamAnswerRecord> get unanswered =>
      answers.where((a) => !a.isAnswered);
}

/// Null when the attempt does not exist.
final examReportProvider = FutureProvider.autoDispose.family<ExamReport?, int>((
  ref,
  id,
) async {
  final stats = ref.read(statsRepositoryProvider);
  final attempt = await stats.examAttempt(id);
  if (attempt == null) return null;
  final answers = await stats.examAnswers(id);
  return ExamReport(attempt: attempt, answers: answers);
}, retry: _noRetry);

// ---------------------------------------------------------------------------
// Session
// ---------------------------------------------------------------------------

enum ExamStatus { loading, error, locked, ready, submitting, submitted }

@immutable
class ExamSessionState {
  const ExamSessionState({
    this.status = ExamStatus.loading,
    this.questions = const [],
    this.answers = const [],
    this.flagged = const {},
    this.index = 0,
    this.countdown,
    this.remaining = ExamRules.duration,
    this.attemptId,
    this.saveFailed = false,
  });

  final ExamStatus status;
  final List<QuestionModel> questions;

  /// Selected option per question (null = unanswered).
  final List<int?> answers;
  final Set<int> flagged;
  final int index;
  final ExamCountdown? countdown;
  final Duration remaining;
  final int? attemptId;
  final bool saveFailed;

  int get total => questions.length;
  QuestionModel? get current =>
      index < questions.length ? questions[index] : null;
  int? get currentAnswer => index < answers.length ? answers[index] : null;
  bool get isFirst => index == 0;
  bool get isLast => index >= questions.length - 1;
  bool get isFlagged => flagged.contains(index);
  int get answeredCount => answers.where((a) => a != null).length;
  int get unansweredCount => total - answeredCount;
  int get flaggedCount => flagged.length;
  bool get inProgress =>
      status == ExamStatus.ready || status == ExamStatus.submitting;

  int get score {
    var s = 0;
    for (var i = 0; i < questions.length; i++) {
      if (answers[i] == questions[i].correctAnswerIndex) s++;
    }
    return s;
  }

  ExamSessionState copyWith({
    ExamStatus? status,
    List<int?>? answers,
    Set<int>? flagged,
    int? index,
    Duration? remaining,
    int? attemptId,
    bool? saveFailed,
  }) => ExamSessionState(
    status: status ?? this.status,
    questions: questions,
    answers: answers ?? this.answers,
    flagged: flagged ?? this.flagged,
    index: index ?? this.index,
    countdown: countdown,
    remaining: remaining ?? this.remaining,
    attemptId: attemptId ?? this.attemptId,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

/// Runs one mock exam: gate, balanced question pick, answers, flags, the
/// clock-derived countdown and submission. The quiz owns the mock gate:
/// a free attempt or bonus is only consumed when the exam is submitted.
class ExamSessionController extends Notifier<ExamSessionState> {
  QuizAccess _access = const QuizAccess('free');
  int _generation = 0;
  bool _autoSubmitTried = false;

  DateTime _now() => ref.read(examClockProvider)();

  @override
  ExamSessionState build() {
    ref.onDispose(() => _generation++);
    Future.microtask(load);
    return const ExamSessionState();
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    final generation = ++_generation;
    _autoSubmitTried = false;
    state = const ExamSessionState();
    try {
      final access = await resolveMockAccess(ref);
      if (!ref.mounted || generation != _generation) return;
      _access = access;
      if (access.needsPremium) {
        state = const ExamSessionState(status: ExamStatus.locked);
        return;
      }
      final bank = await ref
          .read(quizRepositoryProvider)
          .questions(true, 'mock');
      if (!ref.mounted || generation != _generation) return;
      final questions = selectBalancedExam(bank);
      if (questions.isEmpty) throw StateError('The mock bank is empty');
      final countdown = ExamCountdown(
        startedAt: _now(),
        duration: ExamRules.duration,
      );
      state = ExamSessionState(
        status: ExamStatus.ready,
        questions: questions,
        answers: List<int?>.filled(questions.length, null),
        countdown: countdown,
        remaining: countdown.duration,
      );
    } catch (error) {
      debugPrint('Mock exam could not start: $error');
      if (ref.mounted && generation == _generation) {
        state = const ExamSessionState(status: ExamStatus.error);
      }
    }
  }

  void select(int option) {
    if (state.status != ExamStatus.ready) return;
    final answers = [...state.answers];
    answers[state.index] = option;
    state = state.copyWith(answers: answers);
  }

  void goTo(int index) {
    if (!state.inProgress || index < 0 || index >= state.total) return;
    state = state.copyWith(index: index);
  }

  void next() => goTo(state.index + 1);
  void previous() => goTo(state.index - 1);

  void toggleFlag() {
    if (state.status != ExamStatus.ready) return;
    final flagged = {...state.flagged};
    if (!flagged.remove(state.index)) flagged.add(state.index);
    state = state.copyWith(flagged: flagged);
  }

  /// Recomputes the time left from the clock. Auto-submits once at 00:00.
  void tick() {
    final countdown = state.countdown;
    if (state.status != ExamStatus.ready || countdown == null) return;
    final remaining = countdown.remaining(_now());
    if (remaining != state.remaining) {
      state = state.copyWith(remaining: remaining);
    }
    if (remaining == Duration.zero && !_autoSubmitTried) {
      _autoSubmitTried = true;
      unawaited(submit());
    }
  }

  /// Saves the attempt and records it for the free-attempt accounting.
  /// Returns the attempt id, or null if nothing was saved.
  Future<int?> submit() async {
    final countdown = state.countdown;
    if (state.status != ExamStatus.ready || countdown == null) return null;
    final generation = _generation;
    final snapshot = state;
    state = state.copyWith(status: ExamStatus.submitting, saveFailed: false);

    final finishedAt = countdown.finishedAt(_now());
    final score = snapshot.score;
    final total = snapshot.total;
    final records = [
      for (var i = 0; i < snapshot.questions.length; i++)
        ExamAnswerRecord(
          position: i,
          questionId: snapshot.questions[i].id,
          module: snapshot.questions[i].module,
          question: snapshot.questions[i].questionText ?? '',
          options: snapshot.questions[i].options,
          correctIndex: snapshot.questions[i].correctAnswerIndex,
          selectedIndex: snapshot.answers[i],
          flagged: snapshot.flagged.contains(i),
        ),
    ];

    final int id;
    try {
      id = await ref
          .read(examStoreProvider)
          .saveAttempt(
            startedAt: countdown.startedAt,
            finishedAt: finishedAt,
            score: score,
            total: total,
            passMark: ExamRules.passMark,
            answers: records,
          );
    } catch (error) {
      debugPrint('Mock exam could not be saved: $error');
      if (ref.mounted && generation == _generation) {
        state = state.copyWith(status: ExamStatus.ready, saveFailed: true);
      }
      return null;
    }

    try {
      // Keeps the legacy free-attempt / bonus accounting and cloud scores.
      await ref
          .read(quizRepositoryProvider)
          .record(true, 'mock', _access, score, total);
    } catch (error) {
      debugPrint('Mock attempt saved locally; recording failed: $error');
    }

    if (ref.mounted) {
      ref.invalidate(examHubProvider);
      if (generation == _generation) {
        state = state.copyWith(status: ExamStatus.submitted, attemptId: id);
      }
    }
    return id;
  }
}

final examSessionProvider =
    NotifierProvider.autoDispose<ExamSessionController, ExamSessionState>(
      ExamSessionController.new,
    );
