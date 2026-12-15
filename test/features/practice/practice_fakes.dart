import 'package:prepcivic_app/data/models/exam_attempt.dart';
import 'package:prepcivic_app/data/models/topic.dart';
import 'package:prepcivic_app/data/repositories/stats_repository.dart';
import 'package:prepcivic_app/features/practice/practice_store.dart';

import '../../support/fakes.dart';

/// In-memory replacement for the SQLite calls behind [PracticeStore].
class MemoryStore extends PracticeStore {
  MemoryStore({
    Set<String>? bookmarks,
    this.weakCount = 0,
    this.rows = const [],
  }) : bookmarks = bookmarks ?? {};

  final Set<String> bookmarks;
  final int weakCount;

  /// Rows returned for weak/unseen/by-hash lookups.
  final List<Map<String, dynamic>> rows;
  final results = <(int, int, String)>[];

  @override
  Future<List<Map<String, dynamic>>> weakQuestions(String category) async =>
      rows;

  @override
  Future<int> countWeak(String category) async => weakCount;

  @override
  Future<List<Map<String, dynamic>>> unseenQuestions(String category) async =>
      rows;

  @override
  Future<List<Map<String, dynamic>>> questionsByHashes(
    List<String> hashes,
  ) async => [
    for (final r in rows)
      if (hashes.contains(r['hash_id'])) r,
  ];

  @override
  Future<bool> toggleBookmark(String hash) async {
    if (bookmarks.remove(hash)) return false;
    bookmarks.add(hash);
    return true;
  }

  @override
  Future<Set<String>> bookmarkedHashes() async => {...bookmarks};

  @override
  Future<void> saveResult(int score, int total, String type) async {
    results.add((score, total, type));
  }
}

/// Stats with fixed per-topic numbers.
class MemoryStats extends StatsRepository {
  const MemoryStats();

  @override
  Future<LearningSnapshot> snapshot() async => LearningSnapshot(
    topics: [
      for (final t in Topic.all)
        TopicStat(topic: t, total: 149, mastered: 62, seen: 103),
    ],
    attempts: const [],
    answeredToday: 0,
    streakDays: 0,
  );

  @override
  Future<List<ExamAnswerRecord>> examAnswers(int attemptId) async => const [];

  @override
  Future<ExamAttemptSummary?> examAttempt(int attemptId) async => null;
}

/// Practice repository whose rows carry Arabic translations.
class ArabicPractice extends MemoryPractice {
  ArabicPractice() : super('free');

  @override
  Future<List<Map<String, dynamic>>> questions(
    String category,
    String tier,
    Set<String> excludeHashes,
  ) async {
    loads++;
    return [
      for (var i = 0; i < 10; i++)
        {
          'hash_id': 'ar-$i',
          'category': category,
          'text_fr': 'Quelle est la devise de la République française ?',
          'text_ar':
              'Quelle est la devise de la République française ? '
              '(ما هو شعار الجمهورية الفرنسية؟)',
          'options': [
            {
              'id': 1,
              'text_fr': 'Liberté, Égalité, Fraternité',
              'text_ar':
                  'Liberté, Égalité, Fraternité (الحرية، المساواة، الأخوة)',
              'is_correct': 1,
            },
            {
              'id': 2,
              'text_fr': 'Travail, Famille, Patrie',
              'text_ar': 'Travail, Famille, Patrie (العمل، الأسرة، الوطن)',
              'is_correct': 0,
            },
          ],
        },
    ];
  }
}
