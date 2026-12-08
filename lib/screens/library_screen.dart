import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/dialogs.dart';
import '../widgets/pronounce_button.dart';
import 'study_screen.dart';
import 'word_form_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final title = Theme.of(context).textTheme.titleLarge;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.event_repeat),
              title: const Text('Bugünkü tekrarlar'),
              subtitle: Text('${model.due} kelimenin tekrar zamanı geldi'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  openStudy(context, const WordSelection(WordScope.due)),
            ),
          ),
          const SizedBox(height: 24),
          Text('Kişisel kütüphanem', style: title),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('Tüm kişisel kelimelerim'),
            onTap: () =>
                openLibrary(context, const WordSelection(WordScope.personal)),
          ),
          ListTile(
            leading: const Icon(Icons.folder_off_outlined),
            title: const Text('Gruplanmamış kelimeler'),
            onTap: () =>
                openLibrary(context, const WordSelection(WordScope.ungrouped)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text('Kendi oluşturduğum gruplar', style: title)),
              IconButton(
                tooltip: 'Grup oluştur',
                onPressed: () => _editCollection(context),
                icon: const Icon(Icons.create_new_folder_outlined),
              ),
            ],
          ),
          if (model.collections.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Henüz grup yok.'),
            ),
          for (final group in model.collections)
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(group.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openLibrary(
                context,
                WordSelection(WordScope.collection, collectionId: group.id),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => openWordForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Kelime Ekle'),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: Text('Hazır kelime setleri', style: title)),
              IconButton(
                tooltip: 'Kaynaklar ve lisanslar',
                icon: const Icon(Icons.info_outline),
                onPressed: () => _showSources(context),
              ),
            ],
          ),
          for (final level in cefrLevels)
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => openLibrary(
                  context,
                  WordSelection(WordScope.level, level: level),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: ProgressSummary(
                    label: level,
                    stats: model.statsFor(level),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showSources(BuildContext context) async {
    final notice = await rootBundle.loadString('assets/vocabulary/NOTICE.txt');
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kaynaklar ve lisanslar'),
        content: SingleChildScrollView(child: SelectableText(notice)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }
}

class ProgressSummary extends StatelessWidget {
  const ProgressSummary({super.key, required this.label, required this.stats});
  final String label;
  final LibraryStats stats;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$label · %${(stats.progress * 100).round()}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      Text(
        '${stats.active} etkin · ${stats.learned} öğrenildi · ${stats.due} tekrar zamanı geldi',
      ),
      const SizedBox(height: 6),
      LinearProgressIndicator(
        value: stats.progress,
        semanticsLabel: '$label öğrenme ilerlemesi',
      ),
    ],
  );
}

Future<void> openLibrary(BuildContext context, WordSelection selection) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LibraryScreen(selection: selection),
      ),
    );

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.selection});
  final WordSelection selection;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

enum _WordAction {
  edit,
  delete,
  memberships,
  remove,
  master,
  unmaster,
  exclude,
  restore,
}

class _LibraryScreenState extends State<LibraryScreen> {
  static const _pageSize = 60;
  late final LearningViewModel _model;
  final _words = <Word>[];
  final _selected = <int>{};
  String _query = '';
  Timer? _debounce;
  int _request = 0;
  bool _loading = true;
  bool _more = false;
  bool _selecting = false;
  bool _busy = false;
  Object? _error;

  WordSelection get _selection => widget.selection;
  bool get _isLevel => _selection.scope == WordScope.level;

  @override
  void initState() {
    super.initState();
    _model = context.read<LearningViewModel>();
    _model.addListener(_reload);
    _load(reset: true);
  }

  @override
  void dispose() {
    _model.removeListener(_reload);
    _debounce?.cancel();
    super.dispose();
  }

  void _reload() => _load(reset: true);

