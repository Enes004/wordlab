# Çalışma ve aralıklı tekrar

**Öğren** sekmesi zamanı gelen tekrarları, tüm kişisel kelimeleri, seçilen grubu, seçilen CEFR setini veya zorlanılan kelimeleri açar. Zamanı gelen tekrarlar seçimi kütüphaneleri birlikte kullanır. Grupta ayrıca kişisel üyeler veya hazır setlerden eklenen üyeler seçilir. Zorlanılanlar, geçmişindeki son puan Hatırlamıyorum veya Zor olan kelimelerdir. Kütüphane ya da düzey seçimi bu kapsama da uygulanır. Zorlandığım kelimeler seçildiğinde bu kelimeler planlanan tarihten önce de çalışılabilir.

Normal oturumda önce zamanı gelenler, ardından seçilen 10, 20 ya da 50 yeni kelime gelir. Geleceğe planlanmış kelimeler, öğrenilenler ve listeden kaldırılanlar normal kuyruğa girmez. Hazır kelimenin gruba üye olması, kaynak kimliğini ve öğrenme geçmişini korur.

Varsayılan yön Türkçe → İngilizce. Ters yön İngilizce → Türkçe. Tek kelimeyle kart ve yazma çalışılır. Çoktan seçmeli test iki ile dört farklı seçenek üretir. Aynı sorunun başka bilinen cevapları seçenek havuzunda çeldirici olarak kullanılmaz. Yeterli farklı cevap yoksa uygulama bildirim verir. İngilizce okunuş için cihazda çevrimdışı İngilizce ses gerekir.

## Dört puan

| Sıra | Puan | Sonraki tekrar |
| --- | --- | --- |
| 1 | Hatırlamıyorum | Şimdi. Kelime oturumun sonuna taşınır |
| 2 | Kolay | 7 gün sonra |
| 3 | Orta | 3 gün sonra |
| 4 | Zor | 1 gün sonra |

Kartta cevap açılır. Yazma ve çoktan seçmeli testte önce cevap değerlendirilir, ardından kullanıcı aynı dört puandan birini seçer. Hatırlamıyorum, o kelimeyi bekleyen listenin sonuna tek kopya olarak taşır. Başka kelime varsa sırada önce o gösterilir. **Bitir** ile oturum kapandığında unutulan kelimenin tekrar tarihi gelmiş olarak kalır.

```dart
DateTime scheduleReview(ReviewRating rating, DateTime now) =>
    now.add(Duration(days: rating.days));
```

`now` dışarıdan verildiği için test saati sabitlenebilir. Her V4 puanında SQL işlemi mevcut planı günceller ve puanı, zamanını, sonraki tarihi ve çalışma modunu geçmişe yazar. [Algoritma](../lib/algorithms/spaced_repetition.dart) · [Oturum kuyruğu](../lib/viewmodels/study_session.dart)
