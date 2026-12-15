import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prepcivic_app/data/account/account_deletion_service.dart';
import 'package:prepcivic_app/data/billing/purchase_service.dart';
import 'package:prepcivic_app/data/content/bundled_quiz_bank.dart';
import 'package:prepcivic_app/data/content/question_csv.dart';
import 'package:prepcivic_app/data/content/question_text.dart';
import 'package:prepcivic_app/data/db/database_helper.dart';
import 'package:prepcivic_app/data/db/database_service.dart';
import 'package:prepcivic_app/data/models/question_model.dart';
import 'package:prepcivic_app/data/repositories/quiz_repository.dart';
import 'package:prepcivic_app/firebase_options.dart';

/// Data-layer regression tests carried over from the audited CDX suite.
void main() {
  test(
    'legacy bilingual cells preserve nested translation and omit French',
    () {
      expect(
        QuestionText.translation('35 heures (৩৫ ঘণ্টা)', '35 heures'),
        '৩৫ ঘণ্টা',
      );
      expect(
        QuestionText.translation('SAMU ? (জরুরি (SAMU) নম্বর?)', 'SAMU ?'),
        'জরুরি (SAMU) নম্বর?',
      );
      expect(
        QuestionText.translation('French [English (detail)]', 'French'),
        'English (detail)',
      );
      expect(QuestionText.translation('French', 'French'), '');
      expect(QuestionText.translation('বাংলা', 'French'), 'বাংলা');
      expect(
        QuestionText.translation(
          'Circulation (aller et venir)',
          'Circulation (aller et venir)',
        ),
        '',
      );
      expect(QuestionText.translation('1815 (1815)', '1815'), '');
      expect(QuestionText.sourceKey('1815 (1815)'), '1815');
      expect(
        QuestionText.translation(
          "Prud'hommes ? (Conseil (শ্রম আদালত) সম্পর্কিত)",
          "Prud'hommes ?",
        ),
        'Conseil (শ্রম আদালত) সম্পর্কিত',
      );
      expect(
        QuestionText.sourceKey('Impôt (écoles mais pas armée) ? (কর?)'),
        QuestionText.sourceKey('Impôt (écoles mais pas armée) ?'),
      );
    },
  );

  test('CSV handles quoted commas, escaped quotes and multiline cells', () {
    final rows = QuestionCsv.parse(
      'type,text\r\nquestion,"Un ""mot"", oui"\r\nanswer,"deux\nlignes"',
    );
    expect(rows[1][1], 'Un "mot", oui');
    expect(rows[2][1], 'deux\nlignes');
  });

  test('omitted translation blocks do not shift subsequent questions', () {
    final index = QuestionCsv.translationIndex(
      'type,text\nquestion,Premier ? (প্রথম?)\nanswer,Oui (হ্যাঁ)\nquestion,Troisième ? (তৃতীয়?)\nanswer,Non (না)',
    );
    expect(index[QuestionText.sourceKey('Deuxième ?')], isNull);
    expect(
      index[QuestionText.sourceKey('Troisième ?')]!['question'],
      contains('তৃতীয়'),
    );
  });

  test('Pashto history parses all 223 question blocks after CSV repair', () {
    final rows = QuestionCsv.parse(
      File('assets/ps/q_history.csv').readAsStringSync(),
    );
    expect(rows.length, 893);
    expect(rows.where((row) => row[0] == 'question').length, 223);
  });

  test(
    'highest active entitlement determines access; unrelated IDs grant none',
    () {
      expect(PurchaseService.tierFromEntitlements(['access_basic']), '2_years');
      expect(
        PurchaseService.tierFromEntitlements(['access_basic', 'access_pro']),
        '10_years',
      );
      expect(
        PurchaseService.tierFromEntitlements(['access_max', 'access_pro']),
        'nationality',
      );
      expect(PurchaseService.tierFromEntitlements(['unknown']), 'free');
    },
  );

  test(
    'mock pool filters duplicate text and invalid correct-answer indices',
    () {
      QuestionModel q(String id, String text, int index) => QuestionModel(
        id: id,
        questionText: text,
        options: ['A', 'B'],
        correctAnswerIndex: index,
      );
      final result = DatabaseService.uniqueQuestions([
        q('a', 'Une question ?', 1),
        q('b', ' Une   question ? ', 1),
        q('c', 'Invalid', 5),
        q('d', '', 0),
        q('e', 'Autre ?', 0),
      ]);
      expect(result.map((q) => q.id), ['a', 'e']);
    },
  );

  test('all six localization files contain completion and billing keys', () {
    for (final lang in ['fr', 'en', 'bn', 'ar', 'ur', 'ps']) {
      final contents = File(
        'assets/translations/$lang.json',
      ).readAsStringSync();
      for (final key in [
        'free_practice_completed',
        'practice_new_premium',
        'packages_unavailable',
        'restore_success',
        'purchase_access_pending',
      ]) {
        expect(contents, contains('"$key"'), reason: '$lang: $key');
      }
    }
  });

  test('local databases isolate guests and distinct account IDs', () {
    final names = [
      null,
      'guest',
      'a/b',
      'a_b',
      'alice',
      'bob',
    ].map(DatabaseHelper.filenameFor).toSet();
    expect(names.length, 6);
    expect(
      names.every((name) => !name.contains('/') && !name.contains('\\')),
      isTrue,
    );
    expect(names.contains('prep_civic_v10.db'), isFalse);
    expect(DatabaseHelper.filenameFor('x' * 128).length, lessThan(100));
  });

  test('failed reauthentication cannot delete data or identity', () async {
    final steps = <String>[];
    await expectLater(
      AccountDeletionService.run(
        authenticate: () async {
          steps.add('auth');
          throw StateError('bad password');
        },
        removeData: () async {
          steps.add('data');
        },
        removeIdentity: () async {
          steps.add('identity');
        },
      ),
      throwsStateError,
    );
    expect(steps, ['auth']);
  });

  test(
    'failed data cleanup leaves the authenticated identity for retry',
    () async {
      final steps = <String>[];
      await expectLater(
        AccountDeletionService.run(
          authenticate: () async {
            steps.add('auth');
          },
          removeData: () async {
            steps.add('data');
            throw StateError('network');
          },
          removeIdentity: () async {
            steps.add('identity');
          },
        ),
        throwsStateError,
      );
      expect(steps, ['auth', 'data']);
    },
  );

  test('Dart Android Firebase configuration matches the native client', () {
    final native = jsonDecode(
      File('android/app/google-services.json').readAsStringSync(),
    );
    final client = (native['client'] as List).singleWhere(
      (c) =>
          c['client_info']['android_client_info']['package_name'] ==
          'com.torcdigital.prepcivique',
    );
    expect(
      DefaultFirebaseOptions.android.projectId,
      native['project_info']['project_id'],
    );
    expect(
      DefaultFirebaseOptions.android.messagingSenderId,
      native['project_info']['project_number'],
    );
    expect(
      DefaultFirebaseOptions.android.appId,
      client['client_info']['mobilesdk_app_id'],
    );
    expect(
      DefaultFirebaseOptions.android.apiKey,
      client['api_key'][0]['current_key'],
    );
    expect(
      DefaultFirebaseOptions.ios.projectId,
      DefaultFirebaseOptions.android.projectId,
    );
    expect(
      DefaultFirebaseOptions.ios.iosBundleId,
      'com.torcdigital.prepcivique',
    );
  });
  test('all six bundled mock banks contain valid distinct questions', () {
    final questions = <QuestionModel>[];
    for (final file in BundledQuizBank.files.entries) {
      final csv = File('assets/mock_test/${file.key}').readAsStringSync();
      final parsed = BundledQuizBank.parse(csv, file.key, file.value);
      expect(parsed, isNotEmpty);
      expect(
        parsed.every(
          (q) =>
              q.options.length >= 2 &&
              q.correctAnswerIndex >= 0 &&
              q.correctAnswerIndex < q.options.length,
        ),
        isTrue,
      );
      questions.addAll(parsed);
    }
    final distinct = DatabaseService.uniqueQuestions(questions);
    expect(distinct.length, greaterThan(700));
    expect(
      distinct.map((q) => QuestionText.key(q.questionText!)).toSet().length,
      distinct.length,
    );
  });

  test(
    'malformed answer blocks are omitted instead of marking option zero correct',
    () {
      final csv =
          'type,text,placeholder,is_correct,level\nquestion,Invalid,,,lvl1\nanswer,A,,0,\nanswer,B,,0,\nquestion,Valid,,,lvl1\nanswer,C,,0,\nanswer,D,,1,\n';
      final result = BundledQuizBank.parse(csv, 'test.csv', 'test');
      expect(result.length, 1);
      expect(result.single.questionText, 'Valid');
      expect(result.single.correctAnswerIndex, 1);
    },
  );
  test('offline bank does not waive the free mock limit or paid access', () {
    expect(
      const QuizAccess('free', hasTakenFreeMock: true).needsPremium,
      isTrue,
    );
    expect(
      const QuizAccess(
        'free',
        hasTakenFreeMock: true,
        bonusMocks: 1,
      ).needsPremium,
      isFalse,
    );
    expect(
      const QuizAccess('nationality', hasTakenFreeMock: true).needsPremium,
      isFalse,
    );
    expect(
      LocalQuizRepository.usedKey('alice'),
      isNot(LocalQuizRepository.usedKey('bob')),
    );
  });
}
