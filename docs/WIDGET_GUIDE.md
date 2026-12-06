# WordLab V2 widget rehberi

| Widget | Kullanım ve incelenecek davranış |
| --- | --- |
| `FutureBuilder` | Açılış işlemini izler. Veritabanı açılırken marka ve yükleme durumunu, hata alındığında yeniden deneme düğmesini gösterir. |
| `MaterialApp` ve `ThemeData` | Material 3 renkleri, açık tema, koyu tema ve cihaz tercihini uygular. |
| `ChangeNotifierProvider` | Öğrenme verisine gizli global değişken kullanmadan erişim sağlar. `watch` yeniden çizim ister, `read` olay anında değer okur. |
| `NavigationBar`, `IndexedStack` | Dört içerik görünümünün durumunu saklar. Ortadaki Add Word hedefi form rotasını açar. |
| `Navigator`, `MaterialPageRoute` | Ayrıntıyı, koleksiyonları, formu ve çalışma oturumlarını açar. Quiz sonuç sayfası soru rotasının yerini alır. |
| `Form`, `TextFormField` | Kelime ile anlamı doğrular. Alanlar kaydırılabilir, kaydetme düğmesi ekranın altındadır. |
| `CheckboxListTile` | Kelimeyi birden çok koleksiyona ekleyebilir. |
| `CustomScrollView`, `SliverList` | Aramayı, filtreleri ve uzun kelime listesini aynı kaydırma alanında gösterir. |
| `Dismissible`, `PopupMenuButton` | Düzenleme ve silme işlemlerine hem kaydırma hem menü ile erişim sağlar. Menü kopyalama ve taşımayı da sunar. |
| `AlertDialog`, `SimpleDialog` | Silme ve geri yüklemeyi onaylatır. Koleksiyon düzenleme ve hedef seçimi sunar. |
| `LinearProgressIndicator`, `Semantics` | Hedefi, öğrenme oranını, soru ve kart sayısını ekran okuyucu etiketiyle gösterir. |
| `Wrap`, `SafeArea` | Seçenekler dar ekranda alt satıra geçebilir. İçerik sistem çubuklarıyla çakışmaz. |
| `AnimatedSwitcher` | Kartın ön ve arka yüzünü değiştirir. Sistem animasyonları kapatmışsa geçiş süresi sıfırdır. |
| `Tooltip`, `IconButton` | Ayarlar, istatistik takvimi ve dosya eylemleri açıklayıcı erişilebilir adlara sahiptir. |

Örnek inceleme sırası `AppShell` → `WordFormScreen` → `LearningViewModel` → `LearningRepository`. Bir kelimeyi iki koleksiyona ekleyip her iki koleksiyonda aynı kaydın göründüğünü gözlemleyin.
