import 'package:sqflite/sqflite.dart';

import '../algorithms/quiz.dart';
import '../algorithms/spaced_repetition.dart';
import '../models/profile.dart';
import '../models/vocabulary.dart';

class LearningRepository {
  LearningRepository(this._db);
  final Database _db;

  Future<List<Category>> categories() async => [
    for (final row in await _db.query('categories', orderBy: 'id'))
      Category(row['id'] as int, row['name'] as String),
  ];

  Future<List<Word>> words() => _words(_db);

  Future<List<Word>> _words(DatabaseExecutor db) async => [
    for (final row in await db.rawQuery('''
      SELECT words.*, word_progress.due_at
      FROM words LEFT JOIN word_progress ON words.id = word_progress.word_id
      ORDER BY english COLLATE NOCASE, words.id
    '''))
      Word(
        id: row['id'] as int,
        categoryId: row['category_id'] as int,
        english: row['english'] as String,
        turkish: row['turkish'] as String,
        example: row['example'] as String,
        level: Level.values.byName(row['level'] as String),
        favorite: row['favorite'] == 1,
        dueAt: switch (row['due_at']) {
          final int time => DateTime.fromMillisecondsSinceEpoch(
            time,
            isUtc: true,
          ),
          _ => null,
        },
      ),
  ];

  Future<List<Word>> saveWord(WordDraft word, {int? id}) =>
      _editWords((db) async {
        final values = {
          'category_id': word.categoryId,
          'english': word.english.trim(),
          'turkish': word.turkish.trim(),
          'example': word.example.trim(),
          'level': word.level.name,
        };
        if (id == null) {
          await db.insert('words', values);
        } else {
          await db.update('words', values, where: 'id = ?', whereArgs: [id]);
        }
      });

  Future<List<Word>> deleteWord(int id) =>
      _editWords((db) => db.delete('words', where: 'id = ?', whereArgs: [id]));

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
        return _statistics(transaction, now);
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
    return LearningStats(
      reviewsToday: row['today'] as int,
      totalReviews: row['reviews'] as int,
      quizAnswers: row['answers'] as int,
      correctAnswers: row['correct'] as int,
    );
  }
}
