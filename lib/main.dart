import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'database/app_database.dart';
import 'database/built_in_vocabulary.dart';
import 'models/vocabulary.dart';
import 'repositories/learning_repository.dart';
import 'screens/app_shell.dart';
import 'theme/app_theme.dart';
import 'viewmodels/learning_view_model.dart';

void main() => runApp(const WordLabApp());

class WordLabApp extends StatefulWidget {
  const WordLabApp({super.key, this.loadModel});

  final Future<LearningViewModel> Function()? loadModel;

  @override
  State<WordLabApp> createState() => _WordLabAppState();
}

class _WordLabAppState extends State<WordLabApp> {
  late Future<LearningViewModel> _startup = _load();

  Future<LearningViewModel> _load() async {
    if (widget.loadModel != null) return widget.loadModel!();
    final database = await AppDatabase.open();
    final model = LearningViewModel(LearningRepository(database));
    try {
      await BuiltInVocabulary.initialize(database);
      await model.load();
      return model;
    } catch (_) {
      model.dispose();
      await database.close();
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<LearningViewModel>(
    future: _startup,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        return ChangeNotifierProvider(
          create: (_) => snapshot.requireData,
          child: const _LearningApp(),
        );
      }
      return _app(
        ThemeMode.system,
        Scaffold(
          body: Center(
            child: snapshot.hasError
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Kelime defteri açılamadı.'),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => setState(() => _startup = _load()),
                          child: const Text('Tekrar dene'),
                        ),
                      ],
                    ),
                  )
                : const CircularProgressIndicator(
                    semanticsLabel: 'Defter açılıyor',
                  ),
          ),
        ),
      );
    },
  );
}

class _LearningApp extends StatelessWidget {
  const _LearningApp();

  @override
  Widget build(BuildContext context) {
    final appearance = context.select(
      (LearningViewModel model) => model.appearance,
    );
    return _app(switch (appearance) {
      Appearance.system => ThemeMode.system,
      Appearance.light => ThemeMode.light,
      Appearance.dark => ThemeMode.dark,
    }, const AppShell());
  }
}

MaterialApp _app(ThemeMode mode, Widget home) => MaterialApp(
  title: 'WordLab',
  debugShowCheckedModeBanner: false,
  locale: const Locale('tr'),
  supportedLocales: const [Locale('tr')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: mode,
  home: home,
);
