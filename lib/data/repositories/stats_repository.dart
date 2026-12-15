import 'package:flutter/foundation.dart';

import '../db/database_helper.dart';
import '../models/exam_attempt.dart';
import '../models/topic.dart';

@immutable
class TopicStat {
  const TopicStat({
    required this.topic,
    required this.total,
    required this.mastered,
    required this.seen,
  });

  final Topic topic;
  final int total;
  final int mastered;
  final int seen;

  double get mastery => total == 0 ? 0 : mastered / total;
  int get learning => (seen - mastered).clamp(0, total);
  int get unseen => (total - seen).clamp(0, total);
}

/// Everything the Home and Progress screens show, computed locally.
@immutable
class LearningSnapshot {
  const LearningSnapshot({
    required this.topics,
    required this.attempts,
    required this.answeredToday,
    required this.streakDays,
  });

  final List<TopicStat> topics;
  final List<ExamAttemptSummary> attempts;
  final int answeredToday;
  final int streakDays;

  int get totalQuestions => topics.fold(0, (a, t) => a + t.total);
  int get masteredQuestions => topics.fold(0, (a, t) => a + t.mastered);
  double get mastery =>
      totalQuestions == 0 ? 0 : masteredQuestions / totalQuestions;

  /// Average of the three most recent mock exams, or null if none.
  double? get recentExamAverage {
    if (attempts.isEmpty) return null;
    final recent = attempts.take(3).toList();
    return recent.fold<double>(0, (a, e) => a + e.ratio) / recent.length;
  }

  double? get averageExamScore {
    if (attempts.isEmpty) return null;
    return attempts.fold<double>(0, (a, e) => a + e.ratio) / attempts.length;
  }

  /// Exam readiness: weighted blend of recent mock performance (60 %) and
  /// overall mastery (40 %). Without mock exams it is mastery alone.
  double get readiness {
    final exam = recentExamAverage;
    return exam == null ? mastery : exam * 0.6 + mastery * 0.4;
  }

  TopicStat? get weakestTopic {
    if (topics.isEmpty) return null;
    final sorted = [...topics]..sort((a, b) => a.mastery.compareTo(b.mastery));
    return sorted.first;
  }
}

abstract class StatsRepository {
  const StatsRepository();
  Future<LearningSnapshot> snapshot();
  Future<List<ExamAnswerRecord>> examAnswers(int attemptId);
  Future<ExamAttemptSummary?> examAttempt(int attemptId);
}

class LocalStatsRepository extends StatsRepository {
  const LocalStatsRepository();

  @override
  Future<LearningSnapshot> snapshot() async {
    final db = DatabaseHelper.instance;
    final rows = await db.getCategoryMasteryStats();
    final byId = {for (final r in rows) r['category'] as String: r};
    final topics = [
      for (final t in Topic.all)
        TopicStat(
          topic: t,
          total: (byId[t.id]?['total_questions'] as int?) ?? 0,
          mastered: (byId[t.id]?['mastered_questions'] as int?) ?? 0,
          seen: (byId[t.id]?['seen_questions'] as int?) ?? 0,
        ),
    ];
    final attempts = [
      for (final r in await db.getExamAttempts())
        ExamAttemptSummary.fromRow(r),
    ];
    final results = await db.getResults();
    return LearningSnapshot(
      topics: topics,
      attempts: attempts,
      answeredToday: _answeredToday(results),
      streakDays: _streak([
        for (final r in results) DateTime.tryParse(r['date'] as String? ?? ''),
        for (final a in attempts) a.finishedAt,
      ]),
    );
  }

  @override
  Future<List<ExamAnswerRecord>> examAnswers(int attemptId) async => [
    for (final r in await DatabaseHelper.instance.getExamAnswers(attemptId))
      ExamAnswerRecord.fromRow(r),
  ];

  @override
  Future<ExamAttemptSummary?> examAttempt(int attemptId) async {
    final rows = await DatabaseHelper.instance.getExamAttempts();
    for (final r in rows) {
      if (r['id'] == attemptId) return ExamAttemptSummary.fromRow(r);
    }
    return null;
  }

  static int _answeredToday(List<Map<String, dynamic>> results) {
    final today = _Day.dateOnlyNow();
    var n = 0;
    for (final r in results) {
      final d = DateTime.tryParse(r['date'] as String? ?? '');
      if (d != null && _Day.dateOnly(d) == today) {
        n += (r['total_questions'] as int?) ?? 0;
      }
    }
    return n;
  }

  /// Consecutive days (ending today or yesterday) with any study activity.
  @visibleForTesting
  static int streakFrom(Iterable<DateTime?> dates, DateTime now) {
    final days = {
      for (final d in dates)
        if (d != null) _Day.dateOnly(d),
    };
    var day = _Day.dateOnly(now);
    if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
    var streak = 0;
    while (days.contains(day)) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static int _streak(Iterable<DateTime?> dates) =>
      streakFrom(dates, DateTime.now());
}

/// Minimal date helpers without importing Flutter material.
abstract final class _Day {
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime dateOnlyNow() => dateOnly(DateTime.now());
}
