import 'package:flutter/foundation.dart';

import '../algorithms/quiz.dart';
import '../algorithms/spaced_repetition.dart';
import '../algorithms/writing.dart';
import '../models/vocabulary.dart';
import 'learning_view_model.dart';

class StudySession extends ChangeNotifier {
  StudySession(this.mode, this.reverse, List<Word> words) {
    final now = DateTime.now();
    final ordered = [
      ...(words.where((word) => word.isDue(now)).toList()..shuffle()),
      ...(words.where((word) => !word.isDue(now)).toList()..shuffle()),
    ];
    final questions = mode == StudyMode.quiz
        ? buildQuiz(ordered, reverse: reverse)
        : <QuizQuestion>[];
    _items = mode == StudyMode.quiz
        ? [
            for (final question in questions)
              (word: question.word, quiz: question),
          ]
        : [for (final word in ordered) (word: word, quiz: null)];
    _words = words;
  }

  final StudyMode mode;
  final bool reverse;
  late final List<Word> _words;
  late final List<({Word word, QuizQuestion? quiz})> _items;

  int index = 0;
  bool revealed = false;
  bool busy = false;
  bool? correct;
  int? selectedOption;
  String? acceptedAnswer;

  int get length => _items.length;
  bool get finished => index >= length;
  Word get word => _items[index].word;
  QuizQuestion? get question => _items[index].quiz;
  String get prompt => reverse ? word.english : word.turkish;
  String get answer => reverse ? word.turkish : word.english;

  void reveal() {
    revealed = true;
    notifyListeners();
  }

  Future<void> checkWriting(String input, LearningViewModel model) async {
    final normalizePrompt = reverse ? normalizeText : normalizeTurkish;
    final alternatives = _words.where(
      (candidate) =>
          normalizePrompt(reverse ? candidate.english : candidate.turkish) ==
          normalizePrompt(prompt),
    );
    final matching = alternatives
        .where(
          (candidate) => matchesAnswer(input, [
            reverse ? candidate.turkish : candidate.english,
          ], turkish: reverse),
        )
        .firstOrNull;
    await _recordAnswer(matching ?? word, matching != null, model, () {
      if (matching != null) {
        acceptedAnswer = reverse ? matching.turkish : matching.english;
      }
    });
  }

  Future<void> selectOption(int option, LearningViewModel model) =>
      _recordAnswer(word, option == question!.correctIndex, model, () {
        selectedOption = option;
      });

  Future<void> _recordAnswer(
    Word target,
    bool result,
    LearningViewModel model,
    VoidCallback update,
  ) =>
      _save(target, result ? ReviewRating.easy : ReviewRating.again, model, () {
        correct = result;
        revealed = true;
        update();
      });

  Future<void> rate(ReviewRating rating, LearningViewModel model) =>
      _save(word, rating, model, next);

  Future<void> _save(
    Word target,
    ReviewRating rating,
    LearningViewModel model,
    VoidCallback update,
  ) async {
    busy = true;
    notifyListeners();
    try {
      await model.review(target, rating, mode);
      update();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void next() {
    index++;
    revealed = false;
    correct = null;
    selectedOption = null;
    acceptedAnswer = null;
    notifyListeners();
  }
}
