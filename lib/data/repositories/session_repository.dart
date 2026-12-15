import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../billing/purchase_service.dart';

class SessionIdentity {
  const SessionIdentity(
    this.uid, {
    required this.emailVerified,
    this.email,
    this.displayName,
  });

  final String uid;
  final bool emailVerified;
  final String? email;
  final String? displayName;
}

/// Source of truth for who is using the app and what they paid for.
/// Paid access always comes from RevenueCat ([tier]); Firestore mirrors can
/// never grant access.
abstract class SessionRepository {
  const SessionRepository();
  Stream<SessionIdentity?> get identities;
  Future<bool> isGuest();
  Future<String> tier();
}

class FirebaseSessionRepository extends SessionRepository {
  const FirebaseSessionRepository();

  static const guestKey = 'isGuest';

  /// userChanges also fires after `reload()`, so verifying an email updates
  /// the session without a restart.
  @override
  Stream<SessionIdentity?> get identities =>
      FirebaseAuth.instance.userChanges().map(
        (user) => user == null
            ? null
            : SessionIdentity(
                user.uid,
                emailVerified: user.emailVerified,
                email: user.email,
                displayName: user.displayName,
              ),
      );

  @override
  Future<bool> isGuest() async =>
      (await SharedPreferences.getInstance()).getBool(guestKey) ?? false;

  @override
  Future<String> tier() => PurchaseService.currentTier();
}
