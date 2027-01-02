# Kırmızı Alarm (çalışma adı) — V2 prototip

**0.3.0:** Ana oyun artık Vadi 47 savunma maçı; ayrıntılar ve test günlüğü `VADI47.md` içinde. Aşağıdaki metin V2 üs yönetimi kipini anlatır.

Godot 4.7.2, `gl_compatibility`. Meydan 47'den bağımsız projedir.

```bash
godot --headless --import
godot                                                            # WASD yürü, sürükle bak, F müdahale
godot --headless --fixed-fps 30 --audio-driver Dummy -s test/bot.gd   # uçtan uca deneme
GODOT=godot bash web/yap.sh                                      # web/yayin/ (motor.bin, oyun.bin)
```

## Yapı
- `betik/oyun.gd` (autoload `Oyun`): ekonomi, inşaat, personel, araç, görev, kayıt (`user://kayit.json`).
- `betik/ana.gd`: dünya, kameralar, komutan, sürüş, yerleştirme, görev sahnesi, girdi.
- `betik/arayuz.gd`, `ic_mekan.gd`, `kisi.gd` (yakın/uzak model), `olcum.gd` (FPS).
- `model/` dokuları ayıklanmış GLB'ler; ortak dokular `doku/`, tabela dokuları modelde kalır.
- Yeni model paketi: `python3 -I arac/soy.py <paket>/KA <hedef>`.

## Bilinen sınırlar
- iPhone'da gerçek ölçüm yapılmadı.
- Bina seviyesi görünümü değiştirmez. Bina içleri tek odadır; kapıdan geçiş kesmelidir.
- Açık görev kaydedilmez. Ekonomi dengesi oynanarak ayarlanmadı.
- Günlük rutin (uyku, yemek saatleri) ve gece aydınlatması yok.
- Yol bulma yok: ekip ve personel olay yerine düz gider, binaların içinden geçebilir.
