import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/topic.dart';
import '../../data/repositories/stats_repository.dart';
import 'practice_question.dart';
import 'practice_store.dart';

/// A theme counts as mastered from this share of mastered questions.
const masteredThreshold = 0.8;

/// Total bundled practice questions, shown before stats are available.
const bundledQuestionCount = 854;

@immutable
class PracticeOverview {
  const PracticeOverview({
    required this.snapshot,
    required this.weakCounts,
    required this.bookmarkCount,
  });

  final LearningSnapshot snapshot;

  /// Topic id (SQLite category) → number of weak questions.
  final Map<String, int> weakCounts;
  final int bookmarkCount;

  TopicStat? statFor(Topic topic) {
    for (final s in snapshot.topics) {
      if (s.topic.id == topic.id) return s;
    }
    return null;
  }

  int get totalQuestions => snapshot.totalQuestions == 0
      ? bundledQuestionCount
      : snapshot.totalQuestions;
}

Future<Map<String, int>> _weakCounts(PracticeStore store) async {
  final counts = <String, int>{};
  for (final t in Topic.all) {
    try {
      counts[t.id] = await store.countWeak(t.id);
    } catch (error) {
      debugPrint('Weak count unavailable for ${t.id}: $error');
    }
  }
  return counts;
}

/// Data for the Practice tab and the topic detail screen.
final practiceOverviewProvider = FutureProvider.autoDispose<PracticeOverview>((
  ref,
) async {
  final store = ref.watch(practiceStoreProvider);
  final snapshot = await ref.watch(statsRepositoryProvider).snapshot();
  final weak = await _weakCounts(store);
  var bookmarks = 0;
  try {
    bookmarks = (await store.bookmarkedHashes()).length;
  } catch (error) {
    debugPrint('Bookmarks unavailable: $error');
  }
  return PracticeOverview(
    snapshot: snapshot,
    weakCounts: weak,
    bookmarkCount: bookmarks,
  );
});

/// Bookmarked questions, most recently stored order from the database.
final savedQuestionsProvider =
    FutureProvider.autoDispose<List<PracticeQuestion>>((ref) async {
      final store = ref.watch(practiceStoreProvider);
      final hashes = await store.bookmarkedHashes();
      if (hashes.isEmpty) return const [];
      final rows = await store.questionsByHashes(hashes.toList());
      return [for (final r in rows) PracticeQuestion.fromRow(r)];
    });
