import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../algorithms/quiz.dart';
import '../algorithms/spaced_repetition.dart';
import '../models/profile.dart';
import '../models/vocabulary.dart';
import '../repositories/learning_repository.dart';
import '../services/vocabulary_transfer.dart';

class LearningViewModel extends ChangeNotifier {
  LearningViewModel(this._repository);
  final LearningRepository _repository;

  late Profile _profile;
  late LearningStats _stats;
  List<Category> _categories = const [];
  List<Word> _words = const [];
  List<WordCollection> _collections = const [];
  List<WordCollection> get collections => _collections;
  List<Word> collectionWords(int id) =>
      _words.where((word) => word.collectionIds.contains(id)).toList();
  DateTime? _statsDay;
  bool _saving = false;
  int _dueCount = 0;

  Profile get profile => _profile;
  LearningStats get stats => _stats;
  List<Category> get categories => _categories;
  List<Word> get words => _words;
  bool get saving => _saving;
  int get dueCount => _dueCount;
  int get favoriteCount => _words.where((word) => word.favorite).length;
  double get goalProgress =>
      (_stats.reviewsToday / _profile.dailyGoal).clamp(0.0, 1.0);

  List<Word> reviewDeck() {
    final now = DateTime.now();
    final due = _words.where((word) => word.isDue(now)).toList();
    // Put scheduled reviews ahead of new words (önce zamanı gelenler).
    due.sort((left, right) {
      final leftTime = left.dueAt;
      final rightTime = right.dueAt;
      if (leftTime == null && rightTime == null) {
        return left.id.compareTo(right.id);
      }
      if (leftTime == null) return 1;
      if (rightTime == null) return -1;
      final byTime = leftTime.compareTo(rightTime);
      return byTime == 0 ? left.id.compareTo(right.id) : byTime;
    });
    return due.take(10).toList(growable: false);
  }

  List<QuizQuestion> newQuiz() => buildQuiz(_words, minimumOptions: 2);

  Future<void> rate(int wordId, ReviewRating rating) => _change(() async {
    final now = DateTime.now();
    final result = await _repository.recordReview(wordId, rating, now);
    _words = List.unmodifiable(await _repository.words());
    _updateStats(result.stats, now);
  });

  Future<void> saveQuiz(QuizResult result) => _change(() async {
    final now = DateTime.now();
    final stats = await _repository.recordQuiz(result, now);
    _words = List.unmodifiable(await _repository.words());
    _updateStats(stats, now);
  });

  Word? wordById(int id) => _words.where((word) => word.id == id).firstOrNull;

  String categoryName(int id) =>
      _categories.firstWhere((category) => category.id == id).name;

  Future<void> load() async {
    _collections = List.unmodifiable(await _repository.collections());
    _categories = List.unmodifiable(await _repository.categories());
    _profile = await _repository.profile();
    final now = DateTime.now();
    _words = List.unmodifiable(await _repository.words());
    _updateStats(await _repository.statistics(now), now);
  }

  void _updateStats(LearningStats stats, DateTime now) {
    _stats = stats;
    _statsDay = DateTime(now.year, now.month, now.day);
    _dueCount = _words.where((word) => word.isDue(now)).length;
  }

  Future<void> refreshDay() async {
    if (_saving) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (today != _statsDay) {
      final stats = await _repository.statistics(now);
      if (_saving || _statsDay == today) return;
      _updateStats(stats, now);
      notifyListeners();
    } else {
      final dueCount = _words.where((word) => word.isDue(now)).length;
      if (_dueCount == dueCount) return;
      _dueCount = dueCount;
      notifyListeners();
    }
  }

  List<Word> filterWords({
    required String query,
    int? categoryId,
    Level? level,
    bool favoritesOnly = false,
  }) {
    final search = _searchText(query.trim());
    return _words.where((word) {
      return (categoryId == null || word.categoryId == categoryId) &&
          (level == null || word.level == level) &&
          (!favoritesOnly || word.favorite) &&
          (_searchText(word.english).contains(search) ||
              _searchText(word.turkish).contains(search));
    }).toList();
  }

  String _searchText(String value) =>
      value.replaceAll('İ', 'i').toLowerCase().replaceAll('ı', 'i');

  Future<void> saveWord(WordDraft word, {int? id}) =>
      _editWords(() => _repository.saveWord(word, id: id));

  Future<void> deleteWord(int id) =>
      _editWords(() => _repository.deleteWord(id));

  Future<void> deleteWords(Set<int> ids) =>
      _editWords(() => _repository.deleteWords(ids));

  Future<void> saveCollection(WordCollection collection) => _change(() async {
    await _repository.saveCollection(collection);
    await load();
  });

  Future<void> deleteCollection(int id) => _change(() async {
    await _repository.deleteCollection(id);
    await load();
  });

  Future<void> transfer(Set<int> ids, int target, {int? source}) =>
      _editWords(() => _repository.transfer(ids, target, source: source));

  Future<void> practice(int id, bool correct) => _change(() async {
    await _repository.recordPractice(id, correct, DateTime.now());
    await load();
  });

  Future<void> importWords(ImportPreview preview) => _change(() async {
    await _repository.importWords(preview);
    await load();
  });

  Future<String> exportVocabulary() => _repository.exportVocabulary();
  Future<String> backup() => _repository.backup();
  Future<void> restore(String source) => _change(() async {
    await _repository.restore(source);
    await load();
  });

  Future<void> toggleFavorite(Word word) =>
      _editWords(() => _repository.setFavorite(word.id, !word.favorite));

  Future<void> saveProfile(Profile profile) => _change(() async {
    _profile = await _repository.saveProfile(profile);
  });

  Future<void> _editWords(Future<List<Word>> Function() edit) =>
      _change(() async {
        _words = List.unmodifiable(await edit());
        final now = DateTime.now();
        _dueCount = _words.where((word) => word.isDue(now)).length;
      });

  Future<void> _change(Future<void> Function() action) async {
    if (_saving) throw StateError('Another change is still being saved.');
    _saving = true;
    notifyListeners();
    try {
      await action();
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
