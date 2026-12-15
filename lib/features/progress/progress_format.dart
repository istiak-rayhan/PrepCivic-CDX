import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' as intl;

import '../../data/models/exam_attempt.dart';

/// Formatting helpers for the Progress tab.
abstract final class ProgressFormat {
  /// Locale-aware date; falls back to English if the locale's date symbols
  /// are not loaded.
  static String date(BuildContext context, DateTime d, String pattern) {
    try {
      return intl.DateFormat(pattern, context.locale.toLanguageTag()).format(d);
    } catch (_) {
      return intl.DateFormat(pattern, 'en').format(d);
    }
  }

  static String shortDate(BuildContext context, DateTime d) =>
      date(context, d, 'd MMM');

  static String longDate(BuildContext context, DateTime d) =>
      date(context, d, 'd MMM y');

  static String duration(Duration d) {
    final minutes = (d.inSeconds / 60).ceil();
    return 'progress.duration_min'.tr(
      namedArgs: {'n': '${minutes < 1 ? 1 : minutes}'},
    );
  }

  static String score(ExamAttemptSummary a) => 'progress.score'.tr(
    namedArgs: {'score': '${a.score}', 'total': '${a.total}'},
  );

  /// Attempts finished in the last [days] days.
  static List<ExamAttemptSummary> within(
    List<ExamAttemptSummary> attempts,
    int days, {
    DateTime? now,
  }) {
    final cutoff = (now ?? DateTime.now()).subtract(Duration(days: days));
    return [
      for (final a in attempts)
        if (a.finishedAt.isAfter(cutoff)) a,
    ];
  }

  /// Most recent first.
  static List<ExamAttemptSummary> newestFirst(
    List<ExamAttemptSummary> attempts,
  ) => [...attempts]..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));
}
