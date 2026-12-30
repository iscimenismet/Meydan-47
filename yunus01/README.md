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

## Grafik varlıkları

- **Motosiklet:** proje sahibinin verdiği `Yunus.glb`. `tools/model.mjs` konileri atar, üçgeni azaltır (101 bin),
  `varlik/yunus.glb` üretir. İçindeki eski sürücü çalışırken sahneden çıkarılır.
- **Karakter:** proje sahibinin verdiği `YunusSurucu.usdz`. İskeletli model ve 40 animasyon `varlik/YunusSurucu.glb`
  içindedir (31 kemik, 41 bin üçgen). Yeniden üretme (kaynak `varlik/surucu-kaynak.usdz`, git'e girmez; `pip install usd-core`):
  `python3 -I tools/rig.py varlik/surucu-kaynak.usdz /tmp/rig.json && node --experimental-strip-types tools/rig.mjs /tmp/rig.json`
- **Ekip polisi:** verilen `PolisMavi.glb`, `tools/rig-mavi.mjs` ile 31 kemikli iskelete bağlanır; rozet ve kemer
  atılıp yeniden renklendirilerek durdurulan kişiler de aynı modelden üretilir.
- **Ekip otosu:** verilen `TourneoPolis.glb`; `tools/arac.mjs` kapıları keser, cam arkalarını oyar, sadeleştirir.
  Modelde üretici logosu ve plaka vardır; yayımlamadan önce kaldırılmalıdır.
- İki modelin de kullanım hakkı proje sahibindedir; yayımlamadan önce kaynaklarının lisansı doğrulanmalı.
- **Dokular ve gökyüzü:** Poly Haven, CC0. `python3 tools/dokular.py` indirip küçültür (`varlik/web/`).
- Sivil araçlar, yayalar, binalar, ağaçlar ve sesler koddan üretilir.

## Görüntü

Fizik tabanlı malzemeler, HDR gökyüzünden ortam ışığı, güneş gölgesi, parlama, hız bulanıklığı, ACES ton eşleme.
Kalite “Düşük”te son işlem ve gölge kapanır. Kare hızı uzun süre düşük kalırsa kalite kendiliğinden iner.

## Kontroller

Dokunmatik: sol altta sanal çubuk, sağda pedallar (yayayken KOŞ ve ZIPLA), üstte korna, siren, çakar, telsiz, destek,
menü. “Motordan in / Motora bin” ve şüpheliye yaklaşınca çıkan seçenekler duruma göre görünür.
Klavye: WASD, Shift koşma, Boşluk atlama/sert fren, F in-bin, E etkileşim, T telsiz, B destek (dokunmatikte KUMANDA: çakar modu, siren tonu, havalı korna, anons), V kamera, H korna,
G siren, L çakar, Q dur ihtarı, C arkaya bak, M harita.

## Karakter ve animasyon

`src/anim/`: iskelet ve iki kemikli IK (`iskelet.ts`), pozlar ve adım döngüleri (`pozlar.ts`), klip pişirme (`klip.ts`),
oyun içi karıştırıcı (`karakter.ts`). Adım fazı alınan yola bağlıdır. Animasyonlar koddan üretilir, hareket yakalama değildir.

## Bilinen eksikler

- Gerçek telefonda performans ve dokunma hissi ölçülmedi. JS belleği bilgisayar ölçümünde ~1 GB'a çıkabiliyor.
- Merdiven ve tırmanma yok (haritada merdiven yok). Yayalar kaldırım yüksekliğine adım atmaz.
- Ayaklar zemin eğimine uyum sağlamaz (zemin düz).
- Parmaklar tek tek değil, el olarak kapanır/açılır; kumaş simülasyonu yok.
- Yoldan geçen yayalar ve ambulans/çekici personeli basit modellerdir; bir yaya durdurulunca ayrıntılı modele geçer
  (görünüşü değişir).
- Araçtan iniş-biniş pozları koddan canlı hesaplanır, GLB içinde klip olarak yoktur. Kapı kolunu el yaklaşık tutar.
- Ekip polisi modeli 25 malzemelidir (kişi başı 25 çizim çağrısı); telefonda ilk hızlandırılacak yer burasıdır.
- Yüz mimiği, ağız hareketi, mesafeye göre nefes sesi yok.
- Türkçe seslendirme cihazın kendi sesidir (yoksa yalnız altyazı); ortam konuşması kaydı yok.
- Motosikletli NPC'ler, bisikletliler, park yerinden çıkan araç ve açılan araç kapısı yok.
- Normal trafik şerit değiştirmez. Fotogerçekçi değildir. Refüj fiziksel engel değil.
- Ön çatal modelde ayrı parça olmadığı için dönmez (gidon ve eller döner).
- Destek aracı 200 sn içinde ulaşamazsa talep iptal edilir.
