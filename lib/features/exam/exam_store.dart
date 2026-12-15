import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/database_helper.dart';
import '../../data/models/exam_attempt.dart';

/// Persists finished mock exams. A thin seam over [DatabaseHelper] so tests
/// can record attempts in memory.
abstract class ExamStore {
  const ExamStore();

  /// Saves the attempt with its answers and returns the new attempt id.
  Future<int> saveAttempt({
    required DateTime startedAt,
    required DateTime finishedAt,
    required int score,
    required int total,
    required int passMark,
    required List<ExamAnswerRecord> answers,
  });
}

class LocalExamStore extends ExamStore {
  const LocalExamStore();

  @override
  Future<int> saveAttempt({
    required DateTime startedAt,
    required DateTime finishedAt,
    required int score,
    required int total,
    required int passMark,
    required List<ExamAnswerRecord> answers,
  }) => DatabaseHelper.instance.saveExamAttempt(
    startedAt: startedAt,
    finishedAt: finishedAt,
    score: score,
    total: total,
    passMark: passMark,
    answers: [for (final a in answers) a.toRow()],
  );
}

final examStoreProvider = Provider<ExamStore>((ref) => const LocalExamStore());

/// Wall clock used by the exam timer. Overridden in tests.
final examClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
