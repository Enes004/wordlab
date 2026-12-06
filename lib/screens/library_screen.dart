import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/status_panel.dart';
import 'collections_screen.dart';
import 'transfer_screen.dart';
import 'word_detail_screen.dart';
import 'word_form_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.collectionId});
  final int? collectionId;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

enum _Origin { all, builtIn, personal }

enum _Sort { alphabetical, newest, difficult }

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  Level? _level;
  int? _category;
  String? _cefr;
  bool _favorites = false;
  _Origin _origin = _Origin.all;
  _Sort _sort = _Sort.alphabetical;
  bool _selecting = false;
  final _selected = <int>{};

  Future<void> _delete(LearningViewModel model, Set<int> ids) async {
    final confirmed = await confirmDeletion(
      context,
      'Delete ${ids.length} ${ids.length == 1 ? 'word' : 'words'}?',
      'The selected vocabulary and its review schedules will be removed from every collection.',
    );
    if (!mounted || !confirmed) return;
    final removed = await runUiAction(context, () => model.deleteWords(ids));
    if (mounted && removed) setState(() => _selected.removeAll(ids));
  }

  Future<void> _transfer(LearningViewModel model, Set<int> ids) async {
    final source = widget.collectionId;
    final targets = model.collections
        .where((item) => item.id != source)
        .toList();
    final target = await showDialog<({int id, bool move})>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Copy or move to collection'),
        children: [
          if (targets.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Create a destination collection in the Library.'),
            ),
          for (final item in targets)
            ListTile(
              title: Text(item.name),
              trailing: Wrap(
                children: [
                  IconButton(
                    tooltip: 'Copy to ${item.name}',
                    icon: const Icon(Icons.copy),
                    onPressed: () =>
                        Navigator.pop(context, (id: item.id, move: false)),
                  ),
                  if (source != null)
                    IconButton(
                      tooltip: 'Move to ${item.name}',
                      icon: const Icon(Icons.drive_file_move_outlined),
                      onPressed: () =>
                          Navigator.pop(context, (id: item.id, move: true)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    if (!mounted || target == null) return;
    final saved = await runUiAction(
      context,
      () => model.transfer(ids, target.id, source: target.move ? source : null),
    );
    if (mounted && saved) {
      setState(() {
        _selected.clear();
        _selecting = false;
      });
    }
  }

  void _edit(Word word) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => WordFormScreen(word: word)),
  );

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final words = model
        .filterWords(
          query: _query,
          categoryId: _category,
          level: _level,
          favoritesOnly: _favorites,
        )
        .where(
          (word) =>
              (widget.collectionId == null ||
                  word.collectionIds.contains(widget.collectionId)) &&
              (_cefr == null || word.fields['cefr'] == _cefr) &&
              (_origin == _Origin.all ||
                  word.builtIn == (_origin == _Origin.builtIn)),
        )
        .toList();
    switch (_sort) {
      case _Sort.alphabetical:
        words.sort(
          (a, b) =>
              normalizeText(a.english).compareTo(normalizeText(b.english)),
        );
      case _Sort.newest:
        words.sort((a, b) => b.id.compareTo(a.id));
      case _Sort.difficult:
        words.sort((a, b) => b.misses.compareTo(a.misses));
    }

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.collectionId == null)
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const CollectionsScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.folder_outlined),
                        label: const Text('Collections'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const TransferScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.swap_vert),
                        label: const Text('Import & backup'),
                      ),
                    ],
                  ),
                if (widget.collectionId != null)
                  FilledButton.tonalIcon(
                    onPressed: model.saving
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => WordFormScreen(
                                initialCollection: widget.collectionId,
                              ),
                            ),
                          ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add to collection'),
                  ),
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    labelText: 'Search English or Turkish',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DropdownButton<_Origin>(
                      value: _origin,
                      items: const [
                        DropdownMenuItem(
                          value: _Origin.all,
                          child: Text('All words'),
                        ),
                        DropdownMenuItem(
                          value: _Origin.builtIn,
                          child: Text('Built-in'),
                        ),
                        DropdownMenuItem(
                          value: _Origin.personal,
                          child: Text('Personal'),
                        ),
                      ],
                      onChanged: (value) => setState(() {
                        _category = null;
                        _origin = value!;
                      }),
                    ),
                    if (_origin == _Origin.builtIn)
                      DropdownButton<int>(
                        value: _category,
                        hint: const Text('All topics'),
                        items: [
                          const DropdownMenuItem(child: Text('All topics')),
                          for (final category in model.categories)
                            DropdownMenuItem(
                              value: category.id,
                              child: Text(category.name),
                            ),
                        ],
                        onChanged: (value) => setState(() => _category = value),
                      ),
                    DropdownButton<Level>(
                      value: _level,
                      hint: const Text('All difficulties'),
                      items: [
                        const DropdownMenuItem(child: Text('All difficulties')),
                        for (final level in Level.values)
                          DropdownMenuItem(
                            value: level,
                            child: Text(level.label),
                          ),
                      ],
                      onChanged: (value) => setState(() => _level = value),
                    ),
                    DropdownButton<String>(
                      value: _cefr,
                      hint: const Text('Any CEFR'),
                      items: [
                        const DropdownMenuItem(child: Text('Any CEFR')),
                        for (final level in cefrLevels)
                          DropdownMenuItem(value: level, child: Text(level)),
                      ],
                      onChanged: (value) => setState(() => _cefr = value),
                    ),
                    FilterChip(
                      label: const Text('Favorites'),
                      selected: _favorites,
                      onSelected: (value) => setState(() => _favorites = value),
                    ),
                    DropdownButton<_Sort>(
                      value: _sort,
                      items: const [
                        DropdownMenuItem(
                          value: _Sort.alphabetical,
                          child: Text('A–Z'),
                        ),
                        DropdownMenuItem(
                          value: _Sort.newest,
                          child: Text('Newest'),
                        ),
                        DropdownMenuItem(
                          value: _Sort.difficult,
                          child: Text('Most mistakes'),
                        ),
                      ],
                      onChanged: (value) => setState(() => _sort = value!),
                    ),
                  ],
                ),
                if (!_selecting)
                  Row(
                    children: [
                      Expanded(child: Text('${words.length} words')),
                      TextButton(
                        onPressed: words.isEmpty
                            ? null
                            : () => setState(() => _selecting = true),
                        child: const Text('Select words'),
                      ),
                    ],
                  )
                else
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('${_selected.length} selected'),
                      IconButton(
                        tooltip: 'Select all results',
                        icon: const Icon(Icons.select_all),
                        onPressed: () => setState(
                          () => _selected.addAll(words.map((word) => word.id)),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy or move selected',
                        icon: const Icon(Icons.drive_file_move_outlined),
                        onPressed: model.saving || _selected.isEmpty
                            ? null
                            : () => _transfer(model, {..._selected}),
                      ),
                      IconButton(
                        tooltip: 'Delete selected',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: model.saving || _selected.isEmpty
                            ? null
                            : () => _delete(model, {..._selected}),
                      ),
                      IconButton(
                        tooltip: 'Clear selection',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() {
                          _selected.clear();
                          _selecting = false;
                        }),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        if (words.isEmpty)
          const SliverToBoxAdapter(
            child: StatusPanel(
              icon: Icons.search_off,
              title: 'No matching words',
              message: 'Change the filters or add vocabulary.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
            sliver: SliverList.builder(
              itemCount: words.length,
              itemBuilder: (context, index) {
                final word = words[index];
                return Dismissible(
                  key: ValueKey(word.id),
                  direction: !_selecting && !model.saving
                      ? DismissDirection.horizontal
                      : DismissDirection.none,
                  background: const ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Edit'),
                  ),
                  secondaryBackground: const ListTile(
                    trailing: Icon(Icons.delete_outline),
                    title: Text('Delete', textAlign: TextAlign.end),
                  ),
                  confirmDismiss: (direction) async {
                    if (direction == DismissDirection.startToEnd) {
                      _edit(word);
                    } else {
                      await _delete(model, {word.id});
                    }
                    return false;
                  },
                  child: Card(
                    child: ListTile(
                      title: Text(word.english),
                      subtitle: Text(
                        '${word.turkish} · ${word.fields['cefr']?.isNotEmpty == true ? word.fields['cefr'] : word.level.label}',
                      ),
                      leading: !_selecting
                          ? null
                          : Checkbox(
                              value: _selected.contains(word.id),
                              onChanged: (_) => _toggle(word.id),
                            ),
                      onLongPress: () => _toggle(word.id),
                      onTap: _selecting
                          ? () => _toggle(word.id)
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => WordDetailScreen(id: word.id),
                              ),
                            ),
                      trailing: _selecting
                          ? null
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: word.favorite
                                      ? 'Remove favorite'
                                      : 'Add favorite',
                                  icon: Icon(
                                    word.favorite
                                        ? Icons.star
                                        : Icons.star_border,
                                  ),
                                  onPressed: model.saving
                                      ? null
                                      : () => runUiAction(
                                          context,
                                          () => model.toggleFavorite(word),
                                        ),
                                ),
                                PopupMenuButton<String>(
                                  tooltip: 'Word actions',
                                  enabled: !model.saving,
                                  onSelected: (action) {
                                    switch (action) {
                                      case 'edit':
                                        _edit(word);
                                      case 'transfer':
                                        _transfer(model, {word.id});
                                      case 'delete':
                                        _delete(model, {word.id});
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit word'),
                                    ),
                                    PopupMenuItem(
                                      value: 'transfer',
                                      child: Text('Copy or move'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete word'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  void _toggle(int id) => setState(() {
    _selecting = true;
    if (!_selected.remove(id)) _selected.add(id);
  });
}
