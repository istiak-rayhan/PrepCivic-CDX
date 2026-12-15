import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Loads `assets/translations/<code>.json` (legacy keys) and deep-merges one
/// file per feature module from `assets/translations/modules/<module>/<code>.json`.
///
/// Keeping strings per module lets features be developed independently
/// without editing one giant JSON file. Missing module files are skipped and
/// fall back to French through easy_localization's fallback locale.
class ModuleAssetLoader extends AssetLoader {
  const ModuleAssetLoader({this.bundle});

  final AssetBundle? bundle;

  static const modules = [
    'common',
    'onboarding',
    'auth',
    'home',
    'practice',
    'exam',
    'progress',
    'premium',
    'profile',
    'settings',
  ];

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    final b = bundle ?? rootBundle;
    final result = <String, dynamic>{};
    Future<void> merge(String file) async {
      try {
        final map = jsonDecode(await b.loadString(file)) as Map<String, dynamic>;
        _deepMerge(result, map);
      } catch (_) {
        // Missing or invalid optional file – fallback translations cover it.
      }
    }

    await merge('$path/${locale.languageCode}.json');
    for (final m in modules) {
      await merge('$path/modules/$m/${locale.languageCode}.json');
    }
    return result;
  }

  static void _deepMerge(Map<String, dynamic> into, Map<String, dynamic> from) {
    from.forEach((key, value) {
      final existing = into[key];
      if (existing is Map<String, dynamic> && value is Map<String, dynamic>) {
        _deepMerge(existing, value);
      } else {
        into[key] = value;
      }
    });
  }
}
