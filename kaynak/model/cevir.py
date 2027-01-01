#!/usr/bin/env python3
# Yangın helikopteri ve uçağının USD modellerini oyunun ağlarına çevirir (depo kökünde):
#   pip install usd-core numpy
#   python3 kaynak/model/cevir.py /tmp/model.json
#   cd Meydan47_Godot && godot --headless -s ../kaynak/model/paketle.gd -- /tmp/model.json
# Gövde tek ağ olur; dönen pervaneler merkezleri (0,0,0) olan ayrı ağlardır.
import json, sys
import numpy as np
from pxr import Usd, UsdGeom, UsdShade

def srgb(c): return [float(12.92 * v if v <= .0031308 else 1.055 * v ** (1 / 2.4) - .055) for v in c]

def oku(yol):
    st = Usd.Stage.Open(yol)
    xf = UsdGeom.XformCache()
    for p in st.Traverse():
        if not p.IsA(UsdGeom.Mesh): continue
        m = UsdGeom.Mesh(p)
        M = np.array(xf.GetLocalToWorldTransform(p))
        v = np.array(m.GetPointsAttr().Get()) @ M[:3, :3] + M[3, :3]
        mat = UsdShade.MaterialBindingAPI(p).ComputeBoundMaterial()[0]
        sh = UsdShade.Shader(mat.GetPrim().GetChildren()[0])
        renk = srgb(sh.GetInput("diffuseColor").Get())
        kose = m.GetFaceVertexIndicesAttr().Get()
        ucgen, i = [], 0
        for k in m.GetFaceVertexCountsAttr().Get():
            # USD saat yönünün tersini, Godot saat yönünü ön yüz sayar.
            for j in range(1, k - 1): ucgen += [kose[i], kose[i + j + 1], kose[i + j]]
            i += k
        v, n, ucgen = kirik(v, ucgen)
        yield int(p.GetName()[4:]), v, n, ucgen, renk

def kirik(v, ucgen):
    """Dosyada normal yok: aralarında 45 dereceden az açı olan yüzler yumuşar, keskin kenarlar ayrı köşe olur."""
    t = np.array(ucgen).reshape(-1, 3)
    # saat yönündeki üçgende dışa bakan normal (c-a) x (b-a)
    fn = np.cross(v[t[:, 2]] - v[t[:, 0]], v[t[:, 1]] - v[t[:, 0]])
    birim = fn / np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12)
    komsu = [[] for _ in v]
    for i, q in enumerate(t):
        for k in q: komsu[k].append(i)
    yv, yn, yi, bul = [], [], [], {}
    for i, q in enumerate(t):
        for k in q:
            n = sum((fn[j] for j in komsu[k] if birim[j] @ birim[i] > .7), fn[i] * 1e-9)
            n = n / max(np.linalg.norm(n), 1e-12)
            a = (k, tuple(n.round(3)))
            if a not in bul:
                bul[a] = len(yv); yv.append(v[k]); yn.append(n)
            yi.append(bul[a])
    return np.array(yv), np.array(yn), yi

def yaz(parcalar, secim, olcek, merkez):
    V, N, C, I = [], [], [], []
    for no, v, n, u, renk in parcalar:
        if no not in secim: continue
        I += [x + len(V) for x in u]
        # Model: Z yukarı, burun -X. Oyun: Y yukarı, burun -Z.
        V += (((v - merkez) * olcek)[:, [1, 2, 0]]).round(4).tolist()
        N += n[:, [1, 2, 0]].round(4).tolist()
        C += [renk] * len(v)
    return {"v": V, "n": N, "c": C, "i": I}

def orta(parcalar, secim):
    v = np.vstack([p[1] for p in parcalar if p[0] in secim])
    return (v.min(0) + v.max(0)) / 2

cikti = {}
heli = list(oku("kaynak/model/heli.usda"))
ana, kuyruk = set(range(106, 120)), set(range(120, 135))
h_olcek, h_o = .75, np.array([-.53, 0, 0])
h_ana = np.array([-.53, 0, 4.25])
h_kuy = orta(heli, kuyruk)
# Modelin kabartma "İTFAİYE / 112" yazıları alınmaz: yazıyı oyun koyar (Itfaiye.hava_yazilari).
cikti["heli_govde"] = yaz(heli, {p[0] for p in heli} - ana - kuyruk - {21, 22, 64, 65}, h_olcek, h_o)
cikti["heli_rotor"] = yaz(heli, ana, h_olcek, h_ana)
cikti["heli_kuyruk"] = yaz(heli, kuyruk, h_olcek, h_kuy)
ucak = list(oku("kaynak/model/ucak.usdc"))
sol, sag = {25, 26, 27, 28, 75, 76, 77, 78}, {55, 56, 57, 58, 88, 89, 90, 91}
u_olcek, u_o = .7, np.array([0, 0, 0])
cikti["ucak_govde"] = yaz(ucak, {p[0] for p in ucak} - sol - sag - {10, 11, 40, 41}, u_olcek, u_o)
yer = {"heli_rotor": ((h_ana - h_o) * h_olcek)[[1, 2, 0]], "heli_kuyruk": ((h_kuy - h_o) * h_olcek)[[1, 2, 0]]}
for ad, secim in [("ucak_pal_sol", sol), ("ucak_pal_sag", sag)]:
    o = orta(ucak, secim)
    cikti[ad] = yaz(ucak, secim, u_olcek, o)
    yer[ad] = ((o - u_o) * u_olcek)[[1, 2, 0]]
for k, v in yer.items(): print(k, v.round(3).tolist())
json.dump(cikti, open(sys.argv[1], "w"))
