import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/algorithms/quiz.dart';
import 'package:lexistep/algorithms/spaced_repetition.dart';
import 'package:lexistep/algorithms/writing.dart';
import 'package:lexistep/database/app_database.dart';
import 'package:lexistep/models/vocabulary.dart';
import 'package:lexistep/repositories/learning_repository.dart';
import 'package:lexistep/services/vocabulary_transfer.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Directory directory;
  late Database db;
  late LearningRepository repo;
  final factory = databaseFactoryFfiNoIsolate;

  Future<Database> open(String name) => AppDatabase.open(
    factory: factory,
    location: '${directory.path}/$name.db',
    loadSeed: () async =>
        'header\nseed\t1\tbeginner\tapple\telma\tEat an apple.',
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('wordlab-test');
    db = await open('v2');
    repo = LearningRepository(db);
  });

  tearDown(() async {
    await db.close();
    await directory.delete(recursive: true);
  });

  test(
    'V1 upgrades existing data, relationships and counts without reseeding',
    () async {
      final statements = File('test/fixtures/v1.sql')
          .readAsStringSync()
          .split(';');
      final v1 = await factory.openDatabase(
        '${directory.path}/v1.db',
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, _) async {
            for (final statement in statements.where(
              (value) => value.trim().isNotEmpty,
            )) {
              await db.execute(statement);
            }
          },
        ),
      );
      await v1.execute(
        "INSERT INTO words VALUES (10, 'seed', 2, 'science', 'bilim', 'Science is fun.', 'intermediate', 1)",
      );
      await v1.execute(
        "INSERT INTO words VALUES (42, NULL, 3, 'tool', 'alet', 'A tool.', 'advanced', 0)",
      );
      await v1.execute(
        'INSERT INTO word_progress VALUES (42, 24, 1700000000000)',
      );
      await v1.execute(
        "INSERT INTO review_history VALUES (3, 42, 1600000000000, 'easy'), (4, NULL, 1600000000001, 'again')",
      );
      await v1.execute(
        'INSERT INTO quiz_sessions VALUES (6, 1700000000000, 5, 4)',
      );
      await v1.execute(
        "UPDATE profile SET name = 'Ada', daily_goal = 12, appearance = 'dark'",
      );
      await v1.close();

      final upgraded = await open('v1');
      final migrated = LearningRepository(upgraded);
      expect(await upgraded.getVersion(), 2);
      expect(await upgraded.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect(await migrated.collections(), isEmpty);
      final words = await migrated.words();
      expect(words.map((word) => word.id), [10, 42]);
      expect(words.first.builtIn, isTrue);
      expect(words.first.favorite, isTrue);
      expect(words.last.intervalDays, 24);
      expect(words.last.mastered, isTrue);
      expect(words.last.dueAt?.millisecondsSinceEpoch, 1700000000000);
      expect((await migrated.profile()).name, 'Ada');
      expect((await migrated.profile()).dailyGoal, 12);
      final stats = await migrated.statistics(DateTime.now());
      expect(stats.totalReviews, 2);
      expect(stats.quizAccuracy, .8);
      expect(
        (await upgraded.query('review_history', orderBy: 'id')).last['word_id'],
        isNull,
      );
      await migrated.saveWord(
        const WordDraft(1, 'new', 'yeni', '', Level.beginner),
      );
      await upgraded.close();
      final reopened = await open('v1');
      expect(await LearningRepository(reopened).words(), hasLength(3));
      await reopened.close();
    },
  );

  test(
    'collection CRUD, multi-membership, copy, move and safe deletion',
    () async {
      for (final name in ['Travel', 'Lab', 'Work']) {
        await repo.saveCollection(WordCollection(0, name, 'Custom deck', 2, 1));
      }
      final collections = {
        for (final item in await repo.collections()) item.name: item,
      };
      final travel = collections['Travel']!.id;
      final lab = collections['Lab']!.id;
      final work = collections['Work']!.id;
      await repo.saveCollection(WordCollection(travel, 'Trip', 'Pinned', 3, 4));
      expect((await repo.collections()).last.name, 'Trip');
      await repo.saveWord(
        WordDraft(
          1,
          'wing',
          'kanat',
          '',
          Level.beginner,
          fields: {'cefr': 'A2', 'notes': 'Look for birds'},
          collectionIds: {travel, lab},
        ),
      );
      var word = (await repo.words()).last;
      expect(word.collectionIds, {travel, lab});
      await repo.transfer({word.id}, work);
      await repo.transfer({word.id}, lab, source: work);
      word = (await repo.words()).last;
      expect(word.collectionIds, {travel, lab});
      expect(word.fields['notes'], 'Look for birds');
      await repo.deleteCollection(travel);
      expect((await repo.words()).last.collectionIds, {lab});
      await expectLater(
        repo.saveWord(
          const WordDraft(1, '  WING ', 'KANAT', '', Level.beginner),
        ),
        throwsFormatException,
      );
      await repo.deleteWords({word.id, (await repo.words()).first.id});
      expect(await repo.words(), isEmpty);
      expect(await db.query('word_collections'), isEmpty);
    },
  );

  test('CSV and pasted previews validate rows and quoted fields', () async {
    final preview = previewImport(
      '\uFEFFenglish,turkish,example,cefr\r\n'
      'apple,elma,,\r\n'
      'pear,armut,"He said, ""pear"".\nThen left.",A2\r\n'
      'cat,kedi,,X9\r\n'
      'dog,\r\n',
      await repo.words(),
    );
    expect(preview.entries.single.word.example, 'He said, "pear".\nThen left.');
    expect(preview.issues, hasLength(3));
    await repo.importWords(preview);
    final paste = previewImport(
      'pear | armut\nwing\tkanat\nbad line',
      await repo.words(),
      pasted: true,
    );
    expect(paste.entries.single.word.english, 'wing');
    expect(paste.issues, hasLength(2));
    expect(
      () => previewImport('english,turkish\n"bad', []),
      throwsFormatException,
    );
  });

  test(
    'JSON collection export round-trips existing seed memberships and metadata',
    () async {
      await repo.saveCollection(
        const WordCollection(0, 'Market', 'Food vocabulary', 2, 4),
      );
      final id = (await repo.collections()).single.id;
      await repo.transfer({(await repo.words()).single.id}, id);
      await repo.saveWord(
        WordDraft(1, 'pear', 'armut', '', Level.beginner, collectionIds: {id}),
      );
      final port = await repo.exportVocabulary();
      final target = await open('port');
      final imported = LearningRepository(target);
      final preview = previewImport(port, await imported.words());
      expect(preview.entries, hasLength(1));
      expect(preview.membershipUpdates, hasLength(1));
      await imported.importWords(preview);
      await imported.importWords(preview);
      final collection = (await imported.collections()).single;
      expect(collection.description, 'Food vocabulary');
      expect(collection.color, 4);
      expect(
        (await imported.words()).map((word) => word.collectionIds),
        everyElement({collection.id}),
      );
      await target.close();
    },
  );

  test(
    'full backup restores progress and rejects invalid rows atomically',
    () async {
      final word = (await repo.words()).single;
      final now = DateTime(2026, 12, 6);
      await repo.recordReview(word.id, ReviewRating.easy, now);
      await repo.recordPractice(word.id, false, now);
      final original = await repo.backup();
      await repo.deleteWord(word.id);
      await repo.restore(original);
      expect((await repo.words()).single.intervalDays, 3);
      expect((await repo.words()).single.misses, 1);
      final invalid = jsonDecode(original) as Map;
      (invalid['word_progress'] as List).first['word_id'] = 99;
      await expectLater(
        repo.restore(jsonEncode(invalid)),
        throwsA(isA<DatabaseException>()),
      );
      expect(await repo.backup(), original);
    },
  );

  test('daily, weekly and streak activity use real stored events', () async {
    final id = (await repo.words()).single.id;
    final yesterday = DateTime(2026, 12, 5, 23, 59);
    final today = DateTime(2026, 12, 6, 0, 1);
    await repo.recordReview(id, ReviewRating.again, yesterday);
    await repo.recordPractice(id, false, today);
    final stats = await repo.statistics(today);
    expect(stats.streak, 2);
    expect(stats.activity.values.reduce((a, b) => a + b), 2);
    expect(stats.reviewsByDay, {DateTime(2026, 12, 5): 1});
    expect(stats.reviewsToday, 0);
    expect((await repo.words()).single.misses, 2);
    expect((await repo.statistics(DateTime(2026, 12, 8))).streak, 0);
  });

  test('small reverse quizzes keep valid, unique choices', () async {
    await repo.saveWord(
      const WordDraft(1, 'pear', 'armut', '', Level.beginner),
    );
    final words = await repo.words();
    final quiz = buildQuiz(
      words,
      minimumOptions: 2,
      reverse: true,
      random: Random(4),
    );
    expect(quiz, hasLength(2));
    for (final question in quiz) {
      expect(question.options.toSet(), {'apple', 'pear'});
      expect(question.prompt, question.word.turkish);
      expect(question.options[question.correctIndex], question.word.english);
    }
    expect(buildQuiz(words.take(1).toList(), minimumOptions: 2), isEmpty);
  });

  test('typing comparison normalizes case, whitespace and punctuation', () {
    expect(matchesAnswer('  TAKE   OFF! ', ['take off']), isTrue);
    expect(matchesAnswer('İNCELER.', ['inceler']), isTrue);
    expect(matchesAnswer('color', ['colour', 'color']), isTrue);
    expect(matchesAnswer('  ', ['']), isFalse);
    expect(matchesAnswer('take', ['take off']), isFalse);
  });
}
