import 'dart:math';

import '../models/vocabulary.dart';

class QuizQuestion {
  QuizQuestion(this.word, List<String> options, this.correctIndex)
    : options = List.unmodifiable(options);

  final Word word;
  final List<String> options;
  final int correctIndex;
}

class QuizAnswer {
  const QuizAnswer(this.question, this.selectedIndex);

  final QuizQuestion question;
  final int selectedIndex;

  bool get isCorrect => selectedIndex == question.correctIndex;
  String get selected => question.options[selectedIndex];
  String get correct => question.options[question.correctIndex];
}

class QuizResult {
  QuizResult(List<QuizAnswer> answers) : answers = List.unmodifiable(answers);
  final List<QuizAnswer> answers;
  int get total => answers.length;
  double get accuracy => total == 0 ? 0 : correct / total;
  int get correct => answers.where((answer) => answer.isCorrect).length;
}

String _normalized(String value) =>
    value.trim().replaceAll('İ', 'i').toLowerCase();

List<QuizQuestion> buildQuiz(
  List<Word> words, {
  int limit = 10,
  Random? random,
}) {
  final generator = random ?? Random();
  final shuffled = words.toList()..shuffle(generator);
  final meaningsByPrompt = <String, Set<String>>{};
  for (final word in shuffled) {
    meaningsByPrompt
        .putIfAbsent(_normalized(word.english), () => {})
        .add(_normalized(word.turkish));
  }
  final usedPrompts = <String>{};
  final questions = <QuizQuestion>[];
  for (final word in shuffled) {
    if (questions.length >= limit) break;
    final prompt = _normalized(word.english);
    if (!usedPrompts.add(prompt)) continue;
    final usedMeanings = {...meaningsByPrompt[prompt]!};
    final distractors = <String>[];
    // Exclude repeated translations and alternate meanings (benzersiz seçenekler).
    final start = generator.nextInt(shuffled.length);
    for (var offset = 0; offset < shuffled.length; offset++) {
      final candidate = shuffled[(start + offset) % shuffled.length];
      if (usedMeanings.add(_normalized(candidate.turkish))) {
        distractors.add(candidate.turkish);
        if (distractors.length == 3) break;
      }
    }
    if (distractors.length < 3) continue;
    final options = [word.turkish, ...distractors]..shuffle(generator);
    questions.add(QuizQuestion(word, options, options.indexOf(word.turkish)));
  }
  return List.unmodifiable(questions);
}
