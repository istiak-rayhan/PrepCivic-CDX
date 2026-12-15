import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../data/account/account_deletion_service.dart';

/// "2.0.0 (11)" for the Settings footer.
final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return info.buildNumber.isEmpty
      ? info.version
      : '${info.version} (${info.buildNumber})';
});

/// Deletes the signed-in email account after password re-authentication.
/// A provider so widget tests can replace the Firebase implementation.
final accountDeleterProvider = Provider<Future<void> Function(String password)>(
  (ref) => AccountDeletionService.delete,
);

/// Why an account deletion failed, mapped to `settings.delete.errors.<key>`.
enum DeleteAccountError {
  wrongPassword('wrong_password'),
  reauth('reauth'),
  tooMany('too_many'),
  network('network'),
  failed('failed');

  const DeleteAccountError(this.key);
  final String key;

  String get messageKey => 'settings.delete.errors.$key';

  static DeleteAccountError from(Object error) {
    if (error is TimeoutException) return network;
    if (error is FirebaseException) {
      return switch (error.code) {
        'wrong-password' ||
        'invalid-credential' ||
        'INVALID_LOGIN_CREDENTIALS' ||
        'user-mismatch' => wrongPassword,
        'requires-recent-login' || 'user-token-expired' => reauth,
        'too-many-requests' => tooMany,
        'network-request-failed' || 'unavailable' => network,
        _ => failed,
      };
    }
    return failed;
  }
}
