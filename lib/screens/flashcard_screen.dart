import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../algorithms/spaced_repetition.dart';
import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/pronounce_button.dart';
import '../widgets/section_card.dart';
import '../widgets/status_panel.dart';

class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key, required this.deck});
  final List<Word> deck;

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  int _index = 0;
  bool _revealed = false;
  bool _rating = false;

  Future<void> _rate(Word word, ReviewRating rating) async {
    if (_rating) return;
    setState(() => _rating = true);
    final model = context.read<LearningViewModel>();
    final saved = await runUiAction(context, () => model.rate(word.id, rating));
    if (!mounted) return;
    setState(() {
      _rating = false;
      if (saved) {
        _index++;
        _revealed = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = widget.deck.length;
    final word = _index < total ? widget.deck[_index] : null;

    return PopScope(
      canPop: !_rating,
      child: Scaffold(
        appBar: AppBar(title: const Text('Flashcards')),
        body: SafeArea(
          child: word == null
              ? StatusPanel(
                  icon: total == 0
                      ? Icons.event_available
                      : Icons.check_circle_outline,
                  title: total == 0 ? 'No words due' : 'Session complete',
                  message: total == 0
                      ? 'Come back when a review is due or add a new word.'
                      : 'You rated $total ${total == 1 ? 'word' : 'words'} in this session.',
                  action: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      'Card ${_index + 1} of $total',
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: _index / total,
                      semanticsLabel: 'Cards rated',
                    ),
                    const SizedBox(height: 24),
                    SectionCard(
                      highlighted: true,
                      child: AnimatedSwitcher(
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.center,
                          children: [
                            for (final child in previous)
                              ExcludeSemantics(child: child),
                            ?current,
                          ],
                        ),
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 260),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: Tween(
                              begin: 0.97,
                              end: 1.0,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: Container(
                          key: ValueKey((word.id, _revealed)),
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 160),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                word.english,
                                style: text.headlineMedium,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 10),
                              if (_revealed) ...[
                                Text(
                                  word.turkish,
                                  style: text.titleLarge,
                                  textAlign: TextAlign.center,
                                ),
                                if (word.example.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    word.example,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                                if (word.fields['example_translation']
                                    case final String translation
                                    when translation.isNotEmpty)
                                  Text(
                                    translation,
                                    textAlign: TextAlign.center,
                                  ),
                              ] else
                                const Text(
                                  'Recall the Turkish meaning',
                                  textAlign: TextAlign.center,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    PronounceButton(
                      key: ValueKey(word.id),
                      english: word.english,
                    ),
                    const SizedBox(height: 12),
                    if (!_revealed)
                      FilledButton(
                        onPressed: () => setState(() => _revealed = true),
                        child: const Text('Reveal meaning'),
                      )
                    else ...[
                      Text(
                        'How well did you remember?',
                        style: text.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final rating in ReviewRating.values)
                            FilledButton.tonal(
                              onPressed: _rating
                                  ? null
                                  : () => _rate(word, rating),
                              child: Text(rating.label),
                            ),
                        ],
                      ),
                      if (_rating)
                        const LinearProgressIndicator(
                          semanticsLabel: 'Saving review',
                        ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
