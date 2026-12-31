"""Koruma aracı (Passat) modelini sadeleştirip oyunun araç ağı biçimine çevirir.
  node passat_dok.js ham.json && python3 passat_cevir.py ham.json passat.json
  cd ../../Meydan47_Godot && godot --headless -s ../kaynak/model/passat_paketle.gd -- /tam/yol/passat.json
Gerekenler: playwright, numpy, fast_simplification."""
import json, sys
import numpy as np
import fast_simplification

OLCEK = 1.08                 # boy 4.93 m -> 5.3 m (oyundaki koruma aracı)
TEKER_R, TEKER_Z = .34, 1.395

def parcalar(v):
    """Üçgen çorbasını ortak köşeli bağlı parçalara ayırır."""
    u, ters = np.unique(np.round(v, 4), axis=0, return_inverse=True)
    f = ters.reshape(-1, 3)
    kok = np.arange(len(u))
    def bul(i):
        while kok[i] != i:
            kok[i] = kok[kok[i]]
            i = kok[i]
        return i
    for a, b, c in f:
        r = bul(a)
        kok[bul(b)] = r
        kok[bul(c)] = r
    grup = {}
    for i, t in enumerate(f):
        grup.setdefault(bul(t[0]), []).append(i)
    return u, f, list(grup.values())

def sade(v, oran):
    u, f, gr = parcalar(v)
    cikti = []
    for g in gr:
        t = u[f[g]]
        boyut = t.reshape(-1, 3).max(0) - t.reshape(-1, 3).min(0)
        if len(g) <= 120 and boyut.max() < .09:
            # küçük parça (LED, çıta boğumu, plaka harfi): yalnız dışa bakan yüzleri kalır
            n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
            alan = np.linalg.norm(n, axis=1)
            n /= alan[:, None] + 1e-12
            d = t.reshape(-1, 3).mean(0) - np.array([0, .7, 0]); d[2] *= 1.6; d /= np.linalg.norm(d)
            puan = np.where(alan > 1e-7, n @ d, -9)
            sec = np.argsort(-puan)[:max(2, min(len(g) // 4, 6))]
            cikti.extend(t[sec])
        elif len(g) <= 12:
            cikti.extend(t)
        else:
            yuz = f[g]
            idx, yeni = np.unique(yuz, return_inverse=True)
            nv, nf = fast_simplification.simplify(u[idx].astype(np.float32), yeni.reshape(-1, 3).astype(np.int32),
                                                  target_reduction=1 - min(1, max(12 / len(g), oran)), agg=3)
            cikti.extend(nv[nf])
    return np.array(cikti, dtype=float)

def normaller(t):
    """Komşu yüzlerin açısı küçükse normal yumuşar, keskin kenar keskin kalır."""
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    alan = np.linalg.norm(n, axis=1)
    b = n / (alan[:, None] + 1e-12)
    ort = {}
    anahtar = [tuple(p) for p in np.round(t.reshape(-1, 3), 3)]
    for i, k in enumerate(anahtar):
        ort.setdefault(k, []).append(i // 3)
    cikti = np.empty((len(t) * 3, 3))
    for i, k in enumerate(anahtar):
        kom = ort[k]
        sec = b[kom] @ b[i // 3] > .75
        s = n[kom][sec].sum(0)
        cikti[i] = s / (np.linalg.norm(s) + 1e-12)
    return cikti

def don(p):          # burun -Z
    return p * np.array([-OLCEK, OLCEK, -OLCEK])

ham = json.load(open(sys.argv[1]))
yuzey = {k: {"v": [], "n": [], "c": [], "uv": [], "uv2": []} for k in ("boya", "cam", "isik")}

def ekle(ad, t, renk, uv=(0, 0), uv2=(0, 0)):
    if not len(t):
        return
    w = don(t.reshape(-1, 3)).reshape(-1, 3, 3)
    n = normaller(w).reshape(-1, 3, 3)
    q = yuzey[ad]
    for tri, nn in zip(w, n):
        for i in (0, 2, 1):      # Godot'ta ön yüz saat yönüdür
            q["v"].append(tri[i].round(4).tolist()); q["n"].append(nn[i].round(3).tolist())
            q["c"].append(renk); q["uv"].append(list(uv)); q["uv2"].append(list(uv2))

# Marka amblemi alınmaz: ön ve arkadaki yuvarlak işaretin yerine düz bir krom çıta konur
# (baklava biçimi gerçek bir markanın logosuna benziyordu). [y, z, yarıçap]
AMBLEM = [(.69, 2.47, .1), (.84, -2.43, .08)]

def ambleksiz(v):
    t = v.reshape(-1, 3, 3)
    m = t.mean(1)
    at = np.zeros(len(t), bool)
    for y, z, r in AMBLEM:
        at |= (np.hypot(t[:, :, 0], t[:, :, 1] - y).max(1) < r * 1.2) & (np.abs(m[:, 2] - z) < .07)
    return t[~at].reshape(-1, 3)

def baklava(y, z, r):
    s = np.sign(z)
    p = [np.array([x * r * 1.5, y + h * r * .2, z]) for x, h in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
    c = np.array([0, y, z + s * .002])
    ic = [c + (q - c) * .3 for q in p]
    t = []
    for i in range(4):
        a, b, cc, d = p[i], p[(i + 1) % 4], ic[(i + 1) % 4], ic[i]
        t += [[a, b, cc], [a, cc, d], [a, cc, b], [a, d, cc]]
    ekle("boya", np.array(t), [.82, .86, .9])

tekerler = {}
for no, m in enumerate(ham):
    v = np.array(m["v"]).reshape(-1, 3)
    if no >= 16:
        v = ambleksiz(v)
        if not len(v):
            continue
    r, g, b = m["renk"]
    renk = [round(r, 3), round(g, 3), round(b, 3)]
    if no < 16:                                   # dört teker, her biri dört ağ
        sx, sz = np.sign(v[:, 0].mean()), np.sign(v[:, 2].mean())
        w = don(np.array([sx * .8, TEKER_R, sz * TEKER_Z]))
        on = w[2] < 0
        ekle("boya", sade(v, .09), renk, (2 if on else 1, round(TEKER_R * OLCEK, 4)), (round(float(w[0]), 4), round(float(w[2]), 4)))
    elif m["ad"].startswith("Flash"):             # çakar mercekleri
        sag = m["ad"] == "Flash1"
        ekle("isik", sade(v, 1), [1.0, .06, .1] if sag else [.08, .2, 1.0], (.8 if sag else .2, 1))
    elif abs(r - .52) < .02 and g < .02 or (r > .98 and g < .02):   # stop lambaları
        ekle("isik", sade(v, .3), [.8, .03, .06], (5, 0))
    elif r > .98 and g > .98:                     # gündüz farı
        ekle("isik", sade(v, .25), [.95, .97, 1.0])
    elif abs(r - .03) < .01 and abs(b - .10) < .02:    # camlar
        ekle("cam", v.reshape(-1, 3, 3), renk)      # camlar sadeleşince delinir
    else:
        ekle("boya", sade(v, .3), renk)
for y, z, r in AMBLEM:
    baklava(y, z, r * .75)
for k, q in yuzey.items():
    print(k, len(q["v"]) // 3)
json.dump(yuzey, open(sys.argv[2], "w"))
