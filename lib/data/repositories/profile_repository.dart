import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

@immutable
class ProfileData {
  const ProfileData({
    this.name,
    this.email,
    this.goal,
    this.examDate,
    this.shareCount = 0,
    this.bonusMocks = 0,
  });

  final String? name;
  final String? email;
  final String? goal;
  final DateTime? examDate;
  final int shareCount;
  final int bonusMocks;

  String get initials {
    final parts = (name ?? email ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }
}

/// Reads and writes `users/{uid}`. Paid access is never read from here.
abstract class ProfileRepository {
  const ProfileRepository();
  Future<ProfileData?> load();
  /// Null arguments are left unchanged; pass [clearExamDate] to remove it.
  Future<void> update({
    String? name,
    String? goal,
    DateTime? examDate,
    bool clearExamDate = false,
  });

  /// Records a share; returns the updated profile. Every 5 confirmed shares
  /// grant one bonus mock exam.
  Future<ProfileData?> recordShare();
}

class FirestoreProfileRepository extends ProfileRepository {
  const FirestoreProfileRepository();

  DocumentReference<Map<String, dynamic>>? get _doc {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid == null
        ? null
        : FirebaseFirestore.instance.collection('users').doc(uid);
  }

  @override
  Future<ProfileData?> load() async {
    final user = FirebaseAuth.instance.currentUser;
    final doc = _doc;
    if (user == null || doc == null) return null;
    try {
      final data = (await doc.get().timeout(const Duration(seconds: 8)))
          .data();
      return ProfileData(
        name: data?['name'] as String? ?? user.displayName,
        email: user.email,
        goal: data?['goal'] as String?,
        examDate: DateTime.tryParse(data?['exam_date'] as String? ?? ''),
        shareCount: (data?['share_count'] as num?)?.toInt() ?? 0,
        bonusMocks: (data?['bonus_mocks'] as num?)?.toInt() ?? 0,
      );
    } catch (e) {
      debugPrint('Profile load failed, using auth data: $e');
      return ProfileData(name: user.displayName, email: user.email);
    }
  }

  @override
  Future<void> update({
    String? name,
    String? goal,
    DateTime? examDate,
    bool clearExamDate = false,
  }) async {
    final doc = _doc;
    if (doc == null) return;
    if (name != null) {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(name);
    }
    await doc.set({
      if (name != null) 'name': name,
      if (goal != null) 'goal': goal,
      if (examDate != null) 'exam_date': examDate.toIso8601String(),
      if (examDate == null && clearExamDate) 'exam_date': FieldValue.delete(),
    }, SetOptions(merge: true)).timeout(const Duration(seconds: 10));
  }

  @override
  Future<ProfileData?> recordShare() async {
    final doc = _doc;
    if (doc == null) return null;
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(doc);
      final shares = ((snap.data()?['share_count'] as num?)?.toInt() ?? 0) + 1;
      final bonus = (snap.data()?['bonus_mocks'] as num?)?.toInt() ?? 0;
      tx.set(doc, {
        'share_count': shares >= 5 ? 0 : shares,
        'bonus_mocks': shares >= 5 ? bonus + 1 : bonus,
      }, SetOptions(merge: true));
    });
    return load();
  }
}
