"""Askeri modelleri (kaynak/model/askeri/*.glb) sadeleştirip oyunun araç ağı biçimine çevirir.
  python3 askeri_cevir.py /tam/yol/askeri.json
  cd ../../Meydan47_Godot && godot --headless -s ../kaynak/model/askeri_paketle.gd -- /tam/yol/askeri.json
Gerekenler: numpy, fast_simplification.
Modellerde burun +X; oyunda -Z. Kamuflajlı yüzeyler doku yerine oyunun prosedürel kamuflajıyla boyanır."""
import json, os, struct, sys
import numpy as np
import fast_simplification

# ad: (dosya, ölçek, hedef üçgen)
MODEL = {"kirpi": ("Kirpi_4x4", .92, 20000), "paletli": ("Paletli_Zirhli", 1.05, 20000),
         "ural": ("Ural_6x6", .95, 18000), "f16": ("F16", 1.0, 9000)}
KAMO = [.5, .5, .5, .8]          # ARAC_BOYA: a=.8 kum üstüne dik yeşil bant; r=.5 tam ton

def srgb(c):
    return [round(float(x * 12.92 if x <= .0031308 else 1.055 * x ** (1 / 2.4) - .055), 3) for x in c[:3]]

def oku(yol):
    d = open(yol, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    return json.loads(d[20:20 + n]), d[20 + n + 8:]

def dizi(j, b, i):
    a = j["accessors"][i]
    g = j["bufferViews"][a["bufferView"]]
    tip = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a["componentType"]]
    k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    o = g.get("byteOffset", 0) + a.get("byteOffset", 0)
    adim = g.get("byteStride", 0) or k * np.dtype(tip).itemsize
    ham = np.frombuffer(b, np.uint8, a["count"] * adim if adim * a["count"] <= len(b) - o else len(b) - o, o)
    ham = np.lib.stride_tricks.as_strided(ham, (a["count"], k * np.dtype(tip).itemsize), (adim, 1))
    return np.ascontiguousarray(ham).view(tip).reshape(a["count"], k)

def matris(nd):
    if "matrix" in nd:
        return np.array(nd["matrix"]).reshape(4, 4).T
    x, y, z, w = nd.get("rotation", [0, 0, 0, 1])
    R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    M = np.eye(4)
    M[:3, :3] = R @ np.diag(nd.get("scale", [1, 1, 1]))
    M[:3, 3] = nd.get("translation", [0, 0, 0])
    return M

def parcalar(t):
    """Ortak köşeli bağlı parçalar."""
    u, ters = np.unique(np.round(t.reshape(-1, 3), 4), axis=0, return_inverse=True)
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
    for i, x in enumerate(f):
        grup.setdefault(bul(x[0]), []).append(i)
    return u, f, list(grup.values())

def sade(t, oran):
    """Bağlı her parçayı oranında indirir; küçücük parçalar (perçin, dişli) atılır."""
    u, f, gr = parcalar(t)
    cikti = []
    for g in gr:
        p = u[f[g]].reshape(-1, 3)
        boy = p.max(0) - p.min(0)
        if oran < .6 and boy.max() < .07:
            continue
        if len(g) <= 12 or oran >= 1:
            cikti.extend(u[f[g]])
            continue
        if oran < .6 and boy.max() < .16:          # küçük çıkıntı: kutusu yeter
            lo, hi = p.min(0), p.max(0)
            k = np.array([[x, y, z] for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])])
            for q in ([0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]):
                cikti.append(k[[q[0], q[1], q[2]]]); cikti.append(k[[q[0], q[2], q[3]]])
            continue
        idx, yeni = np.unique(f[g], return_inverse=True)
        nv, nf = fast_simplification.simplify(u[idx].astype(np.float32), yeni.reshape(-1, 3).astype(np.int32),
                                              target_reduction=float(1 - min(1, max(14 / len(g), oran))), agg=4)
        cikti.extend(nv[nf])
    return np.array(cikti, dtype=float).reshape(-1, 3, 3)

