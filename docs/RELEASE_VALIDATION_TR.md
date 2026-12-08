# WordLab 4.0.0 doğrulama raporu

WordLab V4, üç sekmeli Türkçe arayüzde kişisel kütüphane, çoklu grup üyeliği, altı hazır CEFR seti, seçilebilir çalışma kapsamları ve dört puanlı aralıklı tekrar sunar. Kelime kartı, yazma, çoktan seçmeli test, çevrimdışı İngilizce ses ve açık/koyu temalar kullanılabilir. Gelişim ve çalışma listeleri aynı SQLite kayıtlarına dayanır.

## Veri ve geçiş

- SQLite şeması 4’e yükseltildi. Kelime kaynağı, düzey, anlam ayrımı, normalize arama anahtarları, öğrenildi ve hariç tutma durumları kaydedilir. `review_history` puan kayıtlarını, `dataset_versions` yerel veri kurulumunu takip eder.
- V3 şemasıyla oluşturulan test veritabanında kelime kimliği, örnek, iki grup üyeliği, tema, tekrar planı ve eski puan kaydı korundu. V1 ve V2 geçişleri de test edildi.
- Uygulama 9.907 tekil kaynak kaydı taşır. 7.722 kayıt çalışma için Türkçe karşılığa sahiptir. Karşılıksız satırlar yerel kaynak varlığında saklanır ve çalışma kuyruğuna girmez. Otomatik karşılıklar için tam uzman doğrulaması yapılmadı. [Düzey sayıları, kaynak ve lisanslar](VOCABULARY.md)

## Çalıştırılan kontroller

| Kontrol | Sonuç |
| --- | --- |
| `flutter analyze --no-pub` | Sorun bulunmadı |
| `flutter test --no-pub` | 26 test geçti |
| SQLite ve varlıklar | Temiz veritabanı, kaynak kurulumu, arama, kapsam, tekrar kurulum, yinelenen kayıtlar, V1–V3 geçişi ve SQLite yeniden açılışı |
| Ekran ve çalışma | Kişisel kelime ve grup işlemleri, çoktan çoğa üyelik, CEFR seçimi, toplu hariç tutma ve geri getirme, öğrenildi durumunun geri alınması, üç mod, puan tarihleri, kuyruk ve erken bitirme, istatistik ve gezinme |
| Android yayın derlemesi | Flutter 3.47.7, Dart 3.13.5 ve JDK 17 ile başarılı |
| APK kontrolleri | Paket, sürüm adı ve kodu, asgari Android API, v2 imza doğrulaması, hizalama ve paket içindeki dört yerel veri/lisans dosyası doğrulandı |
| Android cihaz/emülatör kurulumu | Doğrulanamadı. Emülatör için KVM yoktu ve ADB, korumalı kullanıcı dizininde başlatılamadı. Temiz açılış SQLite ve Flutter testleriyle sınandı |

## APK ve imza

- APK konumu `/home/enes/LexiStep/build/app/outputs/flutter-apk/app-release.apk`.
- Paket `com.lexistep.lexistep`, sürüm adı `4.0.0`, sürüm kodu `4`, en düşük Android API `24`.
- APK SHA-256 `4a9fe4423343a13aedc55360667aee7c12e8881de82e6d017a94c42f59ab47f6`.
- V3 sertifika SHA-256 `baf4c45b33493317fc3304994e4337e66d949319c0a5bc2119e4ddca9ba786a2`.
- V4 sertifika SHA-256 `a5b5a7dd363370dbbccacfe5d821c7d2619007c690dbfa108341e82116d1d860`.

Gradle imzalama yapılandırması V3 ile aynıdır. V3 APK’sını üreten özel anahtar, bu çalışma ortamında kayıtlı konumunda bulunmadı. Yerel V4 derlemesinin sertifikası farklı olduğundan yayımlanan V3 APK’sı üzerine doğrudan Android güncellemesi yapılamaz. Bunun için V4, V3’le uyumlu özel anahtarla imzalanmalıdır.

## Git

Çalışma alanındaki `.git` boş ve yazmaya kapalıdır. V4 değişiklikleri çalışma dosyalarındadır. Korunan V3 kaynak anlık görüntüsü, V1 ve V2 etiketleriyle birlikte doğrulanmış `artifacts/wordlab-v3.bundle` dosyasındadır. Bundle’ın `main` dalı ve `v3.0.0` etiketi `6a503d3` kaydını gösterir.
