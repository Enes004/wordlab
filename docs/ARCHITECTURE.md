# WordLab V2 mimarisi

```mermaid
flowchart TD
    UI["Material 3 ekranları"] -->|"Olay ve form verisi"| VM["LearningViewModel / QuizViewModel"]
    VM -->|"Repository çağrısı"| REPO["LearningRepository"]
    REPO <-->|"Transaction ve sorgu"| DB[("SQLite · lexistep.db")]
    REPO -->|"Word / WordCollection / LearningStats"| VM
    VM -->|"notifyListeners + Provider"| UI
    REPO --> SRS["Tekrar aralığı"]
    UI --> PRACTICE["Quiz / yazma karşılaştırması"]
    UI --> FILE["Android MethodChannel"]
    FILE --> SAF["Belge seçme, kaydetme ve paylaşma"]
    UI --> TTS["Cihazdaki çevrimdışı İngilizce ses"]
```

- **Ekran** arama, seçim, form ve aktif alıştırma gibi geçici arayüz durumunu yönetir. `AppShell`, sekmeleri `IndexedStack` ile korur ve ortadaki Add Word eylemiyle formu açar.
- **ViewModel** geliştirme sırasında kolay izlenebilen iki `ChangeNotifier` kullanır. `LearningViewModel` veritabanından yüklenen kütüphane, koleksiyonlar, profil ve istatistikleri paylaşır. `QuizViewModel` seçilen cevabı kilitler ve quiz sonucunu üretir.
- **Repository** SQL'i ve satırların Dart modellerine dönüşümünü tek yerde tutar. Kelime ve koleksiyon üyelikleri birlikte kaydedilir. Kartın takvimi ile geçmiş girişi de aynı transaction içinde yazılır.
- **Servisler** CSV/JSON ve yapıştırılan metni önizleme kayıtlarına dönüştürür. Android dosya seçiminde Storage Access Framework, paylaşımda güvenli içerik URI'si kullanılır. TTS bir Android ses motoruna bağlanır.
- **Algoritmalar** bağımsız Dart fonksiyonlarıdır. Quiz geçerli seçenekleri toplar, yazma cevabı metni normalleştirir, tekrar algoritması yeni zamanı hesaplar.

```mermaid
sequenceDiagram
    actor U as Kullanıcı
    participant F as WordFormScreen
    participant M as LearningViewModel
    participant R as LearningRepository
    participant D as SQLite
    U->>F: Kelime, anlam ve koleksiyonları seç
    F->>M: saveWord(WordDraft)
    M->>R: Kaydet
    R->>D: Transaction içinde kelime ve üyelikleri yaz
    D-->>R: Güncel satırlar
    R-->>M: Kelime listesi
    M-->>F: notifyListeners()
    F-->>U: Forma dönmeden önce kaydı tamamla
```

Testler cihaz SQLite'ı yerine aynı şemayı kullanan SQLite FFI veritabanına bağlanabilir. Widget testleri Flutter olaylarını ve ekran çıktılarını doğrular. Android dosya seçicisi ve TTS motorunun gerçek cihaz akışı ayrıca denenebilir.
