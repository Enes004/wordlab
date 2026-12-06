import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../models/profile.dart';
import '../models/vocabulary.dart';
import '../repositories/learning_repository.dart';

class LearningViewModel extends ChangeNotifier {
  LearningViewModel(this._repository);
  final LearningRepository _repository;

  late Profile _profile;
  late LearningStats _stats;
  List<Category> _categories = const [];
  List<Word> _words = const [];
  DateTime? _statsDay;
  bool _saving = false;

  Profile get profile => _profile;
  LearningStats get stats => _stats;
  List<Category> get categories => _categories;
  List<Word> get words => _words;
  bool get saving => _saving;
  List<Word> get dueWords {
    final now = DateTime.now();
    return _words.where((word) => word.isDue(now)).toList();
  }

  Word? wordById(int id) => _words.where((word) => word.id == id).firstOrNull;

  String categoryName(int id) =>
      _categories.firstWhere((category) => category.id == id).name;

  Future<void> load() async {
    _categories = List.unmodifiable(await _repository.categories());
    _profile = await _repository.profile();
    await _readLearningData();
  }

  Future<void> _readLearningData() async {
    final now = DateTime.now();
    _words = List.unmodifiable(await _repository.words());
    _stats = await _repository.statistics(now);
    _statsDay = DateTime(now.year, now.month, now.day);
  }

  Future<void> refreshDay() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_saving || today == _statsDay) return;
    final stats = await _repository.statistics(now);
    if (_saving || _statsDay == today) return;
    _stats = stats;
    _statsDay = today;
    notifyListeners();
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
      _change(() => _repository.saveWord(word, id: id));

  Future<void> deleteWord(int id) => _change(() => _repository.deleteWord(id));

  Future<void> toggleFavorite(Word word) =>
      _change(() => _repository.setFavorite(word.id, !word.favorite));

  Future<void> saveProfile(Profile profile) => _change(() async {
    await _repository.saveProfile(profile);
    _profile = await _repository.profile();
  }, reload: false);

  Future<void> _change(
    Future<void> Function() action, {
    bool reload = true,
  }) async {
    if (_saving) throw StateError('Another change is still being saved.');
    _saving = true;
    notifyListeners();
    try {
      await action();
      if (reload) await _readLearningData();
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
