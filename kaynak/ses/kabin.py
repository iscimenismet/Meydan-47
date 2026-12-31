"""Helikopter kabini konuşmaları: kabin.py <paket klasörü>. WAV → ses/kabin/*.ogg (baştaki boşluk kırpılır) ve
dudak senkronu için betik/kabin_soz.gd: her repliğin 30 kare/sn ses şiddeti (0-9) ve ünlülerin zamanı."""
import array, math, pathlib, subprocess, sys

kaynak = pathlib.Path(sys.argv[1])
kok = pathlib.Path(__file__).resolve().parents[2] / "Meydan47_Godot"
# [dosya, konuşan, söz, sözcüklerin başlangıç ve bitişi (kırpılmış kayıtta, sn)]
SOZ = [
    ["01_Efe", "Efe", "Oğlum, sen uyudun mu az önce?", [(0, .32), (.52, 1.1), (1.36, 1.74), (1.74, 1.88), (1.88, 2.02), (2.02, 2.22)]],
    ["02_Can", "Can", "Yok be, gözümü dinlendiriyordum.", [(0, .38), (.38, .6), (.72, 1.5), (1.62, 2.44)]],
    ["03_Efe", "Efe", "Heh, horlayan da bendim zaten.", [(0, .28), (.46, 1.4), (1.6, 1.72), (1.72, 2.2), (2.2, 2.4)]],
    ["04_Can", "Can", "Ya bir kere de duymayın şunu.", [(.02, .4), (.4, .56), (.56, .82), (.82, .92), (.92, 1.46), (1.46, 1.66)]],
    ["05_Tim_Lideri", "Tim lideri", "Dönüşte uyurusun.", [(0, .62), (.62, 1.14)]]]
UNLU = {"a": "a", "e": "e", "ı": "e", "i": "e", "o": "o", "ö": "o", "u": "o", "ü": "o"}
(kok / "ses/kabin").mkdir(parents=True, exist_ok=True)
satir = []
for ad, kim, soz, sozcuk in SOZ:
    ogg = kok / f"ses/kabin/{ad.lower()}.ogg"
    suz = "silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.02,volume=1.5,alimiter=limit=0.95"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(kaynak / f"{ad}.wav"), "-af", suz, "-ac", "1", "-ar", "32000", "-c:a", "libvorbis", "-q:a", "4", str(ogg)], check=True)
    ham = subprocess.run(["ffmpeg", "-v", "error", "-i", str(ogg), "-f", "s16le", "-ac", "1", "-ar", "30000", "-"], capture_output=True, check=True).stdout
    x = array.array("h", ham)
    g = [math.sqrt(sum(v * v for v in x[i:i + 1000]) / max(1, len(x[i:i + 1000]))) for i in range(0, len(x), 1000)]
    tepe = max(g)
    zarf = "".join(str(min(9, int((v / tepe) ** .6 * 9.99))) if v > tepe * .06 else "0" for v in g)
    unlu = []
    for k, (a, b) in zip(soz.replace("İ", "i").lower().split(), sozcuk):
        u = [UNLU[c] for c in k if c in UNLU]
        unlu += [[round(a + (b - a) * (i + .5) / len(u), 2), c] for i, c in enumerate(u)]
    satir.append(f'\t{{"ad": "{ad.lower()}", "kim": "{kim}", "soz": "{soz}", "sn": {len(x) / 30000:.2f}, "zarf": "{zarf}",\n\t\t"unlu": {str(unlu).replace(chr(39), chr(34))}}}')
(kok / "betik/kabin_soz.gd").write_text("class_name KabinSoz\n## kaynak/ses/kabin.py üretir: elle düzenleme.\n\nconst SOZ := [\n" + ",\n".join(satir) + "]\n", encoding="utf-8")
print("\n".join(satir))
