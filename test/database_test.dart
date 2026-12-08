import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/algorithms/spaced_repetition.dart';
import 'package:lexistep/database/app_database.dart';
import 'package:lexistep/models/vocabulary.dart';
import 'package:lexistep/repositories/learning_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  test('yeni V4 veritabanı boş açılır', () async {
    final db = await AppDatabase.open(
      factory: factory,
      location: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    final repository = LearningRepository(db);
    expect(await db.getVersion(), 4);
    expect(await repository.words(), isEmpty);
    expect(await repository.collections(), isEmpty);
    expect(await repository.dailyActivity(DateTime.now()), 0);
  });

  for (final version in [1, 2]) {
    test('V$version geçişi kişisel kayıtları ve geçmişi korur', () async {
      final temp = await Directory.systemTemp.createTemp('wordlab-migration');
      addTearDown(() => temp.delete(recursive: true));
      final location = '${temp.path}/lexistep.db';
      final now = DateTime.now();
      final time = now.millisecondsSinceEpoch;
      final old = await factory.openDatabase(
        location,
        options: OpenDatabaseOptions(
          version: version,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, _) async {
            var sql = await File('test/fixtures/v1.sql').readAsString();
            if (version == 2) {
              sql =
                  sql.replaceFirst(
                    'example TEXT NOT NULL CHECK(length(trim(example)) > 0)',
                    "example TEXT NOT NULL DEFAULT ''",
                  ) +
                  await File('test/fixtures/v2.sql').readAsString();
            }
            for (final statement
                in sql.split(';').where((value) => value.trim().isNotEmpty)) {
              await db.execute(statement);
            }
          },
        ),
      );
      const original = {
        'category_id': 1,
        'level': 'beginner',
        'english': 'airport',
        'turkish': 'havalimanı',
        'example': 'We arrived at the airport before sunrise.',
      };
      await old.insert('words', {...original, 'id': 1, 'seed_key': '1-001'});
      await old.insert('words', {...original, 'id': 2});
      await old.insert('words', {
        ...original,
        'id': 3,
        'seed_key': '1-002',
        'english': 'edited',
      });
      await old.insert('words', {...original, 'id': 4, 'seed_key': 'unknown'});
      await old.insert('words', {
        'id': 5,
        'seed_key': '1-003',
        'category_id': 1,
        'level': 'beginner',
        'english': 'afternoon',
        'turkish': 'öğleden sonra',
        'example': 'I usually walk in the afternoon.',
        if (version == 1) 'favorite': 1,
      });
      if (version == 2) {
        for (final id in [1, 2]) {
          await old.insert('collections', {
            'id': id,
            'name': 'Koleksiyon $id',
            'description': '',
            'icon': 0,
            'color': 0,
          });
          await old.insert('word_collections', {
            'word_id': 5,
            'collection_id': id,
          });
        }
        await old.insert('word_mistakes', {'word_id': 2, 'misses': 3});
        await old.insert('practice_history', {
          'practiced_at': time,
          'correct': 0,
        });
      }
      for (final id in [1, 2]) {
        await old.insert('word_progress', {
          'word_id': id,
          'interval_days': 24,
          'due_at': time,
        });
        await old.insert('review_history', {
          'word_id': id,
          'reviewed_at': time,
          'rating': 'easy',
        });
      }
      await old.insert('quiz_sessions', {
        'completed_at': time,
        'total': 3,
        'correct': 2,
      });
      await old.update('profile', {'appearance': 'dark'});
      await old.close();

      final db = await AppDatabase.open(factory: factory, location: location);
      final repository = LearningRepository(db);
      final words = await repository.words();
      expect(words.map((word) => word.id), unorderedEquals([2, 3, 4, 5]));
      expect(words.singleWhere((word) => word.id == 2).mastered, isTrue);
      expect(await repository.appearance(), Appearance.dark);
      expect(await repository.dailyActivity(now), version == 2 ? 6 : 5);
      expect(
        await db.query(
          'activity',
          columns: ['word_id'],
          where: "kind = 'review'",
          orderBy: 'id',
        ),
        [
          {'word_id': null},
          {'word_id': 2},
        ],
      );
      if (version == 2) {
        expect(await repository.collections(), hasLength(2));
        final legacy = (await db.query(
          'activity',
          where: "kind = 'legacy_mistakes'",
        )).single;
        expect(legacy['word_id'], 2);
        expect(legacy['total'], 3);
        expect(legacy['occurred_at'], isNull);
        expect(words.singleWhere((word) => word.id == 5).collectionIds, {1, 2});
      }
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      final tables = await db.query(
        'sqlite_master',
        columns: ['name'],
        where: "type = 'table'",
      );
      expect(
        tables.map((row) => row['name']),
        unorderedEquals([
          'words',
          'collections',
          'word_collections',
          'word_progress',
          'activity',
          'preferences',
          'sqlite_sequence',
          'review_history',
          'dataset_versions',
        ]),
      );
      await db.close();
      final reopened = await AppDatabase.open(
        factory: factory,
        location: location,
      );
      addTearDown(reopened.close);
      expect(await LearningRepository(reopened).words(), hasLength(4));
    });
  }

  test(
    'kelime ve koleksiyon CRUD üyelikleri ve tekrar geçmişini korur',
    () async {
      final db = await AppDatabase.open(
        factory: factory,
        location: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final repository = LearningRepository(db);
      await repository.saveCollection(const WordCollection(0, 'Ev'));
      await repository.saveCollection(const WordCollection(0, 'Gezi'));
      final ids = (await repository.collections())
          .map((collection) => collection.id)
          .toSet();
      await repository.saveWord(
        Word(id: 0, turkish: 'ev', english: 'home', collectionIds: ids),
      );
      final word = (await repository.words()).single;
      final now = DateTime.now();
      await repository.recordReview(
        word.id,
        ReviewRating.easy,
        StudyMode.flashcards,
        now,
      );
      await repository.saveWord(
        Word(
          id: word.id,
          turkish: 'ev',
          english: 'house',
          example: 'This is my house.',
          collectionIds: ids,
        ),
      );
      await repository.saveCollection(WordCollection(ids.first, 'Ev işleri'));
      final edited = (await repository.words()).single;
      expect(edited.english, 'house');
      expect(edited.example, 'This is my house.');
      expect(edited.intervalDays, 7);
      expect(edited.collectionIds, ids);
      await repository.deleteCollection(ids.first);
      expect((await repository.words()).single.collectionIds, {ids.last});
      await repository.deleteWord(word.id);
      expect(await repository.words(), isEmpty);
      expect(await db.query('word_progress'), isEmpty);
      expect(await repository.dailyActivity(now), 1);
    },
  );

  test('başarısız üyelik ataması kelimeyi kısmen kaydetmez', () async {
    final db = await AppDatabase.open(
      factory: factory,
      location: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    final repository = LearningRepository(db);
    await expectLater(
      repository.saveWord(
        const Word(id: 0, turkish: 'ev', english: 'home', collectionIds: {99}),
      ),
      throwsA(isA<DatabaseException>()),
    );
    expect(await repository.words(), isEmpty);
  });
}
