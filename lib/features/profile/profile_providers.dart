import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../app/settings.dart';
import '../../data/repositories/profile_repository.dart';

/// Number of confirmed shares that earn one bonus mock exam.
const sharesPerBonus = 5;

/// `users/{uid}` for the signed-in account (null for guests). Reloads when
/// the account changes; invalidate it after editing or sharing.
final profileProvider = FutureProvider.autoDispose<ProfileData?>((ref) async {
  final session = ref.watch(
    sessionProvider.select((s) => (s.identity?.uid, s.isGuest)),
  );
  if (session.$1 == null || session.$2) return null;
  return ref.read(profileRepositoryProvider).load();
});

/// Opens the system share sheet and reports how it was closed. A provider so
/// tests can simulate a completed or dismissed share.
final inviteSharerProvider =
    Provider<Future<ShareResultStatus> Function(ShareParams params)>(
      (ref) =>
          (params) async => (await SharePlus.instance.share(params)).status,
    );

/// "18 March 2027" in the current UI language.
String formatExamDate(BuildContext context, DateTime date) {
  try {
    return DateFormat.yMMMMd(context.locale.toString()).format(date);
  } catch (_) {
    return DateFormat.yMMMMd().format(date);
  }
}

/// Date picker for the exam date (today up to two years ahead).
Future<DateTime?> pickExamDate(BuildContext context, DateTime? initial) {
  final today = DateUtils.dateOnly(DateTime.now());
  var last = today.add(const Duration(days: 730));
  final start = initial ?? today.add(const Duration(days: 90));
  if (start.isAfter(last)) last = start;
  return showDatePicker(
    context: context,
    initialDate: start.isBefore(today) ? today : start,
    firstDate: today,
    lastDate: last,
  );
}

/// Stores the exam date on the device and, for accounts, in the profile.
Future<void> saveExamDate(WidgetRef ref, DateTime date) async {
  await ref.read(settingsProvider.notifier).setExamDate(date);
  final session = ref.read(sessionProvider);
  if (!session.isSignedIn || session.isGuest) return;
  try {
    await ref.read(profileRepositoryProvider).update(examDate: date);
  } catch (error) {
    debugPrint('Exam date sync failed (kept on device): $error');
  }
}
