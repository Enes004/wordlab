import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/status_panel.dart';

class WordFormScreen extends StatefulWidget {
  const WordFormScreen({super.key, this.word});
  final Word? word;

  @override
  State<WordFormScreen> createState() => _WordFormScreenState();
}

class _WordFormScreenState extends State<WordFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _english = TextEditingController(text: widget.word?.english);
  late final _turkish = TextEditingController(text: widget.word?.turkish);
  late final _example = TextEditingController(text: widget.word?.example);
  int? _category;
  late Level _level = widget.word?.level ?? Level.beginner;

  @override
  void dispose() {
    _english.dispose();
    _turkish.dispose();
    _example.dispose();
    super.dispose();
  }

  Future<void> _save(LearningViewModel model, int category) async {
    if (!_form.currentState!.validate()) return;
    final word = WordDraft(
      category,
      _english.text,
      _turkish.text,
      _example.text,
      _level,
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
    final category =
        _category ?? widget.word?.categoryId ?? model.categories.first.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.word == null ? 'Add vocabulary' : 'Edit vocabulary'),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _english,
                validator: _required,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'English word or phrase',
                ),
              ),
              TextFormField(
                controller: _turkish,
                validator: _required,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Turkish meaning'),
              ),
              TextFormField(
                controller: _example,
                validator: _required,
                maxLength: 300,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'English example sentence',
                ),
              ),
              DropdownButtonFormField<int>(
                initialValue: category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final item in model.categories)
                    DropdownMenuItem(value: item.id, child: Text(item.name)),
                ],
                onChanged: (value) => _category = value,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Level>(
                initialValue: _level,
                decoration: const InputDecoration(labelText: 'Level'),
                items: [
                  for (final level in Level.values)
                    DropdownMenuItem(value: level, child: Text(level.label)),
                ],
                onChanged: (value) => _level = value ?? _level,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: model.saving
                    ? null
                    : () => _save(model, _category ?? category),
                child: Text(model.saving ? 'Saving…' : 'Save word'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
