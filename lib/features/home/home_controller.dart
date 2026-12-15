import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../data/db/database_helper.dart';
import '../../data/repositories/stats_repository.dart';

/// Device-side work Home needs beyond [StatsRepository]. Kept behind a
/// provider so widget tests never touch SQLite or Firebase.
class HomeServices {
  const HomeServices();

  /// Imports account-owned cloud progress into the local database.
  Future<void> syncFromCloud() => DatabaseHelper.instance.syncFromFirebase();

  /// Questions the learner misses more often than they get right.
  Future<int> countWeak(String topicId) =>
      DatabaseHelper.instance.countWeakQuestions(topicId);
}

final homeServicesProvider = Provider<HomeServices>(
  (ref) => const HomeServices(),
);

/// Learning snapshot shared by the Home and Progress tabs. Rebuilds when the
/// account changes (each account has its own local database). Errors are
/// surfaced to the UI with a retry button instead of retried automatically.
final learningSnapshotProvider = FutureProvider<LearningSnapshot>((ref) {
  ref.watch(sessionProvider.select((s) => s.identity?.uid));
  return ref.watch(statsRepositoryProvider).snapshot();
}, retry: (_, _) => null);

/// Weak-question count for the weakest topic (Smart review card). Null when
/// unknown; never fails the screen.
final weakReviewCountProvider = FutureProvider<int?>((ref) async {
  final snapshot = await ref.watch(learningSnapshotProvider.future);
  final weakest = snapshot.weakestTopic;
  if (weakest == null) return null;
  try {
    return await ref.watch(homeServicesProvider).countWeak(weakest.topic.id);
  } catch (error) {
    debugPrint('Weak question count failed: $error');
    return null;
  }
}, retry: (_, _) => null);

/// Runs the background cloud import once per signed-in account and app run.
/// The state is the UID that was last synced.
class CloudSyncController extends Notifier<String?> {
  @override
  String? build() => null;

  Future<void> syncOnce(String uid) async {
    if (state == uid) return;
    state = uid;
    try {
      await ref.read(homeServicesProvider).syncFromCloud();
      if (ref.mounted) ref.invalidate(learningSnapshotProvider);
    } catch (error) {
      // Offline or Firestore unavailable: local data stays usable.
      debugPrint('Cloud sync failed: $error');
    }
  }
}

final cloudSyncProvider = NotifierProvider<CloudSyncController, String?>(
  CloudSyncController.new,
);

/// Pure helpers shared by Home and Progress.
abstract final class LearningMath {
  /// Topics ordered from lowest to highest mastery.
  static List<TopicStat> byMastery(LearningSnapshot s) =>
      [...s.topics]..sort((a, b) => a.mastery.compareTo(b.mastery));

  static int percent(double ratio) =>
      (ratio.isNaN ? 0 : ratio.clamp(0.0, 1.0) * 100).round();

  /// Initials for the header avatar, or null when there is nothing usable.
  static String? initials(String? displayName, String? email) {
    final name = displayName?.trim() ?? '';
    if (name.isNotEmpty) {
      final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
      return parts.take(2).map((p) => p.characters.first).join().toUpperCase();
    }
    final mail = email?.trim() ?? '';
    if (mail.isNotEmpty) return mail.characters.first.toUpperCase();
    return null;
  }

  static String? firstName(String? displayName) {
    final name = displayName?.trim() ?? '';
    if (name.isEmpty) return null;
    return name.split(RegExp(r'\s+')).first;
  }
}
