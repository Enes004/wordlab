import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/algorithms/spaced_repetition.dart';

void main() {
  final now = DateTime.utc(2026, 12, 6, 19, 5);

  ReviewSchedule schedule(ReviewRating rating, int previousDays) =>
      scheduleReview(rating: rating, previousDays: previousDays, now: now);

  test('Again resets interval and returns after ten minutes', () {
    final result = schedule(ReviewRating.again, 28);
    expect(result.intervalDays, 0);
    expect(result.dueAt, DateTime.utc(2026, 12, 6, 19, 15));
  });

  test('Hard advances sooner than Easy', () {
    expect(
      schedule(ReviewRating.hard, 0).dueAt,
      DateTime.utc(2026, 12, 7, 19, 5),
    );
    expect(schedule(ReviewRating.easy, 0).intervalDays, 3);
    expect(schedule(ReviewRating.hard, 10).intervalDays, 12);
    expect(schedule(ReviewRating.easy, 10).intervalDays, 20);
  });

  test('both growing intervals stop at 365 days', () {
    expect(schedule(ReviewRating.hard, 365).intervalDays, 365);
    expect(schedule(ReviewRating.easy, 365).intervalDays, 365);
  });
}
