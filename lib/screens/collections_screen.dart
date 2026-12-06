import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/status_panel.dart';
import 'library_screen.dart';
import 'study_screen.dart';

const _icons = [
  Icons.folder_outlined,
  Icons.school_outlined,
  Icons.science_outlined,
  Icons.flight_takeoff,
  Icons.work_outline,
  Icons.auto_stories_outlined,
];
const _colors = [
  Colors.indigo,
  Colors.teal,
  Colors.deepOrange,
  Colors.purple,
  Colors.blue,
];

IconData collectionIcon(int value) => _icons[value.clamp(0, _icons.length - 1)];
Color collectionColor(int value) => _colors[value.clamp(0, _colors.length - 1)];

Future<bool> confirmDeletion(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ==
    true;

class CollectionsScreen extends StatelessWidget {
  const CollectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Collections')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
              onPressed: model.saving ? null : () => _edit(context),
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('New collection'),
            ),
            const SizedBox(height: 12),
            if (model.collections.isEmpty)
              const Text(
                'Create a collection to group words you want to study together.',
              ),
            for (final item in model.collections)
              CollectionTile(collection: item, management: true),
          ],
        ),
      ),
    );
  }

  static Future<void> _edit(
    BuildContext context, [
    WordCollection? collection,
  ]) => showDialog<void>(
    context: context,
    builder: (_) => _CollectionEditor(collection: collection),
  );
}

class CollectionTile extends StatelessWidget {
  const CollectionTile({
    super.key,
    required this.collection,
    this.management = false,
  });
  final WordCollection collection;
  final bool management;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final words = model.collectionWords(collection.id);
    final mastered = words.where((word) => word.mastered).length;
    final scheme = Theme.of(context).colorScheme;
    final color = collectionColor(collection.color);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Color.alphaBlend(
            color.withAlpha(50),
            scheme.surface,
          ),
          foregroundColor: scheme.onSurface,
          child: Icon(collectionIcon(collection.icon)),
        ),
        title: Text(collection.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (collection.description.isNotEmpty) Text(collection.description),
            Text('${words.length} words · $mastered mastered'),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: words.isEmpty ? 0 : mastered / words.length,
              semanticsLabel: 'Mastered vocabulary',
            ),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              appBar: AppBar(
                title: Text(collection.name),
                actions: [
                  IconButton(
                    tooltip: 'Study collection',
                    icon: const Icon(Icons.play_arrow),
                    onPressed: () => _study(context),
                  ),
                ],
              ),
              body: SafeArea(child: LibraryScreen(collectionId: collection.id)),
            ),
          ),
        ),
        trailing: management
            ? PopupMenuButton<String>(
                tooltip: 'Collection actions',
                enabled: !model.saving,
                onSelected: (action) async {
                  if (action == 'edit') {
                    await CollectionsScreen._edit(context, collection);
                  } else if (action == 'study') {
                    _study(context);
                  } else {
                    final confirmed = await confirmDeletion(
                      context,
                      'Delete collection?',
                      '“${collection.name}” will be removed. Its words and learning progress stay in your library.',
                    );
                    if (context.mounted && confirmed) {
                      await runUiAction(
                        context,
                        () => model.deleteCollection(collection.id),
                      );
                    }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'study',
                    child: Text('Study collection'),
                  ),
                  PopupMenuItem(value: 'edit', child: Text('Rename or edit')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete collection'),
                  ),
                ],
              )
            : const Icon(Icons.chevron_right),
      ),
    );
  }

  void _study(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text('Study ${collection.name}')),
        body: SafeArea(child: StudyScreen(collection: collection.id)),
      ),
    ),
  );
}

class _CollectionEditor extends StatefulWidget {
  const _CollectionEditor({this.collection});
  final WordCollection? collection;

  @override
  State<_CollectionEditor> createState() => _CollectionEditorState();
}

class _CollectionEditorState extends State<_CollectionEditor> {
  late final _name = TextEditingController(text: widget.collection?.name);
  late final _description = TextEditingController(
    text: widget.collection?.description,
  );
  late int _icon = (widget.collection?.icon ?? 0).clamp(0, _icons.length - 1);
  late int _color = (widget.collection?.color ?? 0).clamp(
    0,
    _colors.length - 1,
  );
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    return AlertDialog(
      title: Text(
        widget.collection == null ? 'New collection' : 'Edit collection',
      ),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            maxLength: 60,
            decoration: InputDecoration(labelText: 'Name', errorText: _error),
          ),
          TextField(
            controller: _description,
            maxLines: 2,
            maxLength: 220,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
          DropdownButtonFormField<int>(
            initialValue: _icon,
            decoration: const InputDecoration(labelText: 'Icon'),
            items: [
              for (final (index, label) in [
                'Folder',
                'School',
                'Lab',
                'Travel',
                'Work',
                'Books',
              ].indexed)
                DropdownMenuItem(
                  value: index,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_icons[index]),
                      const SizedBox(width: 8),
                      Text(label),
                    ],
                  ),
                ),
            ],
            onChanged: (value) => setState(() => _icon = value!),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: _color,
            decoration: const InputDecoration(labelText: 'Color'),
            items: [
              for (final (index, label) in [
                'Indigo',
                'Teal',
                'Orange',
                'Purple',
                'Blue',
              ].indexed)
                DropdownMenuItem(
                  value: index,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, color: _colors[index]),
                      const SizedBox(width: 8),
                      Text(label),
                    ],
                  ),
                ),
            ],
            onChanged: (value) => setState(() => _color = value!),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: model.saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: model.saving
              ? null
              : () async {
                  if (_name.text.trim().isEmpty ||
                      model.collections.any(
                        (item) =>
                            item.id != widget.collection?.id &&
                            normalizeText(item.name) ==
                                normalizeText(_name.text),
                      )) {
                    setState(() => _error = 'Enter a unique name');
                    return;
                  }
                  final saved = await runUiAction(
                    context,
                    () => model.saveCollection(
                      WordCollection(
                        widget.collection?.id ?? 0,
                        _name.text,
                        _description.text,
                        _icon,
                        _color,
                      ),
                    ),
                  );
                  if (context.mounted && saved) Navigator.pop(context);
                },
          child: const Text('Save collection'),
        ),
      ],
    );
  }
}
