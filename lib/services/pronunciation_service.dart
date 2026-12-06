import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

class PronunciationService {
  PronunciationService._();
  static final instance = PronunciationService._();
  final _tts = FlutterTts();
  bool _speaking = false;

  Future<void> speak(String text) async {
    if (_speaking) return;
    _speaking = true;
    try {
      await _speakWithLocalVoice(text);
    } finally {
      _speaking = false;
    }
  }

  Future<void> _speakWithLocalVoice(String text) async {
    final available = await _tts.getVoices.timeout(const Duration(seconds: 5));
    final voices = [
      if (available is List)
        for (final voice in available.whereType<Map>())
          if (voice['network_required'] == '0' &&
              !(voice['features'] as String? ?? '')
                  .split('\t')
                  .contains('notInstalled') &&
              voice['name'] is String &&
              voice['locale'] is String &&
              (voice['locale'] as String).split(RegExp('[-_]')).first == 'en')
            {
              'name': voice['name'] as String,
              'locale': voice['locale'] as String,
            },
    ];
    if (voices.isEmpty) throw StateError('No offline English voice found.');
    final voice = voices.firstWhere(
      (voice) => voice['locale'] == 'en-US',
      orElse: () => voices.first,
    );
    // Choose a voice that works without a network (çevrimdışı İngilizce ses).
    if (await _tts.setVoice(voice) != 1) throw StateError('Voice unavailable.');
    await _tts.setSpeechRate(0.45);
    await _tts.awaitSpeakCompletion(true);
    try {
      final result = await _tts
          .speak(text, focus: true)
          .timeout(const Duration(seconds: 12));
      if (result != 1) throw StateError('Unable to speak.');
    } on TimeoutException {
      await _tts.stop();
      rethrow;
    }
  }
}
