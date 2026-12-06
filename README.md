# WordLab V2

WordLab, Türkçe konuşanlar için çevrimdışı İngilizce kelime çalışma uygulamasıdır. Genel, akademik ve teknik İngilizceden 322 başlangıç kelimesi içerir. Kelime ekleyebilir, kişisel koleksiyonlar oluşturabilir ve çalışma geçmişinizi SQLite üzerinde saklayabilirsiniz.

## Android kurulumu

Projeyi Flutter 3.47.7 ve Dart 3.13.5, JDK 17, Android SDK ve Build Tools 36.0.0 ile derleyin. Flutter yapılandırması NDK 28.2.13676358 kullanır.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Linux'ta FFI testleri sistemin SQLite kitaplığını kullanır (`libsqlite3-0`). Flutter APK'yı `build/app/outputs/flutter-apk/app-release.apk` konumuna yazar.

V2 sürümü `2.0.0`, sürüm kodu `2` ve Android paket kimliği `com.lexistep.lexistep` şeklindedir. V1 üzerine kurulum için V1 ile aynı imzalama anahtarını kullanın. Teslim APK'sında V1'in yerel demo imzası kullanılır. Yeni bir bilgisayarda farklı bir debug anahtarıyla derlenen APK mevcut kurulumu güncelleyemez.

İngilizce telaffuz ve dinleme alıştırması Android'e kurulu çevrimdışı İngilizce ses paketi gerektirir. Paket kurulunca uçak modunda dinleme denenebilir.

## Uygulama akışı

- **Home** günlük kart hedefini, çalışılabilir kelimeleri, son oluşturulan koleksiyonları ve öğrenme oranını gösterir. Ayarlar sağ üsttedir.
- **Library** yerleşik ve kişisel kelimeleri ayırır. Arama, sıralama, filtreleme, kaydırarak düzenleme ve çoklu seçim sunar. **Collections** bölümünde kişisel koleksiyonlar yönetilir.
- **Add Word** ortadaki düğmeyle açılır. İngilizce kelime ve Türkçe anlam zorunludur. CEFR ile çalışma zorluğu ayrı alanlardır.
- **Study** koleksiyon, zorluk ve oturum boyutu seçtirir. Quiz seçenekleri koleksiyondan gelir. Tek geçerli seçenek varsa yazma ya da kart kullanılabilir.
- **Stats** günlük ve haftalık etkinliği, seriyi, quiz doğruluğunu, zor kelimeleri, koleksiyon ilerlemesini ve tekrar takvimini gösterir. Güncel tekrar aralığı en az 21 gün olan kelimeler ustalaşmış sayılır.

## Dosyalar ve ders belgeleri

- [CSV, JSON, yapıştırma ve yedek şablonları](docs/IMPORT_TEMPLATE_TR.md)
- [Mimari ve veri akışı](docs/ARCHITECTURE.md)
- [SQLite veri modeli, ER diyagramı ve V1 geçişi](docs/DATABASE.md)
- [Flutter widget rehberi](docs/WIDGET_GUIDE.md)
- [Türkçe öğrenme rehberi](docs/LEARNING_GUIDE_TR.md)
- [Sözlü sınav soruları](docs/ORAL_EXAM_TR.md)
- [Demo akışı](docs/DEMO_SCRIPT_TR.md)
- [Üniversite final raporu taslağı](docs/REPORT_OUTLINE_TR.md)
