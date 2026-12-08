# WordLab V4 mimarisi

WordLab, çevrimdışı kişisel kelime defteri ve altı hazır CEFR seti sunar. Üç ana sekme aynı SQLite veritabanını ve aynı çalışma motorunu kullanır.

```mermaid
flowchart TD
    U["Ana Sayfa · Öğren · Gelişim"] -->|Kullanıcı işlemi| VM["LearningViewModel"]
    S["Çalışma ekranı"] --> Q["StudySession"]
    Q -->|Puan| VM
    VM --> R["LearningRepository"]
    R --> D[("lexistep.db")]
    R --> F["scheduleReview"]
    A["AppDatabase"] -->|Şema ve geçiş| D
    V["Yerel CEFR dosyaları"] --> B["BuiltInVocabulary"]
    B -->|İlk başlatma| D
    VM -->|Provider ve ChangeNotifier| U
    S --> T["PronunciationService"]
```

| Katman | Kaynak | Sorumluluk |
| --- | --- | --- |
| Görünüm | `lib/screens/`, `lib/widgets/` | Form, arama, gezinme, oturum ve sonuç sunumu |
| Görünüm modeli | `lib/viewmodels/learning_view_model.dart` | İstatistikleri ve grupları yükleme, veri işlemlerini çağırma |
| Oturum modeli | `lib/viewmodels/study_session.dart` | Aktif kart, cevap durumu, seçimler ve kuyruk |
| Dart modelleri | `lib/models/vocabulary.dart` | `Word`, `WordCollection`, `WordSelection`, `LibraryStats` |
| Veri erişimi | `lib/repositories/learning_repository.dart` | Parametreli SQL, sorgu kapsamı ve işlemler |
| Depolama | `lib/database/` | Şema yükseltme ve yerel veri kurulumu |
| Algoritmalar | `lib/algorithms/` | Tekrar tarihi, yazılı cevap denetimi, test seçenekleri |
| Ses | `lib/services/pronunciation_service.dart` | Cihazın mevcut çevrimdışı İngilizce sesi |

## Kayıt ve çalışma akışı

```mermaid
sequenceDiagram
    actor U as Kullanıcı
    participant W as Flutter ekranı
    participant V as LearningViewModel
    participant R as LearningRepository
    participant D as SQLite
    U->>W: Kelimeyi ve grup seçimlerini kaydet
    W->>W: İki zorunlu alanı doğrula
    W->>V: saveWord
    V->>R: saveWord
    R->>D: Kelimeyi ve üyelikleri tek işlemde yaz
    D-->>R: İşlemi tamamla
    V->>R: Grupları, istatistikleri ve etkinliği sorgula
    V-->>W: notifyListeners
    U->>W: Kaynak, yön ve çalışma modu seç
    W->>V: studyWords
    V->>R: Kapsama göre zamanı gelen ve yeni kelimeleri sorgula
    R-->>W: StudySession başlangıç listesi
    U->>W: Cevabı değerlendir ve puan ver
    W->>V: StudySession.rate üzerinden review
    V->>R: recordReview
    R->>D: Tekrar planını ve puan geçmişini birlikte yaz
    V-->>W: notifyListeners
    W->>W: Bir sonraki kelimeyi göster
```

`Word.id` kişisel kelime editlemesi, grup üyeliği ve tekrar kaydında aynı kalır. `WordSelection` sorgunun hangi kütüphaneyi, düzeyi veya grubu kullandığını taşır. Ekran katmanı SQL çalıştırmaz. Örneğin formdan gelen kayıt aşağıdaki yöntemle repository’ye iletilir. [ViewModel kaynak dosyası](../lib/viewmodels/learning_view_model.dart)

```dart
Future<void> saveWord(Word word) => _change(_repository.saveWord(word));

Future<void> _change(Future<void> operation) async {
  await operation;
  await refresh();
}
```

## Gezinme

```mermaid
flowchart TD
    N["NavigationBar"] --> H["Ana Sayfa"]
    N --> L["Öğren"]
    N --> G["Gelişim"]
    H --> P["Kişisel kelimeler ve gruplanmamış kelimeler"]
    H --> K["Kelime grubu"]
    H --> F["Kelime ekleme formu"]
    H --> C["A1–C2 listesi"]
    H -->|Bugünkü tekrarlar| O["Çalışma tercihleri"]
    P --> E["Kişisel kelime düzenleme"]
    L --> O
    C --> O
    K --> O
    O --> M["Kart · Yazma · Çoktan seçmeli"]
    G --> R["Öğrendiğim kelimeler"]
    G --> X["Listeden kaldırılan kelimeler"]
```
