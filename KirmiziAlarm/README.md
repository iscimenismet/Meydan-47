# Kırmızı Alarm (çalışma adı) — V1 prototip

Godot 4.7.2, `gl_compatibility`. Meydan 47'den bağımsız projedir.

```bash
godot --headless --import   # ilk açılışta
godot                       # WASD / sol başparmak: yürü, sürükle: bak
```

- `model/` dokuları ayıklanmış GLB'ler; dokular `doku/` içinde tek kopyadır, `malzeme/*.tres` bağlar.
- Yeni model paketi: `python3 -I arac/soy.py <paket>/KA model`
- `betik/ice_aktar.gd` düz renkli yüzeyleri tek yüzeyde birleştirir.
- Yerleşim `veri/sahne.json`.

## V1'de olan
Üs, komutan, omuz ve kuş bakışı kamera, dokunmatik kontrol, devriye ve yürüyüş kolu, selam, alarmda içtima, helikopter kalkışı, devriye aracı.

## Olmayan
İnşaat, ekonomi, kayıt, görevler, araca binme, bina içi. Web/Android dışa aktarımı ve gerçek cihazda ölçüm yapılmadı.
