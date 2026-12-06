import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/database/app_database.dart';
import 'package:lexistep/main.dart';
import 'package:lexistep/models/vocabulary.dart';
import 'package:lexistep/repositories/learning_repository.dart';
import 'package:lexistep/viewmodels/learning_view_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<LearningViewModel> openApp(WidgetTester tester) async {
    final database = (await tester.runAsync(
      () => AppDatabase.open(
        factory: databaseFactoryFfiNoIsolate,
        location: inMemoryDatabasePath,
        loadSeed: () => File('assets/data/vocabulary.tsv').readAsString(),
      ),
    ))!;
    addTearDown(database.close);
    final model = LearningViewModel(LearningRepository(database));
    await tester.runAsync(model.load);
    await tester.pumpWidget(WordLabApp(loadModel: () async => model));
    await tester.pumpAndSettle();
    return model;
  }

  testWidgets('startup errors can be retried', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      WordLabApp(
        loadModel: () async {
          attempts++;
          throw StateError('test startup failure');
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not open WordLab'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
  });

  testWidgets(
    'dashboard opens and bilingual search and favorites use SQLite data',
    (tester) async {
      await openApp(tester);
      expect(find.text('0 / 10 reviews'), findsOneWidget);
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'battaniye');
      await tester.pumpAndSettle();
      expect(find.text('blanket'), findsOneWidget);
      await tester.tap(find.byTooltip('Add favorite'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Favorites'));
      await tester.pumpAndSettle();
      expect(find.text('blanket'), findsOneWidget);
      await tester.tap(find.text('blanket'));
      await tester.pumpAndSettle();
      expect(find.text('He pulled a blanket over his feet.'), findsOneWidget);
    },
  );

  testWidgets('word form validates and saves a new word', (tester) async {
    await openApp(tester);
    expect(find.byTooltip('Add word'), findsOneWidget);
    await tester.tap(find.byTooltip('Add word'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save word'));
    await tester.tap(find.text('Save word'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a value'), findsAtLeastNWidgets(1));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'rook');
    await tester.enterText(fields.at(1), 'kale');
    await tester.ensureVisible(find.text('Save word'));
    await tester.tap(find.text('Save word'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'rook');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'rook'), findsOneWidget);
  });
  testWidgets('revealing and rating a card updates the dashboard and stats', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(find.text('Review flashcards'));
    await tester.pumpAndSettle();
    expect(find.text('Card 1 of 10'), findsOneWidget);
    expect(find.text('Easy'), findsNothing);
    await tester.tap(find.text('Reveal meaning'));
    await tester.pumpAndSettle();
    expect(find.text('havalimanı'), findsOneWidget);
    await tester.tap(find.text('Easy'));
    await tester.pumpAndSettle();
    expect(find.text('Card 2 of 10'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 / 10 reviews'), findsOneWidget);
    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Flashcard reviews'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Flashcard reviews'), findsOneWidget);
  });

  testWidgets('completes a quiz and displays its saved accuracy', (
    tester,
  ) async {
    await openApp(tester);
    await tester.ensureVisible(find.text('Start quiz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start quiz'));
    await tester.pumpAndSettle();
    for (var index = 0; index < 10; index++) {
      await tester.tap(find.bySubtype<OutlinedButton>().first);
      await tester.pumpAndSettle();
      final next = find.text(index < 9 ? 'Next question' : 'See results');
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
    }
    expect(find.text('Quiz results'), findsOneWidget);
    expect(find.textContaining('of 10 correct'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Quiz accuracy'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Quiz accuracy'), findsOneWidget);
    expect(
      find.textContaining('correct out of 10 quiz answers'),
      findsOneWidget,
    );
  });
  testWidgets('settings update the theme, name, and daily goal', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Ada');
    await tester.enterText(find.byType(TextFormField).at(1), '7');
    await tester.tap(find.text('Follow device'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save settings'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Hi, Ada'), findsOneWidget);
    expect(find.text('0 / 7 reviews'), findsOneWidget);
  });
  testWidgets(
    'Study and Library expose all main destinations and collections',
    (tester) async {
      await openApp(tester);
      await tester.tap(find.text('Study'));
      await tester.pumpAndSettle();
      expect(find.text('Practice mode'), findsOneWidget);
      expect(find.byTooltip('Add word'), findsOneWidget);
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Collections'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New collection'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Travel');
      await tester.tap(find.text('Save collection'));
      await tester.pumpAndSettle();
      expect(find.text('Travel'), findsOneWidget);
      expect(find.text('0 words · 0 mastered'), findsOneWidget);
    },
  );
  testWidgets('bulk deletion can be canceled and then confirmed on mobile', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final model = await openApp(tester);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'blanket');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select words'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Select all results'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete selected'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(model.words.any((word) => word.english == 'blanket'), isTrue);
    await tester.tap(find.byTooltip('Delete selected'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(model.words.any((word) => word.english == 'blanket'), isFalse);
  });

  testWidgets(
    'typing mode checks a normalized answer from a one-word collection',
    (tester) async {
      final model = await openApp(tester);
      await tester.runAsync(() async {
        await model.saveCollection(
          const WordCollection(0, 'Writing deck', '', 0, 0),
        );
        await model.saveWord(
          WordDraft(
            1,
            'take flight',
            'havalanmak',
            '',
            Level.beginner,
            collectionIds: {model.collections.single.id},
          ),
        );
      });
      await tester.pumpAndSettle();
      await tester.tap(find.text('Study'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Flashcards').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Typing practice').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('All vocabulary').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Writing deck').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start practice'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 1'), findsOneWidget);
      expect(find.text('havalanmak'), findsOneWidget);
      await tester.enterText(find.byType(TextField), ' TAKE   FLIGHT! ');
      await tester.tap(find.text('Check answer'));
      await tester.pumpAndSettle();
      expect(find.text('Correct!'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 1 correct'), findsOneWidget);
    },
  );
}
