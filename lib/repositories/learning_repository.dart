import 'package:sqflite/sqflite.dart';

import '../algorithms/spaced_repetition.dart';
import '../models/vocabulary.dart';

class LearningRepository {
  LearningRepository(this._db);
  final Database _db;

  Future<List<Word>> words() => _db.transaction((db) async {
    final memberships = <int, Set<int>>{};
    for (final row in await db.query('word_collections')) {
      memberships
          .putIfAbsent(row['word_id'] as int, () => {})
          .add(row['collection_id'] as int);
    }
    return [
      for (final row in await db.rawQuery('''
        SELECT w.*, p.due_at, p.interval_days
        FROM words w LEFT JOIN word_progress p ON w.id = p.word_id
        ORDER BY english COLLATE NOCASE, id
      '''))
        Word(
          id: row['id'] as int,
          turkish: row['turkish'] as String,
          english: row['english'] as String,
          example: row['example'] as String,
          collectionIds: Set.unmodifiable(
            memberships[row['id']] ?? const <int>{},
          ),
          intervalDays: row['interval_days'] as int? ?? 0,
          dueAt: switch (row['due_at']) {
            final int time => DateTime.fromMillisecondsSinceEpoch(
              time,
              isUtc: true,
            ),
            _ => null,
          },
        ),
    ];
  });

  Future<void> saveWord(Word word) => _db.transaction((db) async {
    final values = {
      'turkish': word.turkish.trim(),
      'english': word.english.trim(),
      'example': word.example.trim(),
    };
    var id = word.id;
    if (id == 0) {
      id = await db.insert('words', values);
    } else {
      await db.update('words', values, where: 'id = ?', whereArgs: [id]);
      await db.delete(
        'word_collections',
        where: 'word_id = ?',
        whereArgs: [id],
      );
    }
    for (final collection in word.collectionIds) {
      await db.insert('word_collections', {
        'word_id': id,
        'collection_id': collection,
      });
    }
  });

  Future<void> deleteWord(int id) async {
    await _db.delete('words', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<WordCollection>> collections() async => [
    for (final row in await _db.query(
      'collections',
      orderBy: 'name COLLATE NOCASE',
    ))
      WordCollection(row['id'] as int, row['name'] as String),
  ];

  Future<void> saveCollection(WordCollection collection) =>
      _db.transaction((db) async {
        final name = collection.name.trim();
        final rows = await db.query('collections');
        if (rows.any(
          (row) =>
              row['id'] != collection.id &&
              normalizeTurkish(row['name'] as String) == normalizeTurkish(name),
        )) {
          throw const FormatException('Bu koleksiyon adı zaten kullanılıyor.');
        }
        if (collection.id == 0) {
          await db.insert('collections', {'name': name});
        } else {
          await db.update(
            'collections',
            {'name': name},
            where: 'id = ?',
            whereArgs: [collection.id],
          );
        }
      });

  Future<void> deleteCollection(int id) async {
    await _db.delete('collections', where: 'id = ?', whereArgs: [id]);
  }

  Future<Appearance> appearance() async {
    final row = (await _db.query('preferences')).single;
    return Appearance.values.byName(row['appearance'] as String);
  }

  Future<void> saveAppearance(Appearance appearance) async {
    await _db.update('preferences', {
      'appearance': appearance.name,
    }, where: 'id = 1');
  }

  Future<int> dailyActivity(DateTime now) async {
    final day = now.toLocal();
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    final rows = await _db.rawQuery(
      'SELECT COALESCE(SUM(total), 0) FROM activity WHERE occurred_at >= ? AND occurred_at < ?',
      [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );
    return Sqflite.firstIntValue(rows)!;
  }

  Future<void> recordReview(
    int wordId,
    ReviewRating rating,
    StudyMode mode,
    DateTime now,
  ) => _db.transaction((db) async {
    final rows = await db.query(
      'word_progress',
      where: 'word_id = ?',
      whereArgs: [wordId],
    );
    final schedule = scheduleReview(
      rating: rating,
      previousDays: rows.isEmpty ? 0 : rows.single['interval_days'] as int,
      now: now,
    );
    await db.insert('word_progress', {
      'word_id': wordId,
      'interval_days': schedule.intervalDays,
      'due_at': schedule.dueAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('activity', {
      'word_id': wordId,
      'occurred_at': now.millisecondsSinceEpoch,
      'kind': switch (mode) {
        StudyMode.flashcards => 'review',
        StudyMode.writing => 'writing',
        StudyMode.quiz => 'quiz',
      },
      'rating': rating.name,
      'total': 1,
      'correct': rating == ReviewRating.again ? 0 : 1,
    });
  });
}
