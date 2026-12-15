import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../data/models/topic.dart';
import 'practice_question.dart';
import 'practice_request.dart';
import 'practice_store.dart';

enum PracticePhase { loading, error, empty, question, summary }

@immutable
class PracticeSessionState {
  const PracticeSessionState({
    this.phase = PracticePhase.loading,
    this.questions = const [],
    this.index = 0,
    this.answers = const {},
    this.pending,
    this.reviewing = false,
    this.bookmarks = const {},
    this.elapsed = Duration.zero,
  });

  final PracticePhase phase;
  final List<PracticeQuestion> questions;
  final int index;

  /// Checked answers: question index → chosen option id. Never changes once
  /// set, so review mode cannot rescore.
  final Map<int, int> answers;

  /// Option picked on the current question but not checked yet.
  final int? pending;
  final bool reviewing;
  final Set<String> bookmarks;

  /// Time spent on the set, filled in when the summary opens.
  final Duration elapsed;

  int get total => questions.length;
  PracticeQuestion? get current =>
      index < questions.length ? questions[index] : null;
  bool get isLast => index >= questions.length - 1;
  bool get currentChecked => answers.containsKey(index);
  bool get isBookmarked => current != null && bookmarks.contains(current!.hash);

  bool isCorrectAt(int i) {
    final q = questions[i];
    return q.optionById(answers[i])?.isCorrect ?? false;
  }

  int get score => [
    for (final i in answers.keys)
      if (isCorrectAt(i)) i,
  ].length;

  List<int> get mistakes => [
    for (var i = 0; i < questions.length; i++)
      if (answers.containsKey(i) && !isCorrectAt(i)) i,
  ];

  /// True once the learner has committed to the set and leaving would lose
  /// their place.
  bool get inProgress =>
      phase == PracticePhase.question && !reviewing && answers.isNotEmpty;

  PracticeSessionState copyWith({
    PracticePhase? phase,
    List<PracticeQuestion>? questions,
    int? index,
    Map<int, int>? answers,
    int? pending,
    bool clearPending = false,
    bool? reviewing,
    Set<String>? bookmarks,
    Duration? elapsed,
  }) => PracticeSessionState(
    phase: phase ?? this.phase,
    questions: questions ?? this.questions,
    index: index ?? this.index,
    answers: answers ?? this.answers,
    pending: clearPending ? null : pending ?? this.pending,
    reviewing: reviewing ?? this.reviewing,
    bookmarks: bookmarks ?? this.bookmarks,
    elapsed: elapsed ?? this.elapsed,
  );
}

/// Drives one practice route: loading a set, answering, summary, review and
/// "practise 10 more" (which excludes every question already seen in this
/// chain of sets).
class PracticeSessionController extends Notifier<PracticeSessionState> {
  PracticeSessionController(this.request);

  final PracticeRequest request;

  static const setSize = 10;

  final Set<String> _seen = {};
  final Stopwatch _clock = Stopwatch();
  bool _resultSaved = false;
  int _loadGeneration = 0;

  Topic? get topic =>
      request.topicSlug == null ? null : Topic.bySlug(request.topicSlug!);

  /// Category stored in the results table (`practice:<category>`).
  String get resultType => 'practice:${topic?.id ?? 'saved'}';

  @override
  PracticeSessionState build() {
    ref.onDispose(() => _loadGeneration++);
    Future.microtask(load);
    return const PracticeSessionState();
  }

  PracticeStore get _store => ref.read(practiceStoreProvider);

  Future<List<Map<String, dynamic>>> _fetch() async {
    final category = topic?.id;
    switch (request.mode) {
      case PracticeMode.quick:
        if (category == null) return const [];
        // Paid access comes only from the session (RevenueCat) tier.
        final tier = ref.read(sessionProvider).tier;
        return ref
            .read(practiceRepositoryProvider)
            .questions(category, tier.id, Set.of(_seen));
      case PracticeMode.weakSpots:
        if (category == null) return const [];
        return _store.weakQuestions(category);
      case PracticeMode.unseen:
        if (category == null) return const [];
        return _store.unseenQuestions(category);
      case PracticeMode.saved:
        final hashes = (await _store.bookmarkedHashes()).toList()..shuffle();
        return _store.questionsByHashes(hashes);
    }
  }

