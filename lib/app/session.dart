import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/access_tier.dart';
import '../data/repositories/session_repository.dart';
import 'providers.dart';

enum SessionStatus {
  /// First resolution has not finished yet.
  loading,

  /// Restoring the session failed; the splash offers a retry.
  error,

  /// Nobody is signed in and the visitor has not chosen guest mode.
  signedOut,

  /// Signed in with an unverified email address.
  verifyEmail,

  /// Signed in (verified) or guest – the main app is available.
  ready,
}

@immutable
class SessionState {
  const SessionState({
    this.status = SessionStatus.loading,
    this.identity,
    this.isGuest = false,
    this.tier = AccessTier.free,
  });

  final SessionStatus status;
  final SessionIdentity? identity;
  final bool isGuest;
  final AccessTier tier;

  bool get isSignedIn => identity != null;
  bool get isPremium => tier.isPaid;

  SessionState copyWith({SessionStatus? status, AccessTier? tier}) =>
      SessionState(
        status: status ?? this.status,
        identity: identity,
        isGuest: isGuest,
        tier: tier ?? this.tier,
      );
}

/// Resolves where the user belongs from the auth stream, guest flag and the
/// RevenueCat tier. A generation counter makes sure a slow lookup that
/// finishes after sign-out can never restore the previous account.
class SessionController extends Notifier<SessionState> {
  StreamSubscription<SessionIdentity?>? _subscription;
  SessionIdentity? _identity;
  int _generation = 0;

  SessionRepository get _repo => ref.read(sessionRepositoryProvider);

  @override
  SessionState build() {
    final repo = ref.watch(sessionRepositoryProvider);
    _subscription = repo.identities.listen(
      (identity) {
        _identity = identity;
        unawaited(_resolve(identity));
      },
      onError: (Object error) {
        _generation++;
        state = state.copyWith(status: SessionStatus.error);
      },
    );
    ref.onDispose(() {
      _generation++;
      _subscription?.cancel();
    });
    return const SessionState();
  }

  Future<void> _resolve(SessionIdentity? identity) async {
    final generation = ++_generation;
    try {
      var status = SessionStatus.ready;
      var tier = AccessTier.free;
      final guest = identity == null && await _repo.isGuest();
      if (identity != null && !identity.emailVerified) {
        status = SessionStatus.verifyEmail;
      } else if (identity == null && !guest) {
        status = SessionStatus.signedOut;
      } else {
        // Both returning accounts and guests can own RevenueCat purchases.
        tier = AccessTier.fromId(await _repo.tier());
      }
      if (generation != _generation) return;
      state = SessionState(
        status: status,
        identity: identity,
        isGuest: guest,
        tier: tier,
      );
    } catch (error) {
      debugPrint('Session restoration failed: $error');
      if (generation == _generation) {
        state = SessionState(status: SessionStatus.error, identity: identity);
      }
    }
  }

  /// Re-runs resolution (splash retry, after guest mode or verification).
  Future<void> refresh() => _resolve(_identity);

  /// Re-reads the RevenueCat tier, e.g. after a purchase or restore.
  Future<void> refreshTier() async {
    final generation = _generation;
    final tier = AccessTier.fromId(await _repo.tier());
    if (generation == _generation) state = state.copyWith(tier: tier);
  }

  /// Applies a tier RevenueCat just returned, without another network call.
  void applyTier(AccessTier tier) => state = state.copyWith(tier: tier);
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);
