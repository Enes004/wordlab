import 'package:flutter/foundation.dart';

import '../algorithms/spaced_repetition.dart';
import '../models/vocabulary.dart';
import '../repositories/learning_repository.dart';

class LearningViewModel extends ChangeNotifier {
  LearningViewModel(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;
  final LearningRepository _repository;
  final DateTime Function() _clock;

  List<WordCollection> collections = const [];
  Map<String, LibraryStats> _statistics = const {};
  Appearance appearance = Appearance.system;
  int dailyActivity = 0;
  int _refreshVersion = 0;

  LibraryStats statsFor(String library) =>
      _statistics[library] ?? const LibraryStats();

  int get active =>
      _statistics.values.fold(0, (sum, stats) => sum + stats.active);
  int get learned =>
      _statistics.values.fold(0, (sum, stats) => sum + stats.learned);
  int get due => _statistics.values.fold(0, (sum, stats) => sum + stats.due);

  Future<List<Word>> browse(
    WordSelection selection,
    String query,
    int limit,
    int offset,
  ) => _repository.words(
    selection: selection,
    query: query,
    limit: limit,
    offset: offset,
    now: _clock(),
  );

  Future<List<Word>> studyWords(WordSelection selection, int newLimit) =>
      _repository.studyWords(selection, newLimit, _clock());

  Future<void> load() async {
    appearance = await _repository.appearance();
    await refresh();
  }

  Future<void> refresh() async {
    final version = ++_refreshVersion;
    final now = _clock();
    final updatedCollections = await _repository.collections();
    final statistics = await _repository.statistics(now);
    final activity = await _repository.dailyActivity(now);
    if (version != _refreshVersion) return;
    collections = List.unmodifiable(updatedCollections);
    _statistics = statistics;
    dailyActivity = activity;
    notifyListeners();
  }

  Future<void> saveWord(Word word) => _change(_repository.saveWord(word));
  Future<void> deleteWord(int id) => _change(_repository.deleteWord(id));
  Future<void> saveCollection(WordCollection collection) =>
      _change(_repository.saveCollection(collection));
  Future<void> deleteCollection(int id) =>
      _change(_repository.deleteCollection(id));
  Future<void> setMemberships(int id, Set<int> groups) =>
      _change(_repository.setMemberships(id, groups));
  Future<void> removeMembership(int id, int group) =>
      _change(_repository.removeMembership(id, group));
  Future<void> setMastered(int id, bool value) =>
      _change(_repository.setMastered(id, value));
  Future<void> setExcluded(Set<int> ids, bool value) =>
      _change(_repository.setExcluded(ids, value));

  Future<void> _change(Future<void> operation) async {
    await operation;
    await refresh();
  }

  Future<void> setAppearance(Appearance value) async {
    await _repository.saveAppearance(value);
    appearance = value;
    notifyListeners();
  }

  Future<void> review(Word word, ReviewRating rating, StudyMode mode) =>
      _change(_repository.recordReview(word.id, rating, mode, _clock()));
}
