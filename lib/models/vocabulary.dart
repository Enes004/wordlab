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
  });

  final int id;
  final int categoryId;
  final String english;
  final String turkish;
  final String example;
  final Level level;
  final bool favorite;
  final DateTime? dueAt;

  Word withDueAt(DateTime due) => Word(
    id: id,
    categoryId: categoryId,
    english: english,
    turkish: turkish,
    example: example,
    level: level,
    favorite: favorite,
    dueAt: due,
  );

  bool isDue(DateTime now) => dueAt == null || !dueAt!.isAfter(now);
}

class WordDraft {
  const WordDraft(
    this.categoryId,
    this.english,
    this.turkish,
    this.example,
    this.level,
  );

  final int categoryId;
  final String english;
  final String turkish;
  final String example;
  final Level level;
}
