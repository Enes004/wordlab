# WordLab 3.0.0

WordLab, kendi İngilizce kelimelerini kaydedip tekrar edebileceğin çevrimdışı bir Android defteridir. Yeni kurulumda defter ve koleksiyon listesi boş açılır.

- **Ana Sayfa** — Kelime ekle, iki dilde ara ve kendi koleksiyonlarını yönet.
- **Öğren** — Tüm defteri veya bir koleksiyonu kartlarla, yazarak ya da çoktan seçmeli sorularla çalış. Varsayılan yön Türkçeden İngilizceye. İngilizce okunuş cihazdaki çevrimdışı sesten çalınır.
- **Gelişim** — Toplam kelime, öğrenilen kelime, tekrar bekleyen kelime ve bugünkü çalışma sayısını gör.

Ana Sayfa’daki dişli simgesinden açık, koyu veya sistem temasını seçebilirsin.

## Derleme ve doğrulama

Flutter ve Android SDK kurulu bir ortamda proje kökünden çalıştır:

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

APK çıktısı `build/app/outputs/flutter-apk/app-release.apk` yolundadır. Paket kimliği `com.lexistep.lexistep`, sürüm kodu `3` ve en düşük Android API seviyesi `24` olarak ayarlanmıştır. V2 üzerine kurulum için Android aynı imzalama sertifikasını ister. Yerel derlemede V2’nin yayımlanan APK’sında kullanılan geliştirici anahtarını kullan. Önceki sürümlerin Git geçmişi `artifacts/wordlab-v2.bundle` dosyasındadır.

## Proje belgeleri

- [Mimari ve veri akışı](docs/ARCHITECTURE.md)
- [SQLite şeması ve geçiş](docs/DATABASE.md)
- [Öğrenme akışları ve algoritma](docs/LEARNING_GUIDE_TR.md)
- [Flutter bileşenleri](docs/WIDGET_GUIDE.md)
- [Sunum akışı](docs/DEMO_SCRIPT_TR.md)
- [Sözlü sınav hazırlığı](docs/ORAL_EXAM_TR.md)
- [Rapor taslağı](docs/REPORT_OUTLINE_TR.md)
