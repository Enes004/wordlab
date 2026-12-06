import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/status_panel.dart';
import 'word_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  int _category = 0;
  Level? _level;
  bool _favorites = false;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final words = model.filterWords(
      query: _query,
      categoryId: _category == 0 ? null : _category,
      level: _level,
      favoritesOnly: _favorites,
    );

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    labelText: 'Search English or Turkish',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DropdownButton<int>(
                      value: _category,
                      onChanged: (value) =>
                          setState(() => _category = value ?? 0),
                      items: [
                        const DropdownMenuItem(
                          value: 0,
                          child: Text('All categories'),
                        ),
                        for (final category in model.categories)
                          DropdownMenuItem(
                            value: category.id,
                            child: Text(category.name),
                          ),
                      ],
                    ),
                    DropdownButton<Level>(
                      value: _level,
                      hint: const Text('All levels'),
                      onChanged: (value) => setState(() => _level = value),
                      items: [
                        const DropdownMenuItem<Level>(
                          child: Text('All levels'),
                        ),
                        for (final level in Level.values)
                          DropdownMenuItem(
                            value: level,
                            child: Text(level.label),
                          ),
                      ],
                    ),
                    FilterChip(
                      label: const Text('Favorites'),
                      avatar: const Icon(Icons.star_outline, size: 18),
                      selected: _favorites,
                      onSelected: (selected) =>
                          setState(() => _favorites = selected),
                    ),
                  ],
                ),
                Text('${words.length} ${words.length == 1 ? 'word' : 'words'}'),
              ],
            ),
          ),
        ),
        if (words.isEmpty)
          SliverToBoxAdapter(
            child: StatusPanel(
              icon: Icons.search_off,
              title: model.words.isEmpty
                  ? 'Your library is empty'
                  : 'No matching words',
              message: model.words.isEmpty
                  ? 'Tap Add word to start your library.'
                  : 'Try a different search or change the filters.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
            sliver: SliverList.builder(
              itemCount: words.length,
              itemBuilder: (context, index) {
                final word = words[index];
                return Card(
                  key: ValueKey(word.id),
                  child: ListTile(
                    title: Text(word.english),
                    subtitle: Text('${word.turkish} · ${word.level.label}'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => WordDetailScreen(id: word.id),
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: word.favorite
                          ? 'Remove favorite'
                          : 'Add favorite',
                      icon: Icon(
                        word.favorite ? Icons.star : Icons.star_border,
                      ),
                      onPressed: model.saving
                          ? null
                          : () => runUiAction(
                              context,
                              () => model.toggleFavorite(word),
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
}
