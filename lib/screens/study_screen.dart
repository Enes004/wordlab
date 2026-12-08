import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../algorithms/spaced_repetition.dart';
import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../viewmodels/study_session.dart';
import '../widgets/dialogs.dart';
import '../widgets/pronounce_button.dart';

const _modeLabels = {
  StudyMode.flashcards: 'Kelime kartları',
  StudyMode.writing: 'Yazma alıştırması',
  StudyMode.quiz: 'Çoktan seçmeli test',
};

class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  int? _collectionId;
  bool _reverse = false;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final collectionId =
        model.collections.any((entry) => entry.id == _collectionId)
        ? _collectionId
        : null;
    final words = model.wordsIn(collectionId);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (model.collections.isNotEmpty) ...[
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Çalışılacak kelimeler',
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: collectionId ?? 0,
                isExpanded: true,
                isDense: true,
                items: [
                  const DropdownMenuItem(
                    value: 0,
                    child: Text('Tüm kelimeler'),
                  ),
                  for (final collection in model.collections)
                    DropdownMenuItem(
                      value: collection.id,
                      child: Text(
                        collection.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _collectionId = value == 0 ? null : value),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Ters yönde çalış'),
          subtitle: Text(
            _reverse ? 'İngilizce → Türkçe' : 'Türkçe → İngilizce',
          ),
          value: _reverse,
          onChanged: (value) => setState(() => _reverse = value),
        ),
        const SizedBox(height: 16),
        if (words.isEmpty)
          Text(
            model.words.isEmpty
                ? 'Başlamak için Ana Sayfa’dan bir kelime ekle.'
                : 'Bu koleksiyona kelime ekleyerek çalışmaya başlayabilirsin.',
          ),
        for (final (mode, icon) in const [
          (StudyMode.flashcards, Icons.style_outlined),
          (StudyMode.writing, Icons.edit_outlined),
          (StudyMode.quiz, Icons.checklist_outlined),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon),
            title: Text(_modeLabels[mode]!),
            trailing: const Icon(Icons.chevron_right),
            enabled: words.isNotEmpty,
            onTap: words.isEmpty ? null : () => _start(context, mode, words),
          ),
      ],
    );
  }

  void _start(BuildContext context, StudyMode mode, List<Word> words) {
    final session = StudySession(mode, _reverse, words);
    if (session.length == 0) {
      session.dispose();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Test için farklı soru ve cevapları olan kelimeler ekle.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => session,
          child: const _SessionScreen(),
        ),
      ),
    );
  }
}

class _SessionScreen extends StatefulWidget {
  const _SessionScreen();

  @override
  State<_SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<_SessionScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _act(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<StudySession>();
    final model = context.read<LearningViewModel>();
    if (session.finished) {
      return Scaffold(
        appBar: AppBar(title: Text(_modeLabels[session.mode]!)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Çalışma tamamlandı',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Öğren’e dön'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final word = session.word;
    final quiz = session.question;
    return PopScope(
      canPop: !session.busy,
      child: Scaffold(
        appBar: AppBar(title: Text(_modeLabels[session.mode]!)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                '${session.index + 1} / ${session.length}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      session.prompt,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  if (session.reverse)
                    PronounceButton(
                      key: ValueKey(word.id),
                      english: word.english,
                    ),
                ],
              ),
              const SizedBox(height: 24),
              if (quiz != null)
                for (var i = 0; i < quiz.options.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton(
                      onPressed: session.revealed || session.busy
                          ? null
                          : () => _act(() => session.selectOption(i, model)),
                      child: Text(
                        session.selectedOption == i
                            ? '${quiz.options[i]} (seçimin)'
                            : quiz.options[i],
                      ),
                    ),
                  ),
              if (!session.revealed)
                switch (session.mode) {
                  StudyMode.flashcards => FilledButton(
                    onPressed: session.reveal,
                    child: const Text('Cevabı göster'),
                  ),
                  StudyMode.writing => _writingInput(session, model),
                  StudyMode.quiz => const SizedBox.shrink(),
                },
              if (session.revealed) ...[
                if (session.correct case final bool correct)
                  Text(
                    correct ? 'Doğru' : 'Doğru cevap',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        session.acceptedAnswer ?? session.answer,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    if (!session.reverse)
                      PronounceButton(
                        key: ValueKey((word.id, session.acceptedAnswer)),
                        english: session.acceptedAnswer ?? word.english,
                      ),
                  ],
                ),
                if (word.example.isNotEmpty &&
                    (session.acceptedAnswer == null ||
                        session.acceptedAnswer == session.answer))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(word.example),
                  ),
                const SizedBox(height: 24),
                if (session.mode == StudyMode.flashcards)
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      for (final rating in ReviewRating.values)
                        FilledButton.tonal(
                          onPressed: session.busy
                              ? null
                              : () => _act(() => session.rate(rating, model)),
                          child: Text(rating.label),
                        ),
                    ],
                  )
                else
                  FilledButton(
                    onPressed: session.busy
                        ? null
                        : () {
                            _input.clear();
                            session.next();
                          },
                    child: Text(
                      session.index + 1 == session.length ? 'Bitir' : 'Sonraki',
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _writingInput(StudySession session, LearningViewModel model) {
    void check() {
      if (session.busy || _input.text.trim().isEmpty) return;
      FocusScope.of(context).unfocus();
      _act(() => session.checkWriting(_input.text, model));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _input,
          enabled: !session.busy,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => check(),
          decoration: const InputDecoration(labelText: 'Cevabını yaz'),
        ),
        const SizedBox(height: 16),
        ValueListenableBuilder(
          valueListenable: _input,
          builder: (context, input, _) => FilledButton(
            onPressed: session.busy || input.text.trim().isEmpty ? null : check,
            child: const Text('Kontrol et'),
          ),
        ),
      ],
    );
  }
}
