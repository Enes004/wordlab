enum Appearance { system, light, dark }

class Profile {
  const Profile({
    this.name = '',
    this.dailyGoal = 10,
    this.appearance = Appearance.system,
  });

  final String name;
  final int dailyGoal;
  final Appearance appearance;
}

class LearningStats {
  const LearningStats({
    required this.reviewsToday,
    required this.totalReviews,
    required this.quizAnswers,
    required this.correctAnswers,
    this.activity = const {},
    this.reviewsByDay = const {},
    this.streak = 0,
  });

  final int reviewsToday;
  final int totalReviews;
  final int quizAnswers;
  final int correctAnswers;
  final Map<DateTime, int> activity;
  final Map<DateTime, int> reviewsByDay;
  final int streak;
  double? get quizAccuracy =>
      quizAnswers == 0 ? null : correctAnswers / quizAnswers;
}
