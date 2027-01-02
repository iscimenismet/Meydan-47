# Kırmızı Alarm • Vadi 47 (0.3.0)

Ana döngü artık tek maç: 7 asker ve komutan, röleyi 3 dalga (6 + 9 + 12) boyunca ayakta tutar.
V2 üs yönetimi menüde ayrı kip olarak durur; kaydı ayrıdır (`user://kayit.json`).

## Teknik plan (uygulanan)
Mevcut proje Godot olduğu için Three.js'e geçilmedi.

| Dosya (`betik/vadi/`) | İş |
|---|---|
| `mac.gd` | `KA3/Oyun/savunma.mjs` karşılığı: maç durumu ve olaylar |
| `vadi.gd` | akış, emirler, çatışma, araç, kamera, kayıt |
| `hud.gd` | maç arayüzü ve dokunma |
| `dunya.gd` | `vadi/yerlesim.json` sahnesi, zemin yüksekliği, toplu çizim, kapılar |
| `yol.gd` | 1 m ızgara: yol bulma, engel, görüş hattı |
| `ajan.gd` / `arac.gd` | asker (iki ayrıntı seviyesi) / araç |
| `menu.gd`, `ayar.gd` | açılış ekranı, cihaz ayarı |

Kayıt: `user://vadi.json` (sürüm 1), 2 saniyede bir ve arka plana geçişte.

## Test günlüğü (konteynerde, GPU yok)
| Komut | Sonuç |
|---|---|
| `godot --headless -s test/mac.gd` (orijinal `test.mjs` karşılığı) | hata=0; orijinal `node test.mjs` de geçti |
| `... -s test/vadi_akis.gd` (kurulum, emirler, araç, takviye, arka plan, kayıttan devam, düşme, kayıp, 4 yeniden başlatma) | hata=0; düğüm sayısı sabit, yetim 0 |
| `... -s test/vadi.gd -- hic 5` (hiçbir şey yapmaz) | 5/5 kayıp |
| `... -s test/vadi.gd -- orta 5` (yalnız mevzi) | 5/5 kayıp (2. dalga) |
| `... -s test/vadi.gd -- iyi 5` (silah, mevzi, takviye, onarım) | 5/5 kazandı, röle %40–70 |
| `... -s test/bot.gd` (V2 kipi) | hata=0 |
| `test/vadi_ekran.gd` (dokunma olaylarıyla, ekran görüntülü) | akış çalıştı |
| Web paketi, Chromium iPhone 15 yatay taklidi | açıldı, dokunma ve yürüme çalıştı, konsol hatası 0 |

Botlar emirleri koddan verir; denge insanla denenmedi.

Çizim yükü (yazılım çizicide sayıldı): 180–225 çizim çağrısı, görünümde ~870 bin üçgen, video belleği ~67 MB.

## Eksikler
- Ayak/el IK yok: yokuşta ayak kayabilir; telsiz teması düzeltilmedi. Omuz-pelvis-ayak ayrı zamanlı dönüş yok.
- Araç tekerlekleri ve kapıları ayrılmadı (Blender işi yapılmadı); tekerlek dönmez, kapı açılmaz.
- Araca yalnız komutan biner; askerlerin koltuk/kapı noktalarıyla bindirilmesi yok.
- Araç fiziği basit (hızlanma, fren, yatma, ızgara çarpışması).
- Açılış repliği seslendirilmedi (dosya yok). V1 Türkçe replikleri V2 kipinde duruyor, Vadi maçında kullanılmıyor.
- Silah sesi kodla üretilen geçici ses.
- Model ayrıntı eşikleri (14/18 m) cihaz ölçümüyle ayarlanmadı.
- Gerçek iPhone'da ve Safari'de denenmedi; FPS ölçülmedi. iOS Safari titreşimi desteklemez.
- Dokular paketi küçültmek için 1024 pikselle sınırlandı.
