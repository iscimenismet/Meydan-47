# Yunus 01 — Adana Sokakları

Tarayıcıda (iPhone dahil) çalışan, Türkçe, üçüncü şahıs motosikletli polis oyunu. TypeScript + Three.js + Vite.
Meydan 47 (Godot) oyunundan bağımsızdır.

## Komutlar

```bash
npm install
npm run dev       # yerelde başlat (aynı ağdaki telefondan da açılır)
npm test          # mantık ve görev testleri (Node 22+)
npm run build     # dist/ ve tek dosyalık dist/yunus01.html
npm run e2e       # tarayıcıda dokunarak oynar (Playwright + Chromium gerekir; önce build)
node tests/senaryo.mjs                             # motordan in, telsiz, destek, takip, bin: 15 adım (önce build)
node tests/yakin-ekip.mjs                          # ekip otosu, gözaltı, araç durdurma, tutanak
node --experimental-strip-types tests/stres.mjs 40 # rastgele oyuncu: hata, duvardan geçme, takılan ekip
node tests/yakin.mjs                               # karakter, telsiz ve destek araçlarının yakın planları
node --experimental-strip-types tests/surucu.mjs   # gerçek sürüş fiziğiyle takip botu
node tests/uzun.mjs                                # uzun dolaşım, bellek/GPU nesnesi
```

`yayin/index.html` hazır derlenmiş tek dosyadır.

## Asayiş ve ekip işlemleri

`src/asayis.ts` (yaya durdurma, GBT, üst araması, kelepçe, araç durdurma, fotoğraf, tutanak, çekici, çevirme, yol kesme),
`src/destek.ts` (ekip gelişi, araçtan iniş-biniş, komutlar, takip, gözaltındakini bindirme), `src/replik.ts` (her durum
için en az dört telsiz repliği), `src/ekip-araci.ts` (kapılar, iç döşeme, tepe lambası). Ceza tutarları temsilîdir.

## Harita verisi

- Kaynak: OpenStreetMap, Overpass API. Veri tarihi `data/bolge.json` içinde `bilgi.tarih`.
- © OpenStreetMap contributors. Veri ODbL 1.0 kapsamındadır: https://www.openstreetmap.org/copyright
  Türetilmiş `data/bolge.json` dağıtılırsa aynı lisansla paylaşılmalıdır.
