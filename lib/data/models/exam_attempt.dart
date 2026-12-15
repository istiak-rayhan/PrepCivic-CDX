import 'dart:convert';

/// A finished mock exam, as stored in the local `exam_attempts` table.
class ExamAttemptSummary {
  const ExamAttemptSummary({
    required this.id,
    required this.finishedAt,
    required this.duration,
    required this.score,
    required this.total,
    required this.passMark,
  });

  final int id;
  final DateTime finishedAt;
  final Duration duration;
  final int score;
  final int total;
  final int passMark;

  bool get passed => score >= passMark;
  double get ratio => total == 0 ? 0 : score / total;

  factory ExamAttemptSummary.fromRow(Map<String, Object?> r) =>
      ExamAttemptSummary(
        id: r['id'] as int,
        finishedAt:
            DateTime.tryParse(r['finished_at'] as String? ?? '') ??
            DateTime.now(),
        duration: Duration(seconds: (r['duration_seconds'] as int?) ?? 0),
        score: r['score'] as int,
        total: r['total'] as int,
        passMark: r['pass_mark'] as int,
      );
}

/// One answered (or skipped) question inside an exam attempt.
class ExamAnswerRecord {
  const ExamAnswerRecord({
    required this.position,
    required this.questionId,
    required this.module,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.selectedIndex,
    required this.flagged,
  });

  final int position;
  final String questionId;
  final String? module;
  final String question;
  final List<String> options;
  final int correctIndex;
  final int? selectedIndex;
  final bool flagged;

  bool get isCorrect => selectedIndex == correctIndex;
  bool get isAnswered => selectedIndex != null;

  Map<String, Object?> toRow() => {
    'question_id': questionId,
    'module': module,
    'question': question,
    'options_json': jsonEncode(options),
    'correct_index': correctIndex,
    'selected_index': selectedIndex,
    'flagged': flagged ? 1 : 0,
  };

  factory ExamAnswerRecord.fromRow(Map<String, Object?> r) => ExamAnswerRecord(
    position: r['position'] as int,
    questionId: r['question_id'] as String,
    module: r['module'] as String?,
    question: r['question'] as String,
    options: (jsonDecode(r['options_json'] as String) as List).cast<String>(),
    correctIndex: r['correct_index'] as int,
    selectedIndex: r['selected_index'] as int?,
    flagged: (r['flagged'] as int? ?? 0) == 1,
  );
}
