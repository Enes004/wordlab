import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/learning_view_model.dart';
import '../widgets/status_panel.dart';
import 'dashboard_screen.dart';
import 'library_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';
import 'study_screen.dart';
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
    const titles = ['WordLab', 'Library', 'Add Word', 'Study', 'Statistics'];
    final saving = context.select((LearningViewModel model) => model.saving);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selected]),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Settings')),
                  body: const SettingsScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _selected,
          children: const [
            DashboardScreen(),
            LibraryScreen(),
            SizedBox.shrink(),
            StudyScreen(),
            StatisticsScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selected,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) {
          if (index == 2) {
            if (!saving) {
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const WordFormScreen()),
              );
            }
          } else {
            setState(() => _selected = index);
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Library',
          ),
          NavigationDestination(
            tooltip: 'Add word',
            icon: Container(
              width: 54,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(Icons.add, color: scheme.onPrimary),
            ),
            label: 'Add Word',
          ),
          const NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Study',
          ),
          const NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Stats',
          ),
        ],
      ),
    );
  }
}
