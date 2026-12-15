import 'package:flutter/widgets.dart';

/// Languages the app UI and question translations support.
class AppLanguage {
  const AppLanguage(this.code, this.nativeName, this.englishName, {this.rtl = false});

  final String code;
  final String nativeName;
  final String englishName;
  final bool rtl;

  Locale get locale => Locale(code);

  static const french = AppLanguage('fr', 'Français', 'French');
  static const all = [
    french,
    AppLanguage('en', 'English', 'English'),
    AppLanguage('ar', 'العربية', 'Arabic', rtl: true),
    AppLanguage('ur', 'اردو', 'Urdu', rtl: true),
    AppLanguage('ps', 'پښتو', 'Pashto', rtl: true),
    AppLanguage('bn', 'বাংলা', 'Bengali'),
  ];

  static List<Locale> get locales => [for (final l in all) l.locale];

  static AppLanguage of(String code) =>
      all.firstWhere((l) => l.code == code, orElse: () => french);
}
