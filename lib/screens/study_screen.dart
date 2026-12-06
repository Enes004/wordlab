import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../algorithms/quiz.dart';
import '../algorithms/writing.dart';
import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/pronounce_button.dart';
import '../widgets/status_panel.dart';
import 'flashcard_screen.dart';
import 'quiz_screen.dart';

enum StudyMode {
  cards('Flashcards'),
  english('Quiz · English → Turkish'),
  turkish('Quiz · Turkish → English'),
  typing('Typing practice'),
  listening('Listening practice'),
  mistakes('Mistake review'),
  favorites('Favorites review'),
  spaced('Spaced repetition');

  const StudyMode(this.label);
  final String label;
}

class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key, this.collection});
  final int? collection;

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  late int? _collection = widget.collection;
  Level? _level;
  int _size = 10;
  StudyMode _mode = StudyMode.cards;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final collection = model.collections.any((item) => item.id == _collection)
        ? _collection
        : null;
    final now = DateTime.now();
    final words = model.words.where((word) {
      return (collection == null || word.collectionIds.contains(collection)) &&
          (_level == null || word.level == _level) &&
          switch (_mode) {
            StudyMode.mistakes => word.misses > 0,
            StudyMode.favorites => word.favorite,
            StudyMode.spaced => word.isDue(now),
            _ => true,
          };
    }).toList();
    if (_mode == StudyMode.spaced) {
      words.sort(
        (a, b) => (a.dueAt?.millisecondsSinceEpoch ?? 0x7fffffffffff).compareTo(
          b.dueAt?.millisecondsSinceEpoch ?? 0x7fffffffffff,
        ),
      );
    }
    final isQuiz = _mode == StudyMode.english || _mode == StudyMode.turkish;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Build a session',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField(
          initialValue: _mode,
          decoration: const InputDecoration(labelText: 'Practice mode'),
          isExpanded: true,
          items: [
            for (final mode in StudyMode.values)
              DropdownMenuItem(value: mode, child: Text(mode.label)),
          ],
          onChanged: (value) => setState(() => _mode = value!),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          key: ValueKey(collection),
          initialValue: collection,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Collection'),
          items: [
            const DropdownMenuItem(child: Text('All vocabulary')),
            for (final item in model.collections)
              DropdownMenuItem(value: item.id, child: Text(item.name)),
          ],
          onChanged: (value) => setState(() => _collection = value),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<Level>(
          initialValue: _level,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Difficulty'),
          items: [
            const DropdownMenuItem(child: Text('Any difficulty')),
            for (final level in Level.values)
              DropdownMenuItem(value: level, child: Text(level.label)),
          ],
          onChanged: (value) => setState(() => _level = value),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          initialValue: _size,
          decoration: const InputDecoration(labelText: 'Session size'),
          items: [
            for (final size in [5, 10, 20, 50])
              DropdownMenuItem(value: size, child: Text('$size words')),
          ],
          onChanged: (value) => setState(() => _size = value!),
        ),
        const SizedBox(height: 16),
        Text('${words.length} eligible words'),
        if (isQuiz)
          const Text('Multiple choice requires at least two valid choices.'),
        if (_mode == StudyMode.listening)
          const Text('Listening requires an installed offline English voice.'),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: words.isEmpty
              ? null
              : () {
                  final candidates = words.toList();
                  if (_mode != StudyMode.spaced) candidates.shuffle();
                  final deck = candidates.take(_size).toList();
                  final Widget screen = switch (_mode) {
                    StudyMode.english || StudyMode.turkish => QuizScreen(
                      questions: buildQuiz(
                        words,
                        limit: _size,
                        minimumOptions: 2,
                        reverse: _mode == StudyMode.turkish,
                      ),
                    ),
                    StudyMode.typing || StudyMode.listening => _WritingScreen(
                      deck: deck,
                      answers: words,
                      listening: _mode == StudyMode.listening,
                    ),
                    _ => FlashcardScreen(deck: deck),
                  };
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => screen),
                  );
                },
          icon: const Icon(Icons.play_arrow),
          label: const Text('Start practice'),
        ),
      ],
    );
  }
}

class _WritingScreen extends StatefulWidget {
  const _WritingScreen({
    required this.deck,
    required this.answers,
    required this.listening,
  });
  final List<Word> deck;
  final List<Word> answers;
  final bool listening;

  @override
  State<_WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends State<_WritingScreen> {
  final _input = TextEditingController();
  int _index = 0;
  int _correctCount = 0;
  bool? _correct;
  bool _saving = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _check(Word word, List<String> answers) async {
    if (_saving || _correct != null || _input.text.trim().isEmpty) return;
    final correct = matchesAnswer(_input.text, answers);
    setState(() => _saving = true);
    final model = context.read<LearningViewModel>();
    final saved = await runUiAction(
      context,
      () => model.practice(word.id, correct),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (saved) {
        _correct = correct;
        if (correct) _correctCount++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final finished = _index == widget.deck.length;
    final word = finished ? null : widget.deck[_index];
    final answers = word == null
        ? <String>[]
        : widget.listening
        ? [word.english]
        : {
            for (final candidate in widget.answers)
              if (normalizeTurkish(candidate.turkish) ==
                  normalizeTurkish(word.turkish))
                candidate.english,
          }.toList();
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.listening ? 'Listening practice' : 'Typing practice',
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (word == null) ...[
                Text('$_correctCount of ${widget.deck.length} correct'),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ] else ...[
                Text('Question ${_index + 1} of ${widget.deck.length}'),
                const SizedBox(height: 16),
                if (widget.listening)
                  PronounceButton(key: ValueKey(word.id), english: word.english)
                else
                  Text(
                    word.turkish,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: _input,
                  readOnly: _correct != null || _saving,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    labelText: 'Type the English word',
                  ),
                  onSubmitted: (_) => _check(word, answers),
                ),
                const SizedBox(height: 12),
                if (_correct != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _correct!
                          ? 'Correct!'
                          : 'Accepted: ${answers.join(', ')}',
                    ),
                  ),
                FilledButton(
                  onPressed: _saving
                      ? null
                      : _correct == null
                      ? () => _check(word, answers)
                      : () {
                          setState(() {
                            _index++;
                            _correct = null;
                            _input.clear();
                          });
                        },
                  child: Text(_correct == null ? 'Check answer' : 'Continue'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
