# WordLab 5.0.0+5

WordLab, Android için Flutter ile geliştirilmiş çevrimdışı bir İngilizce kelime uygulamasıdır.

- **Kütüphane** üzerinden kişisel kelimelerinizi gruplandırın veya A1–C2 setlerini inceleyin.
- **Öğren** sekmesinde kaynağı ve yönü seçin. Kartın cevabını açıp hatırlama düzeyinizi puanlayın.
- **Gelişim** sekmesinde tekrarları ve öğrendiğiniz kelimeleri takip edin.

[Android APK indir](https://github.com/Enes004/wordlab/releases/download/v5.0.0/WordLab-V5-UX-5.0.0-release.apk)

**V4 kullanıcıları için uyarı**
V5 farklı bir sertifikayla imzalandı. Android doğrudan güncellemeyi engelleyebilir. Eski uygulamayı kaldırmak cihazdaki kelimeleri ve ilerlemeyi silebilir.

## Geliştirme

Flutter SDK ve Android SDK kurulu bir ortamda proje kökünden çalıştırın.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

Yerel çıktı `build/app/outputs/flutter-apk/app-release.apk` yolundadır. Depodaki Gradle ayarı debug anahtarını kullanır. Dağıtım sertifikası ve parolalar depoya dahil değildir.

## Belgeler

[Kartlar ve tekrar aralıkları](docs/LEARNING_GUIDE_TR.md) · [Mimari](docs/ARCHITECTURE.md) · [SQLite şeması](docs/DATABASE.md) · [Kelime kaynakları ve lisanslar](docs/VOCABULARY.md) · [APK doğrulama](docs/RELEASE_VALIDATION_TR.md)
