import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../algorithms/quiz.dart';
import '../algorithms/spaced_repetition.dart';
import '../models/profile.dart';
import '../models/vocabulary.dart';
import '../services/vocabulary_transfer.dart';

class LearningRepository {
  LearningRepository(this._db);
  final Database _db;

  Future<List<Category>> categories() async => [
    for (final row in await _db.query('categories', orderBy: 'id'))
      Category(row['id'] as int, row['name'] as String),
  ];

  Future<List<Word>> words() => _words(_db);

  Future<List<Word>> _words(DatabaseExecutor db) async {
    final memberships = <int, Set<int>>{};
    for (final row in await db.query('word_collections')) {
      memberships
          .putIfAbsent(row['word_id'] as int, () => {})
          .add(row['collection_id'] as int);
    }
    return [
      for (final row in await db.rawQuery("""
        SELECT words.*, word_progress.due_at, word_progress.interval_days,
          COALESCE(word_mistakes.misses, 0) + (SELECT COUNT(*) FROM review_history h
            WHERE h.word_id = words.id AND h.rating = 'again') AS misses
        FROM words LEFT JOIN word_progress ON words.id = word_progress.word_id
        LEFT JOIN word_mistakes ON words.id = word_mistakes.word_id
        ORDER BY english COLLATE NOCASE, words.id
      """))
        Word(
          id: row['id'] as int,
          categoryId: row['category_id'] as int,
          english: row['english'] as String,
          turkish: row['turkish'] as String,
          example: row['example'] as String,
          level: Level.values.byName(row['level'] as String),
          favorite: row['favorite'] == 1,
          builtIn: row['seed_key'] != null,
          collectionIds: Set.unmodifiable(
            memberships[row['id']] ?? const <int>{},
          ),
          fields: Map.unmodifiable({
            for (final field in wordFields.keys) field: row[field] as String,
          }),
          intervalDays: row['interval_days'] as int?,
          misses: row['misses'] as int,
          dueAt: switch (row['due_at']) {
            final int time => DateTime.fromMillisecondsSinceEpoch(
              time,
              isUtc: true,
            ),
            _ => null,
          },
        ),
    ];
  }

  Future<List<Word>> saveWord(WordDraft word, {int? id}) =>
      _editWords((db) => _saveWord(db, word, id: id));

  Future<void> _saveWord(Transaction db, WordDraft word, {int? id}) async {
    final english = normalizeText(word.english);
    final turkish = normalizeTurkish(word.turkish);
    final cefr = word.fields['cefr'] ?? '';
    if (english.isEmpty ||
        turkish.isEmpty ||
        (cefr.isNotEmpty && !cefrLevels.contains(cefr))) {
      throw const FormatException(
        'Enter a word and meaning and choose a valid CEFR level.',
      );
    }
    final existing = await db.query(
      'words',
      columns: ['id', 'english', 'turkish'],
    );
    if (existing.any(
      (row) =>
          row['id'] != id &&
          normalizeText(row['english'] as String) == english &&
          normalizeTurkish(row['turkish'] as String) == turkish,
    )) {
      throw const FormatException(
        'This word and meaning are already in your library.',
      );
    }
    final values = {
      'category_id': word.categoryId,
      'english': word.english.trim(),
      'turkish': word.turkish.trim(),
      'example': word.example.trim(),
      'level': word.level.name,
      for (final field in wordFields.keys)
        field: word.fields[field]?.trim() ?? '',
    };
    if (id == null) {
      id = await db.insert('words', values);
    } else {
      await db.update('words', values, where: 'id = ?', whereArgs: [id]);
    }
    final memberships = word.collectionIds;
    if (memberships != null) {
      await db.delete(
        'word_collections',
        where: 'word_id = ?',
        whereArgs: [id],
      );
      for (final collection in memberships) {
        await _link(db, id, collection);
      }
    }
  }

  Future<List<Word>> deleteWord(int id) => deleteWords({id});

  Future<List<Word>> deleteWords(Set<int> ids) => _editWords((db) async {
    final batch = db.batch();
    for (final id in ids) {
      batch.delete('words', where: 'id = ?', whereArgs: [id]);
    }
    await batch.commit(noResult: true);
  });

  Future<List<WordCollection>> collections() async => [
    for (final row in await _db.query('collections', orderBy: 'id DESC'))
      WordCollection(
        row['id'] as int,
        row['name'] as String,
        row['description'] as String,
        row['icon'] as int,
        row['color'] as int,
      ),
  ];

  Future<void> saveCollection(WordCollection collection) async {
    final values = {
      'name': collection.name.trim(),
      'description': collection.description.trim(),
      'icon': collection.icon,
      'color': collection.color,
    };
    if (collection.id == 0) {
      await _db.insert('collections', values);
    } else {
      await _db.update(
        'collections',
        values,
        where: 'id = ?',
        whereArgs: [collection.id],
      );
    }
  }

  Future<void> deleteCollection(int id) async =>
      _db.delete('collections', where: 'id = ?', whereArgs: [id]);

