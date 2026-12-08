class Word {
  const Word({
    required this.id,
    required this.turkish,
    required this.english,
    this.example = '',
    this.collectionIds = const {},
    this.dueAt,
    this.intervalDays = 0,
    this.level,
    this.source = 'personal',
    this.partOfSpeech = '',
    this.sense = '',
    this.mastered = false,
    this.excluded = false,
  });

  final int id;
  final String turkish;
  final String english;
  final String example;
  final Set<int> collectionIds;
  final DateTime? dueAt;
  final int intervalDays;

  final String? level;
  final String source;
  final String partOfSpeech;
  final String sense;
  final bool mastered;
  final bool excluded;

  bool get personal => source == 'personal';
  bool get active => !excluded && !mastered;
  bool isDue(DateTime now) => active && dueAt != null && !dueAt!.isAfter(now);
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

const cefrLevels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

enum WordScope {
  personal,
  ungrouped,
  collection,
  level,
  due,
  difficult,
  mastered,
  excluded,
}

class WordSelection {
  const WordSelection(
    this.scope, {
    this.collectionId,
    this.level,
    this.builtInMembers = false,
  });
  final WordScope scope;
  final int? collectionId;
  final bool builtInMembers;
  final String? level;
}

class LibraryStats {
  const LibraryStats({this.active = 0, this.learned = 0, this.due = 0});
  final int active;
  final int learned;
  final int due;

  double get progress =>
      active + learned == 0 ? 0 : learned / (active + learned);
}

String partOfSpeechLabel(String value) => switch (value) {
  'noun' => 'İsim',
  'adjective' => 'Sıfat',
  'adverb' => 'Zarf',
  'verb' || 'vern' => 'Fiil',
  'be-verb' || 'do-verb' || 'have-verb' || 'modal auxiliary' => 'Yardımcı fiil',
  'preposition' || 'infinitive-to' => 'Edat',
  'determiner' => 'Belirleyici',
  'pronoun' => 'Zamir',
  'conjunction' => 'Bağlaç',
  'number' => 'Sayı',
  'interjection' => 'Ünlem',
  _ => '',
};
