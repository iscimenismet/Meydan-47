# Test raporu (0.1.0)
Ortam: Linux, Godot 4.8. GPU yok; ekran görüntüleri yazılımsal OpenGL ile alındı. **Gerçek telefon testi yapılmadı.**

| Test | Sonuç |
|---|---|
|Tüm betiklerin derlenmesi|hata yok|
|Fontta olmayan karakter|yok (ilk taramada ◀ ▶ ★ ✓ ● ○ → bulundu, değiştirildi)|
|Kayıt güvenliği (16 durum)|hepsi geçti|
|600 depoda yerleşim (5.846 nesne)|iç içe 0, havada 0, taşma 0|
|Dokunarak oynanış: 10 ve 20 artırma art arda, büyük yazıyla 10|hata 0, dokunuş kaybı yok, yetim düğüm 0|
|Ekran: 720×1280, 1080×1920, 1080×2400, 1290×2796, 1536×2048|taşma/örtüşme görülmedi (1179×2556 ayrıca denenmedi)|
|Web sürümü (Chromium, 390×844, dokunma)|açılış ~3,5 sn (yerel sunucu), ilk artırmaya kadar çalıştı|
|Android APK|imza doğrulandı; cihazda kurulmadı|
|iOS|Xcode projesi üretildi; macOS olmadığı için derlenmedi|
|Ses|dosyalar yükleniyor; kulakla dinlenerek denetlenmedi|

## Bulunup düzeltilenler
- Ekonomi para basıyordu (rastgele teklif veren 25.000 TL'den 2 milyona çıkıyordu): rakip tavanı yeniden ayarlandı.
- Rakipler deponun önünü kapatıyordu, sahne aşırı pozlanmıştı, kamera depoyu küçük gösteriyordu.
- Kapanan ekranın zamanlayıcıları hata basıyordu.
- Eğitim deposu satış yapılmadan gün bitince tekrar çıkıyordu (para sömürüsü).
- Web'de yön okları boş kutu görünüyordu.

## Performans (ölçülen: çizim çağrısı, kare hızı DEĞİL)
| Ekran | Çizim çağrısı | Üçgen |
|---|---|---|
|Açık artırma|~750|~118.000|
|Depo|~450|~70.000|
|Dükkân|~320|~74.000|

750 çağrı orta segment telefon + tarayıcı için yüksek. Karakter ve cephe parçalarının birleştirilmesi ilk optimizasyon adayı.

## Bilinen sorunlar / sınırlar
- Kutudan çıkan eşyalar eşiğin önüne dizilir; çok kalabalık depoda alt panelin arkasında kalabilir ("Eşya listesi" ile ulaşılır).
- Seslendirme yalnız paketteki tutarlarda rakamla uyumlu; diğer tekliflerde tutar yazıyla gösterilir.
- Android geri tuşu oyunu kapatır (işlemler anında kaydedildiği için kayıp olmaz).
