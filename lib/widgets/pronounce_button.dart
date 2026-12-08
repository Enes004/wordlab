import 'package:flutter/material.dart';

import '../services/pronunciation_service.dart';

class PronounceButton extends StatefulWidget {
  const PronounceButton({super.key, required this.english});
  final String english;

  @override
  State<PronounceButton> createState() => _PronounceButtonState();
}

class _PronounceButtonState extends State<PronounceButton> {
  bool _busy = false;

  Future<void> _speak() async {
    setState(() => _busy = true);
    try {
      await PronunciationService.instance.speak(widget.english);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Okunuş için cihazınıza çevrimdışı İngilizce ses yükleyin.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'İngilizce okunuşu dinle',
    onPressed: _busy ? null : _speak,
    icon: const Icon(Icons.volume_up_outlined),
  );
}
