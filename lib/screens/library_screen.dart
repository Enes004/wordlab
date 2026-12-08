import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/dialogs.dart';
import '../widgets/pronounce_button.dart';
import 'word_form_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
              children: [
                Text(
                  'Kelime defterim',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.search),
                  title: const Text('Tüm kelimeler ve arama'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openLibrary(context),
                ),
                const Divider(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Koleksiyonlar',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Koleksiyon oluştur',
                      onPressed: () => _editCollection(context),
                      icon: const Icon(Icons.create_new_folder_outlined),
                    ),
                  ],
                ),
                if (model.collections.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Henüz koleksiyon yok.'),
                  ),
                for (final collection in model.collections)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(collection.name),
                    subtitle: Text(
                      '${model.wordsIn(collection.id).length} kelime',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openLibrary(context, collection.id),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => openWordForm(context),
                icon: const Icon(Icons.add),
                label: const Text('Kelime Ekle'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openLibrary(BuildContext context, [int? collectionId]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LibraryScreen(collectionId: collectionId),
      ),
    );
  }
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.collectionId});
  final int? collectionId;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  bool _deleting = false;

  Future<void> _deleteCollection(WordCollection collection) async {
    if (!await confirmDeletion(
      context,
      'Koleksiyon silinsin mi?',
      '“${collection.name}” silinecek. Kelimeler defterinde kalacak.',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _deleting = true);
    try {
      await context.read<LearningViewModel>().deleteCollection(collection.id);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        showError(context, error);
        setState(() => _deleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final collection = model.collections
        .where((entry) => entry.id == widget.collectionId)
        .firstOrNull;
    final words = model
        .wordsIn(widget.collectionId)
        .where(
          (word) =>
              normalizeText(word.english).contains(normalizeText(_query)) ||
              normalizeTurkish(word.turkish).contains(normalizeTurkish(_query)),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(collection?.name ?? 'Tüm kelimeler'),
        actions: [
          if (collection != null) ...[
            IconButton(
              tooltip: 'Koleksiyonu yeniden adlandır',
              onPressed: _deleting
                  ? null
                  : () => _editCollection(context, collection),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Koleksiyonu sil',
              onPressed: _deleting ? null : () => _deleteCollection(collection),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  labelText: 'Kelime ara',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: words.isEmpty
                  ? Center(
                      child: Text(
                        _query.trim().isEmpty
                            ? 'Henüz kelime yok.'
                            : 'Aramana uygun kelime bulunamadı.',
                      ),
                    )
                  : ListView.separated(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 8,
                      ),
                      itemCount: words.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final word = words[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(word.english),
                          subtitle: Text(word.turkish),
                          trailing: PronounceButton(
                            key: ValueKey(word.id),
                            english: word.english,
                          ),
                          onTap: () => openWordForm(context, word: word),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _deleting
                      ? null
                      : () => openWordForm(
                          context,
                          collectionId: widget.collectionId,
                        ),
                  icon: const Icon(Icons.add),
                  label: const Text('Kelime Ekle'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _editCollection(
  BuildContext context, [
  WordCollection? collection,
]) => showDialog<void>(
  context: context,
  builder: (_) => _CollectionDialog(collection),
);

class _CollectionDialog extends StatefulWidget {
  const _CollectionDialog(this.collection);
  final WordCollection? collection;

  @override
  State<_CollectionDialog> createState() => _CollectionDialogState();
}

class _CollectionDialogState extends State<_CollectionDialog> {
  final _form = GlobalKey<FormState>();
  late String _name = widget.collection?.name ?? '';
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<LearningViewModel>().saveCollection(
        WordCollection(widget.collection?.id ?? 0, _name),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = errorMessage(error);
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(
        widget.collection == null
            ? 'Koleksiyon oluştur'
            : 'Koleksiyonu yeniden adlandır',
      ),
      content: Form(
        key: _form,
        child: TextFormField(
          autofocus: true,
          initialValue: _name,
          enabled: !_saving,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Koleksiyon adı',
            errorText: _error,
          ),
          validator: (value) =>
              value!.trim().isEmpty ? 'Bir koleksiyon adı girin.' : null,
          onChanged: (value) => _name = value,
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Kaydet'),
        ),
      ],
    ),
  );
}
