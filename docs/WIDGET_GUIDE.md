# Flutter bileşenleri

| Bileşen | Projedeki kullanımı |
| --- | --- |
| `MaterialApp` | Türkçe Material yerelleştirmesi, açık ve koyu tema |
| `Scaffold` / `SafeArea` | Ekran yapısı, sistem çubukları ve klavye ile yerleşim |
| `NavigationBar` / `IndexedStack` | Üç sekme ve sekme değiştirirken çalışma tercihlerinin korunması |
| `ListView` / `ListTile` | Koleksiyon, kelime, çalışma modu ve gelişim listeleri |
| `Form` / `TextFormField` | Zorunlu anlam ve kelime girişlerinin doğrulanması |
| `AlertDialog` / `CheckboxListTile` | Onaylar, koleksiyon adı ve üyelik seçimi |
| `FilledButton` / `IconButton` | Birincil işlemler, tema ve İngilizce okunuş |
| `FutureBuilder` | Veritabanı açılırken yükleme ve hata durumları |
| `ChangeNotifierProvider` | Defter ve çalışma oturumu durumunu görünüm ağacına sağlama |

Ekranlar kayıtlı veriyi Provider üzerinden izler. Arama metni ve form girdileri gibi geçici bilgiler ilgili ekranın yerel durumunda tutulur. Kaydırılabilir formlar klavye açıkken ve küçük ekranlarda alanlara erişim sağlar.
