import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/status_panel.dart';

class WordFormScreen extends StatefulWidget {
  const WordFormScreen({super.key, this.word, this.initialCollection});
  final Word? word;
  final int? initialCollection;

  @override
  State<WordFormScreen> createState() => _WordFormScreenState();
}

class _WordFormScreenState extends State<WordFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _english = TextEditingController(text: widget.word?.english);
  late final _turkish = TextEditingController(text: widget.word?.turkish);
  late final _example = TextEditingController(text: widget.word?.example);
  late final _optional = {
    for (final key in wordFields.keys.where((key) => key != 'cefr'))
      key: TextEditingController(text: widget.word?.fields[key]),
  };
  late String _cefr = widget.word?.fields['cefr'] ?? '';
  Level? _difficulty;
  int? _category;
  late final _collections = {
    ...?widget.word?.collectionIds,
    if (widget.initialCollection case final int id) id,
  };

  @override
  void dispose() {
    for (final controller in [
      _english,
      _turkish,
      _example,
      ..._optional.values,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save(LearningViewModel model) async {
    if (!_form.currentState!.validate()) return;
    final level =
        _difficulty ??
        widget.word?.level ??
        switch (_cefr) {
          'B1' || 'B2' => Level.intermediate,
          'C1' || 'C2' => Level.advanced,
          _ => Level.beginner,
        };
    final word = WordDraft(
      _category ?? widget.word?.categoryId ?? model.categories.first.id,
      _english.text,
      _turkish.text,
      _example.text,
      level,
      fields: {
        'cefr': _cefr,
        for (final item in _optional.entries) item.key: item.value.text,
      },
      collectionIds: _collections,
    );
    final saved = await runUiAction(
      context,
      () => model.saveWord(word, id: widget.word?.id),
    );
    if (mounted && saved) Navigator.pop(context);
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Enter a value' : null;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    return PopScope(
      canPop: !model.saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.word == null ? 'Add vocabulary' : 'Edit vocabulary',
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _english,
                    validator: (value) {
                      final error = _required(value);
                      if (error != null) return error;
                      if (model.words.any(
                        (word) =>
                            word.id != widget.word?.id &&
                            normalizeText(word.english) ==
                                normalizeText(value!) &&
                            normalizeTurkish(word.turkish) ==
                                normalizeTurkish(_turkish.text),
                      )) {
                        return 'This word and meaning are already saved';
                      }
                      return null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'English word or phrase',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _turkish,
                    validator: _required,
                    decoration: const InputDecoration(
                      labelText: 'Turkish meaning',
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Optional details',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _example,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Example sentences',
                    ),
                  ),
                  for (final entry in _optional.entries) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: entry.value,
                      maxLines:
                          entry.key == 'example_translation' ||
                              entry.key == 'notes'
                          ? 2
                          : 1,
                      decoration: InputDecoration(
                        labelText: wordFields[entry.key],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: cefrLevels.contains(_cefr) ? _cefr : '',
                    decoration: const InputDecoration(labelText: 'CEFR'),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Unspecified'),
                      ),
                      for (final item in cefrLevels)
                        DropdownMenuItem(value: item, child: Text(item)),
                    ],
                    onChanged: (value) => _cefr = value ?? '',
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<Level>(
                    initialValue: widget.word?.level,
                    decoration: const InputDecoration(
                      labelText: 'Study difficulty',
                    ),
                    items: [
                      const DropdownMenuItem(child: Text('Default')),
                      for (final item in Level.values)
                        DropdownMenuItem(value: item, child: Text(item.label)),
                    ],
                    onChanged: (value) => _difficulty = value,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue:
                        widget.word?.categoryId ?? model.categories.first.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Topic'),
                    items: [
                      for (final category in model.categories)
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        ),
                    ],
                    onChanged: (value) => _category = value,
                  ),
                  if (model.collections.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Collections',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (final collection in model.collections)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(collection.name),
                        value: _collections.contains(collection.id),
                        onChanged: (value) => setState(() {
                          if (value == true) {
                            _collections.add(collection.id);
                          } else {
                            _collections.remove(collection.id);
                          }
                        }),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: model.saving ? null : () => _save(model),
            child: Text(model.saving ? 'Saving…' : 'Save word'),
          ),
        ),
      ),
    );
  }
}
