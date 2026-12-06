import 'package:sqflite/sqflite.dart';

import '../models/profile.dart';
import '../models/vocabulary.dart';

class LearningRepository {
  LearningRepository(this._db);
  final Database _db;

  Future<List<Category>> categories() async => [
    for (final row in await _db.query('categories', orderBy: 'id'))
      Category(row['id'] as int, row['name'] as String),
  ];

  Future<List<Word>> words() async => [
    for (final row in await _db.rawQuery('''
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

  Future<void> saveWord(WordDraft word, {int? id}) async {
    final values = {
      'category_id': word.categoryId,
      'english': word.english.trim(),
      'turkish': word.turkish.trim(),
      'example': word.example.trim(),
      'level': word.level.name,
    };
    if (id == null) {
      await _db.insert('words', values);
    } else {
      await _db.update('words', values, where: 'id = ?', whereArgs: [id]);
    }
  }

  Future<void> deleteWord(int id) async {
    await _db.delete('words', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setFavorite(int id, bool favorite) async {
    await _db.update(
      'words',
      {'favorite': favorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Profile> profile() async {
    final row = (await _db.query('profile', where: 'id = 1')).single;
    return Profile(
      name: row['name'] as String,
      dailyGoal: row['daily_goal'] as int,
      appearance: Appearance.values.byName(row['appearance'] as String),
    );
  }

  Future<void> saveProfile(Profile profile) async {
    await _db.update('profile', {
      'name': profile.name.trim(),
      'daily_goal': profile.dailyGoal,
      'appearance': profile.appearance.name,
    }, where: 'id = 1');
  }

  Future<LearningStats> statistics(DateTime day) async {
    final local = day.toLocal();
    final start = DateTime(local.year, local.month, local.day);
    final end = DateTime(local.year, local.month, local.day + 1);
    // Build local day boundaries before comparing timestamps (yerel gün sınırı).
    final row = (await _db.rawQuery(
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
