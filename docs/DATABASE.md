# WordLab V2 SQLite modeli

```mermaid
erDiagram
    CATEGORIES ||--o{ WORDS : classifies
    WORDS ||--o{ WORD_COLLECTIONS : belongs
    COLLECTIONS ||--o{ WORD_COLLECTIONS : contains
    WORDS ||--o| WORD_PROGRESS : schedules
    WORDS o|--o{ REVIEW_HISTORY : reviewed
    WORDS ||--o| WORD_MISTAKES : accumulates
    WORD_COLLECTIONS {
        int word_id PK, FK
        int collection_id PK, FK
    }
    PROFILE {
        int id PK
        text name
        int daily_goal
        text appearance
    }
    QUIZ_SESSIONS {
        int id PK
        int completed_at
        int total
        int correct
    }
    PRACTICE_HISTORY {
        int id PK
        int practiced_at
        int correct
    }
```

| Tablo | İçerik ve silme davranışı |
| --- | --- |
| `categories` | V1 genel, akademik ve teknik sınıfları. |
| `words` | İki dil, örnekler, zorluk, CEFR, favori, sözcük türü, örnek çevirileri, eş ve zıt anlamlar, kişisel notlar. `seed_key` yerleşik kaynağı gösterir. |
| `collections` | Kişisel ad, açıklama, simge ve renk. |
| `word_collections` | Birleşik birincil anahtar aynı üyeliğin iki kez yazılmasını engeller. Her iki yabancı anahtar `ON DELETE CASCADE` kullanır. Koleksiyon silinince yalnızca üyelikler silinir. |
| `word_progress` | Kelime başına tekrar aralığı ve UTC epoch milisaniye cinsinden tekrar tarihi. Kelime silinince takvim silinir. |
| `review_history` | Kart puanı ve zamanı. Kelime silinince `word_id` boşaltılır ve geçmiş sayımlarda kalır. |
| `quiz_sessions` | Her tamamlanan çoktan seçmeli oturumun doğru ve toplam cevap sayısı. |
| `word_mistakes` | Quiz, yazma ve dinleme yanlışları için kelime başına toplam. Kartlardaki Again sayısı ayrıca geçmişten hesaplanır. |
| `practice_history` | Gönderilen yazma veya dinleme cevabının zamanı ve doğru/yanlış sonucu. |
| `profile` | Tek satırda isim, günlük hedef ve görünüm tercihi. |

Kopyalama hedefe üyelik ekler. Taşıma aynı işlemde hedefi ekler ve yalnızca kaynak üyeliğini kaldırır. Diğer koleksiyonlar, kelime ve tekrar geçmişi korunur.

```sql
SELECT c.name, COUNT(wc.word_id) AS words,
       SUM(CASE WHEN p.interval_days >= 21 THEN 1 ELSE 0 END) AS mastered
FROM collections c
LEFT JOIN word_collections wc ON wc.collection_id = c.id
LEFT JOIN word_progress p ON p.word_id = wc.word_id
GROUP BY c.id, c.name;
```

## V1 → V2 geçişi

1. Uygulama aynı `lexistep.db` dosyasını şema sürümü 2 ile açar. SQLite yabancı anahtarları bağlantı kurulurken etkinleştirilir.
2. Tek transaction içinde eski kelime ve bağlı geçmiş tabloları geçici adlara alınır. Yeni kelime tablosu boş örneğe izin verir. Kelime kimlikleri, kaynakları, örnekler, seviyeler ve favoriler aynı değerlerle kopyalanır.
3. Plan ve değerlendirme geçmişi eski kimlikleriyle kopyalanır. Geçici tablolar kaldırılır, geçmiş indeksleri yeniden kurulur. İsteğe bağlı alanlar boş değerle, koleksiyon ve yeni pratik tabloları boş olarak başlar. V1 profil ve quiz tablolarına değişiklik uygulanmaz.
4. Yükseltmede başlangıç kelimeleri tekrar eklenmez. Önceden silinmiş kelimeler geri gelmez. İşlem hata alırsa değişiklikler birlikte geri alınır.

`test/fixtures/v1.sql` teslim edilen V1 şemasını içerir. Geçiş testi gerçek SQLite dosyasında aynı kimlikleri, favoriyi, profili, planı, kelimesi silinmiş geçmişi, quiz doğruluğunu, yabancı anahtar kontrolünü ve yeniden açılmayı doğrular.

## İstatistik ölçütleri

- **Yeni** bir kart değerlendirme planı bulunmayan kelimedir. **Öğreniliyor** planı olan ve aralığı 21 günden kısa kelimedir. **Ustalaşmış** güncel aralığı en az 21 gün olan kelimedir. Again aralığı sıfırladığında kelime öğreniliyor durumuna dönebilir.
- Günlük hedef yalnızca kart değerlendirmelerini sayar. Genel etkinlik her kart puanını, bitirilen her quizi ve gönderilen her yazma veya dinleme cevabını sayar. Haftalık görünüm son yedi yerel takvim gününü kapsar.
- Seri, bugün etkinlik varsa bugünden, aksi durumda dünden geriye doğru etkinlik bulunan ardışık günlerin sayısıdır. Tekrar takvimi kart değerlendirmelerini gösterir.
- Quiz doğruluğu tamamlanan quizlerde toplam doğru cevabın toplam cevaba oranıdır. V1 quizleri kelime bazında yanlışları saklamadığı için bu quizlerden zor kelime kaydı çıkarılamaz.
