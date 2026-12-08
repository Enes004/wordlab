import 'package:flutter/foundation.dart';

import '../algorithms/quiz.dart';
import '../algorithms/spaced_repetition.dart';
import '../algorithms/writing.dart';
import '../models/vocabulary.dart';
import 'learning_view_model.dart';

class StudySession extends ChangeNotifier {
  StudySession(this.mode, this.reverse, List<Word> words) {
    _words = {for (final word in words) word.id: word}.values.toList();
    if (mode == StudyMode.quiz) {
      _questions = {
        for (final question in buildQuiz(
          _words,
          limit: _words.length,
          reverse: reverse,
        ))
          question.word.id: question,
      };
      _queue = _words.where((word) => _questions.containsKey(word.id)).toList();
    } else {
      _queue = _words.toList();
    }
  }

  final StudyMode mode;
  final bool reverse;
  late final List<Word> _words;
  late final List<Word> _queue;
  Map<int, QuizQuestion> _questions = const {};

  int index = 0;
  bool revealed = false;
  bool busy = false;
  bool? correct;
  int? selectedOption;
  String? acceptedAnswer;

  int get length => _queue.length;
  bool get finished => index >= length;
  Word get word => _queue[index];
  QuizQuestion? get question => _questions[word.id];
  String get prompt => reverse ? word.english : word.turkish;
  String get answer => reverse ? word.turkish : word.english;

  void reveal() {
    revealed = true;
    notifyListeners();
  }

  void checkWriting(String input) {
    final normalizePrompt = reverse ? normalizeText : normalizeTurkish;
    final matching = _words
        .where(
          (candidate) =>
              normalizePrompt(
                    reverse ? candidate.english : candidate.turkish,
                  ) ==
                  normalizePrompt(prompt) &&
              (!reverse ||
                  word.sense.isEmpty ||
                  candidate.sense == word.sense) &&
              matchesAnswer(input, [
                reverse ? candidate.turkish : candidate.english,
              ], turkish: reverse),
        )
        .firstOrNull;
    correct = matching != null;
    if (matching != null) {
      acceptedAnswer = reverse ? matching.turkish : matching.english;
    }
    reveal();
  }

  void selectOption(int option) {
    selectedOption = option;
    correct = option == question!.correctIndex;
    reveal();
  }

  Future<void> rate(ReviewRating rating, LearningViewModel model) async {
    if (busy || finished || !revealed) return;
    busy = true;
    notifyListeners();
    try {
      final target = word;
      await model.review(target, rating, mode);
      // Move forgotten words behind the remaining items (bekleyenlerin sonuna).
      if (rating == ReviewRating.again) {
        _queue.add(_queue.removeAt(index));
      } else {
        index++;
      }
      revealed = false;
      correct = null;
      selectedOption = null;
      acceptedAnswer = null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
