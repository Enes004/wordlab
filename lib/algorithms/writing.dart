import '../models/vocabulary.dart';

bool matchesAnswer(
  String input,
  Iterable<String> validAnswers, {
  bool turkish = false,
}) {
  String normalize(String text) {
    final trimmed = text.trim().replaceAll(RegExp(r'^[.!?,…]+|[.!?,…]+$'), '');
    return turkish ? normalizeTurkish(trimmed) : normalizeText(trimmed);
  }

  final normalized = normalize(input);
  return normalized.isNotEmpty &&
      validAnswers.any((answer) => normalize(answer) == normalized);
}
