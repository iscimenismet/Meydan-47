# Meydan 47 · 5.43.3 düzeltme promptu

Aşağıdaki metni olduğu gibi Claude Code'a ver. Önce 5.43.3 kaynağının depoda ya da oturumda olduğundan emin ol.

---

Meydan 47 (Godot 4.7.2, GDScript, gl_compatibility) oyununun 5.43.3 sürümünde çalışıyorsun. Kod, yorum, commit mesajı ve oyun metni Türkçe. Aşağıdaki işleri sırayla yap. Her aşamanın sonunda test et, sonucu rakamla bildir, bir sonraki aşamaya geçmeden dur. Yeni görev, araç ya da olay türü EKLEME.

## Aşama 0 · Depo ve test
- Depo 5.6.0'da kalmış. 5.43.3 kaynağını depoya al. CLAUDE.md'yi güncelle (model/ klasörü artık var, yeni betikler var).
- test/denet.gd yalnız anons, ambulans ve başlat yapıyor. Arama, savunma, konvoy, miting, dağ ve operasyon görevlerini gerçekten oynayan bot adımları ekle. Her görev türünde hem kazanılan hem kaybedilen bir koşu olsun. Süre sınırını 900 sn yap (104 numaralı görev 600 sn'ye sığmıyor).
- test/yangin.gd:46 çöküyor: `best` null kalıyor (93 numaralı görev, "iyi" yöntemi). Düzelt.
- web_iphone/ paketinin hangi sürümü sunduğunu kontrol et, 5.43.3 paketi yayınlanmış durumda; depodaki sayfayı da eşitle.

## Aşama 1 · Hatalar
1. Yangın 91 hiç emir verilmeden 10/10 tohumda kazanılıyor; 92 ve 49 5/10, 97 1/10. Tasarım kuralı: emirsiz yangın kazanılmaz. Nedenini bul ve düzelt. 49, 90-93, 96, 97'yi de "hic" ve "iyi" ile 10'ar tekrar ölç.
2. Otel kuşatması (15) açılış sineması dikey ekranda (390x844) ilk saniyelerde komşu çatıların arkasından çekiyor; ekranın yarısı boş duvar. Kamera yolunu dikey ekrana göre ayarla. 16 ve 78-84'ü de kontrol et.
3. Dağ operasyonu (104): normal yakınlıkta komandolar zeminde kayboluyor, yalnız mavi halkalar görünüyor. Açılışta helikopterler de kadrajda değil, ekran boş arazi. Varsayılan kamerayı yaklaştır, askerleri zeminden ayıran kontur ya da ton ver.
4. Arama görevlerinde (2) "İz?" ve "1 kişi · sağlık" etiketleri üst üste biniyor. Etiketleri ayır.
5. İç içe geçme: denet.gd, kişi ve sivillerin engellerin içinde kaldığını bildiriyor (en derin: görev 31 kalkanlı ekip 2,0 m; operasyon 1006 ve 1008 siviller ~1,5 m; ayrıca 14-16, 29-32, 78-84). Önce ekran görüntüsüyle doğrula, sonra engel/yol bulma tarafında düzelt.
6. Savunma görevlerinde (85-89) 6 sn'den uzun yerinde sayan siviller bildiriliyor. Kuyrukta bekleme mi takılma mı olduğunu doğrula.
7. Çıkışta "resources still in use" / ObjectDB sızıntı uyarıları var. Saha kapanınca bellek artıyor mu ölç; artıyorsa düzelt.

## Aşama 2 · İlk 10 dakika
- "Nasıl oynanır" 6 sayfalık yazı duvarı. Bunun yerine ilk kavga, ilk kaza ve ilk yangında oynanarak öğreten, atlanabilir ipuçları koy.
- İlk vardiyada oyuncu 2 dakika içinde bir olayı kazanıp ödül ve sıradaki hedefi görsün.
- Test botunda koruma (58-64), bomba (65-67), kaza görevleri neredeyse girdi olmadan kazanılıyor. Her olay türüne en az iki anlamlı, zamanlı oyuncu kararı koy; karar verilmezse yıldız düşsün.
- Dikey ekranda üst satır yazıları ("Ek: ...") çok küçük; savunma görevinde düğmeler araçların üstünü kapatıyor. İyileştir.

- Deneme için yayınlanan sayfa "WebAcik" (her şey açık, para sınırsız). Oyuncu testi için normal "Web" ön ayarıyla ayrı bir bağlantı üret; ilerleme duygusu açık sürümde ölçülemez.

## Aşama 3 · Ölçüm ve gelir
- Anonim olay kaydı: oturum süresi, ilk görev tamamlama, hangi görevde bırakıldığı, 1. ve 7. gün geri dönüş. Gizlilik metni ekle.
- Gelir: ödüllü reklam (vardiya sonu kazancı ikiye katla) ve tek seferlik "tam sürüm" satın alımı (reklamsız + operasyonlar). Parayla güç satma. Eklenti seçmeden önce Godot 4.7 uyumluluğunu doğrula.
- İngilizce dil desteği: metinleri koddan ayır, tr/en.
- Web indirmesi yaklaşık 18 MB (motor 10 MB, paket 7 MB). Paketteki büyük dosyaları bul, küçült.
- Performans: görev 0'da 536 çizim çağrısı ve 837 bin üçgen var. Orta seviye Android telefonda ve iPhone Safari'de gerçek FPS ölç; 30'un altındaysa birleştirme/LOD ile 250 çağrının altına indir.

## Her aşamada
- `godot --headless --import`, sonra test botları. Çıktıda SCRIPT ERROR ara.
- ana.gd değiştiyse arayüzü aç. Görsel değişikliği 844x390 ve 390x844 ekran görüntüsüyle göster.
- Sürüm numarasını ve BENI_OKU.txt'yi güncelle.
