import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/algorithms/quiz.dart';
import 'package:lexistep/algorithms/spaced_repetition.dart';
import 'package:lexistep/database/app_database.dart';
import 'package:lexistep/models/profile.dart';
import 'package:lexistep/models/vocabulary.dart';
import 'package:lexistep/repositories/learning_repository.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Directory directory;
  late String location;
  late Database database;
  late LearningRepository repository;

  Future<Database> open() => AppDatabase.open(
    factory: databaseFactoryFfiNoIsolate,
    location: location,
    loadSeed: () => File('assets/data/vocabulary.tsv').readAsString(),
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('lexistep_test');
    location = path.join(directory.path, 'test.db');
    database = await open();
    repository = LearningRepository(database);
  });

  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  test(
    'seed is unique, valid, and opening twice preserves edits and deletions',
    () async {
      final words = await repository.words();
      expect(words.length, greaterThanOrEqualTo(300));
      expect(
        words.map((word) => word.english).toSet(),
        hasLength(words.length),
      );
      expect(words.map((word) => word.categoryId).toSet(), {1, 2, 3});
      expect(words.map((word) => word.level).toSet(), Level.values.toSet());
      await repository.deleteWord(words.first.id);
      await repository.setFavorite(words.last.id, true);
      await database.close();
      database = await open();
      repository = LearningRepository(database);
      expect(await repository.words(), hasLength(words.length - 1));
      expect((await repository.words()).last.favorite, isTrue);
    },
  );

  test('creates, reads, updates, favorites and deletes a word', () async {
    await repository.saveWord(
      const WordDraft(1, ' zzz ', 'örnek', 'A test.', Level.beginner),
    );
    var word = (await repository.words()).last;
    expect(word.english, 'zzz');
    await repository.setFavorite(word.id, true);
    await repository.saveWord(
      const WordDraft(2, 'zzz', 'deneme', 'Another test.', Level.advanced),
      id: word.id,
    );
    word = (await repository.words()).last;
    expect(word.categoryId, 2);
    expect(word.level, Level.advanced);
    expect(word.turkish, 'deneme');
    expect(word.favorite, isTrue);
    await repository.deleteWord(word.id);
    expect(
      (await repository.words()).any((item) => item.id == word.id),
      isFalse,
    );
  });

  test('enforces relationships and persists profile settings', () async {
    await expectLater(
      repository.saveWord(
        const WordDraft(99, 'test', 'deneme', 'A test.', Level.beginner),
      ),
      throwsA(isA<DatabaseException>()),
    );
    await repository.saveProfile(
      const Profile(name: 'Ada', dailyGoal: 8, appearance: Appearance.dark),
    );
    final profile = await repository.profile();
    expect(profile.name, 'Ada');
    expect(profile.dailyGoal, 8);
    expect(profile.appearance, Appearance.dark);
  });
  test(
    'persists due dates, preserves history, and counts local day boundaries',
    () async {
      final word = (await repository.words()).first;
      final midnight = DateTime(2026, 12, 6);
      final yesterday = midnight.subtract(const Duration(milliseconds: 1));
      await repository.recordReview(word.id, ReviewRating.hard, yesterday);
      final review = await repository.recordReview(
        word.id,
        ReviewRating.easy,
        midnight,
      );
      expect(review.schedule.intervalDays, 3);
      expect(review.stats.reviewsToday, 1);
      expect(review.stats.totalReviews, 2);
      final scheduled = (await repository.words()).first;
      expect(scheduled.dueAt, review.schedule.dueAt);
      await repository.deleteWord(word.id);
      expect(await database.query('word_progress'), isEmpty);
      expect((await repository.statistics(midnight)).totalReviews, 2);
      expect(
        (await database.query('review_history'))
            .every((row) => row['word_id'] == null),
        isTrue,
      );
      await expectLater(
        repository.recordReview(word.id, ReviewRating.easy, midnight),
        throwsA(isA<DatabaseException>()),
      );
      expect((await repository.statistics(midnight)).totalReviews, 2);
    },
  );

  test('quiz accuracy aggregates actual correct answers and totals', () async {
    final words = await repository.words();
    final quiz = buildQuiz(words, limit: 2);
    final result = QuizResult([
      QuizAnswer(quiz[0], quiz[0].correctIndex),
      QuizAnswer(quiz[1], (quiz[1].correctIndex + 1) % 4),
    ]);
    final stats = await repository.recordQuiz(result, DateTime.now());
    expect(stats.quizAnswers, 2);
    expect(stats.correctAnswers, 1);
    expect(stats.totalReviews, 0);
  });
}
