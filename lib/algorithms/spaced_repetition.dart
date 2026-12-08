import 'dart:math';

enum ReviewRating {
  again('Tekrar'),
  hard('Zor'),
  easy('Kolay');

  const ReviewRating(this.label);
  final String label;
}

class ReviewSchedule {
  const ReviewSchedule(this.intervalDays, this.dueAt);
  final int intervalDays;
  final DateTime dueAt;
}

ReviewSchedule scheduleReview({
  required ReviewRating rating,
  required int previousDays,
  required DateTime now,
}) {
  // A missed word returns soon and resets its interval (unutulan kelime).
  if (rating == ReviewRating.again) {
    return ReviewSchedule(0, now.toUtc().add(const Duration(minutes: 10)));
  }
  final previous = previousDays.clamp(0, 365);
  final days = switch (rating) {
    ReviewRating.again => 0,
    ReviewRating.hard => min(365, max(previous + 1, (previous * 1.2).round())),
    ReviewRating.easy => min(365, max(3, previous * 2)),
  };
  return ReviewSchedule(days, now.toUtc().add(Duration(days: days)));
}
