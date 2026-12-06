# WordLab V2 öğrenme rehberi

## 1. Dart ile başla

`String` metni, `int` tam sayıyı, `bool` doğru veya yanlış değerini tutar. `List<Word>` kelimeleri sıralı tutar. `Set<String>` aynı seçenek metninin tekrarını engeller. `Map<String, Object?>` SQLite satırını sütun adı ve değer olarak temsil eder.

`final` değişkenin bir kez atanmasını sağlar. `const` derleme sırasında bilinen sabitler için kullanılır. Bir listeyi `final` yapmak liste elemanlarını korumaz. Bu nedenle ViewModel paylaşılan listeleri `List.unmodifiable` ile sunar.

`DateTime?` tanımındaki soru işareti değerin boş olabileceğini belirtir. `Word.dueAt` boşsa kelimenin henüz çalışma takvimi yoktur ve kelime çalışmaya hazırdır. `enum`, seviyeler ve tekrar dereceleri gibi sınırlı seçenekleri isimlendirir.

```dart
const goal = 10;
final completed = 3;
final progress = completed / goal; // 0.3
```

`Future<T>` daha sonra gelen bir sonucu temsil eder. `await`, async fonksiyonda sonucu beklerken Flutter olay döngüsünün çalışmasını sağlar. SQLite kaydı başarısız olursa `try/catch` ile hatayı ele al. Bir `await` sonrasında ekrandan çıkılmış olabileceği için arayüze dokunmadan önce `mounted` kontrolü yap.

## 2. Flutter ekranının oluşması

`main()` uygulamayı başlatır. `FutureBuilder` veritabanının açılışını izler. Açılış başarıyla tamamlanınca `MaterialApp`, tema ve ana ekran yüklenir. Flutter'da `build` o andaki veriye uygun widget ağacını tarif eder. Bir seçim değiştiğinde Flutter ağacı yeniden değerlendirir.

`StatelessWidget` kendi etkileşim durumunu tutmaz. Örneğin `DashboardScreen`, ViewModel verisini okur. `StatefulWidget` yanındaki `State` nesnesinde geçici değerleri tutabilir. `LibraryScreen` arama metnini, `FlashcardScreen` kartın açık veya kapalı olduğunu hatırlar. `setState` değişiklikten sonra ilgili widget'ın yeniden çizilmesini ister.

`NavigationBar` ana sekmeleri değiştirir. `Navigator.push` kelime ayrıntısını yeni bir ekran olarak açar ve `pop` geri döner. Quiz bitince `pushReplacement` soru ekranının yerine sonuç ekranını koyar. Böylece geri tuşu tamamlanmış sorulara dönmez.

## 3. Uygulamanın katmanları

| Parça | Örnek | Görevi |
| --- | --- | --- |
| Model | `Word`, `Profile` | Ekranın kullanacağı değerleri tanımlar. |
| View | `WordFormScreen` | Formu gösterir ve kullanıcının kaydetme isteğini iletir. |
| ViewModel | `LearningViewModel` | Kaydetme durumunu, kelime listesini ve istatistikleri yönetir. |
| Repository | `LearningRepository` | SQL çalıştırır ve satırları Dart nesnesine dönüştürür. |
| Veritabanı kurulumu | `AppDatabase` | SQLite dosyasını açar, ilişkileri etkinleştirir ve başlangıç verisini ekler. |
| Algoritma | `scheduleReview`, `buildQuiz` | Girdilerden yeni tekrar tarihi veya quiz soruları üretir. |

`Provider`, ViewModel nesnesini widget ağacından erişilebilir yapar. `context.read` buton olayında nesneye erişir. `context.watch` değişikliklere abone olur. `context.select` yalnızca seçilen değeri izler. `notifyListeners()` değişiklik bildirimini gönderir.

Kaydetme örneğini dosyadan dosyaya izle. `WordFormScreen` boş alanları kontrol eder ve `WordDraft` oluşturur. `LearningViewModel.saveWord`, repository işlemini başlatır. Repository yazıyı ve yeni kelime listesini aynı işlem içinde tamamlar. ViewModel listeyi değiştirir ve dinleyicilere bildirir. Başarılı kayıt sonrası form önceki ekrana döner.

## 4. SQLite ve çevrimdışı veri

`categories` kategori adlarını tutar. `words.category_id` kategoriye bağlanır. `word_progress.word_id` hem birincil anahtar hem yabancı anahtar olduğu için bir kelimenin en fazla bir çalışma takvimi vardır. `review_history` her değerlendirme için ayrı satır tutar. `quiz_sessions` tamamlanan quizlerin doğru ve toplam cevap sayılarını içerir.

