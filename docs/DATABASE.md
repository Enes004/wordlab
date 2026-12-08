# WordLab V3 veritabanı

Veri Android’in uygulamaya özel dizinindeki `lexistep.db` dosyasında saklanır. Şema sürümü 3’tür. Yeni veritabanında varsayılan tema tercihi dışında başlangıç verisi yoktur.

```mermaid
erDiagram
    WORDS ||--o{ WORD_COLLECTIONS : "üyelik"
    COLLECTIONS ||--o{ WORD_COLLECTIONS : "üye kelime"
    WORDS ||--o| WORD_PROGRESS : "tekrar planı"
    WORDS o|--o{ ACTIVITY : "çalışma kaydı"
    WORDS {
        int id PK
        string turkish
        string english
        string example
    }
    COLLECTIONS {
        int id PK
        string name
    }
    WORD_COLLECTIONS {
        int word_id PK,FK
        int collection_id PK,FK
    }
    WORD_PROGRESS {
        int word_id PK,FK
        int interval_days
        int due_at
    }
    ACTIVITY {
        int id PK
        int word_id FK
        int occurred_at
        string kind
        string rating
        int total
        int correct
    }
    PREFERENCES {
        int id PK
        string appearance
    }
```

`word_collections` bir kelimeyi birden çok koleksiyona bağlar. Koleksiyon silinince üyelikler kalkar ve kelimeler kalır. Kelime silinince üyelikler ve tekrar planı silinir. Günlük çalışma kaydının kelime bağlantısı boşaltılır, etkinliğin kendisi korunur.

## Eski verinin geçişi

1. SQLite eski tabloları yeniden adlandırır ve yeni şemayı kurar. sqflite tüm yükseltmeyi tek işlemde çalıştırır.
2. Başlangıç kelimesini kaldırmak için tarihsel `seed_key` ve özgün satır özeti birlikte doğrulanır. Özet kategori kimliği, eski düzey, İngilizce kelime, Türkçe anlam ve örnek cümleyi kapsar. V3, özgün kelime listesinin yerine yalnızca bu SHA-256 özetlerini taşır.
3. Anahtarı bulunmayan veya tanınmayan satırlar, içeriği değişen satırlar, V2 ek alanlarında değer bulunan kelimeler, favoriler ve koleksiyon üyeleri korunur. Aynı metni kendisi kaydetmiş kullanıcının satırı kendi kimliğiyle taşınır.
4. Korunan kelimenin kimliği, örneği, üyelikleri ve tekrar planı taşınır. V2 tekrar kayıtları, yazma denemeleri ve test sonuçları `activity` tablosuna aktarılır. Eski test ve yazma kayıtları kelime bağlantısını içermediği için bu kayıtların `word_id` değeri boştur. Başlangıç kelimesine ait tekrar geçmişi, bağlantısı boş bir etkinlik olarak kalır. V2’de korunan kelimelere ait tarihsiz hata sayaçları da saklanır ve bugünkü çalışma sayısına eklenmez.
5. Tema tercihi taşınır ve eski şema kaldırılır. V3’te desteklenmeyen alanların değerleri yeni şemaya aktarılmaz.

Geçişin tamamlanması hata alırsa SQLite işlemi geri alır. V3 bir kaydın geçmişte düzenlenip tamamen özgün hâline getirildiğini, V2’de düzenleme zamanı tutulmadığı için ayırt edemez.
