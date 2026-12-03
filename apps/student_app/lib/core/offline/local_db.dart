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
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cached_lessons (
            id TEXT PRIMARY KEY,
            subject_name TEXT NOT NULL,
            title_ar TEXT NOT NULL,
            content_md TEXT,
            summary_md TEXT,
            saved_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE sync_queue (
            client_event_uuid TEXT PRIMARY KEY,
            event_type TEXT NOT NULL,
            payload TEXT NOT NULL,
            synced INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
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
