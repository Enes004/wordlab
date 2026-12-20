# WordLab V5 veritabanı (şema sürümü 4)

`AppDatabase.open`, sandbox içindeki `lexistep.db` dosyasını SQLite şema sürümü 4 ve yabancı anahtar denetimi açık olarak başlatır. [Şema ve geçiş kodu](../lib/database/app_database.dart)

```mermaid
erDiagram
    WORDS ||--o{ WORD_COLLECTIONS : "üyelik"
    COLLECTIONS ||--o{ WORD_COLLECTIONS : "üye kelime"
    WORDS ||--o| WORD_PROGRESS : "plan"
    WORDS o|--o{ REVIEW_HISTORY : "puan"
    WORDS o|--o{ ACTIVITY : "eski etkinlik"
    WORDS {
        int id PK
        string english
        string turkish
        string example
        string source
        string source_key UK
        string level
        string part_of_speech
        string sense
        string english_key
        string turkish_key
        bool mastered
        bool excluded
    }
    COLLECTIONS {
        int id PK
        string name UK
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
    REVIEW_HISTORY {
        int id PK
        int word_id FK
        int reviewed_at
        int next_review_at
        string rating
        string mode
    }
    ACTIVITY {
        int id PK
        int word_id FK
        int occurred_at
        int total
        int correct
        string kind
        string rating
    }
    PREFERENCES {
        int id PK
        string appearance
    }
    DATASET_VERSIONS {
        string version PK
    }
```

## Anahtarlar ve CRUD

Birincil anahtar, bir satırın benzersiz kimliğidir. Yabancı anahtar, başka tablodaki satıra bağlanır. `word_collections` tablosundaki `PRIMARY KEY(word_id, collection_id)` aynı üyeliği iki kez kaydetmeyi engeller. Bu çoktan çoğa ilişki bir kelimenin birkaç grupta, bir grubun da birçok kelimede kullanılması demektir.

Kişisel kelime ekleme, okumak için arama, düzenleme ve onaylı silme CRUD akışını oluşturur. Düzenleme kelimeyle üyeliklerini tek işlemde yazar. Grup silinince üye kelimeler kalır ve grup bağlantıları `ON DELETE CASCADE` ile kalkar. Kişisel kelime silinince ilişkiler ve tekrar planı silinir. Geçmişin kelime bağlantısı `ON DELETE SET NULL` ile boşalır, etkinlik sayıları korunur. SQL parametreleri arama girdisini veri olarak geçirir. `english_key` ve `turkish_key` boşluk ve harf normalizasyonu yapılmış arama alanlarıdır. [Repository kaynak dosyası](../lib/repositories/learning_repository.dart)

## V3 → V4

1. V3 tabloları yerinde genişletilir. Kimlikler, örnekler, üyelikler, tekrar tarihleri ve tema saklanır.
2. V3 kelimeleri kişisel kaynakla başlar, seviye alanları boş kalır ve normalize edilmiş arama anahtarları hesaplanır. V3’ün 21 gün ve üzeri aralığı olan kayıtları V4’ün öğrenildi durumuna taşınır.
3. Puan içeren eski etkinlikler `review_history` tablosuna yansıtılır. V3 her puan için ayrı sonraki tarih saklamadığı için bu alan eski kayıtlarda boştur. Günlük toplam eski etkinlikler ile V4 puan kayıtlarını birer kez sayar.
4. İlk V4 açılışında yerel kitaplık kurulumu ayrı bir işlem olarak çalışır. Bir kaynağın sabit anahtarı aynı kelimenin aynı SQLite kimliğini kullanmasını sağlar. Kurulum işareti kelimelerle aynı işlemde yazılır.

V1 ve V2 veritabanları mevcut V3 geçişini kullanır. Bu yol V1/V2 başlangıç kayıtları için tarihsel özet denetimini, kişisel kayıtlar için kimlik ve ilişki korumasını sürdürür. Geçiş hatasında SQLite işlemi geri alır.

## Öğrendi ve hariç tuttu durumları

`mastered` geri alınabilir öğrenildi işaretidir. `excluded` hazır kelimeler için yumuşak silmedir. Her ikisi de kelimeyi normal kuyruk dışına alır. Hazır kelimeyi hariç tutmak öğrenildi işaretini kaldırır. Geri getirme, saklanan tekrar tarihini kullanır. İlerleme yüzdesi öğrenilen / (etkin + öğrenilen) hesabıyla bulunur. Hariç tutulanlar hesap dışındadır.