  /// Loads a new set and resets index, score and selections.
  Future<void> load() async {
    if (!ref.mounted) return;
    final generation = ++_loadGeneration;
    state = state.copyWith(
      phase: PracticePhase.loading,
      reviewing: false,
      clearPending: true,
    );
    try {
      final rows = await _fetch();
      var questions = [
        for (final r in rows) PracticeQuestion.fromRow(r),
      ].where((q) => q.options.isNotEmpty).toList();
      if (request.mode != PracticeMode.quick) {
        // The repository already excludes seen hashes for quick mode.
        questions = questions.where((q) => !_seen.contains(q.hash)).toList();
      }
      if (questions.length > setSize) questions = questions.sublist(0, setSize);
      Set<String> bookmarks;
      try {
        bookmarks = await _store.bookmarkedHashes();
      } catch (error) {
        debugPrint('Bookmarks unavailable: $error');
        bookmarks = const {};
      }
      if (!ref.mounted || generation != _loadGeneration) return;
      _seen.addAll(questions.map((q) => q.hash));
      _resultSaved = false;
      _clock
        ..reset()
        ..start();
      state = PracticeSessionState(
        phase: questions.isEmpty ? PracticePhase.empty : PracticePhase.question,
        questions: questions,
        bookmarks: bookmarks,
      );
    } catch (error) {
      debugPrint('Practice load failed: $error');
      if (!ref.mounted || generation != _loadGeneration) return;
      state = state.copyWith(phase: PracticePhase.error);
    }
  }

  void select(int optionId) {
    if (state.phase != PracticePhase.question ||
        state.reviewing ||
        state.currentChecked) {
      return;
    }
    state = state.copyWith(pending: optionId);
  }

  /// Commits the pending answer and records progress once.
  Future<void> check() async {
    final s = state;
    final pending = s.pending;
    final question = s.current;
    if (s.reviewing ||
        s.currentChecked ||
        pending == null ||
        question == null) {
      return;
    }
    state = s.copyWith(
      answers: {...s.answers, s.index: pending},
      clearPending: true,
    );
    final correct = question.optionById(pending)?.isCorrect ?? false;
    try {
      await ref
          .read(practiceRepositoryProvider)
          .saveAnswer(question.hash, correct);
    } catch (error) {
      debugPrint('Progress save failed: $error');
    }
  }

  void next() {
    final s = state;
    if (s.phase != PracticePhase.question) return;
    if (!s.reviewing && !s.currentChecked) return;
    if (!s.isLast) {
      state = s.copyWith(index: s.index + 1, clearPending: true);
    } else if (s.reviewing) {
      state = s.copyWith(phase: PracticePhase.summary, reviewing: false);
    } else {
      _finish();
    }
  }

  void previous() {
    final s = state;
    if (!s.reviewing || s.index == 0) return;
    state = s.copyWith(index: s.index - 1);
  }

  void _finish() {
    _clock.stop();
    final s = state;
    state = s.copyWith(phase: PracticePhase.summary, elapsed: _clock.elapsed);
    if (_resultSaved) return;
    _resultSaved = true;
    unawaited(
      _store.saveResult(s.score, s.total, resultType).catchError((Object e) {
        debugPrint('Practice result save failed: $e');
      }),
    );
  }

  /// Read-only walk through the finished set, starting at [from].
  void review([int from = 0]) {
    final s = state;
    if (s.phase != PracticePhase.summary || s.questions.isEmpty) return;
    state = s.copyWith(
      phase: PracticePhase.question,
      reviewing: true,
      index: from.clamp(0, s.total - 1),
      clearPending: true,
    );
  }

  void exitReview() {
    if (!state.reviewing) return;
    state = state.copyWith(phase: PracticePhase.summary, reviewing: false);
  }

  /// Bookmarks or un-bookmarks the current question. Returns the new value.
  Future<bool?> toggleBookmark() async {
    final question = state.current;
    if (question == null) return null;
    try {
      final saved = await _store.toggleBookmark(question.hash);
      if (!ref.mounted) return saved;
      final bookmarks = {...state.bookmarks};
      saved ? bookmarks.add(question.hash) : bookmarks.remove(question.hash);
      state = state.copyWith(bookmarks: bookmarks);
      return saved;
    } catch (error) {
      debugPrint('Bookmark failed: $error');
      return null;
    }
  }
}

final practiceSessionProvider = NotifierProvider.autoDispose
    .family<PracticeSessionController, PracticeSessionState, PracticeRequest>(
      PracticeSessionController.new,
    );
