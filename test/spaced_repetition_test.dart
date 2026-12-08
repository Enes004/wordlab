import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/algorithms/spaced_repetition.dart';

void main() {
  final now = DateTime.utc(2026, 12, 6, 19, 5);
  for (final (rating, days) in const [
    (ReviewRating.again, 0),
    (ReviewRating.easy, 7),
    (ReviewRating.medium, 3),
    (ReviewRating.hard, 1),
  ]) {
    test('${rating.name}: $days günlük sabit tekrar', () {
      expect(scheduleReview(rating, now), now.add(Duration(days: days)));
    });
  }
}
