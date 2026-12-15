import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../data/models/question_model.dart';
import '../../data/models/topic.dart';

/// Picks [count] questions spread as evenly as possible across the six exam
/// modules ([Topic.examModule]). Modules that are short of questions are
/// topped up from whatever remains in the bank (other modules first, then
/// untagged questions), so the exam is always full when the bank allows it.
List<QuestionModel> selectBalancedExam(
  Iterable<QuestionModel> bank, {
  int count = ExamRules.questionCount,
  Random? random,
}) {
  final rnd = random ?? Random();
  final modules = [for (final t in Topic.all) t.examModule];
  final pools = <String, List<QuestionModel>>{
    for (final m in modules) m: <QuestionModel>[],
  };
  final untagged = <QuestionModel>[];
  final seen = <String>{};
  for (final q in bank) {
    if (!seen.add(q.id)) continue;
    final pool = pools[q.module];
    (pool ?? untagged).add(q);
  }
  for (final pool in pools.values) {
    pool.shuffle(rnd);
  }
  untagged.shuffle(rnd);

  // Equal share per module; the remainder goes to randomly chosen modules.
  final order = [...modules]..shuffle(rnd);
  final base = count ~/ modules.length;
  final extra = count % modules.length;
  final picked = <QuestionModel>[];
  for (var i = 0; i < order.length; i++) {
    final pool = pools[order[i]]!;
    final quota = base + (i < extra ? 1 : 0);
    final take = min(quota, pool.length);
    picked.addAll(pool.take(take));
    pool.removeRange(0, take);
  }

  // Shortfall: keep the spread even by taking one question per remaining
  // module in turn.
  var progress = true;
  while (picked.length < count && progress) {
    progress = false;
    for (final m in order) {
      if (picked.length >= count) break;
      final pool = pools[m]!;
      if (pool.isEmpty) continue;
      picked.add(pool.removeLast());
      progress = true;
    }
  }
  if (picked.length < count) {
    picked.addAll(untagged.take(count - picked.length));
  }
  return picked..shuffle(rnd);
}

/// Countdown that is always derived from the start time and the current
/// clock, so it stays correct while the app is in the background.
@immutable
class ExamCountdown {
  const ExamCountdown({required this.startedAt, required this.duration});

  final DateTime startedAt;
  final Duration duration;

  /// Threshold under which the timer switches to the warning colour.
  static const warningThreshold = Duration(minutes: 5);

  DateTime get deadline => startedAt.add(duration);

  Duration remaining(DateTime now) {
    final left = deadline.difference(now);
    if (left <= Duration.zero) return Duration.zero;
    // Round up to whole seconds so 00:00 only shows once time is really up.
    final seconds = (left.inMilliseconds / 1000).ceil();
    return Duration(seconds: min(seconds, duration.inSeconds));
  }

  bool isExpired(DateTime now) => remaining(now) == Duration.zero;

  /// The moment the attempt finished, capped at the deadline (an exam
  /// auto-submitted after a long background pause lasted [duration]).
  DateTime finishedAt(DateTime now) => now.isAfter(deadline) ? deadline : now;

  static bool isWarning(Duration remaining) => remaining < warningThreshold;

  /// `mm:ss` (minutes may exceed 59 for long exams).
  static String format(Duration d) {
    final total = d.isNegative ? 0 : d.inSeconds;
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
