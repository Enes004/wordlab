import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/database/app_database.dart';
import 'package:lexistep/database/built_in_vocabulary.dart';
import 'package:lexistep/main.dart';
import 'package:lexistep/models/vocabulary.dart';
import 'package:lexistep/repositories/learning_repository.dart';
import 'package:lexistep/viewmodels/learning_view_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<LearningViewModel> openApp(
    WidgetTester tester, {
    List<Word> words = const [],
    bool useBuiltInWords = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final database = (await tester.runAsync(
      () => AppDatabase.open(
        factory: databaseFactoryFfiNoIsolate,
        location: inMemoryDatabasePath,
      ),
    ))!;
    addTearDown(database.close);
    final model = LearningViewModel(LearningRepository(database));
    await tester.runAsync(() async {
      if (useBuiltInWords) await BuiltInVocabulary.initialize(database);
      await model.load();
      for (final word in words) {
        await model.saveWord(word);
      }
    });
    await tester.pumpWidget(WordLabApp(loadModel: () async => model));
    await tester.pumpAndSettle();
    return model;
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<List<Word>> personal(
    WidgetTester tester,
    LearningViewModel model,
  ) async => (await tester.runAsync(
    () => model.browse(const WordSelection(WordScope.personal), '', 100, 0),
  ))!;

  testWidgets('boş defter, üç sekme ve tema seçimi', (tester) async {
    final model = await openApp(tester);
    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(find.text('Henüz grup yok.'), findsOneWidget);
    expect(await personal(tester, model), isEmpty);
    await tap(tester, find.widgetWithText(NavigationDestination, 'Öğren'));
    await tap(tester, find.text('Kelime kartları'));
    expect(find.text('Bu seçimde çalışılacak kelime yok.'), findsOneWidget);
    await tap(tester, find.widgetWithText(NavigationDestination, 'Ana Sayfa'));
    await tap(tester, find.byTooltip('Tema ayarları'));
    await tap(tester, find.text('Koyu tema'));
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('kelime ekleme, arama, düzenleme ve onaylı silme', (
    tester,
  ) async {
    final model = await openApp(tester);
    await tap(tester, find.text('Kelime Ekle'));
    final fields = find.byType(TextFormField);
    expect(
      tester.getTopLeft(fields.at(0)).dy,
      lessThan(tester.getTopLeft(fields.at(1)).dy),
    );
    expect(
      tester.getTopLeft(find.text('Kelime grubu · Grup yok')).dy,
      lessThan(tester.getTopLeft(fields.at(2)).dy),
    );
    await tap(tester, find.text('Kaydet'));
    expect(find.text('Türkçe anlamı girin.'), findsOneWidget);
    expect(find.text('İngilizce kelimeyi girin.'), findsOneWidget);
    await tester.enterText(fields.at(0), 'ışık');
    await tester.enterText(fields.at(1), 'light');
    await tap(tester, find.text('Kaydet'));
    expect((await personal(tester, model)).single.turkish, 'ışık');
    await tester.drag(find.byType(ListView).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Tüm kişisel kelimelerim'));
    await tester.enterText(find.byType(TextField), 'IŞIK');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.text('light'), findsOneWidget);
    await tap(tester, find.text('light'));
    await tester.enterText(fields.at(1), 'glow');
    await tap(tester, find.text('Kaydet'));
    expect(find.text('glow'), findsOneWidget);
    await tap(tester, find.text('glow'));
    await tap(tester, find.byTooltip('Kelimeyi sil'));
    await tap(tester, find.text('Vazgeç'));
    expect(await personal(tester, model), hasLength(1));
    await tap(tester, find.byTooltip('Kelimeyi sil'));
    await tap(tester, find.text('Sil'));
    expect(await personal(tester, model), isEmpty);
  });

  testWidgets(
    'koleksiyona ekler, yeniden adlandırır ve kelimeyi koruyarak siler',
    (tester) async {
      final model = await openApp(tester);
      await tap(tester, find.byTooltip('Grup oluştur'));
      await tester.enterText(find.byType(TextFormField), 'Gezi');
      await tap(tester, find.text('Kaydet'));
      await tap(tester, find.text('Gezi'));
      await tap(tester, find.byTooltip('Kelime Ekle'));
      expect(find.text('Kelime grubu · Gezi'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), 'tren');
      await tester.enterText(find.byType(TextFormField).at(1), 'train');
      await tap(tester, find.text('Kaydet'));
      expect((await personal(tester, model)).single.collectionIds, {
        model.collections.single.id,
      });
      await tap(tester, find.byTooltip('Grubu yeniden adlandır'));
      await tester.enterText(find.byType(TextFormField), 'Ulaşım');
      await tap(tester, find.text('Kaydet'));
      expect(find.text('Ulaşım'), findsOneWidget);
      await tap(tester, find.byTooltip('Grubu sil'));
      await tap(tester, find.text('Sil'));
      expect(model.collections, isEmpty);
      expect((await personal(tester, model)).single.collectionIds, isEmpty);
    },
  );

  testWidgets(
    'kelime kartı Türkçe sorar, sesi cevaptan sonra gösterir ve tekrar kaydeder',
    (tester) async {
      final model = await openApp(
        tester,
        words: [const Word(id: 0, turkish: 'ev', english: 'house')],
      );
      await tap(tester, find.widgetWithText(NavigationDestination, 'Öğren'));
      await tap(tester, find.text('Kelime kartları'));
      expect(find.text('ev'), findsOneWidget);
      expect(find.text('house'), findsNothing);
      await tap(tester, find.text('Cevabı göster'));
      expect(find.text('house'), findsOneWidget);
      expect(find.byTooltip('İngilizce okunuşu dinle'), findsOneWidget);
      await tap(tester, find.text('Kolay — 7 gün sonra'));
      expect(find.text('Çalışma tamamlandı'), findsOneWidget);
      expect((await personal(tester, model)).single.intervalDays, 7);
      await tap(tester, find.text('Geri dön'));
      await tap(tester, find.widgetWithText(NavigationDestination, 'Gelişim'));
      expect(find.text('Bugünkü çalışma etkinliği'), findsOneWidget);
      expect(model.dailyActivity, 1);
    },
  );

  testWidgets('yazma ters yönde tek kelimeli bir koleksiyonla çalışır', (
    tester,
  ) async {
    final model = await openApp(
      tester,
      words: [const Word(id: 0, turkish: 'su', english: 'water')],
    );
    await tester.runAsync(() async {
      await model.saveCollection(const WordCollection(0, 'İçecek'));
      final words = await model.browse(
        const WordSelection(WordScope.personal),
        '',
        10,
        0,
      );
      await model.saveWord(
        Word(
          id: words.single.id,
          turkish: 'su',
          english: 'water',
          collectionIds: {model.collections.single.id},
        ),
      );
      await model.saveWord(const Word(id: 0, turkish: 'ev', english: 'house'));
    });
    await tester.pumpAndSettle();
    await tap(tester, find.text('Öğren').last);
    await tap(tester, find.text('Tüm kişisel kelimelerim'));
    await tap(tester, find.text('Belirli bir kişisel grup').last);
    await tap(tester, find.byType(DropdownButtonFormField<int>).first);
    await tap(tester, find.text('İçecek').last);
    await tap(tester, find.text('Ters yönde çalış'));
    await tap(tester, find.text('Yazma alıştırması'));
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.text('water'), findsOneWidget);
    await tester.enterText(find.byType(TextField), ' SU! ');
    await tester.pump();
    await tap(tester, find.text('Kontrol et'));
    expect(find.text('Doğru'), findsOneWidget);
    await tap(tester, find.text('Orta — 3 gün sonra'));
    expect(find.text('Çalışma tamamlandı'), findsOneWidget);
    expect(model.dailyActivity, 1);
  });

  testWidgets('tek kelimede açıklama, iki kelimede tamamlanabilir test', (
    tester,
  ) async {
    final model = await openApp(
      tester,
      words: [const Word(id: 0, turkish: 'su', english: 'water')],
    );
    await tap(tester, find.widgetWithText(NavigationDestination, 'Öğren'));
    await tap(tester, find.text('Çoktan seçmeli test'));
    expect(find.textContaining('farklı soru ve cevapları'), findsOneWidget);
    await tester.runAsync(
      () => model.saveWord(const Word(id: 0, turkish: 'ev', english: 'house')),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Çoktan seçmeli test'));
    for (var index = 0; index < 2; index++) {
      expect(find.byType(OutlinedButton), findsNWidgets(2));
      final answer = find.text('su').evaluate().isNotEmpty ? 'water' : 'house';
      await tap(tester, find.widgetWithText(OutlinedButton, answer));
      expect(find.text('Doğru'), findsOneWidget);
      await tap(tester, find.text('Kolay — 7 gün sonra'));
    }
    expect(find.text('Çalışma tamamlandı'), findsOneWidget);
    expect(model.dailyActivity, 2);
  });

  testWidgets('A1 seçim modu, hariç tutma ve geri getirme', (tester) async {
    final model = await openApp(tester, useBuiltInWords: true);
    final original = model.statsFor('A1').active;
    final a1Card = find.text('A1 · %0');
    await tester.scrollUntilVisible(
      a1Card,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(tester, a1Card);
    await tap(tester, find.byTooltip('Birden çok kelime seç'));
    await tap(tester, find.byType(Checkbox).first);
    await tap(tester, find.byType(Checkbox).at(1));
    expect(find.text('2 kelime seçildi'), findsOneWidget);
    await tap(tester, find.text('Öğrenme listesinden kaldır'));
    expect(model.statsFor('A1').active, original - 2);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(NavigationDestination, 'Gelişim'));
    await tap(tester, find.text('Listeden kaldırılan kelimeler'));
    await tap(tester, find.byTooltip('Kelime işlemleri').first);
    await tap(tester, find.text('Geri getir'));
    expect(model.statsFor('A1').active, original - 1);
  });

  testWidgets('oturum erken biterken unutulan kelime tekrar bekler', (
    tester,
  ) async {
    final model = await openApp(
      tester,
      words: const [Word(id: 0, english: 'apple', turkish: 'elma')],
    );
    await tap(tester, find.widgetWithText(NavigationDestination, 'Öğren'));
    await tap(tester, find.text('Kelime kartları'));
    await tap(tester, find.text('Cevabı göster'));
    await tap(tester, find.text('Hatırlamıyorum — Tekrar göster'));
    expect(find.text('Cevabı göster'), findsOneWidget);
    await tap(tester, find.text('Bitir'));
    expect(find.text('Çalışma kaynağı'), findsOneWidget);
    expect(model.due, 1);
  });
}
