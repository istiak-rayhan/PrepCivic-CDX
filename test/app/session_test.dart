import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prepcivic_app/app/providers.dart';
import 'package:prepcivic_app/app/router.dart';
import 'package:prepcivic_app/app/routes.dart';
import 'package:prepcivic_app/app/session.dart';
import 'package:prepcivic_app/data/models/access_tier.dart';
import 'package:prepcivic_app/data/repositories/session_repository.dart';

import '../support/fakes.dart';

/// Ported from the CDX AuthWrapper widget tests: the same session rules now
/// live in SessionController and the router redirect.
void main() {
  Future<(ProviderContainer, MemorySessions)> start(
    MemorySessions sessions,
  ) async {
    final container = ProviderContainer(
      overrides: [sessionRepositoryProvider.overrideWithValue(sessions)],
    );
    addTearDown(container.dispose);
    addTearDown(sessions.changes.close);
    container.listen(sessionProvider, (_, _) {});
    await pumpEventQueue();
    return (container, sessions);
  }

  for (final access in AccessTier.values) {
    test('returning verified account restores exact ${access.id} access', () async {
      final (c, s) = await start(
        MemorySessions(
          const SessionIdentity('user', emailVerified: true),
          access: access.id,
        ),
      );
      final state = c.read(sessionProvider);
      expect(state.status, SessionStatus.ready);
      expect(state.tier, access);
      expect(s.tierCalls, 1);
    });
  }

  test('returning paid guest keeps RevenueCat access', () async {
    final (c, _) = await start(
      MemorySessions(null, guest: true, access: 'nationality'),
    );
    expect(c.read(sessionProvider).status, SessionStatus.ready);
    expect(c.read(sessionProvider).tier, AccessTier.nationality);
    expect(c.read(sessionProvider).isGuest, isTrue);
  });

  test('new visitor is signed out without querying purchases', () async {
    final (c, s) = await start(MemorySessions(null));
    expect(c.read(sessionProvider).status, SessionStatus.signedOut);
    expect(s.tierCalls, 0);
  });

  test('unverified account cannot bypass email verification', () async {
    final (c, s) = await start(
      MemorySessions(const SessionIdentity('user', emailVerified: false)),
    );
    expect(c.read(sessionProvider).status, SessionStatus.verifyEmail);
    expect(s.tierCalls, 0);
  });

  test('late purchase lookup cannot restore a signed-out account', () async {
    final sessions = MemorySessions(
      const SessionIdentity('user', emailVerified: true),
    )..pending = Completer<String>();
    final (c, s) = await start(sessions);
    s.changes.add(null);
    await pumpEventQueue();
    expect(c.read(sessionProvider).status, SessionStatus.signedOut);
    s.pending!.complete('nationality');
    await pumpEventQueue();
    expect(c.read(sessionProvider).status, SessionStatus.signedOut);
    expect(c.read(sessionProvider).tier, AccessTier.free);
  });

  test('failed session restoration can retry', () async {
    final sessions = MemorySessions(
      const SessionIdentity('user', emailVerified: true),
    )..fail = true;
    final (c, s) = await start(sessions);
    expect(c.read(sessionProvider).status, SessionStatus.error);
    s.fail = false;
    await c.read(sessionProvider.notifier).refresh();
    expect(c.read(sessionProvider).status, SessionStatus.ready);
  });

  group('redirect', () {
    String? go(SessionState s, String loc, {bool onboarded = true}) =>
        redirectFor(session: s, onboardingDone: onboarded, location: loc);

    const ready = SessionState(status: SessionStatus.ready);
    const guest = SessionState(status: SessionStatus.ready, isGuest: true);
    const out = SessionState(status: SessionStatus.signedOut);
    const verify = SessionState(status: SessionStatus.verifyEmail);

    test('loading keeps everyone on the splash', () {
      expect(go(const SessionState(), Routes.home), Routes.splash);
      expect(go(const SessionState(), Routes.splash), isNull);
    });

    test('first launch starts with the language picker', () {
      expect(go(out, Routes.splash, onboarded: false), Routes.language);
      expect(go(out, Routes.intro, onboarded: false), isNull);
    });

    test('signed-out returning visitors land on the auth hub', () {
      expect(go(out, Routes.home), Routes.authHub);
      expect(go(out, Routes.login), isNull);
      expect(go(out, Routes.verify), Routes.authHub);
    });

    test('unverified users are held on the verify screen', () {
      expect(go(verify, Routes.home), Routes.verify);
      expect(go(verify, Routes.verify), isNull);
    });

    test('ready users skip entry screens but keep deep links', () {
      expect(go(ready, Routes.splash), Routes.home);
      expect(go(ready, Routes.login), Routes.home);
      expect(go(ready, Routes.topic('history')), isNull);
    });

    test('guests may open sign-up to convert their account', () {
      expect(go(guest, Routes.signUp), isNull);
      expect(go(guest, Routes.splash), Routes.home);
    });
  });
}
