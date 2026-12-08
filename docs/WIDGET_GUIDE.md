# Flutter widget ağacı

```text
WordLabApp (StatefulWidget)
└── FutureBuilder<LearningViewModel>
    └── ChangeNotifierProvider<LearningViewModel>
        └── MaterialApp
            └── AppShell (StatefulWidget)
                ├── IndexedStack
                │   ├── HomeScreen (StatelessWidget)
                │   ├── StudyScreen (StatefulWidget)
                │   └── _ProgressScreen (StatelessWidget)
                └── NavigationBar
```

Widget, ekranın nasıl çizileceğine ilişkin bir tanımdır. `StatelessWidget` kendi değişken arayüz durumunu tutmaz. Örneğin `HomeScreen`, Provider üzerinden güncel istatistikleri okuyarak yeniden çizilir. `StatefulWidget` ayrı bir `State` nesnesiyle ekranın geçici durumunu saklar. `LibraryScreen` arama metni, sayfa ve seçilen kelimeleri, `WordFormScreen` form değerlerini saklar.

`IndexedStack` üç sekmenin durumunu korur. `Navigator.push` formu, listeyi veya çalışma oturumunu ayrı bir rota olarak açar. `Navigator.pop` kullanıcıyı önceki ekrana döndürür. Çalışma rotasının kendi `ChangeNotifierProvider<StudySession>` örneği vardır. Oturum kapanınca bu örnek kaldırılır.

`context.watch<LearningViewModel>()` veriyi dinler ve `notifyListeners()` çağrısından sonra ekranı günceller. `context.read<LearningViewModel>()` düğme işlemlerinde modele erişir. `context.select` uygulama kökünde tema tercihini izler. `ListView.builder` liste satırlarını görünür olduklarında üretir. Repository arama sonuçlarını 60 satırlık sayfalarla getirir.

| Kod | Örnek |
| --- | --- |
| `lib/main.dart` | Asenkron açılış, yerelleştirme, Provider |
| `lib/screens/app_shell.dart` | Material 3 ana sekmeleri ve tema |
| `lib/screens/library_screen.dart` | Arama listesi, seçim modu, kelime grubu |
| `lib/screens/word_form_screen.dart` | Form doğrulaması ve çoklu grup seçimi |
| `lib/screens/study_screen.dart` | Kaynak seçimi, oturum rotası ve dört puan |
