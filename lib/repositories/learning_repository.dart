import 'package:sqflite/sqflite.dart';

import '../algorithms/spaced_repetition.dart';
import '../models/vocabulary.dart';

class LearningRepository {
  LearningRepository(this._db);
  final Database _db;

  static const _wordRows = '''
    SELECT w.*, p.due_at, p.interval_days,
      (SELECT group_concat(collection_id) FROM word_collections WHERE word_id = w.id)
        AS memberships
    FROM words w LEFT JOIN word_progress p ON w.id = p.word_id
  ''';

  static const _active = 'w.excluded = 0 AND w.mastered = 0';
  static const _personal = "w.source = 'personal'";
  static const _builtIn = "w.source <> 'personal'";
  static const _inCollection = '''
    EXISTS (SELECT 1 FROM word_collections
            WHERE word_id = w.id AND collection_id = ?)
  ''';

  ({String sql, List<Object?> args}) _scope(
    WordSelection selection,
    DateTime now,
  ) => switch (selection.scope) {
    WordScope.personal => (sql: _personal, args: []),
    WordScope.ungrouped => (
      sql: '$_personal AND w.id NOT IN (SELECT word_id FROM word_collections)',
      args: [],
    ),
    WordScope.collection => (
      sql: _inCollection,
      args: [selection.collectionId],
    ),
    WordScope.level => (
      sql: '$_builtIn AND w.level = ?',
      args: [selection.level],
    ),
    WordScope.due => (sql: 'p.due_at <= ?', args: [now.millisecondsSinceEpoch]),
    WordScope.difficult => (
      sql:
          '''
            ${selection.level == null ? _personal : '$_builtIn AND w.level = ?'}
            AND (SELECT rating FROM review_history WHERE word_id = w.id
                 ORDER BY reviewed_at DESC, id DESC LIMIT 1) IN ('again','hard')
          ''',
      args: [if (selection.level != null) selection.level],
    ),
    WordScope.mastered => (sql: 'w.mastered = 1', args: []),
    WordScope.excluded => (sql: 'w.excluded = 1', args: []),
  };

  Word _word(Map<String, Object?> row) => Word(
    id: row['id'] as int,
    english: row['english'] as String,
    turkish: row['turkish'] as String,
    example: row['example'] as String,
    source: row['source'] as String,
    level: row['level'] as String?,
    partOfSpeech: row['part_of_speech'] as String,
    sense: row['sense'] as String,
    mastered: row['mastered'] == 1,
    excluded: row['excluded'] == 1,
    collectionIds: {
      for (final id
          in (row['memberships'] as String?)?.split(',') ?? <String>[])
        int.parse(id),
    },
    intervalDays: row['interval_days'] as int? ?? 0,
    dueAt: switch (row['due_at']) {
      final int time => DateTime.fromMillisecondsSinceEpoch(time, isUtc: true),
      _ => null,
    },
  );

  Future<List<Word>> words({
    WordSelection selection = const WordSelection(WordScope.personal),
    String query = '',
    int? limit,
    int offset = 0,
    DateTime? now,
  }) async {
    final scope = _scope(selection, now ?? DateTime.now());
    final search = query.trim().isNotEmpty;
    final showExcluded =
        selection.scope == WordScope.excluded ||
        selection.scope == WordScope.mastered;
    return (await _db.rawQuery(
      '''
      $_wordRows WHERE (${scope.sql})
      ${showExcluded ? '' : 'AND w.excluded = 0'}
      ${search ? 'AND (instr(w.english_key, ?) > 0 OR instr(w.turkish_key, ?) > 0)' : ''}
      ORDER BY w.english_key, w.id
      ${limit == null ? '' : 'LIMIT ? OFFSET ?'}
    ''',
      [
        ...scope.args,
        if (search) ...[normalizeText(query), normalizeTurkish(query)],
        if (limit != null) ...[limit, offset],
      ],
    )).map(_word).toList();
  }

  Future<List<Word>> studyWords(
    WordSelection selection,
    int newLimit,
    DateTime now,
  ) => _db.transaction((db) async {
    final scope = _scope(selection, now);
    final library = selection.scope == WordScope.collection
        ? 'AND ${selection.builtInMembers ? _builtIn : _personal}'
        : '';
    // The difficult source is an explicit practice choice (erken çalışma seçilebilir).
    final includeScheduled = selection.scope == WordScope.difficult;
    final reviewed = await db.rawQuery(
      '''
          $_wordRows WHERE (${scope.sql}) AND $_active $library
          AND ${includeScheduled ? 'p.due_at IS NOT NULL' : 'p.due_at <= ?'}
          ORDER BY p.due_at, w.id
        ''',
      [...scope.args, if (!includeScheduled) now.millisecondsSinceEpoch],
    );
    if (selection.scope == WordScope.due || includeScheduled) {
      return reviewed.map(_word).toList();
    }
    final unseen = await db.rawQuery(
      '''
          $_wordRows WHERE (${scope.sql}) AND $_active $library AND p.word_id IS NULL
          ORDER BY w.english_key, w.id LIMIT ?
        ''',
      [...scope.args, newLimit],
    );
    return [...reviewed, ...unseen].map(_word).toList();
  });

