import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/algorithms/spaced_repetition.dart';
import 'package:lexistep/database/app_database.dart';
import 'package:lexistep/database/built_in_vocabulary.dart';
import 'package:lexistep/models/vocabulary.dart';
import 'package:lexistep/repositories/learning_repository.dart';
import 'package:lexistep/viewmodels/learning_view_model.dart';
import 'package:lexistep/viewmodels/study_session.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;
  final now = DateTime.utc(2026, 12, 8, 11);
  const personal = WordSelection(WordScope.personal);
  const a1 = WordSelection(WordScope.level, level: 'A1');
  const due = WordSelection(WordScope.due);
  const excluded = WordSelection(WordScope.excluded);
  const mastered = WordSelection(WordScope.mastered);

  Future<String> databasePath() async {
    final folder = await Directory.systemTemp.createTemp('wordlab-v4');
    addTearDown(() => folder.delete(recursive: true));
    return '${folder.path}/lexistep.db';
  }

  test(
    'V3 kimlikleri, üyelikleri, temayı, planı ve geçmişi V4’e taşır',
    () async {
      final path = await databasePath();
      final old = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, _) async {
            final schema = File('test/fixtures/v3.sql').readAsStringSync();
            for (final statement in schema.split(';')) {
              if (statement.trim().isNotEmpty) await db.execute(statement);
            }
          },
        ),
      );
      final time = now.millisecondsSinceEpoch;
      await old.insert('words', {
        'id': 44,
        'english': 'Glow',
        'turkish': 'IŞIK',
        'example': 'The lamp glows.',
      });
      await old.insert('words', {
        'id': 45,
        'english': 'Train',
        'turkish': 'tren',
      });
      for (final id in [7, 8]) {
        await old.insert('collections', {'id': id, 'name': 'Grup $id'});
        await old.insert('word_collections', {
          'word_id': 44,
          'collection_id': id,
        });
      }
      await old.insert('word_progress', {
        'word_id': 44,
        'interval_days': 24,
        'due_at': time,
      });
      await old.insert('word_progress', {
        'word_id': 45,
        'interval_days': 4,
        'due_at': time,
      });
      await old.insert('activity', {
        'word_id': 44,
        'occurred_at': time,
        'kind': 'writing',
        'rating': 'hard',
        'total': 1,
        'correct': 1,
      });
      await old.update('preferences', {'appearance': 'dark'});
      await old.close();

      final db = await AppDatabase.open(factory: factory, location: path);
      addTearDown(db.close);
      final repository = LearningRepository(db);
      final word = (await repository.words(query: 'ışık')).single;
      expect(await db.getVersion(), 4);
      expect(word.id, 44);
      expect(word.personal, isTrue);
      expect(word.example, 'The lamp glows.');
      expect(word.collectionIds, {7, 8});
      expect(word.mastered, isTrue);
      expect((await repository.studyWords(due, 10, now)).single.id, 45);
      expect(await repository.appearance(), Appearance.dark);
      expect(await repository.dailyActivity(now), 1);
      expect(
        (await db.query('review_history')).single,
        containsPair('next_review_at', null),
      );
      await repository.setMastered(word.id, false);
      expect((await repository.studyWords(due, 10, now)).map((w) => w.id), [
        44,
        45,
      ]);
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    },
  );

  test(
    'altı hazır set, karşılık kapsamı, idempotans ve SQLite yeniden açılışı',
    () async {
      final path = await databasePath();
      final counts = <String, int>{};
      final sourceKeys = <String>{};
      final studyKeys = <(String, String, String, String, String)>{};
      for (final source in ['cefrj', 'octanove']) {
        final rows = jsonDecode(
          File('assets/vocabulary/$source.json').readAsStringSync(),
        ) as List;
        for (final row in rows) {
          expect(sourceKeys.add(row['key'] as String), isTrue);
          expect((row['english'] as String).trim(), isNotEmpty);
          if (row['turkish'] case final String translation) {
            expect(translation.trim(), isNotEmpty);
            expect(row['translationSource'], isNotNull);
            expect(
              studyKeys.add((
                source,
                row['level'] as String,
                normalizeText(row['english'] as String),
                row['pos'] as String,
                normalizeText(row['sense'] as String),
              )),
              isTrue,
            );
            counts.update(
              row['level'] as String,
              (value) => value + 1,
              ifAbsent: () => 1,
            );
          }
        }
      }
      expect(sourceKeys, hasLength(9907));
      expect(counts, {
        'A1': 1148,
        'A2': 1234,
        'B1': 2025,
        'B2': 2040,
        'C1': 648,
        'C2': 627,
      });
      final db = await AppDatabase.open(factory: factory, location: path);
      await BuiltInVocabulary.initialize(db);
      final repository = LearningRepository(db);
      final stats = await repository.statistics(now);
      expect(
        stats.map((level, value) => MapEntry(level, value.active)),
        counts,
      );
      final word = (await repository.words(selection: a1, limit: 1)).single;
      expect(word.personal, isFalse);
      await repository.saveCollection(const WordCollection(0, 'Gezi'));
      final group = (await repository.collections()).single.id;
      await repository.setMemberships(word.id, {group});
      await repository.recordReview(
        word.id,
        ReviewRating.again,
        StudyMode.quiz,
        now,
      );
      await repository.setExcluded({word.id}, true);
      await repository.deleteWord(word.id);
      await db.close();

      final reopened = await AppDatabase.open(factory: factory, location: path);
      addTearDown(reopened.close);
      await BuiltInVocabulary.initialize(reopened);
      // Reapplying the same data simulates a future seed revision with stable IDs.
      await reopened.delete('dataset_versions');
      await BuiltInVocabulary.initialize(reopened);
      final restored = LearningRepository(reopened);
      expect((await restored.words(selection: excluded)).single.id, word.id);
      expect((await restored.statistics(now))['A1']!.active, counts['A1']! - 1);
      expect(await restored.words(), isEmpty);
      expect(await restored.studyWords(due, 10, now), isEmpty);
      await restored.setExcluded({word.id}, false);
      final entry = (await restored.studyWords(due, 10, now)).single;
      expect(entry.collectionIds, {group});
      expect(entry.id, word.id);
      await restored.removeMembership(word.id, group);
      expect(
        (await restored.studyWords(due, 10, now)).single.collectionIds,
        isEmpty,
      );
      expect(await reopened.query('review_history'), hasLength(1));
    },
  );

  test(
    'kütüphane kapsamı, çoklu grup, kişisel seviye ve durum istatistikleri',
    () async {
      final db = await AppDatabase.open(
        factory: factory,
        location: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      await BuiltInVocabulary.initialize(db);
      final repository = LearningRepository(db);
      await repository.saveCollection(const WordCollection(0, 'Ev'));
      await repository.saveCollection(const WordCollection(0, 'Okul'));
      final groups = (await repository.collections())
          .map((group) => group.id)
          .toSet();
      await repository.saveWord(
        Word(
          id: 0,
          english: 'light',
          turkish: 'ışık',
          level: 'A1',
          collectionIds: groups,
        ),
      );
      await expectLater(
        repository.saveWord(
          const Word(id: 0, english: ' LIGHT ', turkish: ' IŞIK '),
        ),
        throwsFormatException,
      );
      await repository.saveWord(
        const Word(id: 0, english: 'light', turkish: 'hafif'),
      );
      final word = (await repository.words(query: 'IŞIK')).single;
      final builtIn = (await repository.words(selection: a1, limit: 1)).single;
      await repository.setMemberships(builtIn.id, groups);
      await repository.recordReview(
        word.id,
        ReviewRating.again,
        StudyMode.writing,
        now,
      );
      await repository.recordReview(
        builtIn.id,
        ReviewRating.again,
        StudyMode.flashcards,
        now,
      );

      expect(
        (await repository.studyWords(personal, 10, now)).first.id,
        word.id,
      );
      expect(
        (await repository.studyWords(
          a1,
          10,
          now,
        )).every((entry) => !entry.personal),
        isTrue,
      );
      expect((await repository.studyWords(a1, 50, now)).length, 51);
      expect(
        (await repository.studyWords(due, 10, now)).map((w) => w.id),
        [builtIn.id, word.id]..sort(),
      );
      for (final group in groups) {
        final members = WordSelection(
          WordScope.collection,
          collectionId: group,
        );
        expect(
          (await repository.studyWords(members, 10, now)).single.id,
          word.id,
        );
        final readyMembers = WordSelection(
          WordScope.collection,
          collectionId: group,
          builtInMembers: true,
        );
        expect(
          (await repository.studyWords(readyMembers, 10, now)).single.id,
          builtIn.id,
        );
      }
      final ungrouped = await repository.words(
        selection: const WordSelection(WordScope.ungrouped),
      );
      expect(ungrouped.single.turkish, 'hafif');
      expect(
        (await repository.studyWords(
          const WordSelection(WordScope.difficult),
          10,
          now,
        )).single.id,
        word.id,
      );
      await repository.setMastered(word.id, true);
      expect((await repository.words(selection: mastered)).single.id, word.id);
      final stats = (await repository.statistics(now))['personal']!;
      expect(
        (stats.active, stats.learned, stats.due, stats.progress),
        (1, 1, 0, 0.5),
      );
      await repository.setMastered(word.id, false);
      expect(
        (await repository.studyWords(personal, 10, now)).first.id,
        word.id,
      );
      await repository.deleteWord(word.id);
      expect(
        (await db.query(
          'review_history',
          where: 'word_id IS NULL',
        )).single['rating'],
        'again',
      );
    },
  );

  test(
    'dört puanın tarihleri ve unutulan kartın tekil kuyruk hareketi',
    () async {
      final db = await AppDatabase.open(
        factory: factory,
        location: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final repository = LearningRepository(db);
      final model = LearningViewModel(repository, clock: () => now);
      addTearDown(model.dispose);
      for (final (english, turkish) in [
        ('apple', 'elma'),
        ('ball', 'top'),
        ('cat', 'kedi'),
      ]) {
        await repository.saveWord(
          Word(id: 0, english: english, turkish: turkish),
        );
      }
      final words = await model.studyWords(personal, 10);
      final session = StudySession(StudyMode.flashcards, false, [
        ...words,
        words.first,
      ]);
      addTearDown(session.dispose);
      expect(session.length, 3);

      for (final (english, rating) in [
        ('apple', ReviewRating.again),
        ('ball', ReviewRating.easy),
        ('cat', ReviewRating.medium),
        ('apple', ReviewRating.hard),
      ]) {
        expect(session.word.english, english);
        session.reveal();
        await session.rate(rating, model);
        expect(session.length, 3);
        if (rating == ReviewRating.again) {
          expect(
            (await repository.studyWords(due, 10, now)).single.english,
            'apple',
          );
        }
      }
      expect(session.finished, isTrue);
      final history = await db.query('review_history', orderBy: 'id');
      expect(history.map((row) => row['rating']), [
        'again',
        'easy',
        'medium',
        'hard',
      ]);
      expect(
        history.map((row) => row['reviewed_at']),
        List.filled(4, now.millisecondsSinceEpoch),
      );
      expect(history.map((row) => row['next_review_at']), [
        for (final day in [0, 7, 3, 1])
          now.add(Duration(days: day)).millisecondsSinceEpoch,
      ]);
      expect(model.dailyActivity, 4);
      expect(await repository.studyWords(due, 10, now), isEmpty);
      expect(await repository.studyWords(personal, 10, now), isEmpty);
      final difficult = await repository.studyWords(
        const WordSelection(WordScope.difficult),
        10,
        now,
      );
      expect(difficult.single.english, 'apple');
    },
  );
}
