# WordLab V2 final raporu taslağı

Bu taslak İstanbul Medeniyet Üniversitesi Mobil Programlama dersi için bulunan **Final proje taslağı.pdf** belgesinin bölüm sırasını izler. Şablondaki örnek teknoloji ve ekran adları WordLab V2'in kullandığı bileşenlere uyarlanmıştır. Öğrenci bilgilerini, teslim tarihini ve dönem için geçerli kapak bilgilerini ekle.

## Ön sayfalar

- **Kapak** — Fakülte, bölüm, ders, proje adı, öğrenci numarası, ad soyad, ders sorumlusu, dönem ve tarih.
- **İçindekiler** — Başlıklardan oluştur ve son sayfa düzenine göre güncelle.
- **Tablo listesi** — Örneğin özellikler, veri tabanı tabloları, test senaryoları.
- **Şekil listesi** — Mimari, ER diyagramı ve uygulama ekran görüntüleri.
- **Kısaltmalar** — MVVM, CRUD, SQL, TTS, APK.

## Özet

WordLab V2, Türkçe konuşan öğrenciler için geliştirilen çevrimdışı bir İngilizce kelime öğrenme uygulamasıdır. Flutter ve Dart ile geliştirilen Android uygulaması SQLite'ta kelime kayıtlarını, tekrar geçmişini, quiz sonuçlarını ve yerel kullanıcı tercihlerini saklar. Uygulama 322 İngilizce–Türkçe kelime ve ifadeyi örnek cümlelerle sunar. Kullanıcı kişisel koleksiyonlar oluşturabilir, iki yönlü quizler ve aralıklı tekrar çalışabilir, yazma ve dinleme pratiği yapabilir ve ilerlemesini yerel olarak yedekleyebilir. Yazılımın doğrulanmasında Dart algoritma testleri, SQLite veri testleri ve Flutter widget testleri kullanılır.

**Anahtar kelimeler** — Flutter, SQLite, İngilizce kelime öğrenme, aralıklı tekrar, çevrimdışı uygulama.

## Summary

WordLab V2 is an offline English vocabulary learning app for Turkish speakers. The Android app uses Flutter and Dart, with SQLite storing words, review history, quiz outcomes, and local user preferences. It ships with 322 English–Turkish entries and example sentences. Learners can organize custom collections, practice with spaced-repetition flashcards and bidirectional quizzes, type answers, listen offline and back up their progress. The implementation is verified through Dart algorithm tests, SQLite tests, and Flutter widget tests.

**Keywords** — Flutter, SQLite, English vocabulary learning, spaced repetition, offline app.

## 1. Giriş

Kelime çalışırken arama, örnek cümle, tekrar ve ilerleme takibi ihtiyacını açıkla. Hedef kullanıcıyı, Android önceliğini ve çevrimdışı kullanım gereksinimini tanımla. Bu kapsamda uygulamanın hangi becerileri sunduğunu ve günlük hedefin nasıl ölçüldüğünü belirt.

## 2. Literatür taraması ve ilgili çalışmalar

Kelime kartları, aralıklı tekrar ve quiz tabanlı alıştırmaların projedeki rollerini tanımla. Öğrenci bu bölümü okuduğu ve doğruladığı çalışmalarla tamamlamalıdır. Karşılaştırma tablosu hazırlanırsa her satırda kaynak, özellikler ve WordLab V2 ile ilişki bulunmalıdır. Projenin kural tabanlı tekrar algoritmasını ve alıştırma puanını açıklarken deneysel öğrenme kazanımı iddiası için ölçüm gerekeceğini belirt.

## 3. Materyal ve metod

### 3.1 Ön yüz tasarım araçları

Flutter, Dart, Material 3, Android ve Java araç zincirini listele. MVVM, Provider ve Navigator'ın nasıl birlikte kullanıldığını [mimari diyagramla](ARCHITECTURE.md) açıkla. Algoritma, SQLite ve widget test yöntemlerini ve denenen cihazları belirt.

### 3.2 Veri tasarımı

İlişkisel modelin gerekçesini açıkla. Kelime, koleksiyon ve birleşik anahtarlı üyelik tablolarını tanıt. Profil, geçmiş, tekrar planı ve quiz kayıtlarının V1 geçişinde nasıl korunduğunu anlat. 322 başlangıç girdisinin 108 genel, 107 akademik ve 107 teknik İngilizce girdisinden oluştuğunu göster. Alanları, örnek cümleyi ve ilk açılış aktarımını tanımla.

## 4. Uygulama

### 4.1 Ön yüz tasarımı

Home, Library, Add Word, Study ve Stats hedeflerini ve ekranlar arası geçişi göster. Günlük hedef kartı, boş veya hatalı durum mesajları, açık/koyu tema ve animasyon tercihlerini açıkla.

### 4.2 Veritabanı

[ER diyagramını ve örnek sorguları](DATABASE.md) ekle. Birincil ve yabancı anahtarları, benzersiz seed anahtarını, kelime silmeyi ve tekrar kaydı sırasında uygulanan transaction'ı açıklayan örnek ver.

### 4.3 Uygulama arayüzleri

Gerçek Android ekran görüntülerini şekil numarasıyla ekle. Home, kişisel koleksiyonlar, ekleme formu, çalışma seçimi, quiz, içe aktarma önizlemesi ve istatistik için birer açıklama yaz. Görselleri kişisel veri içermeyen demo kayıtlarıyla al.

## 5. Sonuç ve tartışma

Tamamlanan gereksinimleri, gerçek test çıktısını, APK durumunu ve varsa cihazda yapılan denemeleri yaz. Otomatik SQLite ve widget testlerini gerçek Android telaffuz denemesinden ayrı raporla. İstatistiklerin hangi tablo ve formüllerden geldiğini açıkla. Örnek sınırlılıklar yerel cihaz saklaması, quiz geçmişinde yalnızca oturum toplamlarının tutulması ve telaffuz için işletim sistemi ses paketine bağlılıktır. Kullanıcı çalışması yapılırsa yöntemini ve gözlenen bulguları öğrenci eklemelidir.

## 6. Kaynakça

Kullanılan resmi kaynakların erişim tarihlerini ve uygun atıf biçimini gir. Akademik kısımlar için doğruladığın kaynakların tam künyelerini ekle.

- [Flutter öğrenme yolu](https://docs.flutter.dev/learn/pathway)
- [Flutter ve Provider ile durum yönetimi](https://docs.flutter.dev/data-and-backend/state-mgmt/simple)
- [SQLite yabancı anahtarları](https://sqlite.org/foreignkeys.html)
- [sqflite paket dokümantasyonu](https://pub.dev/packages/sqflite)
- [flutter_tts paket dokümantasyonu](https://pub.dev/packages/flutter_tts)

## 7. Ekler

Kurulum adımları, test çıktıları, V1 geçiş testi, örnek CSV ve JSON satırları, demo akışı, cihaz ekran görüntüleri ve gerekiyorsa APK bilgisi. Kaynak kod teslimini ders yönergesine göre ekle. Yapay zekâ desteği beyanı isteniyorsa aracın hangi işlerde kullanıldığını ve öğrencinin bizzat yaptığı doğrulamaları kendi çalışmasına göre yaz.
