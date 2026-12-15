import 'package:flutter/foundation.dart';

/// How a practice session picks its questions.
enum PracticeMode {
  /// Ten questions: fixed demo set on the free plan, least-seen unmastered
  /// questions on paid plans.
  quick,

  /// Questions missed more often than answered correctly (paid).
  weakSpots,

  /// Questions never seen before (paid).
  unseen,

  /// The learner's bookmarked questions (all topics).
  saved,
}

@immutable
class PracticeRequest {
  const PracticeRequest({required this.mode, this.topicSlug});

  final PracticeMode mode;

  /// Null only for [PracticeMode.saved].
  final String? topicSlug;
}
