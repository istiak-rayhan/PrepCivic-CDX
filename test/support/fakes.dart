import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prepcivic_app/data/billing/billing_client.dart';
import 'package:prepcivic_app/data/billing/purchase_service.dart';
import 'package:prepcivic_app/data/models/question_model.dart';
import 'package:prepcivic_app/data/repositories/practice_repository.dart';
import 'package:prepcivic_app/data/repositories/quiz_repository.dart';
import 'package:prepcivic_app/data/repositories/session_repository.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// In-memory fakes shared by unit and widget tests. Ported from the audited
/// CDX regression suite so the same behaviours stay covered.

class MemoryQuiz extends QuizRepository {
  QuizAccess state = const QuizAccess('free');
  int saves = 0;
  int loads = 0;
  bool fail = false;
  @override
  Future<QuizAccess> access(bool isMock) async => state;
  @override
  Future<List<QuestionModel>> questions(bool isMock, String topic) async {
    loads++;
    if (fail) throw StateError('Question load failure');
    return List.generate(
      40,
      (i) => QuestionModel(
        id: '$i',
        questionText: 'Mock question ${i + 1}',
        options: ['Right', 'Wrong', 'Other'],
        correctAnswerIndex: 0,
      ),
    );
  }

  @override
  Future<void> record(
    bool isMock,
    String topic,
    QuizAccess access,
    int score,
    int total,
  ) async {
    saves++;
  }
}

class MemorySessions extends SessionRepository {
  final SessionIdentity? initial;
  final bool guest;
  final String access;
  // Broadcast so closing never waits for a listener (screens that never
  // read the session would otherwise hang teardown).
  final changes = StreamController<SessionIdentity?>.broadcast();
  int tierCalls = 0;
  bool fail = false;
  Completer<String>? pending;
  MemorySessions(this.initial, {this.guest = false, this.access = 'free'});
  @override
  Stream<SessionIdentity?> get identities async* {
    yield initial;
    yield* changes.stream;
  }

  @override
  Future<bool> isGuest() async => guest;
  @override
  Future<String> tier() async {
    tierCalls++;
    if (fail) throw StateError('Store connection failed');
    return pending == null ? access : await pending!.future;
  }
}

class MemoryPractice extends PracticeRepository {
  final String access;
  int loads = 0;
  int saves = 0;
  Set<String> excluded = {};
  MemoryPractice(this.access);
  @override
  Future<String> language() async => 'bn';
  @override
  Future<String> tier() async => access;
  @override
  Future<List<Map<String, dynamic>>> questions(
    String category,
    String tier,
    Set<String> excludeHashes,
  ) async {
    loads++;
    excluded = Set.of(excludeHashes);
    return List.generate(
      10,
      (i) => {
        'hash_id': '$loads-$i',
        'text_fr': 'Question $loads-${i + 1} ?',
        'text_bn': 'Question $loads-${i + 1} ? (প্রশ্ন ${i + 1})',
        'options': [
          {
            'id': 1,
            'text_fr': 'Correct',
            'text_bn': 'Correct (সঠিক)',
            'is_correct': 1,
          },
          {
            'id': 2,
            'text_fr': 'Incorrect',
            'text_bn': 'Incorrect (ভুল)',
            'is_correct': 0,
          },
        ],
      },
    );
  }

  @override
  Future<void> saveAnswer(String hash, bool correct) async {
    saves++;
  }
}

Package plan(String id) => Package(
  id,
  PackageType.custom,
  const StoreProduct(
    'ios.product',
    'Description',
    'Plan',
    30,
    '29,99 €',
    'EUR',
  ),
  const PresentedOfferingContext('default', null, null),
);

CustomerInfo customer([String? entitlement]) {
  final active = <String, EntitlementInfo>{
    if (entitlement != null)
      entitlement: EntitlementInfo(
        entitlement,
        true,
        false,
        '2026-01-01',
        '2026-01-01',
        'ios.product',
        true,
      ),
  };
  return CustomerInfo(
    EntitlementInfos(active, active),
    {},
    [],
    [],
    [],
    '2026-01-01',
    'test',
    {},
    '2026-01-01',
  );
}

class MemoryBilling extends BillingClient {
  Offerings data;
  int purchases = 0;
  int mirrors = 0;
  String? mirroredTier;
  CustomerInfo info = customer('access_basic');
  bool cancel = false;
  bool billingUnavailable = false;
  Completer<Offerings>? pending;
  MemoryBilling(this.data);
  @override
  String? get accountId => null; // Guest access must work too.
  @override
  Future<void> identify() async {}
  @override
  Future<Offerings> offerings() async {
    if (billingUnavailable)
      throw PlatformException(code: '3', message: 'Billing unavailable');
    return pending?.future ?? Future.value(data);
  }

  @override
  Future<CustomerInfo> purchase(Package package) async {
    purchases++;
    if (cancel) throw PlatformException(code: '1', message: 'Cancelled');
    return info;
  }

  @override
  Future<CustomerInfo> restore() async => info;
  @override
  Future<void> mirror(CustomerInfo info, String? accountId) async {
    mirrors++;
    mirroredTier = PurchaseService.tier(info);
  }
}

Offerings offering(List<Package> packages) {
  final current = Offering('default', 'Test', {}, packages);
  return Offerings({'default': current}, current: current);
}

/// Loads translations (base + module files) from disk for widget tests.
class FileTranslations extends AssetLoader {
  const FileTranslations();

  static const modules = [
    'common', 'onboarding', 'auth', 'home', 'practice', 'exam',
    'progress', 'premium', 'profile', 'settings',
  ];

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    final result = <String, dynamic>{};
    void merge(Map<String, dynamic> into, Map<String, dynamic> from) {
      from.forEach((k, v) {
        final e = into[k];
        if (e is Map<String, dynamic> && v is Map<String, dynamic>) {
          merge(e, v);
        } else {
          into[k] = v;
        }
      });
    }

    for (final file in [
      '$path/${locale.languageCode}.json',
      for (final m in modules) '$path/modules/$m/${locale.languageCode}.json',
    ]) {
      final f = File(file);
      if (f.existsSync()) {
        merge(result, jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
      }
    }
    return result;
  }
}
