import 'dart:math';

import '../models/vocabulary.dart';

class QuizQuestion {
  QuizQuestion(
    this.word,
    List<String> options,
    this.correctIndex, {
    this.reverse = false,
  }) : options = List.unmodifiable(options);

  final Word word;
  final bool reverse;
  String get prompt => reverse ? word.turkish : word.english;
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

List<QuizQuestion> buildQuiz(
  List<Word> words, {
  int limit = 10,
  Random? random,
  bool reverse = false,
  int minimumOptions = 4,
}) {
  String promptFor(Word word) => reverse ? word.turkish : word.english;
  String answerFor(Word word) => reverse ? word.english : word.turkish;
  final normalizePrompt = reverse ? normalizeTurkish : normalizeText;
  final normalizeAnswer = reverse ? normalizeText : normalizeTurkish;
  final generator = random ?? Random();
  final shuffled = words.toList()..shuffle(generator);
  final meaningsByPrompt = <String, Set<String>>{};
  for (final word in shuffled) {
    meaningsByPrompt
        .putIfAbsent(normalizePrompt(promptFor(word)), () => {})
        .add(normalizeAnswer(answerFor(word)));
  }
  final usedPrompts = <String>{};
  final questions = <QuizQuestion>[];
  for (final word in shuffled) {
    if (questions.length >= limit) break;
    final prompt = normalizePrompt(promptFor(word));
    if (!usedPrompts.add(prompt)) continue;
    final usedMeanings = {...meaningsByPrompt[prompt]!};
    final distractors = <String>[];
    // Exclude repeated translations and alternate meanings (benzersiz seçenekler).
    final start = generator.nextInt(shuffled.length);
    for (var offset = 0; offset < shuffled.length; offset++) {
      final candidate = shuffled[(start + offset) % shuffled.length];
      if (usedMeanings.add(normalizeAnswer(answerFor(candidate)))) {
        distractors.add(answerFor(candidate));
        if (distractors.length == 3) break;
      }
    }
    if (distractors.length + 1 < minimumOptions) continue;
    final options = [answerFor(word), ...distractors]..shuffle(generator);
    questions.add(
      QuizQuestion(
        word,
        options,
        options.indexOf(answerFor(word)),
        reverse: reverse,
      ),
    );
  }
  return List.unmodifiable(questions);
}
