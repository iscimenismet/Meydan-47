#!/usr/bin/env python3
"""Gece konvoyu reklamından yeni varyant: planları seç, sırala, kapanış yazısını değiştir. Render gerektirmez.
Depo kökünden:
  python3 .claude/skills/reklam-filmi/varyant.py -o cikti.mp4 --uzun 42sn.mp4 --kisa 23sn.mp4 \
      --planlar binis,tampon,tekerlek,ikili,gecis,kahraman [--baslik "KONVOYU|SEN YÖNET"] [--cta "ÜCRETSİZ OYNA"] [--kanca "SEN OLSAN|NE YAPARDIN?"]
"""
import argparse, os, subprocess, sys, tempfile
from PIL import Image, ImageDraw, ImageFont
import numpy as np

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
FONT = os.path.join(KOK, "Meydan47_Godot/font/BarlowCondensed.ttf")
MUZIK = os.path.join(KOK, "Meydan47_Godot/ses/muzik/vip_giris.ogg")
MOTOR = os.path.join(KOK, "Meydan47_Godot/ses/karayel/motor.ogg")
VURUS, FPS, W, H = 0.866, 60, 1080, 1920
# ad: (kaynak, başlangıç sn, vuruş sayısı). Vuruşlar planın kendi süresini aşmaz.
PLAN = {
    "binis": ("kisa", 0.0, 5), "karanlik": ("uzun", 0.0, 3), "tampon": ("uzun", 5.26, 4),
    "tekerlek": ("uzun", 8.69, 2), "ikili": ("uzun", 10.31, 2), "ustgecit": ("uzun", 12.69, 3),
    "yandan": ("uzun", 15.39, 2), "arkadan": ("uzun", 17.22, 3), "kahraman": ("uzun", 19.88, 1),
    "tunel": ("uzun", 21.09, 3), "tunel_isik": ("uzun", 23.69, 3), "agir": ("uzun", 26.29, 4),
    "gecis": ("uzun", 29.75, 2), "viraj": ("uzun", 31.49, 3), "final": ("uzun", 34.09, 5),
}
KART_SN, GUCLU, SON_VURUS, DONGU = 2.6, 5.26, 20.9, 5.19

def yazi(boy):
    f = ImageFont.truetype(FONT, boy)
    try: f.set_variation_by_axes([700])
    except OSError: pass
    return f

def satirlar(metin, boy, y, renk=(242, 244, 250), kontur=0):
    """Ortalanmış satırları saydam katmana çizer; taşan satır ekrana sığacak kadar küçülür."""
    kat = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(kat)
    for i, s in enumerate(metin.split("|")):
        b = boy
        while yazi(b).getlength(s) > W * .88: b -= 4
        d.text((W / 2, y + i * boy * 1.05), s, font=yazi(b), fill=renk + (255,), anchor="mm",
               stroke_width=kontur, stroke_fill=(0, 0, 0, 220))
    return kat

def kart(klasor, baslik, cta):
    n = int(KART_SN * FPS)
    ana = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    satir = len(baslik.split("|"))
    ana.alpha_composite(satirlar(baslik, 189, int(H * .35)))
    cizgi_y = int(H * .35 + (satir - 1) * 198 + 140)
    d = ImageDraw.Draw(ana)
    d.rectangle([W * .28, cizgi_y, W * .5, cizgi_y + 4], fill=(190, 25, 25, 255))
    d.rectangle([W * .5, cizgi_y, W * .72, cizgi_y + 4], fill=(30, 76, 216, 255))
    ana.alpha_composite(satirlar("MEYDAN 47", 103, cizgi_y + 125, (180, 186, 198)))
    if cta: ana.alpha_composite(satirlar(cta, 86, int(H * .75), (255, 204, 40)))
    a = np.asarray(ana).astype(float)
    x = np.linspace(0, 1, W)[None, :, None]
    for i in range(n):
        an = min(max((i / FPS - .5) / 1.6, 0), 1) * 1.5 - .25        # kırmızı-mavi ışık geçişi
        c = a[:, :, :3].copy()
        for kay, renk in ((.09, (255, 64, 56)), (-.09, (76, 128, 255))):
            k = np.exp(-((x - an + kay) * 9) ** 2) * .75
            c = c * (1 - k) + np.array(renk) * k
        g = min(i / (FPS * .25), 1)
        kare = (c * a[:, :, 3:] / 255 * g).astype(np.uint8)
        Image.fromarray(kare).save(os.path.join(klasor, "k%04d.png" % i))
    return n

