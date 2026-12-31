"""Makam aracı, orman arazözü ve küçük yangın uçağı (kaynak/model/arac/*.glb) oyunun araç ağına çevrilir.
  python3 yeni_cevir.py /tam/yol/yeni.json
  cd ../../Meydan47_Godot && godot --headless -s ../kaynak/model/askeri_paketle.gd -- /tam/yol/yeni.json
Gerekenler: numpy, fast_simplification. Modellerde burun +X; oyunda -Z.
Marka amblemleri alınmaz: yıldız ve jant göbeği yerine düz bir krom çıta konur; marka, kurum yazıları ve
tescil harfleri depo kopyasında da yoktur (yazıları oyun kendisi koyar). Depo amblemi çeviride ayıklanır."""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from askeri_cevir import oku, dizi, matris, parcalar, sade, ekle, bos, srgb

# ad: (ölçek, hedef üçgen)
MODEL = {"makam": (1.09, 60000), "orman": (.82, 18000), "kucuk_ucak": (.65, 9000)}
KROM = [.82, .86, .9]

def amblem_parcasi(model, dugum, mat, lo, hi, n):
    """Marka amblemine ait bağlı parça (model koordinatında)."""
    if model != "makam" or mat != "Chrome":
        return False
    if dugum == "Grille" and lo[0] < 2.46 and lo[1] > .82:       # kaput yıldızı
        return True
    return dugum.startswith("Wheel") and n == 36                  # jant göbeğindeki üç kollu yıldız

def baklava(y, x, yy, z, r, eksen):
    """Kurgusal işaret: düz çıta. eksen 0: x'e bakar, 2: z'ye bakar."""
    u = np.array([0, 0, 1.0]) if eksen == 0 else np.array([1.0, 0, 0])
    v = np.array([0, 1.0, 0])
    m = np.array([x, yy, z])
    dis = [m + u * x * r * 1.5 + v * h * r * .2 for x, h in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
    ic = [m + (p - m) * .3 for p in dis]
    t = []
    for i in range(4):
        a, b, c, d = dis[i], dis[(i + 1) % 4], ic[(i + 1) % 4], ic[i]
        t += [[a, b, c], [a, c, d], [a, c, b], [a, d, c]]
    ekle(y, "boya", np.array(t), KROM)

def calistir():
    sonuc = {}
    kok = os.path.join(os.path.dirname(os.path.abspath(__file__)), "arac")
    for kisa, (olcek, hedef) in MODEL.items():
        j, b = oku(os.path.join(kok, kisa + ".glb"))
        toplam = sum(j["accessors"][p["indices"]]["count"] // 3 for m in j["meshes"] for p in m["primitives"])
        oran = min(1.0, hedef / toplam)
        govde, pal, pal_yeri = bos(), bos(), None
        oyun = lambda v: np.c_[v[:, 2], v[:, 1], -v[:, 0]] * olcek          # burun +X -> -Z
        for nd in j["nodes"]:
            if "mesh" not in nd:
                continue
            ad, M = nd.get("name", ""), matris(nd)
            teker = None
            if ad.startswith("Wheel"):      # eksen ve yarıçap tekerin bütününden: parça parça alınırsa jant lastikten ayrı döner
                hepsi = []
                for p in j["meshes"][nd["mesh"]]["primitives"]:
                    q = dizi(j, b, p["attributes"]["POSITION"]).astype(float)
                    hepsi.append((np.c_[q, np.ones(len(q))] @ M.T)[:, :3])
                h = oyun(np.concatenate(hepsi))
                teker = ((h.max(0) + h.min(0)) / 2, (h[:, 1].max() - h[:, 1].min()) / 2)
            for p in j["meshes"][nd["mesh"]]["primitives"]:
                v = dizi(j, b, p["attributes"]["POSITION"]).astype(float)
                v = (np.c_[v, np.ones(len(v))] @ M.T)[:, :3]
                ix = dizi(j, b, p["indices"]).ravel().astype(int)
                t = v[ix].reshape(-1, 3, 3)
                m = j["materials"][p["material"]]
                isim = m.get("name", "")
                if kisa == "makam":
                    u, f, gr = parcalar(t)
                    at = []
                    for g in gr:
                        q = u[f[g]].reshape(-1, 3)
                        if amblem_parcasi(kisa, ad, isim, q.min(0), q.max(0), len(g)):
                            at.extend(g)
                    if at:
                        t = np.delete(t, at, axis=0)
                if kisa == "orman" and isim in ("White", "Forest"):          # depodaki yuvarlak kurum amblemi
                    u, f, gr = parcalar(t)
                    at = []
                    for g in gr:
                        q = u[f[g]].reshape(-1, 3)
                        if len(g) in (32, 380) and q[:, 1].min() > 2.5 and abs(q[:, 2].mean()) > 1.15:
                            at.extend(g)
                    if at:
                        t = np.delete(t, at, axis=0)
                if not len(t):
                    continue
                t = oyun(t.reshape(-1, 3)).reshape(-1, 3, 3)
                tk = ad.startswith("Wheel")
                pv = ad == "Propeller"
                s = sade(t, max(oran * (.7 if tk else 1.0), .08) if oran < 1 else 1.0)
                renk = srgb(m.get("pbrMetallicRoughness", {}).get("baseColorFactor", [1, 1, 1]))
                y = pal if pv else govde
                if pv:
                    if pal_yeri is None:
                        h = oyun(v)
                        pal_yeri = ((h.max(0) + h.min(0)) / 2).round(3)
                    s = s - pal_yeri
                if tk:
                    orta, yaricap = teker
                    ekle(y, "boya", s, renk, (2 if orta[2] < 0 else 1, round(float(yaricap), 3)),
                         (round(float(orta[0]), 3), round(float(orta[2]), 3)))
                elif isim in ("Smoke", "Armoured glass", "Canopy"):
                    ekle(y, "cam", s, renk)
                elif isim == "Stop":
                    ekle(y, "isik", s, renk, (5, 0))
                elif isim in ("Lens", "Amber", "Daylight", "Blue", "Scarlet"):
                    ekle(y, "isik", s, renk)
                else:
                    ekle(y, "boya", s, renk, (0, 0))
        if kisa == "makam":
            baklava(govde, 0.0, .9 * olcek, -2.42 * olcek, .07, 2)          # kaputta
        sonuc[kisa] = {"govde": govde}
        if pal_yeri is not None:
            sonuc[kisa]["kule"] = pal
        print(kisa, toplam, "->", sum(len(q["v"]) // 3 for g in sonuc[kisa].values() for q in g.values()), "pervane", pal_yeri)
    json.dump(sonuc, open(sys.argv[1], "w"))

if __name__ == "__main__":
    calistir()
