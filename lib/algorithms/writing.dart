import '../models/vocabulary.dart';

String _normalizeAnswer(String text) =>
    normalizeText(text.trim().replaceAll(RegExp(r'^[.!?,…]+|[.!?,…]+$'), ''));

bool matchesAnswer(String input, Iterable<String> validAnswers) {
  final normalized = _normalizeAnswer(input);
  return normalized.isNotEmpty &&
      validAnswers.any((answer) => _normalizeAnswer(answer) == normalized);
}
