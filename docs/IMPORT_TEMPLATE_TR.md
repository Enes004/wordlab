# WordLab içe aktarma ve yedek şablonu

**Library → Import & backup** bölümünde CSV veya JSON dosyası seçin ya da metin yapıştırın. Önizlemede geçerli kayıtları, atlanan satırları ve koleksiyon üyeliği değişikliklerini kontrol edip **Confirm import** düğmesine basın. Dosyalar UTF-8 olmalıdır. Android dosya seçicisi üzerinden okuma sınırı 8 MiB'dir.

## CSV

`english` ve `turkish` başlıkları zorunludur. Aşağıdaki isteğe bağlı sütunlar eklenebilir. Virgül, çift tırnak veya satır sonu içeren değerleri çift tırnak içine alın. İçerideki çift tırnakları iki kez yazın.

```csv
english,turkish,example,level,part_of_speech,example_translation,cefr,synonyms,antonyms,notes
investigate,araştırmak,We investigate the question.,intermediate,verb,Soruyu araştırıyoruz.,B1,examine,,Akademik yazım
```

`level` için `beginner`, `intermediate`, `advanced` kullanın. `cefr` değerleri A1, A2, B1, B2, C1 ve C2'dir. Zorluk boşsa CEFR'den türetilir. İkisi de boşsa başlangıç zorluğu kullanılır.

## JSON

`words` alanı olan bir nesne ya da doğrudan kelime listesi kabul edilir. Koleksiyon adları, üyelikleri kurmak için kullanılır. `icon` için 0–5, `color` için 0–4 kullanın.

```json
{
  "collections": [
    {"name": "Akademik", "description": "Makale kelimeleri", "icon": 1, "color": 0}
  ],
  "words": [
    {"english": "investigate", "turkish": "araştırmak", "cefr": "B1",
     "favorite": true, "collections": ["Akademik"]}
  ]
}
```

Büyük/küçük harf ve fazladan boşluklar temizlendikten sonra İngilizce ve Türkçe çifti aynıysa yeni bir kelime oluşturulmaz. JSON üyelikleri mevcut eşleşmeye eklenebilir. Var olan kayıtların metni, favorisi ve ilerlemesi korunur. Aynı İngilizce sözcük farklı anlamlarla kaydedilebilir.

## Yapıştırma

Her satırda tek kelime-anlam çifti girin. Alanları sekme ya da boşluklu dik çizgiyle ayırın.

```text
apple | elma
pear | armut
```

## Dışa aktarma ve geri yükleme

**Vocabulary and collections** taşınabilir bir JSON dosyası üretir. Yeni kurulumdaki eşleşen başlangıç kelimelerine koleksiyon üyeliği eklemek için bunu içe aktarabilirsiniz. **Full backup** yerleşik kaynaklar, profil, koleksiyonlar, geçmiş, favoriler ve takvimler dahil tüm yerel tabloları içerir. Her iki dışa aktarımı Android dosya seçicisiyle kaydedebilir veya paylaşım menüsüyle gönderebilirsiniz.

**Restore backup** yalnızca eksiksiz WordLab V2 yedeği kabul eder ve onaydan sonra mevcut yerel verilerin yerini alır. Doğrulama ya da yabancı anahtar kontrolü başarısız olursa değişiklikler geri alınır. Geri yüklemeden önce mevcut verilerin bir yedeğini kaydedin.
