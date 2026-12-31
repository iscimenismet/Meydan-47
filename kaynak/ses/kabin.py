"""Araç içi konuşmaları: kabin.py [paket klasörü]. Klasördeki WAV'lar ses/kabin/*.ogg olur (baştaki boşluk kırpılır);
ardından elde kaydı olan her replik için betik/kabin_soz.gd'ye dudak senkronu yazılır: 30 kare/sn ses şiddeti (0-9)
ve ünlülerin zamanı. Kaydı olmayan replik atlanır; oyunda da oynamaz."""
import array, math, pathlib, re, subprocess, sys

kaynak = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else None
kok = pathlib.Path(__file__).resolve().parents[2] / "Meydan47_Godot"
# [dosya, konuşan, söz, sözcüklerin başlangıç ve bitişi (kırpılmış kayıtta, sn; None: sese eşit yayılır)]
SOZ = [
    # Kartalkaya helikopteri
    ["01_Efe", "Efe", "Oğlum, sen uyudun mu az önce?", [(0, .32), (.52, 1.1), (1.36, 1.74), (1.74, 1.88), (1.88, 2.02), (2.02, 2.22)]],
    ["02_Can", "Can", "Yok be, gözümü dinlendiriyordum.", [(0, .38), (.38, .6), (.72, 1.5), (1.62, 2.44)]],
    ["03_Efe", "Efe", "Heh, horlayan da bendim zaten.", [(0, .28), (.46, 1.4), (1.6, 1.72), (1.72, 2.2), (2.2, 2.4)]],
    ["04_Can", "Can", "Ya bir kere de duymayın şunu.", [(.02, .4), (.4, .56), (.56, .82), (.82, .92), (.92, 1.46), (1.46, 1.66)]],
    ["05_Tim_Lideri", "Tim lideri", "Dönüşte uyurusun.", [(0, .62), (.62, 1.14)]],
    # Karayel zırhlısı
    ["k01_makineli", "Makineli", "Bu yolu kim yaptıysa gelsin, bir de o otursun burada.", [(0, .28), (.28, .56), (.56, .74), (.74, 1.34), (1.34, 2.04), (2.16, 2.24), (2.24, 2.32), (2.32, 2.52), (2.52, 2.88), (2.88, 3.3)]],
    ["k02_haberlesme", "Haberleşme", "Şikâyet etme, asfaltın bittiği yere daha gelmedik.", [(.0, .42), (.42, .84), (1.36, 1.82), (1.82, 2.28), (2.28, 2.38), (2.38, 2.64), (2.64, 3.32)]],
    ["k03_sihhiye", "Sıhhiye", "Midesi bulanan kapıya yakın otursun, çantamı kirletmem.", [(.0, .44), (.44, 1.14), (1.14, 1.64), (1.64, 1.94), (1.94, 2.7), (2.98, 3.48), (3.64, 4.1)]],
    ["k04_makineli", "Makineli", "Senin çantada bisküviden başka bir şey yok zaten.", [(.0, .22), (.22, .64), (.64, 1.22), (1.22, 1.5), (1.5, 1.7), (1.7, 1.78), (1.78, 2.04), (2.04, 2.36)]],
    ["k05_sihhiye", "Sıhhiye", "Dönüşte o bisküviyi isteyen yine sen olursun.", [(.0, .38), (.38, .56), (.56, .94), (.94, 1.4), (1.4, 1.64), (1.64, 1.84), (1.84, 2.56)]],
    ["k06_komutan", "Komutan", "Tamam beyler, şaka bitti. Gözünüz açık olsun.", [(.0, .18), (.18, .92), (1.64, 1.76), (1.76, 2.56), (2.9, 3.2), (3.2, 3.4), (3.4, 3.68)]]]
# Zırhlıdaki eski kayıtlar da dudak oynatsın: metinleri ses.gd'dedir.
for ad, soz in re.findall(r'"(d_[a-z]+_\d+)": "([^"]*)"', (kok / "betik/ses.gd").read_text(encoding="utf-8")):
    SOZ.append([ad, "", soz, None])
UNLU = {"a": "a", "e": "e", "ı": "e", "i": "e", "o": "o", "ö": "o", "u": "o", "ü": "o"}
(kok / "ses/kabin").mkdir(parents=True, exist_ok=True)
satir = []
for ad, kim, soz, sozcuk in SOZ:
    eski = ad.startswith("d_")
    ogg = kok / (f"ses/karayel/{ad}.ogg" if eski else f"ses/kabin/{ad.lower()}.ogg")
    wav = next((w for w in kaynak.glob("*.wav") if w.stem.lower() == ad.lower()), None) if kaynak and not eski else None
    if wav:
        suz = "silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.02,volume=1.5,alimiter=limit=0.95"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-af", suz, "-ac", "1", "-ar", "32000", "-c:a", "libvorbis", "-q:a", "4", str(ogg)], check=True)
    if not ogg.exists():
        print("kaydı yok:", ad)
        continue
    ham = subprocess.run(["ffmpeg", "-v", "error", "-i", str(ogg), "-f", "s16le", "-ac", "1", "-ar", "30000", "-"], capture_output=True, check=True).stdout
    x = array.array("h", ham)
    g = [math.sqrt(sum(v * v for v in x[i:i + 1000]) / max(1, len(x[i:i + 1000]))) for i in range(0, len(x), 1000)]
    tepe = max(g)
    zarf = "".join(str(min(9, int((v / tepe) ** .6 * 9.99))) if v > tepe * .06 else "0" for v in g)
    unlu = []
    sozcukler = re.sub(r"[^a-zçğıöşüâ ]", "", soz.replace("İ", "i").lower().replace("â", "a")).split()
    if sozcuk is None:
        # Sözcük zamanı yoksa harf sayısına göre sesli bölüme yayılır.
        dolu = [i for i, c in enumerate(zarf) if c != "0"]
        a, son = dolu[0] / 30, dolu[-1] / 30
        toplam = sum(len(k) for k in sozcukler)
        sozcuk = []
        for k in sozcukler:
            b = a + (son - dolu[0] / 30) * len(k) / toplam
            sozcuk.append((a, b))
            a = b
    for k, (a, b) in zip(sozcukler, sozcuk):
        u = [UNLU[c] for c in k if c in UNLU]
        unlu += [[round(a + (b - a) * (i + .5) / len(u), 2), c] for i, c in enumerate(u)]
    satir.append(f'\t{{"ad": "{ad.lower()}", "kim": "{kim}", "soz": "{soz}", "sn": {len(x) / 30000:.2f}, "zarf": "{zarf}",\n\t\t"unlu": {str(unlu).replace(chr(39), chr(34))}}}')
(kok / "betik/kabin_soz.gd").write_text("class_name KabinSoz\n## kaynak/ses/kabin.py üretir: elle düzenleme.\n\nconst SOZ := [\n" + ",\n".join(satir) + "]\n", encoding="utf-8")
print(len(satir), "replik")
