import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/dialogs.dart';

Future<void> openWordForm(
  BuildContext context, {
  Word? word,
  int? collectionId,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => WordFormScreen(word: word, collectionId: collectionId),
  ),
);

class WordFormScreen extends StatefulWidget {
  const WordFormScreen({super.key, this.word, this.collectionId});
  final Word? word;
  final int? collectionId;

  @override
  State<WordFormScreen> createState() => _WordFormScreenState();
}

class _WordFormScreenState extends State<WordFormScreen> {
  final _form = GlobalKey<FormState>();
  late String _turkish = widget.word?.turkish ?? '';
  late String _english = widget.word?.english ?? '';
  late String _example = widget.word?.example ?? '';
  late Set<int> _selected = {
    ...?widget.word?.collectionIds,
    if (widget.collectionId case final int id) id,
  };
  String? _level;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _level = widget.word?.level;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await _submit(
      (model) => model.saveWord(
        Word(
          id: widget.word?.id ?? 0,
          turkish: _turkish,
          english: _english,
          example: _example,
          level: _level,
          collectionIds: _selected,
        ),
      ),
    );
  }

  Future<void> _delete() async {
    if (!await confirmDeletion(
      context,
      'Kelime silinsin mi?',
      '“${widget.word!.english}” defterinden silinecek.',
    )) {
      return;
    }
    if (mounted) await _submit((model) => model.deleteWord(widget.word!.id));
  }

  Future<void> _submit(Future<void> Function(LearningViewModel) action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action(context.read<LearningViewModel>());
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        showError(context, error);
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _pickCollections(List<WordCollection> collections) async {
    final result = await pickCollections(context, collections, _selected);
    if (mounted && result != null) setState(() => _selected = result);
  }

  @override
  Widget build(BuildContext context) {
    final collections = context.watch<LearningViewModel>().collections;
    final selectedNames = [
      for (final collection in collections)
        if (_selected.contains(collection.id)) collection.name,
    ];
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.word == null ? 'Kelime Ekle' : 'Kelimeyi düzenle'),
          actions: [
            if (widget.word != null)
              IconButton(
                tooltip: 'Kelimeyi sil',
                onPressed: _busy ? null : _delete,
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                TextFormField(
                  initialValue: _turkish,
                  enabled: !_busy,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Türkçe'),
                  validator: (value) =>
                      value!.trim().isEmpty ? 'Türkçe anlamı girin.' : null,
                  onChanged: (value) => _turkish = value,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: _english,
                  enabled: !_busy,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'İngilizce'),
                  validator: (value) => value!.trim().isEmpty
                      ? 'İngilizce kelimeyi girin.'
                      : null,
                  onChanged: (value) => _english = value,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _level ?? '',
                  decoration: const InputDecoration(labelText: 'Seviye'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Belirsiz')),
                    for (final level in cefrLevels)
                      DropdownMenuItem(value: level, child: Text(level)),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) =>
                            setState(() => _level = value == '' ? null : value),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: _busy || collections.isEmpty
                      ? null
                      : () => _pickCollections(collections),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      selectedNames.isNotEmpty
                          ? 'Kelime grubu · ${selectedNames.join(', ')}'
                          : collections.isEmpty
                          ? 'Kelime grubu · Grup yok'
                          : 'Kelime grubu',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: _example,
                  enabled: !_busy,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Örnek cümle',
                    alignLabelWithHint: true,
                  ),
                  onChanged: (value) => _example = value,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: const Text('Kaydet'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<Set<int>?> pickCollections(
  BuildContext context,
  List<WordCollection> collections,
  Set<int> current,
) {
  final selected = {...current};
  return showDialog<Set<int>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: const Text('Kelime grubu'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (collections.isEmpty)
              const Text('Önce Ana Sayfa’dan bir grup oluştur.'),
            for (final collection in collections)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(collection.name),
                value: selected.contains(collection.id),
                onChanged: (checked) => update(() {
                  if (checked == true) {
                    selected.add(collection.id);
                  } else {
                    selected.remove(collection.id);
                  }
                }),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, selected),
            child: const Text('Tamam'),
          ),
        ],
      ),
    ),
  );
}
