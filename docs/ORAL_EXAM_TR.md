# Sözlü sınav soruları ve yanıtları

1. **WordLab V4 hangi problemi çözüyor?** Kişisel İngilizce kelimeleri gruplamayı, CEFR setleriyle çalışmayı ve tekrar zamanını çevrimdışı takip etmeyi sağlıyor.
2. **Uygulamanın ana bölümleri hangileri?** Ana Sayfa kelime ve grup yönetimini açar. Öğren çalışma tercihlerini toplar. Gelişim SQLite’tan hesaplanan sayıları gösterir.
3. **MVVM’de görünüm nedir?** Flutter ekranıdır. Form girdisini toplar ve kayıt işlemini ViewModel’e iletir.
4. **ViewModel’in görevi nedir?** Ekranın kullanacağı veriyi hazırlar, repository’yi çağırır ve değişiklikleri dinleyenlere duyurur.
5. **Repository neden ayrı bir sınıftır?** SQLite sorguları ve işlemleri burada toplanır. Ekran ve ViewModel veri erişiminin ayrıntılarına bağımlı kalmaz.
6. **Dart modeline örnek verir misin?** `Word` İngilizce başlık, Türkçe karşılık, kaynak, düzey ve çalışma durumunu taşır. `WordCollection` grup kimliğini ve adını taşır.
7. **Widget Tree nedir?** Arayüz bileşenlerinin ebeveyn ve alt bileşen ilişkilerini gösterir. `MaterialApp` altında ana iskelet, sekmeler ve içerikleri yer alır.
8. **StatelessWidget ne zaman kullanıldı?** Ana Sayfa gibi dışarıdan aldığı güncel veriyi gösteren ve kendi değişken arayüz alanına ihtiyaç duymayan bileşenlerde.
9. **StatefulWidget ne zaman kullanıldı?** Arama metni, bekleyen istek veya seçili kelimeler gibi geçici durum bulunan liste ve form ekranlarında.
10. **Provider nasıl kullanılıyor?** Ekran ağacının üstüne bir ViewModel verir. Alt ekranlar bu örneğe `watch`, `read` veya `select` ile ulaşır.
11. **ChangeNotifier ne yapar?** `notifyListeners()` çağrısıyla kendisini dinleyen widget’lara yeni veri olduğunu bildirir.
12. **read ve watch farkı nedir?** `read` işlem yapmak için örneğe erişir. `watch` erişimin yanında değişiklikleri de dinler.
13. **Sekme ve rota arasındaki fark nedir?** Sekme `IndexedStack` içindeki içeriği seçer. Form veya çalışma ekranı `Navigator.push` ile ayrı rotada açılır.
14. **SQLite neden seçildi?** Cihazda ilişkisel veriyi saklar. Çevrimdışı sorgu, işlem, anahtar ve indeks desteği verir.
15. **CRUD hangi işlemlerdir?** Kelime veya grup oluşturma, okuma, güncelleme ve silme.
16. **Birincil anahtar ne işe yarar?** Her satırı tekil olarak belirler. `words.id` bir kelime kaydının kimliğidir.
17. **Yabancı anahtar ne işe yarar?** Üyeliğin gerçekte var olan kelime ve gruba bağlanmasını sağlar. Silme davranışını da tanımlar.
18. **Çoktan çoğa ilişki nasıl kurulur?** `word_collections` her kelime–grup çifti için bir satır tutar. İki kimlik birlikte birincil anahtardır.
19. **Grup silindiğinde kelimeye ne olur?** Üyelik satırları silinir. Kelime kaydı, başka üyelikleri ve tekrar planı korunur.
20. **Grubundan çıkarılan hazır kelimeye ne olur?** Tek üyelik kalkar. Hazır kütüphanedeki kaydı ve öğrenme geçmişi durur.
21. **İşlem neden gerekli?** Kelime ve üyeliklerini birlikte yazarken bir adım başarısız olursa diğer adımlar da geri alınır.
22. **V3’ten V4’e geçişte ne saklanır?** Kelime ve grup kimlikleri, üyelikler, örnek cümleler, tekrar planları, tema ve etkinlik geçmişi saklanır.
23. **V3 öğrenilmiş kelimeler nasıl taşınır?** V3’te 21 gün ve üzeri aralığı olan kişisel kelimelere V4’te öğrenildi işareti verilir.
24. **Eski tekrar kaydının sonraki tarihi neden boş olabilir?** Eski sürüm her puana ait ayrı sonraki tarihi kaydetmiyordu. Mevcut kelime planı ayrı tabloda korunur.
25. **Yumuşak silme nedir?** Hazır kelimeye `excluded` işareti verilir. Kaynak satırı, grup bağlantıları ve geçmiş saklanır.
26. **Öğrendim işlemi ne yapar?** `mastered` işaretini açar ve kelimeyi normal kuyruğun dışına alır. Gelişim’de öğrenildi olarak sayılır.
27. **Hazır kelime silinebilir mi?** Kullanıcı onu öğrenme listesinden kaldırabilir. Kaynak kayıt fiziksel olarak korunur. Kişisel kelime onayla kalıcı silinebilir.
28. **Kelime silinirse geçmiş sayacı neden kaybolmaz?** Geçmişte kelime bağlantısı boşaltılır. Tarih ve puan gibi etkinlik bilgileri saklanır.
29. **Dört puanın tekrar aralıkları nedir?** Hatırlamıyorum hemen, Kolay 7 gün, Orta 3 gün, Zor 1 gün.
30. **Unutulan kelime nasıl geciktirilir?** Kuyruktaki mevcut konumundan çıkarılır ve sona alınır. Bekleyen başka kelimeler varsa önce onlar sorulur.
31. **Oturum erken biterse unutulan kelimeyi nasıl buluruz?** Puan verildiği anda sonraki tarih o an olarak yazılmıştır. Sonraki zamanı gelen tekrarlar oturumu kelimeyi bulur.
32. **Neden testte sabit bir saat kullanılabiliyor?** ViewModel saat fonksiyonu alabilir, algoritma açık bir `DateTime now` parametresi alır.
33. **Bir gruptaki kelime başka grupta tekrar öğrenilir mi?** Her iki üyelik aynı kelime kimliğine bağlıdır. İki grup tek tekrar planı ve tek geçmişi paylaşır.
34. **Çoktan seçmeli testte yinelenen cevaplar nasıl ele alınır?** Cevap metinleri normalize edilir. Eşdeğer seçenekler ve aynı sorunun kayıtlı alternatif cevapları çeldiricilerden çıkarılır.
35. **Kişisel kelimeye A1 verilirse nerede görünür?** Kişisel kütüphanede kalır. Seviye bilgisi kaynak kimliğini değiştirmez.
36. **Altı hazır setin kaynakları neler?** CEFR-J 1.5 A1–B2, Octanove 1.0 C1–C2 düzeylerini sağlar. Kaynak ve lisans ayrıntıları uygulamadaki lisans ekranında bulunur.
37. **Çevrilmemiş bir kayıt ne olur?** Kaynak verisiyle birlikte yerel varlık dosyasında kalır. Etkin kelimeler ve çalışma kuyruğu içine alınmaz.
38. **Hazır kelimenin iki defa kurulması nasıl engellenir?** Kelime türü, düzey, başlık ve anlam notundan sabit anahtar üretilir. Benzersiz indeks ve kurulum sürümü aynı satırların yeniden yaratılmasını engeller.
39. **Gerçek ilerleme yüzdesi nasıl bulunur?** Öğrenildi işaretli kelime sayısı, etkin ve öğrenildi işaretli kelimelerin toplamına bölünür. Hariç tutulanlar hesap dışındadır.
40. **İngilizce ses nasıl çevrimdışı çalışır?** Flutter TTS cihazın İngilizce sesleri arasından çevrimdışı olanı kullanır. Ses bulunamazsa uygulama Türkçe bilgi verir.
41. **Kelime listesinin açılışı nasıl hızlandırıldı?** SQL kapsam ve arama filtresini uygular, sayfa döndürür. `ListView.builder` satırları ihtiyaç duydukça üretir.
42. **APK yükseltmesi için paket adı yeterli mi?** Aynı paket adı ve daha yüksek sürüm kodu gerekir. Android ayrıca önceki kurulumla uyumlu bir imza ister.
