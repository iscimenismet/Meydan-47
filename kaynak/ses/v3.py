"""Ses paketlerini (WAV) oyuna çevirir: v3.py <V3 klasörü> [<V4 fark klasörü> ...]   (içlerinde vip/ saha/ efekt/ ortam/ arayuz/)
Sonraki klasördeki aynı adlı dosya öncekinin yerine geçer.
Çıktı Meydan47_Godot/ses/. VIP replikleri konusma/<md5(kim+söz)>.ogg olur; liste konvoy_sinema.gd AKIS ile aynı olmalı.
Alınmayanlar: telefon hoparlöründe duyulmayanlar (motor_binek, müzikler), döngüye girmeyen uçak,
sözü bozuk çıkan (polis_yat_2)."""
import hashlib, pathlib, subprocess, sys

kaynaklar = [pathlib.Path(a) for a in sys.argv[1:]]
hedef = pathlib.Path(__file__).resolve().parents[2] / "Meydan47_Godot/ses"

VIP = {
    "surucu": ["Bugün yollar biraz fazla sakin, fark ettin mi?", "Şu virajı geçtik mi yol biraz daha açılıyor.", "Ne oldu?", "Tamam, duruyorum!"],
    "koruma": ["Evet, ben de fark ettim. Biraz garip.", "Şu an için herhangi bir olumsuzluk görünmüyor, devam ediyoruz.", "Bir dakika… Yavaşla.", "İleride bir şey var. Dur, dur!", "Tüm birimler dikkat! İleride şüpheli bir durum var. Konvoy dursun!", "Pusu! Pusu var!"],
    "arka": ["Başkanımız araçta, her şey yolunda.", "Anlaşıldı, duruyoruz!"],
    "merkez": ["Merkezden tüm birimlere, konvoy hareket halinde. Herhangi bir olumsuzluk var mı?"],
}
# Telsizden gelen sözler: dar bant ve sıkıştırma.
TELSIZ = "highpass=f=380,lowpass=f=2900,acompressor=threshold=0.1:ratio=6,volume=1.6,alimiter=limit=0.9"
RADYODAN = ("arka", "merkez", "merkez_ihbar", "ambulans_yolda", "destek_yolda", "heli_geliyor", "ekip_yolda", "ekip_vardi", "vip_arka_uyari", "vip_artci")
ATLA = ["polis_yat_2"]
EK = ["arka_uyari", "artci", "guvende", "nisanci", "sis", "yol_acik"]      # olayla çalan VIP sözleri → saha/vip_*


def cevir(giris: pathlib.Path, cikis: pathlib.Path, radyo: bool = False) -> None:
    cikis.parent.mkdir(parents=True, exist_ok=True)
    suzgec = ["-af", TELSIZ] if radyo else []
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(giris), *suzgec, "-ac", "1", "-ar", "32000",
                    "-c:a", "libvorbis", "-q:a", "3", str(cikis)], check=True)


dosya = {}      # "saha/bomba" → yol
for k in kaynaklar:
    for w in sorted(k.rglob("*.wav")):
        dosya[w.parent.name + "/" + w.stem] = w
n = 0
for kim, sozler in VIP.items():
    for i, soz in enumerate(sozler):
        oyunda = "telsiz" if kim == "merkez" else kim      # oyunda merkezin adı "telsiz"
        cevir(dosya[f"vip/{kim}_{i + 1:02d}"], hedef / "konusma" / (hashlib.md5((oyunda + soz).encode()).hexdigest()[:10] + ".ogg"), kim in RADYODAN)
        n += 1
for ad, w in sorted(dosya.items()):
    klasor, stem = ad.split("/")
    if klasor == "vip":
        if stem not in EK: continue
        klasor, stem = "saha", "vip_" + stem
    if stem not in ATLA:
        cevir(w, hedef / klasor / (stem + ".ogg"), klasor == "saha" and stem.startswith(RADYODAN))
        n += 1
print(n, "dosya")
