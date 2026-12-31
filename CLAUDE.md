# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Meydan 47: Godot 4.7.2 (GDScript, `gl_compatibility`) ile yazılmış polis / çevik kuvvet saha komuta oyunu. Kod, yorumlar, commit mesajları ve oyun metni Türkçedir. Oyun projesi `Meydan47_Godot/`, tarayıcıda (iPhone) çalışan sayfa `web_iphone/` içindedir.

## Komutlar

`godot` komutları `Meydan47_Godot/` içinden çalışır.

```bash
godot --headless --import                                          # yeni dosya, class_name ya da kaynak eklenince
godot                                                              # oyunu aç
godot --headless --export-release "WebAcik" ../cikti/web_acik/index.html
```

Export ön ayarları: `Web`, `Android` (normal) ve `WebAcik`, `AndroidAcik`. Sondakiler `acik` özelliğini taşır: her şey açık, para sınırsız, hile menüsü var (`Oyun.acik`, `Oyun.hile(ad)`). Android imzası `imza/` içindedir ve git'e girmez.

### iPhone sayfasını güncelleme

`web_iphone/` Godot'nun ürettiği sayfa değildir. `index.html`, `fetch`'i sarar: `index.pck` yerine `oyun.bin`, `index.wasm` yerine gzip'li `motor.bin` verir. `*.bin` git'te yoktur.

```bash
# WebAcik dışa aktarımından sonra, depo kökünde
cp cikti/web_acik/index.pck web_iphone/oyun.bin
sed -i "s/PAKET = [0-9]*/PAKET = $(stat -c %s web_iphone/oyun.bin)/" web_iphone/index.html
gzip -dc web_iphone/motor.bin | cmp - cikti/web_acik/index.wasm    # fark varsa motor.bin'i ve MOTOR boyutunu da yenile
```

### Sürüm çıkarma

Sürüm numarası üç yerde değişir: `project.godot` (`config/version`) ve `export_presets.cfg` içinde iki Android ön ayarı (`version/name`, `version/code`). `BENI_OKU.txt`'nin en üstüne yeni "SÜRÜM x.y.z" bölümü eklenir; dosya aynı zamanda sürüm geçmişi ve dosya listesidir.

### Test

Birim testi ya da lint yoktur. Doğrulama, `-s` ile çalışan `SceneTree` botlarıyla yapılır; botlar `test/` içindedir. Kabuk betikleri depo kökünden, `-s` komutları `Meydan47_Godot/` içinden çalışır:

```bash
bash test/tum.sh 0/8 1/8 2/8 3/8         # görev taraması, sonra 4/8 … 7/8
bash test/yangin.sh hic,iyi 1 90 91      # yangın dengesi: yöntemler, tekrar, görevler
godot --headless --audio-driver Dummy -s ../test/kaza.gd -- 1,12 yavas   # kaza: sıkışma, ambulans, itfaiye
godot --headless --audio-driver Dummy -s ../test/arama.gd -- 2,27,36        # arama: ekip yollayan oyuncu (bos: hiç oynamayan)
godot --headless --audio-driver Dummy -s ../test/eski_kayit.gd       # eski kayıt, hava aracı kısıtı
godot --headless --audio-driver Dummy -s ../test/kayit.gd            # kayıt, kod ile aktarım, süre ve kasa değişmezleri
godot --headless --audio-driver Dummy -s ../test/denet.gd -- 0/3     # her görev: oynayan ve boş oyuncu, sıkışma ve iç içe geçme (1/3, 2/3)
godot --headless --audio-driver Dummy -s ../test/gorevler.gd         # görev verisi, her görevi açıp kapatma, bellek
godot --headless --audio-driver Dummy -s ../test/kilit.gd -- 51,90,93   # orman: araçlar karşılıklı bekleyip kilitleniyor mu
godot --headless --fixed-fps 30 --resolution 390x844 --audio-driver Dummy -s ../test/arayuz.gd -- 41 90 acik dikey ob   # dokunarak oynar
xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s ../test/hiz.gd -- 90   # adım/çizim süresi, çizim çağrısı
node test/web.js y                       # web_iphone sayfası (y yatay, d dikey); görüntüler CIKTI klasörüne
```

`tum.sh` botu yangın emri vermez, arama, savunma ve bazı operasyonları da oynayamaz; bunlarda `ok=false` beklenir. Her görev türünü oynayan bot `denet.gd`'dir; emirleri `test/oyuncu.gd` verir, yeni görev düğmesi eklenince oraya da eklenir. Bomba ve koruma görevleri emir verilmeden de kazanılır (yıldız düşer); kaybeden koşu için `yanlis` kipi vardır. Yangında ilk emir verilene dek helikopter ve merdivenli kendiliğinden çalışmaz (`yangin.emirli`). Operasyonlarda süre sınırı yoktur: emir verilmezse bitmeyebilir.

Tek görevi ekransız çalıştırmak için:

