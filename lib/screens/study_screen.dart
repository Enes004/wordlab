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

Future<void> openStudy(BuildContext context, WordSelection selection) =>
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Öğren')),
          body: StudyScreen(initial: selection),
        ),
      ),
    );

class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key, this.initial});
  final WordSelection? initial;

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  late WordScope _scope = widget.initial?.scope ?? WordScope.personal;
  late int? _collectionId = widget.initial?.collectionId;
  late String _level = widget.initial?.level ?? 'A1';
  String _difficultLevel = '';
  bool _builtInMembers = false;
  bool _reverse = false;
  bool _busy = false;
  int _newLimit = 10;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final groupId = model.collections.any((item) => item.id == _collectionId)
        ? _collectionId
        : null;
    final source = WordSelection(
      _scope,
      collectionId: groupId,
      level: _scope == WordScope.difficult
          ? (_difficultLevel.isEmpty ? null : _difficultLevel)
          : _level,
      builtInMembers: _builtInMembers,
    );
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<WordScope>(
            isExpanded: true,
            initialValue: _scope,
            decoration: const InputDecoration(labelText: 'Çalışma kaynağı'),
            items: const [
              DropdownMenuItem(
                value: WordScope.due,
                child: Text('Zamanı gelen tekrarlar'),
              ),
              DropdownMenuItem(
                value: WordScope.personal,
                child: Text('Tüm kişisel kelimelerim'),
              ),
              DropdownMenuItem(
                value: WordScope.collection,
                child: Text('Belirli bir kişisel grup'),
              ),
              DropdownMenuItem(
                value: WordScope.level,
                child: Text('Belirli bir CEFR seviyesi'),
              ),
              DropdownMenuItem(
                value: WordScope.difficult,
                child: Text('Zorlandığım kelimeler'),
              ),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() => _scope = value!),
          ),
          if (_scope == WordScope.due)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Kişisel kütüphane ve hazır kelime setleri birlikte çalışılır.',
              ),
            ),
          if (_scope == WordScope.collection) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: ValueKey(groupId),
              initialValue: groupId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kelime grubu'),
              hint: Text(
                model.collections.isEmpty ? 'Henüz grup yok' : 'Grup seç',
              ),
              items: [
                for (final group in model.collections)
                  DropdownMenuItem(value: group.id, child: Text(group.name)),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _collectionId = value),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<bool>(
              isExpanded: true,
              initialValue: _builtInMembers,
              decoration: const InputDecoration(
                labelText: 'Grupta çalışılacak kelimeler',
              ),
              items: const [
                DropdownMenuItem(
                  value: false,
                  child: Text('Kişisel kelimeler'),
                ),
                DropdownMenuItem(
                  value: true,
                  child: Text('Hazır setlerden eklenenler'),
                ),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _builtInMembers = value!),
            ),
          ],
          if (_scope == WordScope.level || _scope == WordScope.difficult) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey(_scope),
              initialValue: _scope == WordScope.level
                  ? _level
                  : _difficultLevel,
              decoration: InputDecoration(
                labelText: _scope == WordScope.level ? 'Seviye' : 'Kütüphane',
              ),
              items: [
                if (_scope == WordScope.difficult)
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Kişisel kütüphane'),
                  ),
                for (final level in cefrLevels)
                  DropdownMenuItem(value: level, child: Text(level)),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() {
                      if (_scope == WordScope.level) {
                        _level = value!;
                      } else {
                        _difficultLevel = value!;
                      }
                    }),
            ),
          ],
          if (_scope != WordScope.due && _scope != WordScope.difficult) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _newLimit,
              decoration: const InputDecoration(
                labelText: 'Yeni kelime sayısı',
              ),
              items: [
                for (final limit in [10, 20, 50])
                  DropdownMenuItem(value: limit, child: Text('$limit')),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _newLimit = value!),
            ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ters yönde çalış'),
            subtitle: Text(
              _reverse ? 'İngilizce → Türkçe' : 'Türkçe → İngilizce',
            ),
            value: _reverse,
            onChanged: _busy
                ? null
                : (value) => setState(() => _reverse = value),
          ),
          const SizedBox(height: 12),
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
              onTap:
                  _busy || (_scope == WordScope.collection && groupId == null)
                  ? null
                  : () => _start(model, mode, source),
            ),
        ],
      ),
    );
  }

  Future<void> _start(
    LearningViewModel model,
    StudyMode mode,
    WordSelection selection,
  ) async {
    setState(() => _busy = true);
    try {
      final words = await model.studyWords(selection, _newLimit);
      if (!mounted) return;
      final session = StudySession(mode, _reverse, words);
      if (session.length == 0) {
        session.dispose();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              words.isEmpty ? 'Bu seçimde çalışılacak kelime yok.' : 'Test için farklı soru ve cevapları olan en az iki kelime gerekiyor.',
            ),
          ),
        );
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => session,
            child: const _SessionScreen(),
          ),
        ),
      );
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
                  child: const Text('Geri dön'),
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
        appBar: AppBar(
          title: Text(_modeLabels[session.mode]!),
          actions: [
            TextButton(
              onPressed: session.busy ? null : () => Navigator.pop(context),
              child: const Text('Bitir'),
            ),
          ],
        ),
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
              if (session.reverse && !word.personal)
                Text(
                  [
                    partOfSpeechLabel(word.partOfSpeech),
                    word.sense,
                  ].where((text) => text.isNotEmpty).join(' · '),
                ),
              const SizedBox(height: 24),
              if (quiz != null)
                for (var i = 0; i < quiz.options.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton(
                      onPressed: session.revealed || session.busy
                          ? null
                          : () => session.selectOption(i),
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
                  StudyMode.writing => _writingInput(session),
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
                for (final rating in ReviewRating.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton.tonal(
                      onPressed: session.busy
                          ? null
                          : () => _act(() async {
                              await session.rate(rating, model);
                              if (mounted) _input.clear();
                            }),
                      child: Text('${rating.label} — ${rating.description}'),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _writingInput(StudySession session) {
    void check() {
      if (session.busy || _input.text.trim().isEmpty) return;
      FocusScope.of(context).unfocus();
      session.checkWriting(_input.text);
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
