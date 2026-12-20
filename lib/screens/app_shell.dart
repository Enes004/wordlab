import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/vocabulary.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/dialogs.dart';
import 'library_screen.dart';
import 'study_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await context.read<LearningViewModel>().refresh();
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(const ['Kütüphane', 'Öğren', 'Gelişim'][_selected]),
      actions: [
        if (_selected == 0)
          IconButton(
            tooltip: 'Tema ayarları',
            onPressed: _chooseTheme,
            icon: const Icon(Icons.settings_outlined),
          ),
      ],
    ),
    body: IndexedStack(
      index: _selected,
      children: const [LibraryHome(), StudyScreen(), _ProgressScreen()],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _selected,
      onDestinationSelected: (index) {
        setState(() => _selected = index);
        if (index != 1) _refresh();
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.library_books_outlined),
          selectedIcon: Icon(Icons.library_books),
          label: 'Kütüphane',
        ),
        NavigationDestination(
          icon: Icon(Icons.school_outlined),
          selectedIcon: Icon(Icons.school),
          label: 'Öğren',
        ),
        NavigationDestination(
          icon: Icon(Icons.insights_outlined),
          selectedIcon: Icon(Icons.insights),
          label: 'Gelişim',
        ),
      ],
    ),
  );

  Future<void> _chooseTheme() async {
    final model = context.read<LearningViewModel>();
    final selected = await showModalBottomSheet<Appearance>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            for (final (value, label) in const [
              (Appearance.system, 'Sistem teması'),
              (Appearance.light, 'Açık tema'),
              (Appearance.dark, 'Koyu tema'),
            ])
              ListTile(
                title: Text(label),
                trailing: value == model.appearance
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.pop(context, value),
              ),
          ],
        ),
      ),
    );
    if (!mounted || selected == null) return;
    try {
      await model.setAppearance(selected);
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }
}

class _ProgressScreen extends StatelessWidget {
  const _ProgressScreen();

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        for (final (label, value) in [
          ('Toplam etkin kelime', model.active),
          ('Öğrenilen kelime', model.learned),
          ('Tekrar bekleyen kelime', model.due),
          ('Bugünkü çalışma etkinliği', model.dailyActivity),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            trailing: Text(
              '$value',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
        const Divider(),
        ListTile(
          title: const Text('Öğrendiğim kelimeler'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () =>
              openLibrary(context, const WordSelection(WordScope.mastered)),
        ),
        ListTile(
          title: const Text('Listeden kaldırılan kelimeler'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () =>
              openLibrary(context, const WordSelection(WordScope.excluded)),
        ),
        const Divider(),
        for (final (label, library) in [
          ('Kişisel kütüphane', 'personal'),
          for (final level in cefrLevels) (level, level),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ProgressSummary(
              label: label,
              stats: model.statsFor(library),
            ),
          ),
      ],
    );
  }
}
