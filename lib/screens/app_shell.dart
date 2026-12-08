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
      title: Text(const ['WordLab', 'Öğren', 'Gelişim'][_selected]),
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
      children: const [HomeScreen(), StudyScreen(), _ProgressScreen()],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _selected,
      onDestinationSelected: (index) {
        setState(() => _selected = index);
        if (index == 2) _refresh();
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Ana Sayfa',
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
          ('Toplam kelime', model.words.length),
          ('Öğrenilen kelime', model.learned),
          ('Tekrar bekleyen kelime', model.due),
          ('Bugün çalışılan soru', model.dailyActivity),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            trailing: Text(
              '$value',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
      ],
    );
  }
}
