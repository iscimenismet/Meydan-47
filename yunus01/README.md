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
node --experimental-strip-types tests/surucu.mjs   # gerçek sürüş fiziğiyle takip botu
node tests/uzun.mjs                                # uzun dolaşım, bellek/GPU nesnesi
```

`yayin/index.html` hazır derlenmiş tek dosyadır.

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

- **Motosiklet ve sürücü:** proje sahibinin verdiği `Yunus.glb`. `tools/model.mjs` konileri atar, üçgeni azaltır (101 bin),
  `varlik/yunus.glb` üretir. Modelin kullanım hakkı proje sahibindedir; yayımlamadan önce kaynağının lisansı doğrulanmalı.
- **Dokular ve gökyüzü:** Poly Haven, CC0. `python3 tools/dokular.py` indirip küçültür (`varlik/web/`).
- Araçlar, insanlar, binalar, ağaçlar ve sesler koddan üretilir.

## Görüntü

Fizik tabanlı malzemeler, HDR gökyüzünden ortam ışığı, güneş gölgesi, parlama, hız bulanıklığı, ACES ton eşleme.
Kalite “Düşük”te son işlem ve gölge kapanır. Kare hızı uzun süre düşük kalırsa kalite kendiliğinden iner.

## Bilinen eksikler

- Gerçek telefonda performans ölçülmedi.
- Normal trafik şerit değiştirmez; otoparktan çıkış, yolcu biniş-iniş animasyonu yok.
- Fotogerçekçi değildir: insanlar ve trafik araçları basit modellerdir.
- Ön çatal modelde ayrı parça olmadığı için dönmez; sürücünün kolları gidonu takip etmez.
- Refüj fiziksel engel değil.
- Şüphelinin "saklanıp trafiğe karışma" davranışı yok; yaya kaçışı yalnız üçüncü görevde.
- Telsiz seslendirmesi yok (ton + altyazı). “Sağa yanaşın” korna ve yazıdır; yol açtıran sirendir.
- Hata ayıklama görünümü çarpışma sınırlarını ve görüş ışınlarını çizmez.
- Ambulans sıkışırsa bir süre sonra öndeki aracın yanından sıyrılır (fizik dışı).