  Future<void> _load({required bool reset}) async {
    final request = ++_request;
    setState(() {
      _error = null;
      _loading = true;
      if (reset) {
        _words.clear();
        _more = false;
      }
    });
    try {
      final next = await _model.browse(
        _selection,
        _query,
        _pageSize + 1,
        _words.length,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _words.addAll(next.take(_pageSize));
        _more = next.length > _pageSize;
      });
    } catch (error) {
      if (mounted && request == _request) setState(() => _error = error);
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _perform(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await operation();
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _act(Word word, _WordAction action) async {
    switch (action) {
      case _WordAction.edit:
        await openWordForm(context, word: word);
      case _WordAction.delete:
        final confirmed = await confirmDeletion(
          context,
          'Kelime silinsin mi?',
          '“${word.english}” kalıcı olarak silinecek.',
        );
        if (confirmed && mounted) {
          await _perform(() => _model.deleteWord(word.id));
        }
      case _WordAction.memberships:
        final groups = await pickCollections(
          context,
          _model.collections,
          word.collectionIds,
        );
        if (groups != null && mounted) {
          await _perform(() => _model.setMemberships(word.id, groups));
        }
      case _WordAction.remove:
        await _perform(
          () => _model.removeMembership(word.id, _selection.collectionId!),
        );
      case _WordAction.master:
      case _WordAction.unmaster:
        await _perform(
          () => _model.setMastered(word.id, action == _WordAction.master),
        );
      case _WordAction.exclude:
      case _WordAction.restore:
        await _perform(
          () => _model.setExcluded({word.id}, action == _WordAction.exclude),
        );
    }
  }

  Future<void> _excludeSelected() => _perform(() async {
    await _model.setExcluded({..._selected}, true);
    if (!mounted) return;
    setState(() {
      _selected.clear();
      _selecting = false;
    });
  });

  void _toggle(int id) => setState(() {
    if (!_selected.add(id)) _selected.remove(id);
  });

  @override
  Widget build(BuildContext context) {
    final group = _model.collections
        .where((item) => item.id == _selection.collectionId)
        .firstOrNull;
    final title = switch (_selection.scope) {
      WordScope.personal => 'Tüm kişisel kelimelerim',
      WordScope.ungrouped => 'Gruplanmamış kelimeler',
      WordScope.collection => group?.name ?? 'Kelime grubu',
      WordScope.level => '${_selection.level} kelimeleri',
      WordScope.mastered => 'Öğrendiğim kelimeler',
      WordScope.excluded => 'Listeden kaldırılan kelimeler',
      _ => 'Kelimeler',
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(_selecting ? '${_selected.length} kelime seçildi' : title),
        actions: [
          if (_isLevel)
            IconButton(
              tooltip: _selecting ? 'Seçimi bitir' : 'Birden çok kelime seç',
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _selecting = !_selecting;
                      _selected.clear();
                    }),
              icon: Icon(_selecting ? Icons.close : Icons.checklist),
            ),
          if (_selection.scope == WordScope.personal ||
              _selection.scope == WordScope.ungrouped ||
              group != null)
            IconButton(
              tooltip: 'Kelime Ekle',
              onPressed: () => openWordForm(context, collectionId: group?.id),
              icon: const Icon(Icons.add),
            ),
          if (group != null) ...[
            IconButton(
              tooltip: 'Grubu yeniden adlandır',
              onPressed: _busy ? null : () => _editCollection(context, group),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Grubu sil',
              onPressed: _busy
                  ? null
                  : () async {
                      final confirmed = await confirmDeletion(
                        context,
                        'Grup silinsin mi?',
                        '“${group.name}” silinecek. Kelimeler kütüphanede kalacak.',
                      );
                      if (!confirmed || !context.mounted) return;
                      await _perform(() async {
                        await _model.deleteCollection(group.id);
                        if (context.mounted) Navigator.pop(context);
                      });
                    },
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'Kelime ara',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) {
                  _query = value;
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 200), _reload);
                },
              ),
            ),
            if (_loading)
              const LinearProgressIndicator(
                semanticsLabel: 'Kelimeler yükleniyor',
              ),
            Expanded(child: _buildWords()),
            if (_selecting)
              Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  onPressed: _busy || _selected.isEmpty
                      ? null
                      : _excludeSelected,
                  child: const Text('Öğrenme listesinden kaldır'),
                ),
              )
            else if (_isLevel || group != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: () => openStudy(context, _selection),
                  icon: const Icon(Icons.school_outlined),
                  label: const Text('Çalış'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWords() {
    if (_error != null) {
      return Center(
        child: TextButton(onPressed: _reload, child: const Text('Tekrar dene')),
      );
    }
    if (_words.isEmpty && !_loading) {
      return Center(
        child: Text(
          _query.trim().isEmpty ? 'Henüz kelime yok.' : 'Kelime bulunamadı.',
        ),
      );
    }
    return ListView.builder(
      itemCount: _words.length + (_more ? 1 : 0),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemBuilder: (context, index) {
        if (index == _words.length) {
          return TextButton(
            onPressed: _loading ? null : () => _load(reset: false),
            child: const Text('Daha fazla göster'),
          );
        }
        final word = _words[index];
        final details = [
          word.turkish,
          if (!word.personal) partOfSpeechLabel(word.partOfSpeech),
          if (word.personal && word.level != null) word.level!,
          if (_selection.scope == WordScope.collection && !word.personal)
            word.level!,
          if (word.mastered) 'Öğrenildi',
        ].where((text) => text.isNotEmpty).join(' · ');
        return ListTile(
          leading: _selecting
              ? Checkbox(
                  value: _selected.contains(word.id),
                  onChanged: _busy ? null : (_) => _toggle(word.id),
                  semanticLabel: word.english,
                )
              : null,
          title: Text(word.english),
          subtitle: Text(details),
          onTap: _selecting ? () => _toggle(word.id) : () => _showWord(word),
          trailing: _selecting
              ? null
              : Wrap(
                  children: [
                    PronounceButton(
                      key: ValueKey(word.id),
                      english: word.english,
                    ),
                    PopupMenuButton<_WordAction>(
                      tooltip: 'Kelime işlemleri',
                      enabled: !_busy,
                      onSelected: (action) => _act(word, action),
                      itemBuilder: (_) => [
                        if (word.personal) ...[
                          const PopupMenuItem(
                            value: _WordAction.edit,
                            child: Text('Kelimeyi düzenle'),
                          ),
                          const PopupMenuItem(
                            value: _WordAction.delete,
                            child: Text('Kelimeyi sil'),
                          ),
                        ],
                        const PopupMenuItem(
                          value: _WordAction.memberships,
                          child: Text('Kelime grupları'),
                        ),
                        if (_selection.collectionId != null)
                          const PopupMenuItem(
                            value: _WordAction.remove,
                            child: Text('Gruptan çıkar'),
                          ),
                        if (word.excluded)
                          const PopupMenuItem(
                            value: _WordAction.restore,
                            child: Text('Geri getir'),
                          )
                        else ...[
                          if (word.mastered)
                            const PopupMenuItem(
                              value: _WordAction.unmaster,
                              child: Text('Geri getir'),
                            )
                          else
                            const PopupMenuItem(
                              value: _WordAction.master,
                              child: Text('Öğrendim'),
                            ),
                          if (!word.personal)
                            const PopupMenuItem(
                              value: _WordAction.exclude,
                              child: Text('Öğrenme listesinden kaldır'),
                            ),
                        ],
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }

  Future<void> _showWord(Word word) async {
    if (word.personal) return openWordForm(context, word: word);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(word.english),
        content: Text(
          [
            word.turkish,
            partOfSpeechLabel(word.partOfSpeech),
            word.sense,
            '${word.level} · ${word.source == 'cefrj' ? 'CEFR-J' : 'Octanove'}',
          ].where((text) => text.isNotEmpty).join('\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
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
        widget.collection == null ? 'Grup oluştur' : 'Grupu yeniden adlandır',
      ),
      content: Form(
        key: _form,
        child: TextFormField(
          autofocus: true,
          initialValue: _name,
          enabled: !_saving,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: 'Grup adı', errorText: _error),
          validator: (value) =>
              value!.trim().isEmpty ? 'Bir grup adı girin.' : null,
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
