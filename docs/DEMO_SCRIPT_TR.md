# LexiStep demo akışı

## Hazırlık

Uygulamayı bir Android telefona veya emülatöre yükle. Sistem ayarlarından çevrimdışı İngilizce ses paketinin yüklü olduğunu kontrol et. Sunumdan önce `flutter analyze` ve `flutter test` sonuçlarını hazır et. Yeni veya önceden kullanılmış bir veritabanı açabilirsin. Başlangıç değerlerini ekranda gördüğün haliyle anlat.

| Süre | Eylem | Gösterilecek davranış |
| --- | --- | --- |
| 0:00–0:40 | **Today** sekmesini aç. | Günlük hedef ve tekrar sayısı, çalışmaya hazır kelime sayısı. |
| 0:40–1:30 | **Library** içinde `battaniye` ara, `blanket` ayrıntısını aç. Yıldıza ve **Pronounce** düğmesine bas. | Türkçe arama, İngilizce örnek, favoriye ekleme ve yerel telaffuz. |
| 1:30–2:10 | Aramayı temizle. Technical English ve Intermediate filtrelerini seç. Sonra **Add word** ile `rook`, `kale`, `The rook moved to the corner.` kaydını ekle. | Birleşik filtreler ve form doğrulaması. Yeni kelimeyi ararken filtreleri temizle. |
| 2:10–2:45 | `rook` ayrıntısında örnek cümleyi değiştir. Ardından silme diyaloğunu göster ve demo kaydını sil. | CRUD işlemleri, ayrıntı ekranının yenilenmesi ve silme onayı. |
| 2:45–3:30 | Today → **Review flashcards** → **Reveal meaning** → **Hard**. Dashboard'a dön. | Açılma animasyonu, gerçek kayıt ve günlük sayaçtaki artış. Hard seçiminin sonraki tarihi nasıl hesapladığını açıkla. |
| 3:30–5:00 | **Start quiz** ile her soruyu cevapla ve **See results** ekranını göster. | Dört seçenek, anında geri bildirim ve soru bazında sonuçlar. |
| 5:00–5:35 | **Stats** ve **Settings** sekmelerini aç. Görünen adı, hedefi ve Dark temasını kaydet. | Veritabanı kayıtlarından hesaplanan doğruluk ile kalıcı tema ve profil tercihi. |
| 5:35–6:15 | Uygulamayı kapatıp yeniden aç. Uçak modunda arama, önceki ayarlar ve yerel telaffuzu kontrol et. | Cihazda kalıcılık ve çevrimdışı çalışma. |

Kod üzerinden kısa anlatım için `FlashcardScreen._rate` → `LearningViewModel.rate` → `LearningRepository.recordReview` → `scheduleReview` akışını izle. ER diyagramında tekrar takvimi ile geçmiş kayıtlarının neden iki ayrı tablo olduğunu göster. Ses paketi bulunmazsa hata mesajını göster ve cihazda önceden kurulmuş bir İngilizce sesin gerektiğini açıkla.
