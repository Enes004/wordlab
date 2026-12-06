import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/pronounce_button.dart';
import '../widgets/section_card.dart';
import '../widgets/status_panel.dart';
import 'word_form_screen.dart';

class WordDetailScreen extends StatelessWidget {
  const WordDetailScreen({super.key, required this.id});
  final int id;

  Future<void> _delete(
    BuildContext context,
    LearningViewModel model,
    String english,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete word?'),
        content: Text(
          'Remove “$english” and its review schedule from your library?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    final removed = await runUiAction(context, () => model.deleteWord(id));
    if (context.mounted && removed) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final word = model.wordById(id);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Word details'),
        actions: [
          if (word != null)
            IconButton(
              tooltip: word.favorite ? 'Remove favorite' : 'Add favorite',
              icon: Icon(word.favorite ? Icons.star : Icons.star_border),
              onPressed: model.saving
                  ? null
                  : () =>
                        runUiAction(context, () => model.toggleFavorite(word)),
            ),
        ],
      ),
      body: SafeArea(
        child: word == null
            ? const StatusPanel(
                icon: Icons.menu_book_outlined,
                title: 'Word unavailable',
                message: 'This word is no longer in the library.',
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  SectionCard(
                    highlighted: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${model.categoryName(word.categoryId)} · ${word.level.label}',
                        ),
                        const SizedBox(height: 12),
                        Text(word.english, style: text.headlineMedium),
                        const SizedBox(height: 4),
                        Text(word.turkish, style: text.titleLarge),
                        const SizedBox(height: 12),
                        PronounceButton(english: word.english),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (word.example.isNotEmpty)
                    ListTile(
                      title: const Text('Examples'),
                      subtitle: Text(word.example),
                    ),
                  for (final entry in wordFields.entries)
                    if (word.fields[entry.key]?.isNotEmpty == true)
                      ListTile(
                        title: Text(entry.value),
                        subtitle: Text(word.fields[entry.key]!),
                      ),
                  if (word.collectionIds.isNotEmpty)
                    ListTile(
                      title: const Text('Collections'),
                      subtitle: Text(
                        model.collections
                            .where(
                              (item) => word.collectionIds.contains(item.id),
                            )
                            .map((item) => item.name)
                            .join(', '),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: model.saving
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => WordFormScreen(word: word),
                                ),
                              ),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit word'),
                      ),
                      TextButton.icon(
                        onPressed: model.saving
                            ? null
                            : () => _delete(context, model, word.english),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete word'),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
