import 'package:prepcivic_app/data/models/exam_attempt.dart';
import 'package:prepcivic_app/data/models/topic.dart';
import 'package:prepcivic_app/data/repositories/stats_repository.dart';
import 'package:prepcivic_app/features/home/home_controller.dart';

/// Stats repository returning a fixed snapshot.
class FakeStats extends StatsRepository {
  FakeStats(this.data);

  LearningSnapshot data;
  int loads = 0;
  bool fail = false;

  @override
  Future<LearningSnapshot> snapshot() async {
    loads++;
    if (fail) throw StateError('Stats failure');
    return data;
  }

  @override
  Future<List<ExamAnswerRecord>> examAnswers(int attemptId) async => [];

  @override
  Future<ExamAttemptSummary?> examAttempt(int attemptId) async => null;
}

/// Home side effects without SQLite or Firebase.
class FakeHomeServices extends HomeServices {
  FakeHomeServices({this.weak = 18});

  final int weak;
  int syncs = 0;

  @override
  Future<void> syncFromCloud() async => syncs++;

  @override
  Future<int> countWeak(String topicId) async => weak;
}

/// Mastered counts per topic (Topic.all order), 100 questions each.
const defaultMastered = [40, 60, 30, 50, 20, 10];

LearningSnapshot snapshotWith({
  List<int> mastered = defaultMastered,
  List<int> scoresNewestFirst = const [],
  int answeredToday = 7,
  int streakDays = 5,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  return LearningSnapshot(
    topics: [
      for (var i = 0; i < Topic.all.length; i++)
        TopicStat(
          topic: Topic.all[i],
          total: 100,
          mastered: mastered[i],
          seen: mastered[i] + 10,
        ),
    ],
    attempts: [
      for (var i = 0; i < scoresNewestFirst.length; i++)
        ExamAttemptSummary(
          id: i + 1,
          finishedAt: today.subtract(Duration(days: i * 3)),
          duration: const Duration(minutes: 38, seconds: 20),
          score: scoresNewestFirst[i],
          total: ExamRules.questionCount,
          passMark: ExamRules.passMark,
        ),
    ],
    answeredToday: answeredToday,
    streakDays: streakDays,
  );
}
