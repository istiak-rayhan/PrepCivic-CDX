import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/topic.dart';
import 'providers.dart';

/// Device-local preferences. The UI locale itself is owned by
/// easy_localization (persisted by it); this holds everything else.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.translationLanguage = 'en',
    this.onboardingDone = false,
    this.goal,
    this.examDate,
    this.dailyReminder = false,
    this.showTranslations = true,
  });

  final ThemeMode themeMode;

  /// Language used for question translations ('fr' hides translations).
  final String translationLanguage;
  final bool onboardingDone;
  final ExamGoal? goal;
  final DateTime? examDate;
  final bool dailyReminder;
  final bool showTranslations;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? translationLanguage,
    bool? onboardingDone,
    ExamGoal? goal,
    DateTime? examDate,
    bool clearExamDate = false,
    bool? dailyReminder,
    bool? showTranslations,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    translationLanguage: translationLanguage ?? this.translationLanguage,
    onboardingDone: onboardingDone ?? this.onboardingDone,
    goal: goal ?? this.goal,
    examDate: clearExamDate ? null : examDate ?? this.examDate,
    dailyReminder: dailyReminder ?? this.dailyReminder,
    showTranslations: showTranslations ?? this.showTranslations,
  );

  int? get daysToExam {
    final d = examDate;
    if (d == null) return null;
    final today = DateUtils.dateOnly(DateTime.now());
    return DateUtils.dateOnly(d).difference(today).inDays;
  }
}

class SettingsController extends Notifier<AppSettings> {
  // `selectedLanguage` is the legacy key LocalPracticeRepository reads.
  static const _theme = 'theme_mode';
  static const _translation = 'selectedLanguage';
  static const _onboarding = 'onboarding_done';
  static const _goal = 'goal';
  static const _examDate = 'exam_date';
  static const _reminder = 'daily_reminder';
  static const _showTranslations = 'show_translations';

  @override
  AppSettings build() {
    final p = ref.watch(sharedPreferencesProvider);
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == p.getString(_theme),
        orElse: () => ThemeMode.system,
      ),
      translationLanguage: p.getString(_translation) ?? 'en',
      onboardingDone: p.getBool(_onboarding) ?? false,
      goal: ExamGoal.fromId(p.getString(_goal)),
      examDate: DateTime.tryParse(p.getString(_examDate) ?? ''),
      dailyReminder: p.getBool(_reminder) ?? false,
      showTranslations: p.getBool(_showTranslations) ?? true,
    );
  }

  SharedPreferences get _p => ref.read(sharedPreferencesProvider);

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _p.setString(_theme, mode.name);
  }

  Future<void> setTranslationLanguage(String code) async {
    state = state.copyWith(translationLanguage: code);
    await _p.setString(_translation, code);
  }

  Future<void> setShowTranslations(bool value) async {
    state = state.copyWith(showTranslations: value);
    await _p.setBool(_showTranslations, value);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingDone: true);
    await _p.setBool(_onboarding, true);
  }

  Future<void> setGoal(ExamGoal goal) async {
    state = state.copyWith(goal: goal);
    await _p.setString(_goal, goal.id);
  }

  Future<void> setExamDate(DateTime? date) async {
    state = state.copyWith(examDate: date, clearExamDate: date == null);
    if (date == null) {
      await _p.remove(_examDate);
    } else {
      await _p.setString(_examDate, date.toIso8601String());
    }
  }

  Future<void> setDailyReminder(bool value) async {
    state = state.copyWith(dailyReminder: value);
    await _p.setBool(_reminder, value);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);
