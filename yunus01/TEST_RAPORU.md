# Test raporu (V3)

Ortam: Linux kapsayıcı, Chromium (Playwright, yazılım çizimi). Mobil = 844×390 ve 390×844 dokunmatik benzetim.
**Gerçek iPhone'da ve gerçek bilgisayar ekran kartında denenmedi. Sesler kulakla dinlenmedi. Kare hızı ölçülemedi.**

| Görev / konu | Ortam | Beklenen | Görülen |
|---|---|---|---|
| Benzetim testleri (`npm test`) | Node | 29 test | 29/29 |
| Sürüş botu, 4 takip görevi × 6 | Node | tamamlar | 24/24 |
| Gazda yukarı kaydırarak siren | mobil, yatay+dikey | açılır/kapanır, sürüş sürer | 20/20 |
| Hatalı park: fotoğraf ve tutanak | mobil yatay | geçersiz kare ve yanlış tür reddedilir | 12/12 (ekipman kısıtları dahil) |
| Dokunarak takip, yakalama, kayıt | mobil yatay | tamamlar | 9/9 |
| İn, telsiz, destek, yaya takip, gözaltı, bin | mobil yatay | 19 adım | 19/19 (son kamera/telsiz değişikliğinden önce) |
| Rastgele oyuncu, 40 oturum | Node | hata yok | hata 0, duvardan geçme 0, takılma 0 (aynı not) |

Yük: yaklaşık 400 çizim çağrısı, 1,1 milyon üçgen, 11 MB tek dosya.

## Bilinen eksikler
- `Seyhan.glb` haritası kullanılmadı; sivil araçlarda paketin kutu modelleri yerine eski ayrıntılı gövdeler var.
- `Riot`, `Phone`, `Radio`, `Signal` modelleri sahnede değil.
- Telsiz konuşması kayıt değil, tarayıcının Türkçe sesi (yoksa altyazı).
- Ayak kayması ve sürücü temas noktaları yalnız ekran görüntüsünden kontrol edildi.
- Yanıp sönmeyi azaltma yalnız “Çakar parlaklığı” ayarıyla.
