import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/learning_view_model.dart';
import '../widgets/status_panel.dart';
import 'dashboard_screen.dart';
import 'library_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';
import 'word_form_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selected = 0;
  late final AppLifecycleListener _lifecycle;
  late final Timer _calendarTimer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshDay);
    _calendarTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _refreshDay(),
    );
  }

  void _refreshDay() {
    unawaited(
      runUiAction(
        context,
        context.read<LearningViewModel>().refreshDay,
        failure: 'Could not refresh daily progress.',
      ),
    );
  }

  @override
  void dispose() {
    _calendarTimer.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['LexiStep', 'Vocabulary', 'Statistics', 'Settings'];
    final saving = context.select((LearningViewModel model) => model.saving);
    return Scaffold(
      appBar: AppBar(title: Text(titles[_selected])),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _selected,
          children: const [
            DashboardScreen(),
            LibraryScreen(),
            StatisticsScreen(),
            SettingsScreen(),
          ],
        ),
      ),
      floatingActionButton: _selected == 1
          ? FloatingActionButton(
              tooltip: 'Add word',
              onPressed: saving
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const WordFormScreen(),
                      ),
                    ),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selected,
        onDestinationSelected: (index) => setState(() => _selected = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Stats',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