- Sınır: güney 36.9890, batı 35.3130, kuzey 37.0080, doğu 35.3370 (indirme ~200 m paylı). Merkez 36.9968, 35.3230.
- Yeniden üretme: `sh tools/indir.sh && npm run veri`. Yerel `.osm` (XML) için `node tools/isle.mjs dosya.osm`
  (bu yol gerçek bir .osm dosyasıyla sınanmadı; `.osm.pbf` desteklenmez, önce .osm'e çevrilmeli).

İşleme: motorlu yollar kavşaklardan bölünür, yerel metreye çevrilir, tek yönlere uyan en büyük bağlı ağ tutulur.

**Gerçek:** yol geometrisi, sokak adları, tek yönler, yaya geçidi / durak / trafik ışığı noktaları, park sınırları,
853 bina oturumu.

**Tahmini ya da temsili:** yol genişliklerinin çoğu, bina yükseklikleri, 6.308 üretilmiş apartman, cepheler,
dükkân adları, ağaçların çoğu, trafik ışığı döngüleri, bazı büyük kavşaklara eklenen ışıklar, araçlar, plakalar.

**Atlanan:** alt geçitler (tünel) ağa alınmadı; köprüler düz çizilir; bu kesitte dönüş kısıtı verisi yok;
yola taşan 310 gerçek bina oturumu çizilmedi.

## Kitaplıklar

three (MIT), vite (MIT), typescript (Apache-2.0), gltf-transform (MIT, yalnız model hazırlarken).

## V3 paketi (modeller, sesler, yerleşim)

Paketin ham dosyaları `assets/` içindedir (git'e girmez). Dönüştürme:

```bash
node tools/v3.mjs        # assets/models → varlik/v3/*.gzbin (gzip'li GLB), data/v3-iskelet.json
node tools/yerlesim.mjs  # assets/map/placements.json → data/v3-yerlesim.json (69 bina, biri banka)
# varlik/v3/ses/*.mp3: assets/sound/*.wav dosyalarından ffmpeg ile (mono, 80 kbit/s)
```

**Paketten oyunda olanlar:** Yunus, Patrol, Traffic, SpecialOps, Pedestrian1–6, Suspect; Motor, Police, TrafficCar,
Armored, Ambulance, Scooter; Market, Eczane, Cafe, Bank; Bag, Cone, Pistol; 31 ses. İnsan modelleri oyunun 31 kemikli
iskeletine bağlıdır; animasyonlar açılışta o iskelete pişirilir (paketteki Walk/Run/Idle klipleri kullanılmaz).

**Kullanılmayanlar ve nedeni:**
- `Seyhan.glb` (16 MB): tek dosyalık sayfaya sığmıyor. Aynı merkez koordinatlı mevcut OpenStreetMap şehri ve paketin
  yerleşim listesi kullanıldı.
- `Car`, `Taxi`, `Van`, `Bus`, `Minibus`: her biri yaklaşık 1500 üçgenlik kutu; sivil trafikte oyunun daha ayrıntılı
  gövdeleri korundu.
- `Riot`, `Phone`, `Radio`, `Signal` modelleri sahneye konmadı (telsiz ve telefon için önceki nesne ve arayüz kullanılıyor).
- `Yunus.blend`, `Incele.html`, `Tam_Onizleme.py`: çalıştırılmadı / gömülmedi.
- `anonslar.json`: kayıt değil metin; telsiz konuşmaları tarayıcının Türkçe sesiyle, yoksa yalnız altyazıyla verilir.

## Lisanslar

- Harita: © OpenStreetMap contributors, ODbL 1.0.
- İnsan baş/göz/cilt: MakeHuman Community (CC0). Dokular ve gökyüzü: Poly Haven (CC0). three.js: MIT.
- Paketteki modeller ve sesler proje sahibinin verdiği dosyalardır; kurum/marka onayı yoktur. Satıştan ya da herkese
  açık yayından önce her birinin kaynağı yazılı olarak doğrulanmalı. "POLİS" kimliği taşıyan içerik için ayrıca hukuki
  görüş alınmalı.

## Görüntü

Fizik tabanlı malzemeler, HDR gökyüzünden ortam ışığı, güneş gölgesi, parlama, hız bulanıklığı, ACES ton eşleme.
Kalite “Düşük”te son işlem ve gölge kapanır. Kare hızı uzun süre düşük kalırsa kalite kendiliğinden iner.

## Kontroller

Dokunmatik: sol altta direksiyon, sağda FREN ve GAZ. Gazdaki parmağı yukarı kaydırmak sireni açar/kapatır (ayarlardan
kapatılabilir, mesafe ayarlanır); açıkken gazın yanındaki küçük düğme de kapatır. Üstte korna, siren, çakar, telsiz,
destek, kumanda, telefon, menü. Yayayken KOŞ, ZIPLA ve uygun yerde EKİPMAN.

Klavye: WASD, Shift koşma, Boşluk atlama/sert fren, F in-bin, R etkileşim, E siren, Q çakar, H korna, V dur ihtarı,
T telsiz, G destek, P telefon, Z ekipman (yaya), X aktar, C kask kamerası, B arkaya bak, M harita, Esc menü, Enter kabul.

## Sorgu, konuşma ve kumanda

Durdurulan yaya ya da sürücüde **GBT sorgula** kayıt ekranını açar (arama, adli kayıt, trafik cezaları, ehliyet, araç;
tamamı kurgusal). **Soru sor / Sürücüyle konuş** penceresinde tavır sorulara göre değişir; aranan biri fazla gerilirse
kaçar. Kumanda: çakar TAM/ŞİMŞEK/ARKA, siren WAIL/YELP/Hİ-LO, basmalı VİU, DAT, MANUEL. Klavye: J, K, 1/2/3, 0.

## Görevler

Rastgele sıra (ilk çağrı alıştırma, son ikisi tekrarlanmaz, arada 35–95 sn): sarı kasklı sürücü, kırık stoplu araç,
yaya kaçan, ambulans eskortu, gece araç kontrolü, çanta hırsızlığı, banka alarmı (yanlış alarm / araçla kaçış /
içeride silahlı şahıs), hatalı park. Devriyede hatalı park etmiş araçlar ayrıca bulunabilir.

## Testler

```bash
npm test                              # benzetim: tüm görevler, yeni olaylar, tutanak kuralı
node tests/siren-dokunma.mjs          # çoklu dokunuşla siren (yatay ve dikey; önce build)
node tests/telefon-silah.mjs          # fotoğraf/tutanak akışı, ekipman kısıtları
node tests/alti-goruntu.mjs           # altı oyun içi görüntü
```

## Android APK

`android/` oyunu tam ekran WebView'de açan küçük bir kabuktur (internet izni yok; Android 7.0+).

```bash
apt-get install aapt apksigner zipalign dalvik-exchange android-sdk-platform-23
npm run build && IMZA=yunus01-imza.jks PAROLA=... sh android/yap.sh Yunus01.apk
```

İmza anahtarı git'e girmez. Aynı anahtar olmadan telefondaki kurulum güncellenemez. Yeni sürümde `android/yap.sh`
içindeki `--version-code` artırılır. Android WebView'de tarayıcı sesi olmadığından telsiz konuşmaları yalnız altyazıdır.