  Future<Map<String, LibraryStats>> statistics(DateTime now) async {
    final rows = await _db.rawQuery(
      '''
      SELECT CASE WHEN $_personal THEN 'personal' ELSE w.level END AS library,
        SUM($_active) AS active,
        SUM(w.mastered = 1 AND w.excluded = 0) AS learned,
        SUM(CASE WHEN $_active AND p.due_at <= ? THEN 1 ELSE 0 END) AS due
      FROM words w LEFT JOIN word_progress p ON w.id = p.word_id
      GROUP BY library
    ''',
      [now.millisecondsSinceEpoch],
    );
    return {
      for (final row in rows)
        row['library'] as String: LibraryStats(
          active: row['active'] as int,
          learned: row['learned'] as int,
          due: row['due'] as int,
        ),
    };
  }

  Future<void> saveWord(Word word) => _db.transaction((db) async {
    final english = word.english.trim();
    final turkish = word.turkish.trim();
    final englishKey = normalizeText(english);
    final turkishKey = normalizeTurkish(turkish);
    if (englishKey.isEmpty || turkishKey.isEmpty) {
      throw const FormatException('Türkçe ve İngilizce alanları zorunludur.');
    }
    final duplicate = await db.query(
      'words',
      columns: ['id'],
      where: "source = 'personal' AND english_key = ? AND turkish_key = ? AND id <> ?",
      whereArgs: [englishKey, turkishKey, word.id],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw const FormatException(
        'Bu kelime ve anlam zaten kişisel kütüphanende.',
      );
    }
    final values = {
      'turkish': turkish,
      'english': english,
      'example': word.example.trim(),
      'level': word.level,
      'english_key': englishKey,
      'turkish_key': turkishKey,
    };
    var id = word.id;
    if (id == 0) {
      id = await db.insert('words', values);
    } else {
      final changed = await db.update(
        'words',
        values,
        where: "id = ? AND source = 'personal'",
        whereArgs: [id],
      );
      if (changed == 0) {
        throw const FormatException('Kişisel kelime bulunamadı.');
      }
    }
    await _replaceMemberships(db, id, word.collectionIds);
  });

  Future<void> _replaceMemberships(
    Transaction db,
    int id,
    Set<int> collections,
  ) async {
    await db.delete('word_collections', where: 'word_id = ?', whereArgs: [id]);
    for (final collection in collections) {
      await db.insert('word_collections', {
        'word_id': id,
        'collection_id': collection,
      });
    }
  }

  Future<void> setMemberships(int id, Set<int> collections) =>
      _db.transaction((db) => _replaceMemberships(db, id, collections));

  Future<void> removeMembership(int wordId, int collectionId) async {
    await _db.delete(
      'word_collections',
      where: 'word_id = ? AND collection_id = ?',
      whereArgs: [wordId, collectionId],
    );
  }

  Future<void> setMastered(int id, bool mastered) async {
    await _db.update(
      'words',
      {'mastered': mastered ? 1 : 0},
      where: 'id = ? AND excluded = 0',
      whereArgs: [id],
    );
  }

  Future<void> setExcluded(Set<int> ids, bool excluded) =>
      _db.transaction((db) async {
        final batch = db.batch();
        for (final id in ids) {
          batch.update(
            'words',
            {'excluded': excluded ? 1 : 0, if (excluded) 'mastered': 0},
            where: "id = ? AND source <> 'personal'",
            whereArgs: [id],
          );
        }
        await batch.commit(noResult: true);
      });

  Future<void> deleteWord(int id) async {
    await _db.delete(
      'words',
      where: "id = ? AND source = 'personal'",
      whereArgs: [id],
    );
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
      '''SELECT (SELECT COALESCE(SUM(total), 0) FROM activity WHERE occurred_at >= ? AND occurred_at < ?) +
        (SELECT COUNT(*) FROM review_history WHERE next_review_at IS NOT NULL AND reviewed_at >= ? AND reviewed_at < ?)''',
      [
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
    );
    return Sqflite.firstIntValue(rows)!;
  }

  Future<void> recordReview(
    int wordId,
    ReviewRating rating,
    StudyMode mode,
    DateTime now,
  ) => _db.transaction((db) async {
    final available = await db.rawQuery(
      'SELECT id FROM words w WHERE id = ? AND $_active',
      [wordId],
    );
    if (available.isEmpty) {
      throw const FormatException('Bu kelime artık çalışma listesinde değil.');
    }
    final next = scheduleReview(rating, now).millisecondsSinceEpoch;
    await db.insert('word_progress', {
      'word_id': wordId,
      'interval_days': rating.days,
      'due_at': next,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('review_history', {
      'word_id': wordId,
      'reviewed_at': now.millisecondsSinceEpoch,
      'next_review_at': next,
      'mode': switch (mode) {
        StudyMode.flashcards => 'review',
        StudyMode.writing => 'writing',
        StudyMode.quiz => 'quiz',
      },
      'rating': rating.name,
    });
  });
}
