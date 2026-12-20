import 'package:flutter/foundation.dart';

import '../algorithms/spaced_repetition.dart';
import '../models/vocabulary.dart';
import 'learning_view_model.dart';

class StudySession extends ChangeNotifier {
  StudySession(this.reverse, List<Word> words)
    : _queue = {for (final word in words) word.id: word}.values.toList();
  final bool reverse;
  final List<Word> _queue;
  int index = 0;
  bool revealed = false;
  bool busy = false;
  int get length => _queue.length;
  bool get finished => index >= length;
  Word get word => _queue[index];
  String get prompt => !reverse ? word.english : word.turkish;
  String get answer => !reverse ? word.turkish : word.english;

  void reveal() {
    revealed = true;
    notifyListeners();
  }

  Future<void> rate(ReviewRating rating, LearningViewModel model) async {
    if (busy || finished || !revealed) return;
    busy = true;
    notifyListeners();
    try {
      final target = word;
      await model.review(target, rating);
      // Hatırlanmayan kelimeyi aynı oturumda bekleyen kartların en sonuna ekler.
      if (rating == ReviewRating.again) {
        _queue.add(_queue.removeAt(index));
      } else {
        index++;
      }
      revealed = false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
