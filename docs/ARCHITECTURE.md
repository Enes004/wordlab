# WordLab V3 mimarisi

Flutter arayüzü Dart ile yazılmıştır. MVVM düzeninde ekranlar kullanıcı etkileşimini, ViewModel sınıfları ekran durumunu ve repository SQLite erişimini yönetir.

```mermaid
flowchart TD
    U["Ana Sayfa · Öğren · Gelişim"] -->|Kullanıcı işlemleri| V["LearningViewModel"]
    S["Çalışma ekranı"] --> SS["StudySession"]
    SS -->|Tekrar sonucu| V
    V -->|Kayıt ve sorgu| R["LearningRepository"]
    R -->|SQLite işlemleri| D[("lexistep.db")]
    A["AppDatabase"] -->|Şema ve sürüm geçişi| D
    V -->|ChangeNotifier ve Provider| U
    SS -->|ChangeNotifier ve Provider| S
    R --> F["scheduleReview"]
    S --> T["PronunciationService"]
```

| Katman | Kod | Sorumluluk |
| --- | --- | --- |
| Görünüm | `lib/screens/`, `lib/widgets/` | Formlar, gezinti, çalışma ve geri bildirim |
| Görünüm modeli | `LearningViewModel` | Defter, koleksiyonlar, tema ve gelişim verisini yükler |
| Oturum modeli | `StudySession` | Çalışma sırası, soru, cevap ve oturum ilerleyişi |
| Veri erişimi | `LearningRepository` | Sorgular ve ilişkili yazmaları kapsayan SQLite işlemleri |
| Veritabanı | `AppDatabase` | Veritabanını açar, yabancı anahtarları etkinleştirir ve şemayı yükseltir |
| Algoritmalar | `lib/algorithms/` | Tekrar zamanı, test seçenekleri ve yazılı cevap karşılaştırma |
| Ses | `PronunciationService` | Yüklü çevrimdışı İngilizce sesi seçer ve oynatır |

Örneğin kelime formu doğrulanınca ViewModel repository’ye kelimeyi iletir. Repository kelimeyi ve koleksiyon üyeliklerini tek işlemde kaydeder. ViewModel güncel veriyi okuyup `notifyListeners()` çağırır. Provider üzerinden dinleyen Ana Sayfa ve defter ekranı güncellenir. Çalışma ekranı aynı veri yolunu kullanır ve oturum durumunu ayrı bir ViewModel’de tutar.