  Future<List<Word>> transfer(Set<int> ids, int target, {int? source}) =>
      _editWords((db) async {
        if (source == target) return;
        for (final id in ids) {
          await _link(db, id, target);
          if (source != null) {
            await db.delete(
              'word_collections',
              where: 'word_id = ? AND collection_id = ?',
              whereArgs: [id, source],
            );
          }
        }
      });

  Future<void> _link(DatabaseExecutor db, int wordId, int collectionId) async {
    await db.insert('word_collections', {
      'word_id': wordId,
      'collection_id': collectionId,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<Word>> setFavorite(int id, bool favorite) => _editWords(
    (db) => db.update(
      'words',
      {'favorite': favorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    ),
  );

  Future<List<Word>> _editWords(Future<void> Function(Transaction) edit) =>
      _db.transaction((transaction) async {
        // Read the updated library before committing (kayıtla birlikte oku).
        await edit(transaction);
        return _words(transaction);
      });

  Future<void> importWords(ImportPreview preview) => _db.transaction((
    db,
  ) async {
    final collections = {
      for (final row in await db.query('collections'))
        normalizeText(row['name'] as String): row['id'] as int,
    };
    for (final row in preview.collections) {
      final name = normalizeText(row['name'] as String);
      if (!collections.containsKey(name)) {
        collections[name] = await db.insert('collections', row);
      }
    }
    final existing = {
      for (final row in await db.query(
        'words',
        columns: ['id', 'english', 'turkish'],
        orderBy: 'id DESC',
      ))
        (
          normalizeText(row['english'] as String),
          normalizeTurkish(row['turkish'] as String),
        ): row['id'] as int,
    };
    for (final entry in [...preview.entries, ...preview.membershipUpdates]) {
      final word = entry.word;
      final key = (normalizeText(word.english), normalizeTurkish(word.turkish));
      final id = existing[key] ??= await db.insert('words', {
        'category_id': word.categoryId,
        'english': word.english,
        'turkish': word.turkish,
        'example': word.example,
        'level': word.level.name,
        'favorite': entry.favorite ? 1 : 0,
        for (final field in wordFields.keys) field: word.fields[field] ?? '',
      });
      for (final name in entry.collections) {
        final key = normalizeText(name);
        final collection = collections[key] ??= await db.insert('collections', {
          'name': name,
          'description': '',
          'icon': 0,
          'color': 0,
        });
        await _link(db, id, collection);
      }
    }
  });

  Future<String> exportVocabulary() => _db.transaction((db) async {
    final metadata = await db.query('collections');
    final names = {for (final row in metadata) row['id']: row['name']};
    return const JsonEncoder.withIndent('  ').convert({
      'collections': metadata,
      'words': [
        for (final word in await _words(db))
          {
            'english': word.english,
            'turkish': word.turkish,
            'example': word.example,
            'level': word.level.name,
            'favorite': word.favorite,
            ...word.fields,
            'collections': [for (final id in word.collectionIds) names[id]],
          },
      ],
    });
  });

  static const _backupTables = [
    'categories',
    'words',
    'collections',
    'word_collections',
    'word_progress',
    'review_history',
    'quiz_sessions',
    'word_mistakes',
    'practice_history',
    'profile',
  ];

  Future<String> backup() => _db.transaction((db) async {
    return jsonEncode({
      'backupVersion': 2,
      for (final table in _backupTables) table: await db.query(table),
    });
  });

  Future<void> restore(String source) async {
    final data = jsonDecode(source);
    if (data is! Map ||
        data['backupVersion'] != 2 ||
        _backupTables.any((table) => data[table] is! List) ||
        (data['profile'] as List).length != 1) {
      throw const FormatException('Choose a complete WordLab V2 backup.');
    }
    await _db.transaction((db) async {
      final backup = <String, List<Map<String, Object?>>>{};
      for (final table in _backupTables) {
        final columns = {
          for (final column in await db.rawQuery('PRAGMA table_info($table)'))
            column['name'] as String: column['type'] as String,
        };
        backup[table] = [
          for (final row in data[table] as List)
            _validateBackupRow(row, columns),
        ];
      }
      for (final table in _backupTables.reversed) {
        await db.delete(table);
      }
      for (final table in _backupTables) {
        final batch = db.batch();
        for (final row in backup[table]!) {
          batch.insert(table, row);
        }
        await batch.commit(noResult: true);
      }
      if (!backup['categories']!.any((row) => row['id'] == 1)) {
        throw const FormatException('The backup needs a vocabulary category.');
      }
    });
  }

  Map<String, Object?> _validateBackupRow(
    Object? row,
    Map<String, String> columns,
  ) {
    if (row is! Map || row.length != columns.length) {
      throw const FormatException('Invalid backup record.');
    }
    for (final column in columns.entries) {
      final value = row[column.key];
      if (!row.containsKey(column.key) ||
          (value == null
              ? !['seed_key', 'word_id'].contains(column.key)
              : column.value == 'INTEGER'
              ? value is! int
              : value is! String)) {
        throw const FormatException('Invalid backup field.');
      }
    }
    return Map<String, Object?>.from(row);
  }

  Future<Profile> profile() async {
    final row = (await _db.query('profile', where: 'id = 1')).single;
    return Profile(
      name: row['name'] as String,
      dailyGoal: row['daily_goal'] as int,
      appearance: Appearance.values.byName(row['appearance'] as String),
    );
  }

  Future<Profile> saveProfile(Profile profile) async {
    final name = profile.name.trim();
    await _db.update('profile', {
      'name': name,
      'daily_goal': profile.dailyGoal,
      'appearance': profile.appearance.name,
    }, where: 'id = 1');
    return Profile(
      name: name,
      dailyGoal: profile.dailyGoal,
      appearance: profile.appearance,
    );
  }

  Future<LearningStats> statistics(DateTime day) => _statistics(_db, day);

  Future<({ReviewSchedule schedule, LearningStats stats})> recordReview(
    int wordId,
    ReviewRating rating,
    DateTime now,
  ) => _db.transaction((transaction) async {
    final rows = await transaction.query(
      'word_progress',
      columns: ['interval_days'],
      where: 'word_id = ?',
      whereArgs: [wordId],
    );
    final schedule = scheduleReview(
      rating: rating,
      previousDays: rows.isEmpty ? 0 : rows.single['interval_days'] as int,
      now: now,
    );
    // Save the schedule and history together (birlikte kaydet).
    await transaction.insert('word_progress', {
      'word_id': wordId,
      'interval_days': schedule.intervalDays,
      'due_at': schedule.dueAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await transaction.insert('review_history', {
      'word_id': wordId,
      'reviewed_at': now.millisecondsSinceEpoch,
      'rating': rating.name,
    });
    return (schedule: schedule, stats: await _statistics(transaction, now));
  });

  Future<LearningStats> recordQuiz(QuizResult result, DateTime now) =>
      _db.transaction((transaction) async {
        await transaction.insert('quiz_sessions', {
          'completed_at': now.millisecondsSinceEpoch,
          'total': result.total,
          'correct': result.correct,
        });
        for (final answer in result.answers.where(
          (answer) => !answer.isCorrect,
        )) {
          await _addMistake(transaction, answer.question.word.id);
        }
        return _statistics(transaction, now);
      });

  Future<void> _addMistake(Transaction db, int id) async {
    final changed = await db.rawUpdate(
      'UPDATE word_mistakes SET misses = misses + 1 WHERE word_id = ?',
      [id],
    );
    if (changed == 0) {
      await db.insert('word_mistakes', {'word_id': id, 'misses': 1});
    }
  }

  Future<void> recordPractice(int id, bool correct, DateTime now) =>
      _db.transaction((db) async {
        if (!correct) await _addMistake(db, id);
        await db.insert('practice_history', {
          'practiced_at': now.millisecondsSinceEpoch,
          'correct': correct ? 1 : 0,
        });
      });

  Future<LearningStats> _statistics(DatabaseExecutor db, DateTime day) async {
    final local = day.toLocal();
    final start = DateTime(local.year, local.month, local.day);
    final end = DateTime(local.year, local.month, local.day + 1);
    // Build local day boundaries before comparing timestamps (yerel gün sınırı).
    final row = (await db.rawQuery(
      """
      SELECT
        (SELECT COUNT(*) FROM review_history
          WHERE reviewed_at >= ? AND reviewed_at < ?) AS today,
        (SELECT COUNT(*) FROM review_history) AS reviews,
        (SELECT COALESCE(SUM(total), 0) FROM quiz_sessions) AS answers,
        (SELECT COALESCE(SUM(correct), 0) FROM quiz_sessions) AS correct
    """,
      [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    )).single;
    final activity = <DateTime, int>{};
    final reviews = <DateTime, int>{};
    for (final event in await db.rawQuery("""
      SELECT reviewed_at AS time, 1 AS review FROM review_history
      UNION ALL SELECT completed_at, 0 FROM quiz_sessions
      UNION ALL SELECT practiced_at, 0 FROM practice_history
    """)) {
      final time = DateTime.fromMillisecondsSinceEpoch(event['time'] as int);
      final date = DateTime(time.year, time.month, time.day);
      activity.update(date, (count) => count + 1, ifAbsent: () => 1);
      if (event['review'] == 1) {
        reviews.update(date, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    var cursor = activity.containsKey(start)
        ? start
        : DateTime(start.year, start.month, start.day - 1);
    var streak = 0;
    while (activity.containsKey(cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return LearningStats(
      activity: Map.unmodifiable(activity),
      reviewsByDay: Map.unmodifiable(reviews),
      streak: streak,
      reviewsToday: row['today'] as int,
      totalReviews: row['reviews'] as int,
      quizAnswers: row['answers'] as int,
      correctAnswers: row['correct'] as int,
    );
  }
}
