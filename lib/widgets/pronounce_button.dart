import 'package:flutter/material.dart';

import '../services/pronunciation_service.dart';
import 'status_panel.dart';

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
    await runUiAction(
      context,
      () => PronunciationService.instance.speak(widget.english),
      failure: 'Pronunciation unavailable. Check that an offline English voice is installed.',
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : _speak,
      icon: const Icon(Icons.volume_up_outlined),
      label: Text(_busy ? 'Speaking…' : 'Pronounce'),
    );
  }
}
