import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../content/question_csv.dart';
import '../content/question_text.dart';

/// Account-scoped local store.
///
/// Every Firebase account (and the guest) gets its own SQLite file so local
/// history can never leak between people sharing a device. The question bank
/// is seeded from the bundled CSVs with a single batch inside the open
/// transaction, which keeps first launch fast (row-by-row seeding took ~24 s
/// on an emulator).
///
/// Schema history:
/// * v1 – questions, options, results, user_progress
/// * v2 – content refresh that preserves question IDs and progress
/// * v3 – bookmarks, exam attempts with per-question answers, indexes
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static final _databases = <String, Database>{};
  static final _opening = <String, Future<Database>>{};
  static const schemaVersion = 3;

  /// The six practice categories, keyed by bundled CSV filename.
  static const categories = {
    'q_republic.csv': 'La République',
    'q_history.csv': 'Histoire',
    'q_values.csv': 'Valeurs',
    'q_situations.csv': 'Situations',
    'q_society.csv': 'Société',
    'q_institutions.csv': 'Institutions',
  };
  static const translationLanguages = ['ar', 'bn', 'ps', 'ur', 'en'];

  DatabaseHelper._init();

  Future<Database> get database async {
    return _databaseFor(FirebaseAuth.instance.currentUser?.uid);
  }

  // A bounded digest avoids separators and filesystem limits for long UIDs.
  static String filenameFor(String? uid) => uid == null
      ? 'prep_civic_guest_v2.db'
      : 'prep_civic_user_${sha256.convert(utf8.encode(uid))}.db';

  Future<Database> _databaseFor(String? uid) async {
    final name = filenameFor(uid);
    if (_databases[name] != null) return _databases[name]!;
    final opening = _opening[name] ??= _initDatabase(name);
    try {
      return _databases[name] = await opening;
    } finally {
      _opening.remove(name);
    }
  }

  /// Opens (and if needed seeds) the database for the current identity so the
  /// first practice tap is instant.
  Future<void> warmUp() async => database;

  Future<void> deleteLocalAccount(String uid) async {
    final name = filenameFor(uid);
    final pending = _opening[name];
    if (pending != null) await pending;
    await _databases.remove(name)?.close();
    await deleteDatabase(join(await getDatabasesPath(), name));
  }

  /// Moves a guest's local progress into a newly created account so studying
  /// before signing up is never lost. Counters are merged with MAX, history
  /// is appended. The guest database is left intact.
  Future<void> mergeGuestInto(String uid) async {
    final guest = await _databaseFor(null);
    final target = await _databaseFor(uid);
    final progress = await guest.query(
      'user_progress',
      where: 'times_seen > 0',
    );
    final results = await guest.query('results');
    final bookmarks = await guest.query('bookmarks');
    final attempts = await guest.query('exam_attempts');
    final answers = <int, List<Map<String, Object?>>>{};
    for (final a in attempts) {
      final id = a['id'] as int;
      answers[id] = await guest.query(
        'exam_answers',
        where: 'attempt_id = ?',
        whereArgs: [id],
      );
    }
    await target.transaction((txn) async {
      final batch = txn.batch();
      for (final p in progress) {
        batch.rawUpdate(
          'UPDATE user_progress SET times_seen = MAX(times_seen, ?), '
          'times_correct = MAX(times_correct, ?), '
          'is_mastered = MAX(is_mastered, ?) WHERE question_hash = ?',
          [
            p['times_seen'],
            p['times_correct'],
            p['is_mastered'],
            p['question_hash'],
          ],
        );
      }
      for (final r in results) {
        batch.insert('results', Map.of(r)..remove('id'));
      }
      for (final b in bookmarks) {
        batch.insert('bookmarks', b, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await batch.commit(noResult: true);
      for (final a in attempts) {
        final newId = await txn.insert('exam_attempts', Map.of(a)..remove('id'));
        final answerBatch = txn.batch();
        for (final row in answers[a['id'] as int] ?? const []) {
          answerBatch.insert('exam_answers', {...row, 'attempt_id': newId});
        }
        await answerBatch.commit(noResult: true);
      }
    });
  }

  Future<Database> _initDatabase(String name) async {
    final dbPath = await getDatabasesPath();
    // The original, unattributed prep_civic_v10.db is retained untouched.
    // It cannot safely be assigned to whichever account signs in next.
    final path = join(dbPath, name);
    return openDatabase(
      path,
      version: schemaVersion,
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.delete('options');
          await _seedDatabase(db);
        }
        if (oldVersion < 3) await _createV3(db);
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        hash_id TEXT UNIQUE,
        category TEXT,
        level TEXT,
        text_fr TEXT,
        text_bn TEXT,
        text_ar TEXT,
        text_ur TEXT,
        text_ps TEXT,
        text_en TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE options (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question_hash TEXT,
        text_fr TEXT,
        text_bn TEXT,
        text_ar TEXT,
        text_ur TEXT,
        text_ps TEXT,
        text_en TEXT,
        is_correct INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE results (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT,
        score INTEGER,
        total_questions INTEGER,
        test_type TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE user_progress (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question_hash TEXT UNIQUE,
        times_seen INTEGER DEFAULT 0,
        times_correct INTEGER DEFAULT 0,
        is_mastered INTEGER DEFAULT 0
      )
    ''');
    await _createV3(db);
    await _seedDatabase(db);
  }

  Future<void> _createV3(DatabaseExecutor db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_questions_category ON questions(category)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_options_question ON options(question_hash)',
    );
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bookmarks (
        question_hash TEXT PRIMARY KEY,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS exam_attempts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        started_at TEXT NOT NULL,
        finished_at TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        score INTEGER NOT NULL,
        total INTEGER NOT NULL,
        pass_mark INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS exam_answers (
        attempt_id INTEGER NOT NULL,
        position INTEGER NOT NULL,
        question_id TEXT NOT NULL,
        module TEXT,
        question TEXT NOT NULL,
        options_json TEXT NOT NULL,
        correct_index INTEGER NOT NULL,
        selected_index INTEGER,
        flagged INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (attempt_id, position)
      )
    ''');
  }

  // ---------------------------------------------------------------------------
  // Cloud sync
  // ---------------------------------------------------------------------------

  /// Merges cloud progress and results without ever lowering local counters
  /// or erasing unsynced local scores.
  Future<void> syncFromFirebase() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final db = await _databaseFor(user.uid);

    try {
      final progressSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('progress')
          .get()
          .timeout(const Duration(seconds: 10));

      final batch = db.batch();
      for (final doc in progressSnap.docs) {
        final data = doc.data();
        batch.rawUpdate(
          '''UPDATE user_progress SET
          times_seen = MAX(times_seen, ?),
          times_correct = MAX(times_correct, ?),
          is_mastered = MAX(is_mastered, ?)
          WHERE question_hash = ?''',
          [
            data['times_seen'] ?? 0,
            data['times_correct'] ?? 0,
            data['is_mastered'] ?? 0,
            doc.id,
          ],
        );
      }
      await batch.commit(noResult: true);

      final resultsSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('results')
          .orderBy('date', descending: true)
          .get()
          .timeout(const Duration(seconds: 10));

      for (final doc in resultsSnap.docs) {
        final data = doc.data();
        final existing = await db.query(
          'results',
          where:
              'date = ? AND score = ? AND total_questions = ? AND test_type = ?',
          whereArgs: [
            data['date'],
            data['score'],
            data['total_questions'],
            data['test_type'],
          ],
          limit: 1,
        );
        if (existing.isNotEmpty) continue;
        await db.insert('results', {
          'date': data['date'],
          'score': data['score'],
          'total_questions': data['total_questions'],
          'test_type': data['test_type'],
        });
      }
    } catch (e) {
      debugPrint('Firebase sync error: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Practice selection
  // ---------------------------------------------------------------------------

  /// Canonical stems only: the CSVs repeat 33 French questions verbatim.
  static const _canonical =
      'q.id IN (SELECT MIN(id) FROM questions WHERE category = ? GROUP BY LOWER(TRIM(text_fr)))';

  /// Attaches options to question rows with one query instead of one per row.
  Future<List<Map<String, dynamic>>> _withOptions(
    DatabaseExecutor db,
    List<Map<String, Object?>> rows,
  ) async {
    if (rows.isEmpty) return [];
    final hashes = rows.map((r) => r['hash_id'] as String).toList();
    final options = await db.query(
      'options',
      where: 'question_hash IN (${List.filled(hashes.length, '?').join(',')})',
      whereArgs: hashes,
      orderBy: 'id ASC',
    );
    final byQuestion = <String, List<Map<String, Object?>>>{};
    for (final o in options) {
      byQuestion.putIfAbsent(o['question_hash'] as String, () => []).add(o);
    }
    return [
      for (final q in rows)
        {...q, 'options': byQuestion[q['hash_id']] ?? const []},
    ];
  }

  Future<List<Map<String, dynamic>>> getSmartTenQuestions(
    String category, {
    Set<String> excludeHashes = const {},
  }) async {
    final db = await instance.database;
    final exclusion = excludeHashes.isEmpty
        ? ''
        : 'AND q.hash_id NOT IN (${List.filled(excludeHashes.length, '?').join(',')})';
    Future<List<Map<String, Object?>>> select(
      String clause,
      List<Object?> args,
    ) => db.rawQuery('''SELECT q.* FROM questions q
          JOIN user_progress p ON q.hash_id = p.question_hash
          WHERE q.category = ? AND p.is_mastered = 0
          AND q.id IN (SELECT MIN(id) FROM questions WHERE category = ?
            GROUP BY LOWER(TRIM(text_fr)))
          $clause
          ORDER BY p.times_seen ASC, RANDOM() LIMIT 10''', args);
    var result = await select(exclusion, [
      category,
      category,
      ...excludeHashes,
    ]);
    // Once a full pass is complete, allow intentional spaced repetition.
    if (result.isEmpty && excludeHashes.isNotEmpty) {
      result = await select('', [category, category]);
    }
    return _withOptions(db, result);
  }

  /// Free plan: always the same first ten canonical questions per category.
  Future<List<Map<String, dynamic>>> getFixedTenQuestions(
    String category,
  ) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      'SELECT q.* FROM questions q WHERE q.category = ? AND $_canonical '
      'ORDER BY q.id ASC LIMIT 10',
      [category, category],
    );
    return _withOptions(db, result);
  }

  /// Questions missed more often than answered correctly, most-missed first.
  Future<List<Map<String, dynamic>>> getWeakQuestions(
    String category, {
    int limit = 10,
  }) async {
    final db = await instance.database;
    final rows = await db.rawQuery(
      'SELECT q.* FROM questions q JOIN user_progress p '
      'ON q.hash_id = p.question_hash WHERE q.category = ? AND $_canonical '
      'AND p.is_mastered = 0 AND p.times_seen > p.times_correct '
      'ORDER BY (p.times_seen - p.times_correct) DESC, RANDOM() LIMIT ?',
      [category, category, limit],
    );
    return _withOptions(db, rows);
  }

  /// Number of weak questions per category (for the topic screen).
  Future<int> countWeakQuestions(String category) async {
    final db = await instance.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM questions q JOIN user_progress p '
      'ON q.hash_id = p.question_hash WHERE q.category = ? AND $_canonical '
      'AND p.is_mastered = 0 AND p.times_seen > p.times_correct',
      [category, category],
    );
    return (rows.first['n'] as int?) ?? 0;
  }

  /// Questions the learner has never seen in this category.
  Future<List<Map<String, dynamic>>> getUnseenQuestions(
    String category, {
    int limit = 10,
  }) async {
    final db = await instance.database;
    final rows = await db.rawQuery(
      'SELECT q.* FROM questions q JOIN user_progress p '
      'ON q.hash_id = p.question_hash WHERE q.category = ? AND $_canonical '
      'AND p.times_seen = 0 ORDER BY RANDOM() LIMIT ?',
      [category, category, limit],
    );
    return _withOptions(db, rows);
  }

  Future<List<Map<String, dynamic>>> getQuestionsByHashes(
    List<String> hashes,
  ) async {
    if (hashes.isEmpty) return [];
    final db = await instance.database;
    final rows = await db.query(
      'questions',
      where: 'hash_id IN (${List.filled(hashes.length, '?').join(',')})',
      whereArgs: hashes,
    );
    return _withOptions(db, rows);
  }

  Future<void> updateQuestionProgress(String hashId, bool isCorrect) async {
    final user = FirebaseAuth.instance.currentUser;
    final db = await _databaseFor(user?.uid);
    final progress = await db.transaction<Map<String, int>?>((txn) async {
      final rows = await txn.query(
        'user_progress',
        where: 'question_hash = ?',
        whereArgs: [hashId],
      );
      if (rows.isEmpty) return null;
      final seen = (rows.first['times_seen'] as int) + 1;
      final correct =
          (rows.first['times_correct'] as int) + (isCorrect ? 1 : 0);
      final values = {
        'times_seen': seen,
        'times_correct': correct,
        'is_mastered': correct >= 3 ? 1 : 0,
      };
      await txn.update(
        'user_progress',
        values,
        where: 'question_hash = ?',
        whereArgs: [hashId],
      );
      return values;
    });
    if (progress != null && user != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('progress')
            .doc(hashId)
            .set({
              ...progress,
              'last_updated': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true))
            .timeout(const Duration(seconds: 10));
      } catch (error) {
        debugPrint('Progress saved locally; cloud sync failed: $error');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Statistics
  // ---------------------------------------------------------------------------

  /// One row per category: category, total_questions, mastered_questions,
  /// seen_questions (canonical stems only).
  Future<List<Map<String, dynamic>>> getCategoryMasteryStats() async {
    final db = await instance.database;
    return db.rawQuery('''
      SELECT
        q.category,
        COUNT(q.id) as total_questions,
        SUM(p.is_mastered) as mastered_questions,
        SUM(CASE WHEN p.times_seen > 0 THEN 1 ELSE 0 END) as seen_questions
      FROM questions q
      JOIN user_progress p ON q.hash_id = p.question_hash
      WHERE q.id IN (
        SELECT MIN(id) FROM questions GROUP BY category, LOWER(TRIM(text_fr))
      )
      GROUP BY q.category
    ''');
  }

  Future<int> saveResult(int score, int total, String type) async {
    final user = FirebaseAuth.instance.currentUser;
    final db = await _databaseFor(user?.uid);
    final dateStr = DateTime.now().toIso8601String();

    final localId = await db.insert('results', {
      'date': dateStr,
      'score': score,
      'total_questions': total,
      'test_type': type,
    });

    if (user != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('results')
            .add({
              'date': dateStr,
              'score': score,
              'total_questions': total,
              'test_type': type,
            })
            .timeout(const Duration(seconds: 10));
      } catch (error) {
        debugPrint('Result saved locally; cloud sync failed: $error');
      }
    }

    return localId;
  }

  Future<List<Map<String, dynamic>>> getResults() async {
    final db = await instance.database;
    return db.query('results', orderBy: 'id DESC');
  }

  // ---------------------------------------------------------------------------
  // Bookmarks
  // ---------------------------------------------------------------------------

  /// Returns true when the question is now bookmarked.
  Future<bool> toggleBookmark(String hash) async {
    final db = await instance.database;
    final removed = await db.delete(
      'bookmarks',
      where: 'question_hash = ?',
      whereArgs: [hash],
    );
    if (removed > 0) return false;
    await db.insert('bookmarks', {
      'question_hash': hash,
      'created_at': DateTime.now().toIso8601String(),
    });
    return true;
  }

  Future<Set<String>> bookmarkedHashes() async {
    final db = await instance.database;
    final rows = await db.query('bookmarks', columns: ['question_hash']);
    return {for (final r in rows) r['question_hash'] as String};
  }

  // ---------------------------------------------------------------------------
  // Exam attempts (full answer history for review)
  // ---------------------------------------------------------------------------

  Future<int> saveExamAttempt({
    required DateTime startedAt,
    required DateTime finishedAt,
    required int score,
    required int total,
    required int passMark,
    required List<Map<String, Object?>> answers,
  }) async {
    final db = await instance.database;
    return db.transaction((txn) async {
      final id = await txn.insert('exam_attempts', {
        'started_at': startedAt.toIso8601String(),
        'finished_at': finishedAt.toIso8601String(),
        'duration_seconds': finishedAt.difference(startedAt).inSeconds,
        'score': score,
        'total': total,
        'pass_mark': passMark,
      });
      final batch = txn.batch();
      for (var i = 0; i < answers.length; i++) {
        batch.insert('exam_answers', {
          ...answers[i],
          'attempt_id': id,
          'position': i,
        });
      }
      await batch.commit(noResult: true);
      return id;
    });
  }

  Future<List<Map<String, dynamic>>> getExamAttempts({int? limit}) async {
    final db = await instance.database;
    return db.query('exam_attempts', orderBy: 'id DESC', limit: limit);
  }

  Future<List<Map<String, dynamic>>> getExamAnswers(int attemptId) async {
    final db = await instance.database;
    return db.query(
      'exam_answers',
      where: 'attempt_id = ?',
      whereArgs: [attemptId],
      orderBy: 'position ASC',
    );
  }

  // ---------------------------------------------------------------------------
  // Seeder
  // ---------------------------------------------------------------------------

  /// Seeds or refreshes the bank in one batch. Translations are matched by the
  /// French prefix, never by row number (see QuestionCsv.translationIndex).
  Future<void> _seedDatabase(DatabaseExecutor db) async {
    final batch = db.batch();
    for (final entry in categories.entries) {
      final frRows = QuestionCsv.parse(
        await rootBundle.loadString('assets/fr/${entry.key}'),
      );
      final translationsByLanguage =
          <String, Map<String, Map<String, String>>>{};
      for (final lang in translationLanguages) {
        try {
          translationsByLanguage[lang] = QuestionCsv.translationIndex(
            await rootBundle.loadString('assets/$lang/${entry.key}'),
          );
        } catch (e) {
          debugPrint('Translation missing for $lang in ${entry.key}');
        }
      }

      var currentQuestionHash = '';
      var currentSourceKey = '';
      for (var i = 1; i < frRows.length; i++) {
        final row = frRows[i];
        if (row.length < 2) continue;
        final type = row[0].toLowerCase();
        final isQuestion = type.contains('question');
        if (isQuestion) currentSourceKey = QuestionText.sourceKey(row[1]);

        final translations = <String, String?>{};
        for (final lang in translationLanguages) {
          final block = translationsByLanguage[lang]?[currentSourceKey];
          final key = isQuestion
              ? 'question'
              : 'answer:${QuestionText.sourceKey(row[1])}';
          translations['text_$lang'] = block?[key];
        }

        if (isQuestion) {
          currentQuestionHash = '${entry.key}_$i';
          final data = <String, Object?>{
            'category': entry.value,
            'level': row.length > 4 ? row[4] : 'lvl1',
            'text_fr': QuestionText.french(row[1]),
            ...translations,
          };
          // Insert-or-update keeps existing IDs (and therefore progress) when
          // the bank is refreshed during an upgrade.
          batch.insert('questions', {
            'hash_id': currentQuestionHash,
            ...data,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
          batch.update(
            'questions',
            data,
            where: 'hash_id = ?',
            whereArgs: [currentQuestionHash],
          );
          batch.insert('user_progress', {
            'question_hash': currentQuestionHash,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        } else if (type.contains('answer')) {
          final rawCorr = row.length > 3 ? row[3].toLowerCase() : '0';
          batch.insert('options', {
            'question_hash': currentQuestionHash,
            'text_fr': QuestionText.french(row[1]),
            'is_correct': ['1', '1.0', 'true'].contains(rawCorr) ? 1 : 0,
            ...translations,
          });
        }
      }
    }
    await batch.commit(noResult: true);
  }
}
