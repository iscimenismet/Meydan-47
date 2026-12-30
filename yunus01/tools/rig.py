# USDZ sürücü modelini iskelete bağlar: parça sınıflandırma, bacakları simetrik ve ayakta duracak
# boya getirme, köşe ağırlıkları. Çıktı: JSON (tools/rig.mjs bunu animasyonlu GLB yapar).
# Kullanım: python3 -I tools/rig.py varlik/surucu-kaynak.usdz cikti.json      (pip install usd-core numpy)
import sys, json, numpy as np
from pxr import Usd, UsdGeom, UsdShade, Gf

st = Usd.Stage.Open(sys.argv[1]); cache = UsdGeom.XformCache()
def malzeme(prim):
    b = UsdShade.MaterialBindingAPI(prim).ComputeBoundMaterial()[0]
    d = dict(ad='-', renk=[0.5, 0.5, 0.5], puruz=0.6, metal=0.0)
    if not b: return d
    d['ad'] = b.GetPrim().GetName()
    for c in Usd.PrimRange(b.GetPrim()):
        s = UsdShade.Shader(c)
        if not s: continue
        for n, k in (('diffuseColor', 'renk'), ('roughness', 'puruz'), ('metallic', 'metal')):
            i = s.GetInput(n)
            if i and i.Get() is not None:
                v = i.Get(); d[k] = [float(x) for x in v] if hasattr(v, '__len__') else float(v)
    return d

kemik = json.load(open(__file__.rsplit('/', 2)[0] + '/data/iskelet.json'))['kemik']
K = {a: np.array(p) for a, u, p in kemik}; NO = {a: i for i, (a, u, p) in enumerate(kemik)}

def bilesenler(V, T):
    anahtar = {}; w = np.array([anahtar.setdefault(tuple(v), len(anahtar)) for v in np.round(V, 4)])
    ust = list(range(len(anahtar)))
    def bul(i):
        while ust[i] != i: ust[i] = ust[ust[i]]; i = ust[i]
        return i
    for a, b, c in w[T]: ust[bul(a)] = bul(b); ust[bul(b)] = bul(c)
    g = {}
    for n, t in enumerate(T): g.setdefault(bul(w[t[0]]), []).append(n)
    return list(g.values())

# sağ bacak (modelin verdiği): kalça, diz, bilek -> yeni eklemler
H0, D0, B0 = np.array([-0.095, 0.925, -0.05]), np.array([-0.29, 0.59, 0.31]), np.array([-0.35, 0.11, 0.27])
H1 = H0; u0 = (D0 - H0) / np.linalg.norm(D0 - H0); D1 = H1 + u0 * 0.46
v0 = (B0 - D0) / np.linalg.norm(B0 - D0); B1 = D1 + v0 * 0.43
assert np.allclose(D1, K['bacakAltR'], atol=0.005) and np.allclose(B1, K['ayakR'], atol=0.005), (D1, B1)
def boyla(p, bas, yon, yeniBas, boy0, boy1):
    d = np.dot(p - bas, yon)
    return p - bas + yeniBas - yon * np.clip(d, 0, boy0) * (1 - boy1 / boy0)

cikis = {}  # malzeme adı -> dict
def ekle(md, P, N, J, W, T):
    c = cikis.setdefault(md['ad'], dict(mat=md, p=[], n=[], j=[], w=[], t=[], kay=0))
    kullan = np.unique(T); yeni = {v: i for i, v in enumerate(kullan)}
    c['p'] += np.round(P[kullan], 5).tolist(); c['n'] += np.round(N[kullan], 3).tolist()
    c['j'] += J[kullan].tolist(); c['w'] += np.round(W[kullan], 3).tolist()
    c['t'] += [[yeni[a] + c['kay'], yeni[b] + c['kay'], yeni[d] + c['kay']] for a, b, d in T]
    c['kay'] += len(kullan)

def oku(p):
    m = UsdGeom.Mesh(p); X = cache.GetLocalToWorldTransform(p)
    P = np.array([X.Transform(Gf.Vec3d(*map(float, q))) for q in m.GetPointsAttr().Get()])
    P = np.c_[P[:, 0], P[:, 2], -P[:, 1]]  # oyun eksenleri
    say = list(m.GetFaceVertexCountsAttr().Get()); idx = list(m.GetFaceVertexIndicesAttr().Get())
    fm = [malzeme(p)] * len(say)
    for sub in UsdGeom.Subset.GetAllGeomSubsets(m):
        md = malzeme(sub.GetPrim())
        for f in sub.GetIndicesAttr().Get(): fm[f] = md
    T, TM, o = [], [], 0
    for f, c in enumerate(say):
        for t in range(1, c - 1): T.append((idx[o], idx[o + t], idx[o + t + 1])); TM.append(fm[f])
        o += c
    return P, np.array(T), TM

