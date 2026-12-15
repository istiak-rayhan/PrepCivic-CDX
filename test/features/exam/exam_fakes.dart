import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:prepcivic_app/app/providers.dart';
import 'package:prepcivic_app/app/routes.dart';
import 'package:prepcivic_app/core/l10n/languages.dart';
import 'package:prepcivic_app/core/theme/app_theme.dart';
import 'package:prepcivic_app/data/models/exam_attempt.dart';
import 'package:prepcivic_app/data/models/question_model.dart';
import 'package:prepcivic_app/data/repositories/stats_repository.dart';
import 'package:prepcivic_app/features/exam/exam_hub_screen.dart';
import 'package:prepcivic_app/features/exam/exam_result_screen.dart';
import 'package:prepcivic_app/features/exam/exam_review_screen.dart';
import 'package:prepcivic_app/features/exam/exam_session_screen.dart';
import 'package:prepcivic_app/features/exam/exam_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

/// Settable wall clock for the exam timer.
class FakeClock {
  FakeClock([DateTime? start]) : now = start ?? DateTime(2026, 12, 15, 10);
  DateTime now;
  void advance(Duration d) => now = now.add(d);
  DateTime call() => now;
}

/// In-memory stats: attempts and answers, newest attempt first.
class MemoryStats extends StatsRepository {
  final attempts = <ExamAttemptSummary>[];
  final answers = <int, List<ExamAnswerRecord>>{};

  void add(ExamAttemptSummary attempt, List<ExamAnswerRecord> records) {
    attempts.insert(0, attempt);
    answers[attempt.id] = records;
  }

  @override
  Future<LearningSnapshot> snapshot() async => LearningSnapshot(
    topics: const [],
    attempts: List.of(attempts),
    answeredToday: 0,
    streakDays: 0,
  );

  @override
  Future<List<ExamAnswerRecord>> examAnswers(int attemptId) async =>
      answers[attemptId] ?? const [];

  @override
  Future<ExamAttemptSummary?> examAttempt(int attemptId) async {
    for (final a in attempts) {
      if (a.id == attemptId) return a;
    }
    return null;
  }
}

/// Saves attempts into [stats] so the result screen can read them back.
class MemoryExamStore extends ExamStore {
  MemoryExamStore(this.stats);
  final MemoryStats stats;
  int saves = 0;
  bool fail = false;

  @override
  Future<int> saveAttempt({
    required DateTime startedAt,
    required DateTime finishedAt,
    required int score,
    required int total,
    required int passMark,
    required List<ExamAnswerRecord> answers,
  }) async {
    if (fail) throw StateError('Disk full');
    saves++;
    final id = stats.attempts.length + 1;
    stats.add(
      ExamAttemptSummary(
        id: id,
        finishedAt: finishedAt,
        duration: finishedAt.difference(startedAt),
        score: score,
        total: total,
        passMark: passMark,
      ),
      [
        for (var i = 0; i < answers.length; i++)
          ExamAnswerRecord(
            position: i,
            questionId: answers[i].questionId,
            module: answers[i].module,
            question: answers[i].question,
            options: answers[i].options,
            correctIndex: answers[i].correctIndex,
            selectedIndex: answers[i].selectedIndex,
            flagged: answers[i].flagged,
          ),
      ],
    );
    return id;
  }
}

/// Everything the exam feature reads, wired to fakes.
class ExamWorld {
  ExamWorld({MemoryQuiz? quiz, String tier = 'free'})
    : quiz = quiz ?? MemoryQuiz(),
      sessions = MemorySessions(null, guest: true, access: tier);

  final MemoryQuiz quiz;
  final MemorySessions sessions;
  final stats = MemoryStats();
  late final store = MemoryExamStore(stats);
  final clock = FakeClock();

  List get overrides => [
    quizRepositoryProvider.overrideWithValue(quiz),
    sessionRepositoryProvider.overrideWithValue(sessions),
    statsRepositoryProvider.overrideWithValue(stats),
    examStoreProvider.overrideWithValue(store),
    examClockProvider.overrideWithValue(clock.call),
  ];
}

ExamAnswerRecord answer(
  int position, {
  String? module = 'histoire',
  int? selected = 0,
  bool flagged = false,
}) => ExamAnswerRecord(
  position: position,
  questionId: 'q$position',
  module: module,
  question: 'Question ${position + 1} ?',
  options: const ['Bonne réponse', 'Mauvaise réponse', 'Autre', 'Encore'],
  correctIndex: 0,
  selectedIndex: selected,
  flagged: flagged,
);

/// A finished attempt with [score] correct answers out of [total].
void seedAttempt(
  MemoryStats stats, {
  required int id,
  required int score,
  int total = 40,
  int unanswered = 0,
  int flagged = 0,
}) {
  const modules = [
    'republique',
    'histoire',
    'valeurs',
    'situations',
    'societe',
    'institutions',
  ];
  stats.add(
    ExamAttemptSummary(
      id: id,
      finishedAt: DateTime(2026, 12, 12, 10, 38),
      duration: const Duration(minutes: 38),
      score: score,
      total: total,
      passMark: 32,
    ),
    [
      for (var i = 0; i < total; i++)
        answer(
          i,
          module: modules[i % modules.length],
          selected: i < score
              ? 0
              : i < score + unanswered
              ? null
              : 1,
          flagged: i < flagged,
        ),
    ],
  );
}

List<QuestionModel> bank(Map<String?, int> perModule) => [
  for (final e in perModule.entries)
    for (var i = 0; i < e.value; i++)
      QuestionModel(
        id: '${e.key}-$i',
        questionText: 'Q ${e.key} $i',
        options: const ['A', 'B', 'C', 'D'],
        correctAnswerIndex: 0,
        module: e.key,
      ),
];

/// Pumps the exam screens behind a real GoRouter so push / pushReplacement
/// behave as in the app.
Future<GoRouter> pumpRouted(
  WidgetTester tester, {
  required String initial,
  required List overrides,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  Widget stub(String name) => Scaffold(body: Center(child: Text(name)));
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: Routes.home, builder: (_, _) => stub('HOME')),
      GoRoute(path: Routes.practice, builder: (_, _) => stub('PRACTICE')),
      GoRoute(path: Routes.invite, builder: (_, _) => stub('INVITE')),
      GoRoute(
        path: Routes.paywall,
        builder: (context, _) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => context.pop(true),
              child: const Text('PAYWALL'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: Routes.exam,
        builder: (_, _) => const ExamHubScreen(),
        routes: [
          GoRoute(
            path: 'result/:id',
            builder: (_, s) =>
                ExamResultScreen(attemptId: int.parse(s.pathParameters['id']!)),
          ),
          GoRoute(
            path: 'review/:id',
            builder: (_, s) =>
                ExamReviewScreen(attemptId: int.parse(s.pathParameters['id']!)),
          ),
        ],
      ),
      GoRoute(
        path: Routes.examSession,
        builder: (_, _) => const ExamSessionScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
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
        startLocale: const Locale('en'),
        fallbackLocale: const Locale('fr'),
        useFallbackTranslations: true,
        saveLocale: false,
        child: Builder(
          builder: (context) => MaterialApp.router(
            theme: AppTheme.light(),
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            routerConfig: router,
            builder: (context, c) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: c!,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}