def normaller(t):
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    b = n / (np.linalg.norm(n, axis=1)[:, None] + 1e-12)
    ort, anahtar = {}, [tuple(p) for p in np.round(t.reshape(-1, 3), 3)]
    for i, k in enumerate(anahtar):
        ort.setdefault(k, []).append(i // 3)
    cikti = np.empty((len(t) * 3, 3))
    for i, k in enumerate(anahtar):
        kom = ort[k]
        s = n[kom][b[kom] @ b[i // 3] > .8].sum(0)
        cikti[i] = s / (np.linalg.norm(s) + 1e-12)
    return cikti

def bos():
    return {k: {"v": [], "n": [], "c": [], "uv": [], "uv2": []} for k in ("boya", "cam", "isik")}

def ekle(y, ad, t, renk, uv=(0, 0), uv2=(0, 0)):
    if not len(t):
        return
    n = normaller(t).reshape(-1, 3, 3)
    q = y[ad]
    for tri, nn in zip(t, n):
        for i in (0, 2, 1):
            q["v"].append(tri[i].round(3).tolist()); q["n"].append(nn[i].round(2).tolist())
            q["c"].append(renk); q["uv"].append(list(uv)); q["uv2"].append(list(uv2))

def teker_mi(ad):
    return ad.startswith(("Wheel", "Front-", "Front1", "Rear-", "Rear1"))

def calistir():
    sonuc = {}
    for kisa, (dosya, olcek, hedef) in MODEL.items():
        j, b = oku(os.path.join(os.path.dirname(os.path.abspath(__file__)), "askeri", dosya + ".glb"))
        dugum = []
        def gez(i, P):
            nd = j["nodes"][i]
            M = P @ matris(nd)
            if "mesh" in nd:
                pr = []
                for p in j["meshes"][nd["mesh"]]["primitives"]:
                    v = dizi(j, b, p["attributes"]["POSITION"]).astype(float)
                    v = (np.c_[v, np.ones(len(v))] @ M.T)[:, :3]
                    v = np.c_[v[:, 2], v[:, 1], -v[:, 0]] * olcek          # burun +X -> -Z
                    ix = dizi(j, b, p["indices"]).ravel().astype(int) if "indices" in p else np.arange(len(v))
                    pr.append((v[ix].reshape(-1, 3, 3), j["materials"][p["material"]]))
                dugum.append((nd.get("name", ""), pr))
            for c in nd.get("children", []):
                gez(c, M)
        for r in j["scenes"][0]["nodes"]:
            gez(r, np.eye(4))
        toplam = sum(len(t) for _, pr in dugum for t, _ in pr)
        oran = min(1.0, hedef / toplam)
        govde, taret, taret_yeri = bos(), bos(), None
        for ad, pr in dugum:
            kule = ad in ("Turret", "Roof station")
            if kule:
                hepsi = np.concatenate([t.reshape(-1, 3) for t, _ in pr])
                taret_yeri = [round(float((hepsi[:, 0].max() + hepsi[:, 0].min()) / 2), 3), round(float(hepsi[:, 1].min()), 3)]
                alt = hepsi[hepsi[:, 1] < hepsi[:, 1].min() + .25]
                taret_yeri.append(round(float((alt[:, 2].max() + alt[:, 2].min()) / 2), 3))      # dönme ekseni: tabanın ortası
            tk = teker_mi(ad)
            if tk:
                hepsi = np.concatenate([t.reshape(-1, 3) for t, _ in pr])
                orta = (hepsi.max(0) + hepsi.min(0)) / 2
                yaricap = (hepsi[:, 1].max() - hepsi[:, 1].min()) / 2
                on = 2 if kisa != "paletli" and orta[2] < -1.0 else 1
            for t, m in pr:
                pbr = m.get("pbrMetallicRoughness", {})
                renk = srgb(pbr.get("baseColorFactor", [1, 1, 1]))
                isim = m.get("name", "")
                if "baseColorTexture" in pbr:
                    renk = KAMO
                y = taret if kule else govde
                s = sade(t, max(oran * (.6 if tk else 1.0), .05) if oran < 1 else 1.0)
                if kule:
                    s = s - np.array(taret_yeri)
                if tk:
                    ekle(y, "boya", s, renk, (on, round(float(yaricap), 3)), (round(float(orta[0]), 3), round(float(orta[2]), 3)))
                elif "glass" in isim.lower() or isim in ("Windows", "Canopy"):
                    ekle(y, "cam", s, renk)
                elif isim == "Stop":
                    ekle(y, "isik", s, renk, (5, 0))
                elif isim in ("Lens", "Amber"):
                    ekle(y, "isik", s, renk)
                else:
                    ekle(y, "boya", s, renk, (0, -1) if kisa != "f16" else (0, 0))      # UV.y=-1: mat askeri boya
        sonuc[kisa] = {"govde": govde}
        if taret_yeri:
            sonuc[kisa]["kule"] = taret
        print(kisa, "ucgen", toplam, "->", sum(len(q["v"]) // 3 for g in sonuc[kisa].values() for q in g.values()), "kule", taret_yeri)
    json.dump(sonuc, open(sys.argv[1], "w"))


if __name__ == "__main__":
    calistir()
