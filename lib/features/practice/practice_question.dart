import 'package:flutter/foundation.dart';

import '../../data/content/question_text.dart';

/// Languages whose translations are written right-to-left.
const rtlTranslationLanguages = {'ar', 'ur', 'ps'};

bool isRtlLanguage(String code) => rtlTranslationLanguages.contains(code);

/// Cleans a raw translated cell; returns null when there is nothing to show
/// (French selected, missing cell, or the cell only repeats the French).
String? translationOf(
  Map<String, dynamic> row,
  String language,
  String french,
) {
  if (language == 'fr') return null;
  final raw = row['text_$language'];
  if (raw is! String || raw.trim().isEmpty) return null;
  final text = QuestionText.translation(raw, french).trim();
  if (text.isEmpty || text == french) return null;
  return text;
}

@immutable
class PracticeOption {
  const PracticeOption({
    required this.id,
    required this.french,
    required this.isCorrect,
    required this.row,
  });

  factory PracticeOption.fromRow(Map<String, dynamic> row) => PracticeOption(
    id: (row['id'] as num).toInt(),
    french: QuestionText.french(row['text_fr'] as String? ?? ''),
    isCorrect: row['is_correct'] == 1 || row['is_correct'] == true,
    row: row,
  );

  final int id;
  final String french;
  final bool isCorrect;
  final Map<String, dynamic> row;

  String? translation(String language) => translationOf(row, language, french);
}

/// A question row from SQLite with its options, ready for display.
@immutable
class PracticeQuestion {
  const PracticeQuestion({
    required this.hash,
    required this.category,
    required this.french,
    required this.options,
    required this.row,
  });

  factory PracticeQuestion.fromRow(Map<String, dynamic> row) {
    final options = [
      for (final o in (row['options'] as List? ?? const []))
        PracticeOption.fromRow(Map<String, dynamic>.from(o as Map)),
    ];
    return PracticeQuestion(
      hash: row['hash_id'] as String,
      category: row['category'] as String?,
      french: QuestionText.french(row['text_fr'] as String? ?? ''),
      options: options,
      row: row,
    );
  }

  final String hash;
  final String? category;
  final String french;
  final List<PracticeOption> options;
  final Map<String, dynamic> row;

  String? translation(String language) => translationOf(row, language, french);

  PracticeOption? get correctOption {
    for (final o in options) {
      if (o.isCorrect) return o;
    }
    return null;
  }

  PracticeOption? optionById(int? id) {
    for (final o in options) {
      if (o.id == id) return o;
    }
    return null;
  }
}
