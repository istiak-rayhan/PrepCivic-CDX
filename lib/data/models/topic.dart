import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// A practice theme. [id] is the category value stored in SQLite; [examModule]
/// is the module tag used by the bundled mock-exam bank.
class Topic {
  const Topic({
    required this.id,
    required this.slug,
    required this.icon,
    required this.examModule,
  });

  final String id;

  /// Stable, URL-safe key used in routes and translation keys
  /// (`topics.<slug>.title`).
  final String slug;
  final IconData icon;
  final String examModule;

  String get titleKey => 'topics.$slug.title';
  String get descriptionKey => 'topics.$slug.description';

  (Color tint, Color soft) colors(AppColors c) => switch (slug) {
    'republic' => (c.primary, c.primarySoft),
    'history' => (c.gold, c.goldSoft),
    'values' => (c.accent, c.accentSoft),
    'situations' => (c.success, c.successSoft),
    'society' => (c.warning, c.warningSoft),
    _ => (c.primaryStrong, c.primarySoft),
  };

  static const all = [
    Topic(
      id: 'La République',
      slug: 'republic',
      icon: Icons.account_balance_rounded,
      examModule: 'republique',
    ),
    Topic(
      id: 'Histoire',
      slug: 'history',
      icon: Icons.history_edu_rounded,
      examModule: 'histoire',
    ),
    Topic(
      id: 'Valeurs',
      slug: 'values',
      icon: Icons.favorite_border_rounded,
      examModule: 'valeurs',
    ),
    Topic(
      id: 'Situations',
      slug: 'situations',
      icon: Icons.forum_outlined,
      examModule: 'situations',
    ),
    Topic(
      id: 'Société',
      slug: 'society',
      icon: Icons.groups_2_outlined,
      examModule: 'societe',
    ),
    Topic(
      id: 'Institutions',
      slug: 'institutions',
      icon: Icons.gavel_rounded,
      examModule: 'institutions',
    ),
  ];

  static Topic? bySlug(String slug) {
    for (final t in all) {
      if (t.slug == slug) return t;
    }
    return null;
  }

  static Topic? byId(String id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return null;
  }

  static Topic? byExamModule(String? module) {
    for (final t in all) {
      if (t.examModule == module) return t;
    }
    return null;
  }
}

/// What the learner is preparing for (onboarding goal).
enum ExamGoal {
  multiYear('multi_year'),
  tenYear('ten_year'),
  nationality('nationality'),
  exploring('exploring');

  const ExamGoal(this.id);
  final String id;

  static ExamGoal? fromId(String? id) {
    for (final g in values) {
      if (g.id == id) return g;
    }
    return null;
  }
}

/// Official-format mock exam rules. Keep every exam number here so a rule
/// change is a one-line edit.
abstract final class ExamRules {
  static const questionCount = 40;
  static const duration = Duration(minutes: 45);

  /// Minimum correct answers to pass. 32/40 (80 %) is the commonly cited
  /// requirement for the 2026 civic exam; confirm against the official decree
  /// before release (see AUDIT.md).
  static const passMark = 32;

  /// Free plan limits.
  static const freePracticePerTopic = 10;
  static const freeMockExams = 1;
}
