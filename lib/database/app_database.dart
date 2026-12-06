import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static Future<Database> open({
    DatabaseFactory? factory,
    String? location,
    Future<String> Function()? loadSeed,
  }) async {
    final databaseFactory = factory ?? _androidFactory;
    return databaseFactory.openDatabase(
      location ??
          path.join(await databaseFactory.getDatabasesPath(), 'lexistep.db'),
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        // Creation and the seed import share a transaction (tek işlem).
        onCreate: (db, version) async {
          for (final statement in _schema) {
            await db.execute(statement);
          }
          final data =
              await (loadSeed?.call() ??
                  rootBundle.loadString('assets/data/vocabulary.tsv'));
          final batch = db.batch();
          for (final line in data.split('\n').skip(1)) {
            if (line.trim().isEmpty) continue;
            final fields = line.trimRight().split('\t');
            if (fields.length != 6) {
              throw FormatException('Invalid vocabulary row: $line');
            }
            batch.insert('words', {
              'seed_key': fields[0],
              'category_id': int.parse(fields[1]),
              'level': fields[2],
              'english': fields[3],
              'turkish': fields[4],
              'example': fields[5],
            });
          }
          await batch.commit(noResult: true);
        },
      ),
    );
  }

  static DatabaseFactory get _androidFactory => databaseFactory;

  static const _schema = [
    '''CREATE TABLE categories (
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL UNIQUE
    )''',
    "INSERT INTO categories VALUES (1, 'General English'), (2, 'Academic English'), (3, 'Technical English')",
    '''CREATE TABLE words (
      id INTEGER PRIMARY KEY,
      seed_key TEXT UNIQUE,
      category_id INTEGER NOT NULL REFERENCES categories(id),
      english TEXT NOT NULL CHECK(length(trim(english)) > 0),
      turkish TEXT NOT NULL CHECK(length(trim(turkish)) > 0),
      example TEXT NOT NULL CHECK(length(trim(example)) > 0),
      level TEXT NOT NULL CHECK(level IN ('beginner', 'intermediate', 'advanced')),
      favorite INTEGER NOT NULL DEFAULT 0 CHECK(favorite IN (0, 1))
    )''',
    '''CREATE TABLE word_progress (
      word_id INTEGER PRIMARY KEY REFERENCES words(id) ON DELETE CASCADE,
      interval_days INTEGER NOT NULL CHECK(interval_days >= 0),
      due_at INTEGER NOT NULL
    )''',
    '''CREATE TABLE review_history (
      id INTEGER PRIMARY KEY,
      word_id INTEGER REFERENCES words(id) ON DELETE SET NULL,
      reviewed_at INTEGER NOT NULL,
      rating TEXT NOT NULL CHECK(rating IN ('again', 'hard', 'easy'))
    )''',
    'CREATE INDEX reviews_by_time ON review_history(reviewed_at)',
    'CREATE INDEX reviews_by_word ON review_history(word_id)',
    '''CREATE TABLE quiz_sessions (
      id INTEGER PRIMARY KEY,
      completed_at INTEGER NOT NULL,
      total INTEGER NOT NULL CHECK(total > 0),
      correct INTEGER NOT NULL CHECK(correct BETWEEN 0 AND total)
    )''',
    '''CREATE TABLE profile (
      id INTEGER PRIMARY KEY CHECK(id = 1),
      name TEXT NOT NULL DEFAULT '',
      daily_goal INTEGER NOT NULL DEFAULT 10 CHECK(daily_goal BETWEEN 1 AND 100),
      appearance TEXT NOT NULL DEFAULT 'system'
        CHECK(appearance IN ('system', 'light', 'dark'))
    )''',
    'INSERT INTO profile(id) VALUES (1)',
  ];
}
