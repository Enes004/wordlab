import 'package:flutter/foundation.dart';

import '../algorithms/quiz.dart';

class QuizViewModel extends ChangeNotifier {
  QuizViewModel(this.questions);

  final List<QuizQuestion> questions;
  final List<QuizAnswer> _answers = [];
  int _index = 0;
  int? _selected;

  int get questionNumber => _index + 1;
  int? get selected => _selected;
  bool get isLast => questionNumber == questions.length;
  QuizQuestion get question => questions[_index];

  void select(int index) {
    if (_selected != null || index < 0 || index >= question.options.length) {
      return;
    }
    _selected = index;
    _answers.add(QuizAnswer(question, index));
    notifyListeners();
  }

  void advance() {
    if (_selected == null || isLast) return;
    _index++;
    _selected = null;
    notifyListeners();
  }

  QuizResult finish() {
    if (_answers.length != questions.length || questions.isEmpty) {
      throw StateError('Answer every question before finishing.');
    }
    return QuizResult(_answers);
  }
}
