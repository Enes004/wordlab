# Sözlü sınav hazırlığı

1. **LexiStep hangi problemi çözüyor?** Türkçe konuşan bir öğrenci İngilizce kelimeleri arayabilir, örneklerini ve telaffuzlarını inceleyebilir, kartlarla tekrar yapabilir ve çoktan seçmeli quiz çözebilir.
2. **Uygulama açılırken ne olur?** `LexiStepApp` SQLite'ı açar. `LearningViewModel` başlangıç listesini, profili ve istatistikleri yükler. `FutureBuilder` sonucu izler ve uygun ekranı gösterir.
3. **MVVM'nin üç parçası nedir?** Model veriyi tanımlar, View ekranı gösterir, ViewModel ekran verisini ve kullanıcı aksiyonlarını yönetir. Repository SQLite erişimini üstlenir.
4. **Hangi durum widget içinde tutulur?** Arama metni, form kontrolcüleri, sekme seçimi ve kartın görünür yüzü geçici arayüz durumudur. Kelimeler, profil ve istatistik ise ViewModel üzerinden paylaşılır.
5. **Provider ne yapar?** ViewModel'i widget ağacına sunar. Bir ekran `watch` ile değişiklikleri dinleyebilir ve `read` ile aksiyon çağırabilir.
6. **Bir widget'ı hangi çağrı yeniler?** Yerel etkileşim için `setState`, ViewModel değişikliği için `notifyListeners` kullanılır. `context.select` seçilen değere göre yenilenmeyi sınırlar.
7. **Sekme geçişi ile rota geçişi nasıl ayrılır?** `NavigationBar` ve `IndexedStack` ana sekmeler içindir. `Navigator.push` ayrıntı, form ve çalışma ekranlarını açar.
8. **Kart animasyonu ne zaman çalışır?** `AnimatedSwitcher` anahtarı kelime ID'si ve açık/kapalı durumundan oluşur. Anahtar değişince yeni kart yüzü görünürken önceki yüz kaybolur.
9. **Neden `FutureBuilder` içinde veritabanını her `build` çağrısında açmıyoruz?** Önceden tutulan `Future` aynı açılış sonucunu sağlar. Kullanıcı Retry seçerse yeni bir açılış işlemi başlatılır.
10. **SQLite'ta bir kelimenin neden en fazla bir çalışma takvimi var?** `word_progress.word_id` birincil anahtar olduğundan değeri tekrarlanamaz ve aynı zamanda geçerli bir kelimeye bağlanır.
11. **Kelime silince hangi veriler etkilenir?** Tekrar takvimi silinir. `review_history.word_id` boş olur ve geçmiş puan günlük ya da toplam sayıya katkısını sürdürür.
12. **İlk kurulum verisi nasıl tekrar eklenmez?** Seed yalnızca `onCreate` sırasında eklenir. Stable `seed_key` için `UNIQUE` kısıtı vardır. Mevcut veritabanı açıldığında bu işlem çalışmaz.
13. **Transaction nasıl bir sorunu çözer?** Takvim yazılırken geçmiş ekleme başarısız olursa birlikte geri alınır. Bu, tekrar tarihi ve sayaç arasında tutarsızlık oluşmasını önler.
14. **`LEFT JOIN` neden kullanılır?** Takvimi olmayan yeni kelimeler de kütüphanede gösterilir. O kelimenin `due_at` değeri boş kalır.
15. **Günlük ilerleme nasıl hesaplanır?** Günün yerel başlangıcından bir sonraki günün başlangıcına kadar girilmiş review kayıtları sayılır ve hedefe bölünür.
16. **Hard ve Easy nasıl ayrılır?** Hard aralığı yaklaşık yüzde 20 ve en az bir gün artırır. Easy aralığı ikiye katlar ve en az üç gün verir. İkisi de 365 günü aşmaz.
17. **Again seçilince ne olur?** Aralık sıfırlanır ve 10 dakika sonrasına tekrar konur. Kart tekrar zamanı geldiğinde sonraki uygun oturumun başlarında yer alabilir.
18. **Quiz seçenekleri nasıl hazırlanır?** Liste karıştırılır, her soru için bir hedef Türkçe karşılık ve üç farklı çeldirici seçilir. Aynı İngilizce ifadenin kayıtlı diğer anlamlarını çeldirici listesinden çıkarırız.
19. **Toplam quiz doğruluğu nedir?** Tüm tamamlanan oturumlardaki doğru cevapların toplamı, cevaplanan soru toplamına bölünür. Böylece farklı uzunluktaki quizler soru sayısına göre ağırlık alır.
20. **Offline telaffuz için ne gerekir?** Android'de ağ gerektirmeyen ve yüklü bir İngilizce ses gerekir. `flutter_tts` bu sesi platform motoruna iletir. Ses yoksa kullanıcıya açıklama gösterilir.
21. **Testlerde SQLite nasıl çalışır?** Aynı `AppDatabase` şemasına FFI veritabanı factory'si verilir. CRUD, kalıcı seed davranışı, ilişkiler, işlemler ve sayımlar gerçek SQLite üzerinde denenir.
22. **Otomatik testlerin gösteremediği bir şey nedir?** Bir fiziksel Android cihazda hoparlörden doğru sesin çıkması, cihazdaki yüklü ses ve Android motoruna bağlıdır. Ses motoru çağrıları otomatik olarak sınanabilir ve gerçek ses cihazda dinlenebilir.
23. **Gelecekte yeni bir alan eklersek ne yaparız?** Şema sürümünü artırıp `onUpgrade` geçişi yazarız. Eski veritabanı dosyasıyla yeni alanın açılışta eklendiğini test ederiz.
24. **SQLite seçiminin gerekçesi nedir?** Kategoriler, kelimeler ve çalışma olayları ilişkisel veridir. SQLite cihazda çalışır, yabancı anahtarları ve birden fazla yazıyı kapsayan transaction'ları destekler.
25. **Öğrenme etkinliği test edilmiş mi?** Otomatik testler yazılım davranışını doğrular. Kelime öğrenme başarısı ölçümü için öğrenci katılımcıları ve bir çalışma protokolü gerekir.
