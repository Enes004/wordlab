import 'package:flutter/foundation.dart';

import '../algorithms/spaced_repetition.dart';
import '../models/vocabulary.dart';
import '../repositories/learning_repository.dart';

class LearningViewModel extends ChangeNotifier {
  LearningViewModel(this._repository);
  final LearningRepository _repository;

  List<Word> words = const [];
  List<WordCollection> collections = const [];
  Appearance appearance = Appearance.system;
  int dailyActivity = 0;

  int get learned => words.where((word) => word.mastered).length;
  int get due => words.where((word) => word.isDue(DateTime.now())).length;

  List<Word> wordsIn(int? collectionId) => [
    for (final word in words)
      if (collectionId == null || word.collectionIds.contains(collectionId))
        word,
  ];

  Future<void> load() async {
    appearance = await _repository.appearance();
    await refresh();
  }

  Future<void> refresh() async {
    final updatedWords = await _repository.words();
    final updatedCollections = await _repository.collections();
    final updatedActivity = await _repository.dailyActivity(DateTime.now());
    words = List.unmodifiable(updatedWords);
    collections = List.unmodifiable(updatedCollections);
    dailyActivity = updatedActivity;
    notifyListeners();
  }

  Future<void> saveWord(Word word) async {
    await _repository.saveWord(word);
    await refresh();
  }

  Future<void> deleteWord(int id) async {
    await _repository.deleteWord(id);
    await refresh();
  }

  Future<void> saveCollection(WordCollection collection) async {
    await _repository.saveCollection(collection);
    await refresh();
  }

  Future<void> deleteCollection(int id) async {
    await _repository.deleteCollection(id);
    await refresh();
  }

  Future<void> setAppearance(Appearance value) async {
    await _repository.saveAppearance(value);
    appearance = value;
    notifyListeners();
  }

  Future<void> review(Word word, ReviewRating rating, StudyMode mode) async {
    await _repository.recordReview(word.id, rating, mode, DateTime.now());
    await refresh();
  }
}
