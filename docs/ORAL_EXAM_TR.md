# WordLab V2 sözlü sınav soruları

| Soru | Kısa cevap |
| --- | --- |
| MVVM katmanları nerede? | Flutter ekranı View, `LearningViewModel` ve `QuizViewModel` durum yöneticileri, `Word` ve `WordCollection` model, `LearningRepository` veriye erişim katmanıdır. |
| Provider ne zaman ekranı yeniden çizer? | `notifyListeners` çağrısından sonra `watch` kullanan aboneler güncellenir. `read` olay anında erişir. |
| Ortadaki Add Word nasıl çalışır? | `NavigationBar` seçimi form rotasına yönlendirir. `IndexedStack` önceki sekmenin durumunu saklar. |
| Hangi alanlar zorunlu? | İngilizce kelime ve Türkçe anlam. Aynı normalleştirilmiş çift yeni kayıt oluşturamaz. |
| Bir kelime birden çok koleksiyona nasıl girer? | `word_collections` her kelime-koleksiyon çifti için bir satır tutar. İki sütun birlikte birincil anahtardır. |
| Koleksiyon silinince ne olur? | Yabancı anahtar koleksiyona bağlı üyelikleri siler. Kelime ve tekrar geçmişi kalır. |
| Kopyalama ve taşıma işlemleri nasıl ayrılır? | İkisi de hedef üyeliği ekler. Taşıma aynı SQLite işleminde kaynak üyeliğini de kaldırır. |
| V1 yükseltmesinde niçin tablo yeniden kuruluyor? | Eski örnek cümle denetimi boş değeri reddediyordu. Yeniden kurma bu denetimi kaldırır ve bağlı kayıtları aynı kelime kimlikleriyle kopyalar. |
| Transaction neyi korur? | Birden fazla yazının birlikte tamamlanmasını sağlar. Örneğin kart takvimi yazılıp geçmiş yazımı başarısız olursa ikisi de geri alınır. |
| İki kelimeli quiz nasıl çalışır? | İki farklı geçerli seçenek yeterlidir. Normalleştirilmiş tekrarlar ve aynı sorunun başka doğru karşılıkları seçilmez. |
| Yazma cevabı nasıl karşılaştırılır? | Harf büyüklüğü, fazla boşluk ve cümle sonu noktalaması sadeleştirilir. Sonuç kabul edilen İngilizce karşılıklarla karşılaştırılır. |
| Aralıklı tekrar kuralları nelerdir? | Again 10 dakika ve sıfır gün, Hard küçük bir artış, Easy en az üç gün ve sonra iki kat artış verir. Üst sınır 365 gündür. |
| Ustalaşma nasıl sayılır? | Güncel tekrar aralığı 21 gün veya üzeridir. Sonraki Again incelemeyi yeniden öğrenme aşamasına alabilir. |
| Seri ve quiz doğruluğu nereden gelir? | Seri ardışık yerel etkinlik günlerini sayar. Quiz doğruluğu tamamlanan quizlerde toplam doğru sayısının toplam cevaba oranıdır. |
| İçe aktarma ile geri yükleme arasındaki fark nedir? | İçe aktarma sözcükleri ve üyelikleri birleştirir. Yedek geri yükleme doğrulama ve onaydan sonra tüm yerel tabloları değiştirir. |
| Dinleme çevrimdışı nasıl çalışır? | Cihazda kurulu, ağ gerektirmeyen bir İngilizce ses seçilir. Kurulu ses yoksa kullanıcıya durum bildirilir. |
| APK'nın V1 üstüne kurulması neye bağlı? | Paket kimliği ve imza eşleşmeli, sürüm kodu artmalıdır. Veritabanı geçişi açılış sırasında çalışır. |
