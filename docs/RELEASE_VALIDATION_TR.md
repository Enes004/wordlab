# WordLab 5.0.0+5 Android doğrulaması

Temiz V5 derlemesinin lib dizini teslim kaynağıyla karşılaştırıldı. APK manifestinde paket kimliği `com.lexistep.lexistep`, sürüm adı `5.0.0`, sürüm kodu `5` olarak doğrulandı.

```sh
apk=WordLab-V5-UX-5.0.0-release.apk
aapt dump badging "$apk"
apksigner verify --print-certs "$apk"
sha256sum "$apk"
```

- APK SHA-256 `5f9200aae3a458874414d5975c05045106e10476305eb1aaa487ba29da80c775`
- İmzalayan sertifikanın SHA-256 değeri `24f4776290ffe3f9d4af80b06b54d8e2f901baf71ad52b345a1566b780c44fc5`

Cihazda kontrol için iki kelimelik bir grup oluşturun. İlk kartta Hatırlamıyorum seçin. İkinci karttan sonra ilk kartın yeniden geldiğini kontrol edin. Oturumu bitirip uygulamayı yeniden açın ve Gelişim ekranındaki kayıtları karşılaştırın.
