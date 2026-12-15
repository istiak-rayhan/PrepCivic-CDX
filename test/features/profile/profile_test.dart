import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prepcivic_app/app/providers.dart';
import 'package:prepcivic_app/app/settings.dart';
import 'package:prepcivic_app/data/models/topic.dart';
import 'package:prepcivic_app/data/repositories/profile_repository.dart';
import 'package:prepcivic_app/data/repositories/session_repository.dart';
import 'package:prepcivic_app/features/profile/edit_profile_screen.dart';
import 'package:prepcivic_app/features/profile/invite_screen.dart';
import 'package:prepcivic_app/features/profile/profile_providers.dart';
import 'package:prepcivic_app/features/profile/profile_screen.dart';
import 'package:share_plus/share_plus.dart';

import '../../support/fakes.dart';
import '../../support/pump_app.dart';

const _account = SessionIdentity(
  'user-1',
  emailVerified: true,
  email: 'amina@example.com',
  displayName: 'Amina',
);

/// In-memory profile document with the same 5-shares rule as Firestore.
class MemoryProfile extends ProfileRepository {
  MemoryProfile([this.data = const ProfileData()]);
  ProfileData data;
  int shares = 0;
  final updates = <Map<String, Object?>>[];

  @override
  Future<ProfileData?> load() async => data;

  @override
  Future<void> update({
    String? name,
    String? goal,
    DateTime? examDate,
    bool clearExamDate = false,
  }) async {
    updates.add({'name': name, 'goal': goal, 'examDate': examDate});
    data = ProfileData(
      name: name ?? data.name,
      email: data.email,
      goal: goal ?? data.goal,
      examDate: examDate ?? data.examDate,
      shareCount: data.shareCount,
      bonusMocks: data.bonusMocks,
    );
  }

  @override
  Future<ProfileData?> recordShare() async {
    shares++;
    final count = data.shareCount + 1;
    data = ProfileData(
      name: data.name,
      email: data.email,
      shareCount: count >= 5 ? 0 : count,
      bonusMocks: count >= 5 ? data.bonusMocks + 1 : data.bonusMocks,
    );
    return data;
  }
}

List<Object> _overrides({
  SessionIdentity? identity,
  bool guest = false,
  String access = 'free',
  ProfileRepository? profile,
  ShareResultStatus shareStatus = ShareResultStatus.success,
  List<ShareParams>? shared,
}) => [
  sessionRepositoryProvider.overrideWithValue(
    MemorySessions(identity, guest: guest, access: access),
  ),
  profileRepositoryProvider.overrideWithValue(profile ?? MemoryProfile()),
  inviteSharerProvider.overrideWithValue((ShareParams params) async {
    shared?.add(params);
    return shareStatus;
  }),
];

