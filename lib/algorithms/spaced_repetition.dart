enum ReviewRating {
  again('Hatırlamıyorum', 'Hemen', 0),
  easy('Kolay', '7 gün sonra', 7),
  medium('Orta', '3 gün sonra', 3),
  hard('Zor', '1 gün sonra', 1);

  const ReviewRating(this.label, this.description, this.days);
  final String label;
  final String description;
  final int days;
}

// Zaman bilgisi dışarıdan verilir; böylece birim testlerinde sabit tarih kullanılabilir.
DateTime scheduleReview(ReviewRating rating, DateTime now) =>
    now.add(Duration(days: rating.days));
