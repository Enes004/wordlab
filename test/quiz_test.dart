import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/algorithms/quiz.dart';
import 'package:lexistep/algorithms/writing.dart';
import 'package:lexistep/models/vocabulary.dart';

void main() {
  const words = [
    Word(id: 1, english: 'glass', turkish: 'cam'),
    Word(id: 2, english: 'window', turkish: 'cam'),
    Word(id: 3, english: 'bread', turkish: 'ekmek'),
    Word(id: 4, english: 'water', turkish: 'su'),
  ];

  test('test varsayılan olarak Türkçe sorar ve geçerli ikinci cevabı çeldirici yapmaz', () {
    final quiz = buildQuiz(words, random: Random(42));
    expect(
      quiz.map((question) => question.prompt),
      unorderedEquals(['cam', 'ekmek', 'su']),
    );
    final question = quiz.firstWhere((question) => question.prompt == 'cam');
    expect(question.options.where({'glass', 'window'}.contains), hasLength(1));
    expect(question.options[question.correctIndex], question.word.english);
  });

  test('ters yön ve iki seçenekli küçük test çalışır', () {
    final quiz = buildQuiz([words.first, words.last], reverse: true);
    expect(quiz, hasLength(2));
    for (final question in quiz) {
      expect(question.prompt, question.word.english);
      expect(question.options, hasLength(2));
      expect(question.options[question.correctIndex], question.word.turkish);
    }
    expect(buildQuiz([words.first]), isEmpty);
    expect(buildQuiz([]), isEmpty);
  });

  test(
    'yazma kontrolü boşluğu, noktalama işaretlerini ve Türkçe harfleri işler',
    () {
      expect(matchesAnswer('  ICE  CREAM!', ['ice cream']), isTrue);
      expect(matchesAnswer('IŞIK!', ['ışık'], turkish: true), isTrue);
      expect(matchesAnswer('!', ['ice']), isFalse);
      expect(matchesAnswer('light', ['ice']), isFalse);
    },
  );
}