void main() {
  testWidgets('guests see the create-account call to action', (tester) async {
    await pumpScreen(
      tester,
      const ProfileScreen(),
      overrides: _overrides(guest: true),
    );
    expect(find.text('You’re using PrepCivic as a guest'), findsOneWidget);
    expect(find.text('Create free account'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Saved questions'), findsNothing);
    expect(find.byTooltip('Settings'), findsOneWidget);
  });

  testWidgets('accounts see their profile, plan badge and menu', (
    tester,
  ) async {
    final profile = MemoryProfile(
      const ProfileData(
        name: 'Amina Rahman',
        email: 'amina@example.com',
        shareCount: 3,
        bonusMocks: 1,
      ),
    );
    await pumpScreen(
      tester,
      const ProfileScreen(),
      overrides: _overrides(identity: _account, profile: profile),
    );
    expect(find.text('Amina Rahman'), findsOneWidget);
    expect(find.text('AR'), findsOneWidget);
    expect(find.text('amina@example.com'), findsOneWidget);
    expect(find.text('FREE PLAN'), findsOneWidget);
    expect(find.text('3 of 5 shares'), findsOneWidget);
    expect(find.text('Bonus mock exams available: 1'), findsOneWidget);
    expect(find.text('Unlock every question'), findsOneWidget);
    expect(find.text('Set your exam date'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Help & support'), 200);
    expect(find.text('Saved questions'), findsOneWidget);
    expect(find.text('Exam history'), findsOneWidget);
  });

  testWidgets('premium accounts see their plan and no upgrade banner', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const ProfileScreen(),
      overrides: _overrides(identity: _account, access: 'nationality'),
      prefs: {
        'exam_date': DateTime.now()
            .add(const Duration(days: 30))
            .toIso8601String(),
      },
    );
    expect(find.text('PREMIUM · NATIONALITY'), findsOneWidget);
    expect(find.text('Unlock every question'), findsNothing);
    expect(find.textContaining('days to go'), findsOneWidget);
  });

  testWidgets('a dismissed share sheet records nothing', (tester) async {
    final profile = MemoryProfile(const ProfileData(shareCount: 2));
    final shared = <ShareParams>[];
    await pumpScreen(
      tester,
      const InviteScreen(),
      overrides: _overrides(
        identity: _account,
        profile: profile,
        shareStatus: ShareResultStatus.dismissed,
        shared: shared,
      ),
    );
    expect(find.text('2 of 5 shares'), findsOneWidget);
    await tester.tap(find.byKey(InviteScreen.shareButtonKey));
    await tester.pumpAndSettle();
    expect(shared, hasLength(1));
    expect(shared.single.text, contains('https://prepcivic.com'));
    expect(profile.shares, 0);
    expect(find.text('2 of 5 shares'), findsOneWidget);
  });

  testWidgets('a completed share is recorded and the fifth earns a mock', (
    tester,
  ) async {
    final profile = MemoryProfile(const ProfileData(shareCount: 4));
    await pumpScreen(
      tester,
      const InviteScreen(),
      overrides: _overrides(identity: _account, profile: profile),
    );
    await tester.tap(find.byKey(InviteScreen.shareButtonKey));
    await tester.pumpAndSettle();
    expect(profile.shares, 1);
    expect(find.text('0 of 5 shares'), findsOneWidget);
    expect(find.text('Bonus mock exams available: 1'), findsOneWidget);
    expect(find.text('You earned a bonus mock exam!'), findsOneWidget);
  });

  testWidgets('guest shares are never recorded', (tester) async {
    final profile = MemoryProfile();
    await pumpScreen(
      tester,
      const InviteScreen(),
      overrides: _overrides(guest: true, profile: profile),
    );
    await tester.tap(find.byKey(InviteScreen.shareButtonKey));
    await tester.pumpAndSettle();
    expect(profile.shares, 0);
  });

  testWidgets('edit profile saves name and goal', (tester) async {
    final profile = MemoryProfile(
      const ProfileData(name: 'Amina', email: 'amina@example.com'),
    );
    await pumpScreen(
      tester,
      const EditProfileScreen(),
      overrides: _overrides(identity: _account, profile: profile),
    );
    expect(find.text('Email · verified'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Amina Rahman');
    await tester.tap(find.text('Nationality'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(EditProfileScreen.saveButtonKey));
    await tester.pumpAndSettle();
    expect(profile.updates.single['name'], 'Amina Rahman');
    expect(profile.updates.single['goal'], 'nationality');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    expect(container.read(settingsProvider).goal, ExamGoal.nationality);
  });

  testWidgets('edit profile rejects an empty name', (tester) async {
    final profile = MemoryProfile(const ProfileData(name: 'Amina'));
    await pumpScreen(
      tester,
      const EditProfileScreen(),
      overrides: _overrides(identity: _account, profile: profile),
    );
    await tester.enterText(find.byType(TextField).first, '  ');
    await tester.tap(find.byKey(EditProfileScreen.saveButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name'), findsOneWidget);
    expect(profile.updates, isEmpty);
  });

  testWidgets('profile fits a small screen with large text', (tester) async {
    await pumpScreen(
      tester,
      const ProfileScreen(),
      size: const Size(320, 568),
      textScale: 1.3,
      overrides: _overrides(identity: _account),
    );
    expect(tester.takeException(), isNull);
    await pumpScreen(
      tester,
      const ProfileScreen(),
      size: const Size(320, 568),
      textScale: 1.3,
      overrides: _overrides(guest: true),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('invite and edit screens fit a small screen in dark mode', (
    tester,
  ) async {
    for (final screen in const [InviteScreen(), EditProfileScreen()]) {
      await pumpScreen(
        tester,
        screen,
        size: const Size(320, 568),
        textScale: 1.3,
        dark: true,
        overrides: _overrides(
          identity: _account,
          profile: MemoryProfile(
            const ProfileData(name: 'Amina', email: 'amina@example.com'),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
