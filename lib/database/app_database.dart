import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'historical_seeds.dart';

class AppDatabase {
  static Future<Database> open({
    DatabaseFactory? factory,
    String? location,
  }) async {
    final driver = factory ?? databaseFactory;
    return driver.openDatabase(
      location ?? path.join(await driver.getDatabasesPath(), 'lexistep.db'),
      options: OpenDatabaseOptions(
        version: 3,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) => _create(db),
        onUpgrade: (db, oldVersion, _) => _upgrade(db, oldVersion),
      ),
    );
  }

  static Future<void> _create(Database db) async {
    for (final sql in _schema) {
      await db.execute(sql);
    }
  }

  // sqflite bütün geçişi tek işlem içinde çalıştırır.
  static Future<void> _upgrade(Database db, int oldVersion) async {
    final fromV2 = oldVersion == 2;
    final tables = [
      'words',
      'word_progress',
      'review_history',
      'profile',
      'quiz_sessions',
      if (fromV2) ...[
        'collections',
        'word_collections',
        'practice_history',
        'word_mistakes',
      ],
    ];
    for (final table in tables) {
      await db.execute('ALTER TABLE $table RENAME TO old_$table');
    }
    await _create(db);
    await db.execute(
      'UPDATE preferences SET appearance = (SELECT appearance FROM old_profile WHERE id = 1)',
    );
    final linked = fromV2
        ? (await db.query(
            'old_word_collections',
            columns: ['word_id'],
          )).map((row) => row['word_id']).toSet()
        : <Object?>{};
    final words = db.batch();
    for (final row in await db.query('old_words')) {
      if (!linked.contains(row['id']) && _isUntouchedSeed(row)) continue;
      words.insert('words', {
        for (final field in ['id', 'english', 'turkish', 'example'])
          field: row[field],
      });
    }
    await words.commit(noResult: true);
    await db.execute(
      'INSERT INTO word_progress SELECT p.* FROM old_word_progress p JOIN words w ON w.id = p.word_id',
    );
    await db.execute('''
      INSERT INTO activity (word_id, occurred_at, kind, rating, total, correct)
      SELECT w.id, h.reviewed_at, 'review', h.rating, 1, h.rating <> 'again'
      FROM old_review_history h LEFT JOIN words w ON w.id = h.word_id
    ''');
    await db.execute('''
      INSERT INTO activity (occurred_at, kind, total, correct)
      SELECT completed_at, 'quiz', total, correct FROM old_quiz_sessions
    ''');
    if (fromV2) {
      await db.execute(
        'INSERT INTO collections SELECT id, name FROM old_collections',
      );
      await db.execute(
        'INSERT INTO word_collections SELECT * FROM old_word_collections',
      );
      await db.execute('''
        INSERT INTO activity (occurred_at, kind, total, correct)
        SELECT practiced_at, 'writing', 1, correct FROM old_practice_history
      ''');
      // V2 bu sayaçların tarihini kaydetmedi. Günlük sayıya dahil edilmezler.
      await db.execute('''
        INSERT INTO activity (word_id, kind, total, correct)
        SELECT w.id, 'legacy_mistakes', m.misses, 0
        FROM old_word_mistakes m JOIN words w ON w.id = m.word_id
      ''');
    }
    for (final table in tables.reversed) {
      await db.execute('DROP TABLE old_$table');
    }
    await db.execute('DROP TABLE categories');
  }

  static bool _isUntouchedSeed(Map<String, Object?> row) {
    final expected = historicalSeeds[row['seed_key']];
    if (expected == null || row['favorite'] != 0) return false;
    for (final field in [
      'part_of_speech',
      'example_translation',
      'cefr',
      'synonyms',
      'antonyms',
      'notes',
    ]) {
      final value = row[field] as String?;
      if (value != null && value.isNotEmpty) return false;
    }
    final originalFields = [
      for (final field in [
        'category_id',
        'level',
        'english',
        'turkish',
        'example',
      ])
        row[field],
    ];
    return sha256.convert(utf8.encode(jsonEncode(originalFields))).toString() ==
        expected;
  }

  static const _schema = [
    '''CREATE TABLE words (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      turkish TEXT NOT NULL CHECK(length(trim(turkish)) > 0),
      english TEXT NOT NULL CHECK(length(trim(english)) > 0),
      example TEXT NOT NULL DEFAULT ''
    )''',
    '''CREATE TABLE collections (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL COLLATE NOCASE UNIQUE CHECK(length(trim(name)) > 0)
    )''',
    '''CREATE TABLE word_collections (
      word_id INTEGER NOT NULL REFERENCES words(id) ON DELETE CASCADE,
      collection_id INTEGER NOT NULL REFERENCES collections(id) ON DELETE CASCADE,
      PRIMARY KEY(word_id, collection_id)
    )''',
    'CREATE INDEX collection_memberships ON word_collections(collection_id)',
    '''CREATE TABLE word_progress (
      word_id INTEGER PRIMARY KEY REFERENCES words(id) ON DELETE CASCADE,
      interval_days INTEGER NOT NULL CHECK(interval_days >= 0),
      due_at INTEGER NOT NULL
    )''',
    '''CREATE TABLE activity (
      id INTEGER PRIMARY KEY,
      word_id INTEGER REFERENCES words(id) ON DELETE SET NULL,
      occurred_at INTEGER,
      kind TEXT NOT NULL CHECK(kind IN ('review', 'writing', 'quiz', 'legacy_mistakes')),
      rating TEXT CHECK(rating IN ('again', 'hard', 'easy')),
      total INTEGER NOT NULL CHECK(total > 0),
      correct INTEGER NOT NULL CHECK(correct BETWEEN 0 AND total)
    )''',
    'CREATE INDEX activity_by_time ON activity(occurred_at)',
    '''CREATE TABLE preferences (
      id INTEGER PRIMARY KEY CHECK(id = 1),
      appearance TEXT NOT NULL DEFAULT 'system' CHECK(appearance IN ('system', 'light', 'dark'))
    )''',
    'INSERT INTO preferences(id) VALUES (1)',
  ];
}