def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("-o", required=True)
    p.add_argument("--uzun", required=True, help="42 sn'lik uzun film")
    p.add_argument("--kisa", help="23 sn'lik kısa kesim (yalnız 'binis' planı için)")
    p.add_argument("--planlar", required=True, help=",".join(PLAN))
    p.add_argument("--baslik", default="KONVOYU|SEN YÖNET")
    p.add_argument("--cta", default="")
    p.add_argument("--kanca", default="", help="ilk 2 saniyede üstte görünen soru")
    a = p.parse_args()
    adlar = a.planlar.split(",")
    for ad in adlar:
        if ad not in PLAN: sys.exit("Bilinmeyen plan: %s. Olanlar: %s" % (ad, ",".join(PLAN)))
        if PLAN[ad][0] == "kisa" and not a.kisa: sys.exit("'binis' için --kisa gerekli")

    gec = tempfile.mkdtemp()
    girdi, suz, vurus, kare = [], [], 0, 0
    for i, ad in enumerate(adlar):
        kaynak, bas, v = PLAN[ad]
        vurus += v
        n = round(vurus * VURUS * FPS) - kare
        kare += n
        girdi += ["-ss", "%.4f" % bas, "-t", "%.4f" % (n / FPS + .2), "-i", a.kisa if kaynak == "kisa" else a.uzun]
        suz.append("[%d:v]fps=%d,trim=end_frame=%d,setpts=PTS-STARTPTS,setsar=1[v%d]" % (i, FPS, n, i))
    nk = kart(gec, a.baslik, a.cta)
    m = len(adlar)
    girdi += ["-framerate", str(FPS), "-i", os.path.join(gec, "k%04d.png")]
    suz.append("[%d:v]format=yuv420p,setsar=1[v%d]" % (m, m))
    suz.append("".join("[v%d]" % i for i in range(m + 1)) + "concat=n=%d:v=1:a=0[vb]" % (m + 1))
    sure = (kare + nk) / FPS
    son = "[vb]"
    k = m + 1
    if a.kanca:
        yol = os.path.join(gec, "kanca.png")
        satirlar(a.kanca, 120, int(H * .17), kontur=8).save(yol)
        girdi += ["-i", yol]
        suz.append("[vb][%d:v]overlay=enable='lt(t,2.2)'[vk]" % k)
        son = "[vk]"
        k += 1
    # Müzik: binişle başlıyorsa güçlü giriş biniş bitince gelir, yoksa ilk karede.
    bas = GUCLU - 5 * VURUS if adlar[0] == "binis" else GUCLU
    parca, kalan, t0 = [], sure, bas
    while kalan > 0:
        uz = min(kalan + .03, SON_VURUS - t0)
        parca.append((t0, t0 + uz)); kalan -= uz - .03; t0 = DONGU
    F = "aformat=sample_rates=48000:channel_layouts=stereo"
    for j, (x, y) in enumerate(parca):
        girdi += ["-i", MUZIK]
        suz.append("[%d:a]atrim=%.3f:%.3f,asetpts=PTS-STARTPTS,%s[m%d]" % (k + j, x, y, F, j))
    onceki = "[m0]"
    for j in range(1, len(parca)):
        suz.append("%s[m%d]acrossfade=d=0.03:c1=tri:c2=tri[b%d]" % (onceki, j, j)); onceki = "[b%d]" % j
    girdi += ["-stream_loop", "-1", "-i", MOTOR]
    suz.append("%satrim=0:%.3f,afade=t=in:d=0.1,afade=t=out:st=%.3f:d=1.2,volume=0.92[mz]" % (onceki, sure, sure - 1.2))
    suz.append("[%d:a]atrim=0:%.3f,%s,volume=0.05,lowpass=f=900,afade=t=out:st=%.3f:d=2[mo]" % (k + len(parca), sure, F, sure - 2))
    suz.append("[mz][mo]amix=inputs=2:normalize=0,volume=6.2dB,alimiter=limit=0.89,apad,atrim=0:%.3f[ses]" % sure)
    subprocess.run(["ffmpeg", "-v", "error", "-y"] + girdi + ["-filter_complex", ";".join(suz), "-map", son, "-map", "[ses]",
        "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p", "-r", str(FPS),
        "-c:a", "aac", "-b:a", "224k", "-t", "%.3f" % sure, "-movflags", "+faststart", a.o], check=True)
    print("HAZIR %s  %.1f sn  (%s)" % (a.o, sure, " > ".join(adlar)))

if __name__ == "__main__": main()
