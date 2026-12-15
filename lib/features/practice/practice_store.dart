import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/database_helper.dart';

/// The local-database calls the practice feature needs beyond
/// [PracticeRepository]. Kept behind an interface so widget tests can replace
/// SQLite with an in-memory fake.
abstract class PracticeStore {
  const PracticeStore();

  Future<List<Map<String, dynamic>>> weakQuestions(String category);
  Future<int> countWeak(String category);
  Future<List<Map<String, dynamic>>> unseenQuestions(String category);
  Future<List<Map<String, dynamic>>> questionsByHashes(List<String> hashes);

  /// Returns true when the question is now bookmarked.
  Future<bool> toggleBookmark(String hash);
  Future<Set<String>> bookmarkedHashes();

  /// Records a finished practice set in the results history.
  Future<void> saveResult(int score, int total, String type);
}

class DatabasePracticeStore extends PracticeStore {
  const DatabasePracticeStore();

  DatabaseHelper get _db => DatabaseHelper.instance;

  @override
  Future<List<Map<String, dynamic>>> weakQuestions(String category) =>
      _db.getWeakQuestions(category);

  @override
  Future<int> countWeak(String category) => _db.countWeakQuestions(category);

  @override
  Future<List<Map<String, dynamic>>> unseenQuestions(String category) =>
      _db.getUnseenQuestions(category);

  @override
  Future<List<Map<String, dynamic>>> questionsByHashes(List<String> hashes) =>
      _db.getQuestionsByHashes(hashes);

  @override
  Future<bool> toggleBookmark(String hash) => _db.toggleBookmark(hash);

  @override
  Future<Set<String>> bookmarkedHashes() => _db.bookmarkedHashes();

  @override
  Future<void> saveResult(int score, int total, String type) =>
      _db.saveResult(score, total, type);
}

/// Overridden in widget tests with an in-memory store.
final practiceStoreProvider = Provider<PracticeStore>(
  (ref) => const DatabasePracticeStore(),
);
