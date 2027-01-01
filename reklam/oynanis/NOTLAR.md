# Meydan 47 · 30 sn gerçek oynanış reklamı

Başlık önerisi (paylaşım metni): **Meydan 47 • Emri sen ver**

Sürüm: 5.57.0 (`claude/bold-lovelace-qwv8gk` dalındaki kaynak). Telefon dikey arayüzü, 1080×1920, 60 FPS.
Kayıt: Godot Movie Maker (oyun hızı değişmez, ara kare uydurulmaz). Makine ekran kartsız Linux'tur, gerçek telefon değildir.

## Çekim listesi

| Video zamanı | Kaynak (sn) | Verilen gerçek komut | Görülen sonuç |
|---|---|---|---|
| 00,00–02,97 | A 46,67–49,63 | TOMA 1 seçili → "Su sık" | Su kalabalığa gider |
| 02,97–05,78 | E 3,75–6,57 | Sevk penceresinde TOMA +, Polis otobüsü + | 2/5→3/5, 1/8→2/8, toplam 5→7 araç |
| 05,78–08,97 | D 2,25–5,43 | "4 zırhlı · 16 komando" | Operasyon Karayel açılır |
| 08,97–12,53 | E 8,47–12,03 | Kartta "Ekip gönder" | Kart "Yolda" olur, araç haritada ilerler |
| 12,53–15,53 | E 14,00–17,00 | "Yönet" | Yol sürer, sonra görev açılır |
| 15,53–17,97 | F 17,83–19,33 + 21,50–22,43 | 3. ekip seçildi → zemine dokunuldu | Yalnız o ekip ayrılır |
| 17,97–20,98 | F 23,93–25,27 + 35,33–37,02 | Telsiz → "Polis otobüsü" | 4. ekip gelip sahaya yürür (3→4 ekip) |
| 20,98–23,98 | B 43,30–44,30 + 82,17–84,17 | "Flaşla gir" | Rehineler dışarı çıkarılır |
| 23,98–27,35 | C 18,83–22,20 | "Aralık" | Konvoy aralığı açılır |
| 27,35–30,02 | D 38,17–40,83 | "Araçlarla ilerle" | Komandolar zırhlılarla ilerler |

6, 7 ve 8. sahnelerde aynı kayıt içinde, komut ile sonuç arasında açık kesme vardır.

## Videoda oyundan gelmeyen ya da hazırlanan şeyler

- **Kapanış yazısı** "MEYDAN 47 · YAKINDA" kurguda eklendi (28,15. saniyeden sona, oyun görüntüsünün üstüne).
- **Dokunma halkaları** kurguda eklendi (gerçek dokunuşun karesi ve koordinatı). İstenmezse `kurgu.py` içinde `DOKUNUS` boşaltılır.
- **Test profili** koddan hazırlandı: kampanyada 1–29 tamamlanmış, en yüksek rütbe, dolu filo, ₺48.500, müzik ve sinematik ayarı kapalı.
  Yani kampanya kilitleri bu ayrı profilde açıldı. Görev sonucu, birlik sayısı ve oyun hızı değiştirilmedi; oyuncu kaydına dokunulmadı.
- 1. sahnede kamera, oyuncunun da yapabildiği yakınlaştırma ve sürükleme ile ayarlandı.
- Oyun kodu değişmedi. `gez.gd` ve `override.cfg` yalnız kayıt aracıdır; projenin geçici bir kopyasına konur.

## Ses

Oynanış videosu: M47_Komuta baştan sona bir kez, oyun sesleri 11 dB altta, −13,9 LUFS, tepe −1,7 dBFS.
Oyun sesleri sürümü: −13,9 LUFS, tepe −1,3 dBFS. Ses ölçüldü, dinlenmedi.

## Kurgu komutu

    python3 kurgu.py        # yanında kayit/A..F.avi ve muzik/M47_Komuta.mp3 ister
    bash cek.sh A B C D E F # kaynak kayıtları yeniden üretir (yollar betiğin başında)

## 2. sürüm: aksiyon sahneleri araya serpiştirildi (`kurgu.py` güncel hali)

| Video zamanı | Sahne |
|---|---|
| 00,00–02,97 | TOMA suyu (aksiyon) |
| 02,97–05,22 | Ekip kurma |
| 05,22–09,73 | Ekip ayırma (aksiyon) |
| 09,73–11,23 | Sevk kabul |
| 11,23–14,23 | Haritada yol, görev açılışı |
| 14,23–17,97 | Rehine (aksiyon) |
| 17,97–19,67 | Araç sayısı |
| 19,67–20,98 | Karayel ilerleyişi (aksiyon) |
| 20,98–23,98 | Destek |
| 23,98–26,62 | VIP konvoyu (aksiyon) |
| 26,62–30,02 | TOMA finali ve "MEYDAN 47 · YAKINDA" (A 49,53–52,93) |
