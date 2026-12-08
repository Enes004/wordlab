# Sözlü sınav hazırlığı

**MVVM bu projede nasıl uygulanıyor?** Ekranlar form, liste ve gezinme bileşenlerini sunar. `LearningViewModel` defter durumunu, `StudySession` çalışma adımlarını yönetir. Repository veritabanına erişir. Model sınıfları kelime ve koleksiyon verisini temsil eder.

**Provider ile ChangeNotifier ne yapar?** Provider bir ViewModel örneğini widget ağacına verir. ViewModel, veri değiştiğinde `notifyListeners` çağırır. `context.watch` kullanan ekran yeniden çizilir. İşlem çağrısı için `context.read` yeterlidir.

**Koleksiyon ilişkisi nasıl kurulur?** `word_collections` tablosunda kelime ve koleksiyon kimlikleri birleşik birincil anahtardır. Bu yapı aynı kelimenin birden fazla koleksiyonda yer almasını sağlar. Koleksiyon silinirse üyelik satırları yabancı anahtar kuralıyla silinir ve kelime kaydı kalır.

**Geçiş kullanıcı verisini nasıl koruyor?** Tarihsel anahtar ve özgün satırın SHA-256 özeti birlikte eşleşirse, kişisel değişiklik işareti taşımayan başlangıç kaydı kaldırılır. Kelimenin metni aynı olsa bile başlangıç anahtarı olmayan kişisel kayıt korunur. İşlem başarısız olursa SQLite geçişi geri alır.

**Aralıklı tekrar nasıl çalışıyor?** Repository, kelimenin önceki gün aralığını okuyup puana göre yeni tekrar zamanını hesaplar. Plan ve etkinlik aynı SQLite işleminde yazılır. Öğrenilen kelime sayısı aralığı en az 21 güne ulaşan kayıtları içerir.

**İki kelimeli koleksiyonla test yapılabilir mi?** İki farklı soru ve geçerli çeldirici bulunduğunda iki seçenek kullanılır. Alternatif bir doğru cevap çeldirici yapılmaz. Tek kelime kart ve yazma modunda çalışılabilir.

**Günlük etkinlik nasıl hesaplanır?** Cihazın yerel gününün başlangıcı ve ertesi günün başlangıcı milisaniyeye çevrilir. SQLite bu aralıktaki cevap sayılarını toplar.

**Uygulama çevrimdışı nasıl okur?** Flutter TTS, cihazda yüklü İngilizce sesleri sorgular. Çevrimdışı bir ses varsa kullanır. Kullanılabilir ses yoksa arayüz kısa bir bildirim gösterir.

**Hangi testler neyi kanıtlar?** SQLite testleri şema, geçiş, yabancı anahtar ve işlemleri kontrol eder. Widget testleri Türkçe arayüzde kayıt, koleksiyon ve üç çalışma modunu çalıştırır. Algoritma testleri cevap ve tekrar hesaplarını, ses testi platform kanalına iletilen ses seçimini doğrular.
