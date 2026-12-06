enum Level {
  beginner('Beginner'),
  intermediate('Intermediate'),
  advanced('Advanced');

  const Level(this.label);
  final String label;
}

class Category {
  const Category(this.id, this.name);
  final int id;
  final String name;
}

class Word {
  const Word({
    required this.id,
    required this.categoryId,
    required this.english,
    required this.turkish,
    required this.example,
    required this.level,
    required this.favorite,
    this.dueAt,
    this.intervalDays,
    this.builtIn = false,
    this.collectionIds = const {},
    this.fields = const {},
    this.misses = 0,
  });

  final int id;
  final int categoryId;
  final String english;
  final String turkish;
  final String example;
  final Level level;
  final bool favorite;
  final DateTime? dueAt;

  final int? intervalDays;
  final bool builtIn;
  final Set<int> collectionIds;
  final Map<String, String> fields;
  final int misses;
  bool get mastered => (intervalDays ?? 0) >= 21;

  bool isDue(DateTime now) => dueAt == null || !dueAt!.isAfter(now);
}

class WordDraft {
  const WordDraft(
    this.categoryId,
    this.english,
    this.turkish,
    this.example,
    this.level, {
    this.fields = const {},
    this.collectionIds,
  });

  final int categoryId;
  final String english;
  final String turkish;
  final String example;
  final Level level;
  final Map<String, String> fields;
  final Set<int>? collectionIds;
}

const wordFields = {
  'part_of_speech': 'Part of speech',
  'example_translation': 'Sentence translations',
  'cefr': 'CEFR',
  'synonyms': 'Synonyms',
  'antonyms': 'Antonyms',
  'notes': 'Personal notes',
};

const cefrLevels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

String normalizeText(String value) => value
    .replaceAll('İ', 'i')
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r'\s+'), ' ');

String normalizeTurkish(String value) =>
    normalizeText(value.replaceAll('I', 'ı'));

class WordCollection {
  const WordCollection(
    this.id,
    this.name,
    this.description,
    this.icon,
    this.color,
  );
  final int id;
  final String name;
  final String description;
  final int icon;
  final int color;
}
