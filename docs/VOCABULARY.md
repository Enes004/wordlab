# CEFR kelime setleri ve Türkçe kapsam

Oxford 3000 ve 5000 için uygulama içine gömme ve yeniden dağıtım izni doğrulanamadı. A1–B2 düzeyleri CEFR-J 1.5, C1–C2 düzeyleri Octanove 1.0 kaynaklarından gelir. [Oxford listeleri](https://www.oxfordlearnersdictionaries.com/wordlists/oxford3000-5000) · [Open Language Profiles koşulları](https://github.com/openlanguageprofiles/olp-en-cefrj)

| Düzey | Kaynak | Ham satır | Tekil kayıt | Türkçe karşılığı bulunan | Karşılığı eksik | Kapsam |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| A1 | CEFR-J | 1.164 | 1.164 | 1.148 | 16 | %98,63 |
| A2 | CEFR-J | 1.411 | 1.411 | 1.234 | 177 | %87,46 |
| B1 | CEFR-J | 2.446 | 2.446 | 2.025 | 421 | %82,79 |
| B2 | CEFR-J | 2.778 | 2.778 | 2.040 | 738 | %73,43 |
| C1 | Octanove | 1.111 | 1.093 | 648 | 445 | %59,29 |
| C2 | Octanove | 1.025 | 1.015 | 627 | 388 | %61,77 |
| **Toplam** | | **9.935** | **9.907** | **7.722** | **2.185** | **%77,94** |

Kapsam, Türkçe karşılığı bulunan kayıt sayısının tekil kayıt sayısına oranıdır. Özgün karşılık sayıları A1’den C2’ye sırasıyla 95, 20, 2, 4, 61 ve 154’tür. Kalan karşılıklar otomatik kaynak eşlemesiyle seçildi. Otomatik eşlemelerin hepsi uzman tarafından tek tek değerlendirilmedi. Bağlama göre bir başlığın daha yaygın bir karşılığı veya başka geçerli anlamları bulunabilir.

## Kaynak ve lisans kaydı

- **CEFR-J.** The CEFR-J Wordlist Version 1.5. Derleyen Yukio Tono, Tokyo University of Foreign Studies. Telif hakkı Tono Laboratory at TUFS. Atıf şartıyla araştırma ve ticari kullanım. [Dağıtılan 1.5 sürümü](https://github.com/openlanguageprofiles/olp-en-cefrj/blob/master/cefrj-vocabulary-profile-1.5.csv) · [Resmî koşullar ve feragat](https://cefr-j.org/download.html)
- **Octanove.** Octanove Vocabulary Profile C1/C2, version 1.0, Octanove Labs. Kaynak ve WordLab kelime seti uyarlaması CC BY-SA 4.0. [Kaynak](https://github.com/openlanguageprofiles/olp-en-cefrj/blob/master/octanove-vocabulary-profile-c1c2-1.0.csv) · [Lisans](https://creativecommons.org/licenses/by-sa/4.0/)
- **İngilizce Vikisözlük.** Türkçe karşılıklar, katkıda bulunanların Wiktextract ile Kaikki.org üzerinden çıkarılmış çeviri alanlarından seçildi. Uyarlanan karşılıklar CC BY-SA 4.0. Katkı geçmişi, ilgili İngilizce başlığın Vikisözlük sayfasında görülebilir. [Kaikki İngilizce](https://kaikki.org/dictionary/English/) · [Wikimedia kullanım şartları](https://foundation.wikimedia.org/wiki/Policy:Terms_of_Use) · [Wiktextract yayını](https://aclanthology.org/2022.lrec-1.140/)
- **KeNet ve Princeton WordNet.** `kenet` işaretli karşılıklar, Starlang Software KeNet Türkçe eş anlam kümelerinin CC BY-SA 4.0 kapsamında uyarlanmış sözcükleridir. Eşlemede Princeton WordNet 3.1 başlık dizini kullanıldı. Princeton lisans metni APK içinde ve projede bulunur. [KeNet](https://github.com/StarlangSoftware/TurkishWordNet-Js) · [KeNet akademik açıklaması](https://aclanthology.org/2021.gwc-1.19/) · [Princeton WordNet](https://wordnet.princeton.edu/license-and-commercial-use) · [WordNet 3.1 lisansı](../assets/vocabulary/WORDNET-LICENSE.txt)

İngilizce başlıklar, düzeyler ve varsa Octanove anlam notları kaynaklardan gelir. Uyarlama, tablo biçimini değiştirir, yinelenen satırları birleştirir, gösterim için bir yazım seçer ve Türkçe karşılık ekler. İngilizce sözlük tanımı veya örnek cümle alınmadı. Cihazdaki atıf metni Ana Sayfa’da **Kaynaklar ve lisanslar** düğmesiyle açılır. [Paketlenen lisans ve atıf metni](../assets/vocabulary/NOTICE.txt)

## İşleme ve denetim

1. İki özgün CSV, `tools/vocabulary_sources/` içinde saklanır. Betik bütün satırları okur.
2. Kaynak, boşluk ve harf normalizasyonu yapılan başlık, sözcük türü, CEFR derecesi ve anlam notundan kalıcı kimlik hesaplanır. Birbirine eşit 28 Octanove satırı birleştirildi. Aynı başlığın farklı sözcük türleri ve anlam notları ayrı kaldı.
3. Özgün karşılık listesi önceliklidir. Kalan satırlarda İngilizce Vikisözlük’te başlık ve sözcük türü eşleşmesi aranır. Kaynak anlam notu varsa not eşleşmesi gerekir. Biçim denetimi ve etiket süzgeci boş, geçersiz, eskimiş veya nadir olarak etiketlenen karşılıkları eleyebilir.
4. Not bulunmayan, eşleşmesiz satırlarda Princeton WordNet 3.1’in ilk anlam kümesine eş anlamlı bağla ilişkili bir KeNet sözcüğü aranır. Sözcük ve sözcük türü eşleşmesi gerekir.
5. Yerel JSON dosyaları tüm tekil kaynak kayıtlarını içerir. Karşılığı bulunmayan kayıtlar boş değerle saklanır. SQLite kurulumu çalışma motoruna yalnızca geçerli ve boş olmayan karşılıkları alır.
6. Otomatik test varlıklardaki anahtarların benzersizliğini ve altı düzeyin sayılarını SQLite kayıtlarıyla karşılaştırır. Yeniden açma ve veri kurulumunun tekrarlanması kimlikleri ve kullanıcı durumunu korur.

`tools/build_vocabulary.py` bir geliştirme betiğidir. Cihazın kelime yüklemek için ağ erişimine ihtiyacı yoktur. Tekrar üretmek için iki CSV’yi girdi klasörüne kopyala, `en.jsonl.gz`, `turkish_wordnet.xml` ve açılmış `WordNet-3.1/dict/` dizinini ekle. Sonra `python3 tools/build_vocabulary.py <girdi-klasörü>` çalıştır. Özgün çeviriler `tools/vocabulary_overrides.tsv` içindedir.

| Ek girdi | Bu derlemede kullanılan SHA-256 |
| --- | --- |
| [Kaikki İngilizce JSONL](https://kaikki.org/dictionary/English/kaikki.org-dictionary-English.jsonl.gz) | `4d03b6cba283744756c57ff661c2c6cbfe34fcf8ff513a966576cf7d97e91a99` |
| [KeNet Türkçe XML](https://github.com/StarlangSoftware/TurkishWordNet-Js/blob/master/turkish_wordnet.xml) | `afe256845a8e8d26ab097eb8efda9627aae61c8018cba69b566adc19699593f5` |
| [WordNet 3.1 arşivi](https://wordnetcode.princeton.edu/wn3.1.dict.tar.gz) | `3f7d8be8ef6ecc7167d39b10d66954ec734280b5bdcd57f7d9eafe429d11c22a` |