def normaller(P, T):
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); N = np.zeros_like(P)
    for k in range(3): np.add.at(N, T[:, k], n)
    return N / (np.linalg.norm(N, axis=1, keepdims=True) + 1e-12)

def yaz(P, T, TM, J, W):
    N = normaller(P, T)
    for ad in sorted(set(m['ad'] for m in TM)):
        sec = [i for i, m in enumerate(TM) if m['ad'] == ad]
        ekle(TM[sec[0]], P, N, J, W, T[sec])

parcalar = {p.GetName(): p for p in st.Traverse() if p.GetTypeName() == 'Mesh'}
def agirlik(n):
    J = np.zeros((n, 4), int); W = np.zeros((n, 4)); W[:, 0] = 1
    return J, W

for ad, prim in parcalar.items():
    if ad == 'SolBacak': continue
    P, T, TM = oku(prim)
    J, W = agirlik(len(P))
    for bil in bilesenler(P, T):
        iz = np.unique(T[bil]); q = P[iz]; a, b = q.min(0), q.max(0); c = (a + b) / 2; boy = (b - a).max(); mat = TM[bil[0]]['ad']
        if ad == 'SagBacak':
            if (c[1] < 0.125 and c[2] > 0.27) or c[1] < 0.11:
                kem = 'ayakR'; P[iz] = q + (B1 - B0)
            elif c[1] > 0.68:
                kem = 'bacakUstR'
                P[iz] = np.array([boyla(p, H0, u0, H1, np.linalg.norm(D0 - H0), 0.46) for p in q])
            else:
                kem = 'bacakAltR'
                L0 = np.linalg.norm(B0 - D0)
                if boy > 0.3: P[iz] = np.array([boyla(p, D0, v0, D1, L0, 0.43) for p in q])
                else: P[iz] = q + (boyla(c, D0, v0, D1, L0, 0.43) - c)
            J[iz, 0] = NO[kem]
        elif ad in ('SagKol', 'SolKol'):
            s = 'R' if ad == 'SagKol' else 'L'
            dx = [abs(abs(c[0]) - x) for x in (0.303, 0.327, 0.353, 0.378)]
            if c[2] > 0.56 and boy < 0.1 and min(dx) < 0.014: kem = 'parmak%s%d' % (s, dx.index(min(dx)) + 1)
            elif c[2] > 0.53 and abs(c[0]) < 0.30 and c[1] < 1.09: kem = 'basparmak' + s
            elif c[2] > 0.515: kem = 'el' + s
            elif c[2] > 0.235: kem = 'kolAlt' + s
            else: kem = 'kolUst' + s
            J[iz, 0] = NO[kem]
        elif ad == 'Kemer':
            J[iz, 0] = NO['techizat'] if (b[0] - a[0]) < 0.2 else NO['kalca']
        elif ad == 'Kask':
            vizor = mat == 'M111927' or (c[2] > 0.12 and 1.49 < c[1] < 1.64 and boy < 0.32 and abs(c[0]) < 0.14 and (b[1] - a[1]) < 0.16 and mat != 'Mf4f7ff')
            J[iz, 0] = NO['vizor' if vizor else 'kafa']
        else:  # Mont: yüksekliğe göre yumuşak geçiş
            y = P[iz, 1] if boy > 0.16 else np.full(len(iz), c[1])
            t1 = np.clip((y - 0.99) / 0.12, 0, 1); t2 = np.clip((y - 1.12) / 0.12, 0, 1)
            J[iz] = [NO['kalca'], NO['bel'], NO['gogus'], 0]
            W[iz] = np.c_[1 - t1, t1 * (1 - t2), t1 * t2, np.zeros(len(iz))]
    yaz(P, T, TM, J, W)
    if ad == 'SagBacak':  # sol bacak = sağın aynası (iki bacak eşit boyda olsun)
        M = P * [-1, 1, 1]; J2 = J.copy()
        for k in ('bacakUst', 'bacakAlt', 'ayak'): J2[:, 0][J[:, 0] == NO[k + 'R']] = NO[k + 'L']
        yaz(M, T[:, ::-1], TM, J2, W)

for c in cikis.values(): del c['kay']
json.dump(dict(kemik=kemik, parcalar=list(cikis.values())), open(sys.argv[2], 'w'))
print('malzeme', len(cikis), 'üçgen', sum(len(c['t']) for c in cikis.values()))