```gdscript
extends SceneTree
func _initialize(): _g.call_deferred()
func _g():
	var O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false   # gerçek kayda dokunma
	var id := int(OS.get_cmdline_user_args()[0])
	var r = O.yeni_satir(id); r.yontem = "calm"; r.birim = O.veri.ihbar[id].fleet.duplicate()
	var s = load("res://betik/saha.gd").new(); root.add_child(s); O.saha_ihbari = r; s.kur_ihbar(r)
	for i in 3000:
		s.adimla(.0333)
		if i % 60 == 0: await process_frame
	print("SON ", id, " asama=", s.asama, " saat=", snappedf(s.saat, .1)); quit()
```

```bash
godot --headless --audio-driver Dummy -s /yol/tek.gd -- 0          # 0 = görev numarası
```

- Script hatası çıkış kodunu bozmaz; çıktıda `SCRIPT ERROR` ara.
- `saha.gd`'yi yükleyen betik `ana.gd`'yi yüklemez. `ana.gd` değişince arayüzü de aç, yoksa oradaki ayrıştırma hatası görünmez.
- Ekran görüntüsü `--headless` ile alınmaz: `xvfb-run -a godot --rendering-driver opengl3 …`.
- Yangında ekip emir almadan çalışmaz; emir vermeyen bot yangın görevlerini kaybeder.

## Mimari

**Neredeyse her şey koddan kurulur.** `ana.tscn` tek sahnedir. Modeller, binalar, araçlar, düğme ikonları ve seslerin çoğu çalışma anında üretilir. Tek istisna hava araçlarıdır: `model/*.res` ağları `kaynak/model/` altından üretilir; yangın helikopteri ve uçağı USD dosyalarından `cevir.py` ve `paketle.gd` ile (komutlar `cevir.py` başında), polis ve askeri helikopter GLB dosyalarından `heli_cevir.gd` ile, koruma aracı `passat.html`'den `passat_cevir.py` ile, askeri araçlar ve F-16 (`Modeller.HAZIR`) `kaynak/model/askeri/*.glb`'den `askeri_cevir.py` ile, makam aracı, orman arazözü ve küçük yangın uçağı `kaynak/model/arac/*.glb`'den `yeni_cevir.py` ile (komutlar dosya başında). Dosya olarak yalnız yazı tipleri, uygulama simgeleri `ses/` içindeki kayıtlar durur: `ses/konusma/` (VIP sinematik replikleri, `kaynak/ses/v3.py` üretir) ve `ses/karayel/` (dağ operasyonu paketi: telsiz, ortam döngüsü, efekt, adım; `kaynak/ses/karayel.py` WAV'dan çevirir), `ses/{saha,efekt,ortam,arayuz}/` (genel ses paketi, `kaynak/ses/v3.py`). Kayıtlar `Ses` üzerinden çalınır (`efekt`, `telsiz_soz`, `repliki_cal`, `motor("k:…")`).

**Üç katman:**
- `betik/oyun.gd` (autoload `Oyun`): kurallar, ekonomi, vardiya, kayıt. `Oyun.veri` = `veri/oyun.json`, `Oyun.k` = oyuncunun kaydı, `Oyun.v` = açık vardiya.
- `betik/saha.gd` (`Saha`, Node3D): sahadaki simülasyon ve 3B dünya. Girişi `kur_ihbar(r)` ya da `kur_op(i, filo)`. `adimla(dt)` simülasyonu, `ciz()` görüntüyü ilerletir; ikisi ayrıdır, simülasyon ekransız koşar.
- `betik/ana.gd` (Control): bütün ekranlar, dokunma ve emir paneli. Sahanın üstündeki etiketleri `ust_cizim.gd` çizer.

