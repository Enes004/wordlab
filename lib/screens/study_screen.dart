import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../algorithms/spaced_repetition.dart';
import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../viewmodels/study_session.dart';
import '../widgets/dialogs.dart';
import '../widgets/pronounce_button.dart';

class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  WordScope _scope = WordScope.personal;
  int? _collectionId;
  String _level = 'A1';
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

          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_reverse ? 'Türkçe → İngilizce' : 'İngilizce → Türkçe'),
            trailing: IconButton.filledTonal(
              tooltip: 'Yönü değiştir',
              icon: const Icon(Icons.swap_horiz_rounded),
              onPressed: _busy
                  ? null
                  : () => setState(() => _reverse = !_reverse),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.style_outlined),
            label: const Text('Kartlarla çalış'),
            onPressed:
                _busy || (_scope == WordScope.collection && groupId == null)
                ? null
                : () => _start(model, source),
          ),
        ],
      ),
    );
  }

  Future<void> _start(LearningViewModel model, WordSelection selection) async {
    setState(() => _busy = true);
    try {
      final words = await model.studyWords(selection, _newLimit);
      if (!mounted) return;
      if (words.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bu seçimde çalışılacak kelime yok.')),
        );
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => StudySession(_reverse, words),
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
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Kelime kartları'),
        ),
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
    return PopScope(
      canPop: !session.busy,
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(
            onPressed: session.busy ? null : () => Navigator.maybePop(context),
          ),
          title: const Text('Kelime kartları'),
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

              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              session.prompt,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                          if (!session.reverse)
                            PronounceButton(
                              key: ValueKey(word.id),
                              english: word.english,
                            ),
                        ],
                      ),
                      if (!session.reverse && !word.personal)
                        Text(
                          [
                            partOfSpeechLabel(word.partOfSpeech),
                            word.sense,
                          ].where((text) => text.isNotEmpty).join(' · '),
                        ),
                      const SizedBox(height: 24),
                      if (session.revealed) ...[
                        const Divider(height: 32),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                session.answer,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall,
                              ),
                            ),
                            if (session.reverse)
                              PronounceButton(
                                key: ValueKey(word.id),
                                english: word.english,
                              ),
                          ],
                        ),
                        if (word.example.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(word.example),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (!session.revealed)
                FilledButton(
                  onPressed: session.reveal,
                  child: const Text('Cevabı göster'),
                )
              else
                for (final rating in ReviewRating.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _ratingColor(context, rating),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: session.busy
                          ? null
                          : () => _act(() => session.rate(rating, model)),
                      child: Text('${rating.label} — ${rating.description}'),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Color _ratingColor(BuildContext context, ReviewRating rating) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (rating) {
      ReviewRating.again =>
        dark ? const Color(0xffb63549) : const Color(0xffac263b),
      ReviewRating.easy =>
        dark ? const Color(0xff127453) : const Color(0xff09694a),
      ReviewRating.medium =>
        dark ? const Color(0xff345fc4) : const Color(0xff254eb4),
      ReviewRating.hard =>
        dark ? const Color(0xff945900) : const Color(0xff854c00),
    };
  }
}