İlk açılışta tablolar ve 322 başlangıç kelimesi aynı oluşturma işlemi içinde eklenir. Bir dosya tekrar açıldığında `onCreate` yeniden çağrılmaz. Kullanıcı bir başlangıç kelimesini silerse uygulama o kelimeyi tekrar yüklemez. Yabancı anahtarlar her bağlantı açılışında etkinleştirilir.

`LEFT JOIN`, çalışma takvimi olmayan yeni kelimelerin de listede görünmesini sağlar. SQL içindeki `?` karakterlerine değerler ayrı argüman olarak verilir. SQLite, kullanıcı verisini SQL komutuyla karıştırmaz.

`word_collections` kelime kimliği ve koleksiyon kimliğini birlikte tutar. Her çiftten bir satır vardır. Bir üyeliği silmek kelimeyi silmez. V1 yükseltmesinde SQLite, kimlikleri ve geçmişi koruyarak örnek cümleyi isteğe bağlı yapan bir tablo kurar. [Veri modeli ve geçiş](DATABASE.md)

## 5. Öğrenme algoritmaları

Tekrar için önceki aralık gün cinsinden okunur. Önceki kayıt yoksa başlangıç aralığı sıfırdır.

| Seçim | Yeni aralık |
| --- | --- |
| Again | Aralığı sıfırla ve 10 dakika sonrasını planla. |
| Hard | Önceki gün sayısının 1 fazlası ile 1,2 katının yuvarlanmış değerinden büyük olanı kullan. Üst sınır 365 gündür. |
| Easy | Önceki gün sayısının iki katı ile 3 günden büyük olanı kullan. Üst sınır 365 gündür. |

Örnek olarak önceki aralık 10 günse Hard 12 gün, Easy 20 gün verir. Yeni zamanı ve geçmiş satırını repository aynı SQLite transaction içinde yazar. Transaction hata verirse her iki yazı da geri alınır. Bu kurallar proje için seçilmiş basit bir öğrenme yaklaşımıdır.

Quiz oluşturucu kelimeleri karıştırır ve seçilen yön, koleksiyon, zorluk ve oturum boyutunu uygular. Soruda bir doğru cevap ve en çok üç farklı çeldirici bulunur. Aynı sorunun kayıtlı diğer doğru karşılıkları çeldirici olarak kullanılmaz. İki geçerli seçenek bulunamazsa soru atlanır. ViewModel cevabı kilitler, doğru indeksle karşılaştırır ve tamamlanan oturumu kaydeder. Yazma ve dinleme modunda büyük/küçük harf, boşluk ve noktalama sadeleştirilir.

## 6. İstatistik ve telaffuz

Günlük hedef flashcard değerlendirme sayısıdır. Cihazın yerel gün başlangıcından sonraki günün başlangıcına kadar olan kayıtlar sayılır. Bir günde 4 değerlendirme ve hedef 10 ise ilerleme yüzde 40'tır. Zamanlar SQLite'ta epoch milisaniyesi olarak tutulur.

Quiz doğruluğu `toplam doğru / toplam cevap × 100` formülüyle hesaplanır. Örneğin bir quiz 2/2 ve diğeri 3/8 ise toplam doğruluk 5/10, yani yüzde 50'dir. Hiç tamamlanmış quiz yoksa yüzde için çizgi gösterilir.

`PronounceButton`, `PronunciationService` üzerinden Android cihazındaki İngilizce çevrimdışı sesi çağırır. Ses paketi yoksa ekran kurulum gereksinimini bildirir. Android ayarlarından bir ses paketi indirildikten sonra telaffuz çevrimdışı denenebilir.

## 7. Kendi başına doğrula

1. `flutter analyze` çalıştır ve bir linter uyarısının ne anlama geldiğini açıkla.
2. `test/spaced_repetition_test.dart` içinde 365 günlük üst sınırın nasıl test edildiğini bul.
3. Testlerde `AppDatabase.open` fonksiyonuna FFI factory verildiği yeri bul ve aynı şemanın nasıl kullanıldığını göster.
4. Bir kelime ekle, favoriye ekle ve uygulamayı yeniden aç. Kayıtların ve temanın kalıcı olduğunu doğrula.
5. Bir flashcard puanla, hedef sayısına bak ve bir quiz tamamladıktan sonra doğruluk yüzdesini elle hesapla. 21 günlük güncel aralığa ulaşan bir kelimenin ustalaşmış göründüğünü kontrol et.
6. Aynı kelimeyi iki koleksiyona ekle. Birini sil ve diğerinde kelimenin hâlâ bulunduğunu doğrula.
7. Örnek CSV'yi önizle ve tam yedeği al. [İçe aktarma şablonu](IMPORT_TEMPLATE_TR.md)

[Flutter öğrenme yolu](https://docs.flutter.dev/learn/pathway) · [Provider ile durum yönetimi](https://docs.flutter.dev/data-and-backend/state-mgmt/simple)