**Saha yardımcıları.** Olay türüne özgü kurallar `saha.gd`'den ayrılmış `RefCounted` sınıflardadır; sahayı `s` ile tutar, kendi adımlarını sahadan alırlar. Bir kısmı her görevde vardır (`Gozalti`, `Ikmal`, `Dovus`, `Halk`, `Gelisme`, `Bicak`, `Duzen`, `Havaya`), bir kısmı yalnız ilgili olayda kurulur ve öteki görevlerde `null`'dır (`sokak`, `savunma`, `taktik`, `baskin`, `kapi` (`KapiKarari`: kapıdaki süreli karar; yalnız `ana.gd` `sorulsun` yapar, botlarda soru çıkmaz), `karar` (`SahaKarari`: koruma, bomba ve kazada süreli karar; botlarda da sorulur, yanıtlanmazsa yıldız düşer), `tahliye` (`Tahliye`: bina, silahlı olay ve yangında yaralı görevliyi iki arkadaşı taşır; yangında ambulans yolda bekler, `amb_duragi`), `kusatma`, `yangin`, `saglik`, `kurtarma`, `tarama`, `konvoy`; `Miting` ve `Harekat`, `Konvoy`'dan türer; `Karayel`, `Dag`'dan türer; `Dag` da `Harekat`'tan türer (arazisi yüksekli, `saha.yer_y`; komando canlandırması `DagTim`) ve hepsi `konvoy` alanında durur). Yeni olay kuralı `saha.gd`'yi büyütmek yerine böyle bir sınıfa yazılır; `yangin.gd` düğmelerini, dokunuşunu ve üst çizimini de kendi verir.

Yalnız büyük olaylarda (`GorevPlani.buyuk`) `ana.gd` brifingi ve plan penceresini gösterir (`GorevPlani`, `saha.plan`; anlatım krokisi `Kroki`). Yeni plan seçeneği `plan.gd` içinde hem `adimlar` hem `uygula` kısmına yazılır ve sahada gerçek bir etkisi olur.

**Öteki betikler.** Görüntü ve ses: `Modeller`, `Uniforma`, `govde`/`kaporta`/`agir`/`zirh`/`zirhli`/`araclar` (araç gövdeleri), `Efekt`, `Isik`, `Doga`, `Esya`, `Ikon`, `Ses`. Ekranlar: `Sinema` (ihbar açılışı), `Toren` ve `final` (hikâye sahneleri), `Karargah` (karakol), `SehirHaritasi`. Kural ve geometri: `Engel` (katı cisimler ve yol bulma), `otel.gd` (`Kusatma`: bina baskınının dış evresi), `OpYeri` (silahlı olay mekânları), `Barikat`, `Joh`, `DagHarita`, `HarekatHarita`.

**Sahne süsü** olay kuralı değildir, görev numarasına bağlanmaz: mekâna ve olay türüne göre her görevde kurulur. Sanayi/liman baskınları `Liman`, bina baskınlarının cephesi, çevresi ve odaları `Konak`, karda ayak izi `KarIzi`, konvoy yolları `Yol.donati`. Karda zemin ağına eklenen yüksek şeyler beyaza boyanır; dikili eşya ayrı ağda kurulur.

**Veri biçimi.** Kişi, ekip, araç ve olay noktaları sınıf değil `Dictionary`'dir. Saha düzlemi `Vector2`'dir (x, z); yükseklik yalnız çizimde eklenir. `_zaman` hep işler, görev süresi `saat` ise yalnız `asama == "sahada"` iken.

**Kampanya.** `Oyun.KAMPANYA` sırayla açılan 30 görev numarasıdır (her beşincisi planlı büyük operasyon); ilerleme `Oyun.k.kampanya` (sıra → yıldız), ekranı `ana.gd` `_s_kampanya`. Görev `serbest` satırı olarak açılır, ödülü yalnız `Oyun.kampanya_bitir` verir.

**`Operasyon Karayel`** (görev 105, `karayel.gd`): `Dag`'dan türer. Açılışı `KarayelSinema`'dır (`Sinema`'dan türer): zırhlının içi, konuşmalar (`AKIS`), arka kapıdan sırayla iniş. Tim dört mangadır: yalnız öndeki manga ilerler ve bina sarar; temas olunca arkadakiler sırada beklemez, kanatlarda siper ve ateş hattı bulup destek ateşi verir (`_destek`).

**Kartalkaya indirmesi** (görev 104): helikopter iniş alanına yaklaşınca `DagSinema` açılır (yalnız `ana.gd` `film_iste` yapar); biterken `Dag.film_bitti` timi yerine koyar. Kabin ve inen komandolar `KomandoRig`, replikler `ses/kabin/` + `kabin_soz.gd` (`kaynak/ses/kabin.py` üretir). Karayel zırhlısının içi (`KarayelSinema`) de aynı rig'i kullanır; yoldaki sohbet yalnız dosyası olan replikler için oynar. Karayel'in araç sayısı oyuncunun seçimidir (`Karayel.arac_sayi`).

**VIP konvoyu** (görev 98–100): uğurlama `Toren` ile oynar (konuk `Konvoy.ciz` içinden çizilir; ayrı çizilirse kalabalık sayacı sıfırlanınca kaybolur). Pusuya yaklaşınca araç içi film `KonvoySinema` açılır; yalnız `ana.gd` `film_iste` yapar, botlarda pusu doğrudan patlar.

**`veri/oyun.json` sıra numarasıyla çalışır.**
- Araç kimliği dizindeki sıradır; `arac`, `garaj`, `sinir`, `guc`, `rol`, `koltuk`, `ekip` aynı sırayı paylaşır. Kayıttaki `filo` da sırayla tutulur. Yeni araç hepsinin sonuna eklenir, araya girmez, silinmez (`Oyun.EMEKLI`).
- Görev kimliği `ihbar` içindeki sıradır; `mekan.gd` içindeki `GOREV` tablosu haritayı bu numarayla seçer.
- Mağazada ve listelerde görünme sırası `sira`'dır.
- Yeni araç için modeli de eklemek gerekir (`Modeller.arac_dugum`). Araç öneren yerler: `Oyun.TERCIH`, `Oyun.filo_kur`, `ana.gd` `_filo_secici` ve `_telsiz_penceresi`; araç yalnız bir olaya aitse hepsinde sınırlanır (örnek: `YANGIN_HAVA`).

**Emir paneli.** En çok altı büyük düğme, üçerli iki sıra; yerleri görev içinde sabit kalır. Yatay ve dikey ekran ayrı ölçülür, değişiklik ikisinde de denenir (844×390 ve 390×844).
