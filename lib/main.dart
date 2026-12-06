import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'database/app_database.dart';
import 'models/profile.dart';
import 'repositories/learning_repository.dart';
import 'screens/app_shell.dart';
import 'theme/app_theme.dart';
import 'viewmodels/learning_view_model.dart';
import 'widgets/status_panel.dart';

void main() => runApp(const LexiStepApp());

class LexiStepApp extends StatefulWidget {
  const LexiStepApp({super.key, this.loadModel});

  final Future<LearningViewModel> Function()? loadModel;

  @override
  State<LexiStepApp> createState() => _LexiStepAppState();
}

class _LexiStepAppState extends State<LexiStepApp> {
  late Future<LearningViewModel> _startup = _start();

  Future<LearningViewModel> _start() {
    final startup = _load();
    // A quick failure can precede the next build (erken hata).
    startup.ignore();
    return startup;
  }

  Future<LearningViewModel> _load() async {
    if (widget.loadModel != null) return widget.loadModel!();
    final database = await AppDatabase.open();
    final model = LearningViewModel(LearningRepository(database));
    try {
      await model.load();
      return model;
    } catch (_) {
      model.dispose();
      await database.close();
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LearningViewModel>(
      future: _startup,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasData) {
          return ChangeNotifierProvider(
            create: (_) => snapshot.requireData,
            child: const _LearningApp(),
          );
        }
        return MaterialApp(
          title: 'LexiStep',
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: SafeArea(
              child:
                  snapshot.connectionState == ConnectionState.done &&
                      snapshot.hasError
                  ? StatusPanel(
                      icon: Icons.storage_outlined,
                      title: 'Could not open LexiStep',
                      message:
                          'The local vocabulary database could not be loaded.',
                      action: FilledButton(
                        onPressed: () {
                          final startup = _start();
                          setState(() {
                            _startup = startup;
                          });
                        },
                        child: const Text('Retry'),
                      ),
                    )
                  : const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Opening LexiStep',
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _LearningApp extends StatelessWidget {
  const _LearningApp();

  @override
  Widget build(BuildContext context) {
    final appearance = context.select(
      (LearningViewModel model) => model.profile.appearance,
    );
    return MaterialApp(
      title: 'LexiStep',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: switch (appearance) {
        Appearance.system => ThemeMode.system,
        Appearance.light => ThemeMode.light,
        Appearance.dark => ThemeMode.dark,
      },
      home: const AppShell(),
    );
  }
}
