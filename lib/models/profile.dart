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
  });

  final int reviewsToday;
  final int totalReviews;
  final int quizAnswers;
  final int correctAnswers;
  double? get quizAccuracy =>
      quizAnswers == 0 ? null : correctAnswers / quizAnswers;
}
