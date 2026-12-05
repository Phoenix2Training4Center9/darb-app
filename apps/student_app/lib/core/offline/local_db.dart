import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class LocalDb {
  static Database? _db;

  static Future<Database> get instance async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      join(dbPath, 'darb_offline.db'),
      version: 2,
      onCreate: (db, version) async {
        await _createV1(db);
        await _createV2(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createV2(db);
        }
      },
    );
    return _db!;
  }

  static Future<void> _createV1(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_lessons (
        id TEXT PRIMARY KEY,
        subject_name TEXT NOT NULL,
        title_ar TEXT NOT NULL,
        content_md TEXT,
        summary_md TEXT,
        saved_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        client_event_uuid TEXT PRIMARY KEY,
        event_type TEXT NOT NULL,
        payload TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createV2(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS mistake_bank (
        question_id TEXT PRIMARY KEY,
        subject_id TEXT NOT NULL,
        subject_name TEXT NOT NULL,
        question_text TEXT NOT NULL,
        options_json TEXT NOT NULL,
        chosen_index INTEGER NOT NULL,
        correct_index INTEGER NOT NULL DEFAULT -1,
        explanation TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_mcqs (
        id TEXT PRIMARY KEY,
        subject_id TEXT NOT NULL,
        question_text TEXT NOT NULL,
        options_json TEXT NOT NULL,
        difficulty TEXT,
        explanation TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_flashcards (
        id TEXT PRIMARY KEY,
        subject_name TEXT NOT NULL,
        front_text TEXT NOT NULL,
        back_text TEXT NOT NULL
      )
    ''');
  }

  static Future<void> saveLessonOffline({
    required String id,
    required String subjectName,
    required String titleAr,
    String? contentMd,
    String? summaryMd,
  }) async {
    final db = await instance;
    await db.insert(
      'cached_lessons',
      {
        'id': id,
        'subject_name': subjectName,
        'title_ar': titleAr,
        'content_md': contentMd ?? '',
        'summary_md': summaryMd ?? '',
        'saved_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<Map<String, dynamic>>> getCachedLessons() async {
    final db = await instance;
    return db.query('cached_lessons', orderBy: 'saved_at DESC');
  }

  static Future<List<Map<String, dynamic>>> getCachedLessonsBySubject(String subjectName) async {
    final db = await instance;
    return db.query('cached_lessons', where: 'subject_name = ?', whereArgs: [subjectName]);
  }

  static Future<void> saveMcqsOffline(String subjectId, List<Map<String, dynamic>> mcqs) async {
    final db = await instance;
    final batch = db.batch();
    for (final q in mcqs) {
      batch.insert(
        'cached_mcqs',
        {
          'id': q['id'].toString(),
          'subject_id': subjectId,
          'question_text': q['question_text']?.toString() ?? '',
          'options_json': jsonEncode(q['options'] ?? []),
          'difficulty': q['difficulty']?.toString() ?? 'medium',
          'explanation': q['explanation']?.toString() ?? '',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  static Future<List<Map<String, dynamic>>> getCachedMcqs(String subjectId) async {
    final db = await instance;
    final rows = await db.query('cached_mcqs', where: 'subject_id = ?', whereArgs: [subjectId]);
    return rows.map((r) {
      return {
        'id': r['id'],
        'question_text': r['question_text'],
        'options': jsonDecode(r['options_json'].toString()),
        'difficulty': r['difficulty'],
        'explanation': r['explanation'],
      };
    }).toList();
  }

  static Future<void> saveFlashcardsOffline(String subjectName, List<Map<String, dynamic>> cards) async {
    final db = await instance;
    final batch = db.batch();
    for (final c in cards) {
      batch.insert(
        'cached_flashcards',
        {
          'id': c['id'].toString(),
          'subject_name': subjectName,
          'front_text': c['front_text']?.toString() ?? '',
          'back_text': c['back_text']?.toString() ?? '',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  static Future<List<Map<String, dynamic>>> getCachedFlashcards(String subjectName) async {
    final db = await instance;
    return db.query('cached_flashcards', where: 'subject_name = ?', whereArgs: [subjectName]);
  }

  static Future<void> saveMistake({
    required String questionId,
    required String subjectId,
    required String subjectName,
    required String questionText,
    required List<dynamic> options,
    required int chosenIndex,
    int correctIndex = -1,
    String? explanation,
  }) async {
    final db = await instance;
    await db.insert(
      'mistake_bank',
      {
        'question_id': questionId,
        'subject_id': subjectId,
        'subject_name': subjectName,
        'question_text': questionText,
        'options_json': jsonEncode(options),
        'chosen_index': chosenIndex,
        'correct_index': correctIndex,
        'explanation': explanation ?? '',
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<Map<String, dynamic>>> getMistakes({String? subjectName}) async {
    final db = await instance;
    final rows = subjectName == null
        ? await db.query('mistake_bank', orderBy: 'created_at DESC')
        : await db.query('mistake_bank', where: 'subject_name = ?', whereArgs: [subjectName], orderBy: 'created_at DESC');
    return rows.map((r) {
      return {
        'question_id': r['question_id'],
        'subject_id': r['subject_id'],
        'subject_name': r['subject_name'],
        'question_text': r['question_text'],
        'options': jsonDecode(r['options_json'].toString()),
        'chosen_index': r['chosen_index'],
        'correct_index': r['correct_index'],
        'explanation': r['explanation'],
        'created_at': r['created_at'],
      };
    }).toList();
  }

  static Future<void> removeMistake(String questionId) async {
    final db = await instance;
    await db.delete('mistake_bank', where: 'question_id = ?', whereArgs: [questionId]);
  }

  static Future<void> enqueueSyncEvent({
    required String uuid,
    required String eventType,
    required Map<String, dynamic> payload,
  }) async {
    final db = await instance;
    await db.insert(
      'sync_queue',
      {
        'client_event_uuid': uuid,
        'event_type': eventType,
        'payload': jsonEncode(payload),
        'synced': 0,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  static Future<List<Map<String, dynamic>>> getPendingSyncEvents() async {
    final db = await instance;
    return db.query('sync_queue', where: 'synced = 0', orderBy: 'created_at ASC');
  }

  static Future<void> markSynced(String uuid) async {
    final db = await instance;
    await db.update('sync_queue', {'synced': 1}, where: 'client_event_uuid = ?', whereArgs: [uuid]);
  }
}
