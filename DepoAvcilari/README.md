# Depo Avcıları 0.1.0

Godot 4.8 (GDScript, gl_compatibility), dikey, mobil odaklı depo açık artırması ve ikinci el ticaret oyunu.
Bu sürüm **oynanabilir temel sürümdür** (Aşama 1 + Aşama 3'ün bir bölümü). Neyin eksik olduğu: `GELISTIRME_DURUMU.md`.

## Çalıştırma
    godot --path DepoAvcilari            # oyun
    godot --headless --import            # ilk açılışta / yeni dosya eklenince

## Yapı
| Klasör | İçerik |
|---|---|
| `autoload/` | `oyun.gd` (kurallar, ekonomi, kayıt), `ses.gd` |
| `scripts/core/` | Veri, ekonomi, depo üretici, açık artırma (3D'siz, simüle edilebilir) |
| `scripts/gorsel/` | Modeller, karakter, araç, depo sahası, dükkân |
| `scripts/ui/` | Ekranlar |
| `data/` | Eşya, rakip, depo türü ve denge dosyaları (JSON) |
| `depo_v1/` | Varlık paketi (GLB, replik, logo, ikon) |
| `tests/` | Simülasyon ve otomatik testler |

Yeni eşya: `data/esyalar.json` içine satır ekle. Var olan bir `model` adı ya da `glb:<ad>` kullanılırsa kod değişmez.
Yeni ses: `assets/ses/<ad>.wav|ogg` konursa kodla üretilen efektin yerine geçer.

## Testler (bu klasörden)
    godot --headless -s tests/derle.gd
    godot --headless -s tests/karakter_seti.gd
    godot --headless -s tests/kayit.gd
    godot --headless -s tests/yerlesim.gd
    godot --headless -s tests/sim.gd -- 5000 sabit      # strateji kârlılığı
    godot --headless -s tests/sim.gd -- 1000            # kariyer koşusu
    godot --headless --fixed-fps 30 --resolution 540x960 -s tests/oynanis.gd -- 10     # dokunarak oynar

## Dışa aktarma
Ön ayarlar `export_presets.cfg` içinde: Web, Android, iOS.

    godot --headless --export-release Web cikti/web/index.html
    godot --headless --export-debug Android cikti/DepoAvcilari.apk     # Android SDK + debug keystore gerekir
    godot --headless --export-release iOS cikti/ios/DepoAvcilari.ipa   # Xcode projesi üretir

Yayından önce: `package/unique_name` / `bundle_identifier` (şu an yer tutucu `com.depoavcilari.oyun`),
Apple Team ID (`XXXXXXXXXX`), Android yayın anahtarı.
