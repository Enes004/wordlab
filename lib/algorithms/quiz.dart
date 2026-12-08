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
  String get prompt => reverse ? word.english : word.turkish;
  final List<String> options;
  final int correctIndex;
}

List<QuizQuestion> buildQuiz(
  List<Word> words, {
  int limit = 10,
  Random? random,
  bool reverse = false,
}) {
  String promptFor(Word word) => reverse ? word.english : word.turkish;
  String answerFor(Word word) => reverse ? word.turkish : word.english;
  final normalizePrompt = reverse ? normalizeText : normalizeTurkish;
  final normalizeAnswer = reverse ? normalizeTurkish : normalizeText;
  final generator = random ?? Random();
  final shuffled = words.toList()..shuffle(generator);
  final meaningsByPrompt = <String, Set<String>>{};
  for (final word in shuffled) {
    meaningsByPrompt
        .putIfAbsent(normalizePrompt(promptFor(word)), () => {})
        .add(normalizeAnswer(answerFor(word)));
  }
  final usedPrompts = <(String, String)>{};
  final questions = <QuizQuestion>[];
  for (final word in words) {
    if (questions.length >= limit) break;
    final prompt = normalizePrompt(promptFor(word));
    if (!usedPrompts.add((prompt, reverse ? word.sense : ''))) continue;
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
    if (distractors.isEmpty) continue;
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
