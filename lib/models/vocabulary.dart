class Word {
  const Word({
    required this.id,
    required this.turkish,
    required this.english,
    this.example = '',
    this.collectionIds = const {},
    this.dueAt,
    this.intervalDays = 0,
  });

  final int id;
  final String turkish;
  final String english;
  final String example;
  final Set<int> collectionIds;
  final DateTime? dueAt;
  final int intervalDays;

  bool get mastered => intervalDays >= 21;
  bool isDue(DateTime now) => dueAt == null || !dueAt!.isAfter(now);
}

class WordCollection {
  const WordCollection(this.id, this.name);
  final int id;
  final String name;
}

enum Appearance { system, light, dark }

enum StudyMode { flashcards, writing, quiz }

String normalizeText(String value) => value
    .replaceAll('İ', 'i')
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r'\s+'), ' ');

String normalizeTurkish(String value) =>
    normalizeText(value.replaceAll('I', 'ı'));
