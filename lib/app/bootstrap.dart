import 'dart:async';
import 'dart:io' show Platform;

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';

/// Public RevenueCat SDK keys (safe to ship in the client).
abstract final class RevenueCatKeys {
  static const android = 'goog_HbCDeYMYQYNfprQlhnMSqfbQKeY';
  static const ios = 'appl_SQtkiJdmGcjrgwCcyhxyRCNZuUL';
}

/// Everything that must exist before the first frame.
class Bootstrap {
  const Bootstrap(this.preferences);
  final SharedPreferences preferences;

  static Future<Bootstrap> run() async {
    WidgetsFlutterBinding.ensureInitialized();
    await EasyLocalization.ensureInitialized();
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([_firebase(), _revenueCat()]);
    return Bootstrap(prefs);
  }

  static Future<void> _firebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    } catch (e) {
      debugPrint('Firebase initialization error: $e');
    }
  }

  static Future<void> _revenueCat() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    try {
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.warn);
      await Purchases.configure(
        PurchasesConfiguration(
          Platform.isAndroid ? RevenueCatKeys.android : RevenueCatKeys.ios,
        ),
      );
    } catch (e) {
      debugPrint('RevenueCat initialization error: $e');
    }
  }
}
