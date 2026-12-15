import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';
import 'session_repository.dart';

/// Typed auth failure; [code] is a translation key under `auth.errors`.
class AuthFailure implements Exception {
  const AuthFailure(this.code);
  final String code;

  static AuthFailure from(Object error) {
    if (error is FirebaseAuthException) {
      return AuthFailure(switch (error.code) {
        'invalid-email' => 'invalid_email',
        'user-disabled' => 'user_disabled',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' ||
        'INVALID_LOGIN_CREDENTIALS' => 'invalid_credentials',
        'email-already-in-use' => 'email_in_use',
        'weak-password' => 'weak_password',
        'too-many-requests' => 'too_many_requests',
        'network-request-failed' => 'network',
        'requires-recent-login' => 'reauth_required',
        _ => 'generic',
      });
    }
    return const AuthFailure('generic');
  }

  @override
  String toString() => 'AuthFailure($code)';
}

/// Email/password authentication plus guest mode. All Firebase errors are
/// mapped to [AuthFailure] so the UI never shows raw exception text.
class AuthRepository {
  const AuthRepository();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<void> continueAsGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(FirebaseSessionRepository.guestKey, true);
  }

  Future<void> signIn(String email, String password) async {
    try {
      await _auth
          .signInWithEmailAndPassword(email: email.trim(), password: password)
          .timeout(const Duration(seconds: 20));
      await _clearGuest();
    } catch (e) {
      throw AuthFailure.from(e);
    }
  }

  /// Creates the account, profile document and sends the verification email.
  /// The user stays signed in (unverified) so the verify screen can poll.
  /// Guest progress is merged into the new account's local database.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String? goal,
    DateTime? examDate,
  }) async {
    try {
      final wasGuest = await _isGuest();
      final cred = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          )
          .timeout(const Duration(seconds: 20));
      final user = cred.user!;
      await user.updateDisplayName(name.trim());
      try {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': name.trim(),
          'email': email.trim(),
          'role': 'student',
          'createdAt': FieldValue.serverTimestamp(),
          'subscription_tier': 'free',
          'has_taken_free_mock': false,
          'share_count': 0,
          'bonus_mocks': 0,
          if (goal != null) 'goal': goal,
          if (examDate != null) 'exam_date': examDate.toIso8601String(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Profile document creation deferred: $e');
      }
      if (wasGuest) {
        await DatabaseHelper.instance.mergeGuestInto(user.uid);
      }
      await user.sendEmailVerification();
      await _clearGuest();
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw AuthFailure.from(e);
    }
  }

  Future<void> resendVerification() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
    } catch (e) {
      throw AuthFailure.from(e);
    }
  }

  /// Reloads the user; returns true once the email is verified.
  Future<bool> reloadVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final fresh = _auth.currentUser;
    if (fresh?.emailVerified ?? false) {
      // Refresh the ID token so security rules see email_verified = true.
      await fresh!.getIdToken(true);
      return true;
    }
    return false;
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      throw AuthFailure.from(e);
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await _clearGuest();
  }

  Future<bool> _isGuest() async =>
      (await SharedPreferences.getInstance()).getBool(
        FirebaseSessionRepository.guestKey,
      ) ??
      false;

  Future<void> _clearGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(FirebaseSessionRepository.guestKey, false);
  }
}
