# Oyun ekonomisi

Bütün katsayılar `data/denge.json`, eşya değerleri `data/esyalar.json` içindedir.

- Değer = taban × kondisyon (0,10–1,20) × kategori talebi × (sahte ise 0,12) × (temiz ise 1,08)
- Rakip tavanı = görünene dayalı tahmin × hata × risk × uzmanlık × 0,92 − nakliye (nakdin en çok %65'i)
- Toptancı %55, depoda yerinde satış %45. Ekspertiz tabanın %4'ü (en az 250 TL), tamir ~%12 × yıpranma.
- Araçlar 75.000 → 750.000 TL; dükkân 60.000 → 650.000 TL; günlük kira 350 → 3.800 TL.

## Simülasyon: her strateji 5.000 artırma, her artırmada 60.000 TL bakiye
|Strateji|Kazanılan|Kârlı %|Artırma başına kâr (TL)|Son bakiye|Teslimat işi|
|---|---|---|---|---|---|
|hep_teklif|4781|30.8|-1883|52068|0|
|temkinli|13|84.6|77|60000|0|
|rastgele|1445|36.2|429|60000|0|
|tahminci|1652|57.3|3157|60000|0|
|riskli|3890|34.5|3|77135|0|

## Kariyer koşusu: 25.000 TL ile başlayıp 1.000 artırma
|Strateji|Kazanılan|Kârlı %|Artırma başına kâr (TL)|Son bakiye|Teslimat işi|
|---|---|---|---|---|---|
|hep_teklif|23|26.1|-40|6398|11|
|temkinli|0|0.0|0|25000|0|
|rastgele|217|32.3|-16|8576|0|
|tahminci|339|54.3|2691|2716362|0|
|riskli|62|33.9|-32|6448|7|

`tahminci` = kutu etiketine ve dış görünüşe bakıp tahmine göre teklif veren oyuncu.
Tahmincinin kazandığı depolar: ortalama bedel 31929 TL, ortalama gerçek değer 48691 TL,
ortalama kâr 22365 TL, ortalama zarar 7649 TL, en yüksek kâr 170649 TL, en büyük zarar 35608 TL.

Nadirlik dağılımı (sıradan→benzersiz): %55.3, %24.9, %12.4, %4.9, %2.3, %0.2

## Sınırlar
- Simülasyon satış gelirini ortalama bir katsayıyla (değerin %82–90'ı) yaklaşık hesaplar; pazarlık, tamir ve raf kapasitesi modellenmez.
- Oyuncunun ekonomik tıkanması: kalıcı tıkanma yoktur (günde bir teslimat işi), ama dikkatsiz oynayan 25.000 TL'nin altında sürünür.
- Gerçek oyuncu verisiyle henüz doğrulanmadı.
