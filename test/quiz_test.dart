import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/algorithms/quiz.dart';
import 'package:lexistep/models/vocabulary.dart';
import 'package:lexistep/viewmodels/quiz_view_model.dart';

Word word(int id, String english, String turkish) => Word(
  id: id,
  categoryId: 1,
  english: english,
  turkish: turkish,
  example: 'A sentence.',
  level: Level.beginner,
  favorite: false,
);

void main() {
  final vocabulary = [
    word(1, 'glass', 'bardak'),
    word(2, 'glass', 'cam'),
    word(3, 'window', 'cam'),
    word(4, 'bread', 'ekmek'),
    word(5, 'water', 'su'),
    word(6, 'chair', 'sandalye'),
  ];

  test('generates unique prompts and four distinct meanings per question', () {
    final quiz = buildQuiz(vocabulary, random: Random(42));
    expect(quiz, hasLength(5));
    expect(quiz.map((item) => item.word.english).toSet(), hasLength(5));
    for (final question in quiz) {
      expect(question.options.toSet(), hasLength(4));
      expect(question.options[question.correctIndex], question.word.turkish);
      if (question.word.english == 'glass') {
        expect(
          question.options.where({'bardak', 'cam'}.contains),
          hasLength(1),
        );
      }
    }
  });

  test('honors limit and returns no questions with insufficient options', () {
    expect(buildQuiz(vocabulary, limit: 2, random: Random(1)), hasLength(2));
    expect(buildQuiz(vocabulary.take(3).toList()), isEmpty);
    expect(buildQuiz([]), isEmpty);
  });

  test('scores once per question and only finishes a completed quiz', () {
    final quiz = QuizViewModel(
      buildQuiz(vocabulary, limit: 2, random: Random(5)),
    );
    addTearDown(quiz.dispose);
    expect(quiz.finish, throwsStateError);
    quiz.advance();
    expect(quiz.questionNumber, 1);
    quiz.select(quiz.question.correctIndex);
    quiz.select((quiz.question.correctIndex + 1) % 4);
    quiz.advance();
    quiz.select((quiz.question.correctIndex + 1) % 4);
    final result = quiz.finish();
    expect(result.total, 2);
    expect(result.correct, 1);
    expect(result.answers.last.selected, isNot(result.answers.last.correct));
  });
}
