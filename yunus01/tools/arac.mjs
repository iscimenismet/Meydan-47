// TourneoPolis.glb'nin tek parça gövdesinden dört kapıyı keser (menteşe düğümleriyle) ve sadeleştirir.
// Kullanım: node tools/arac.mjs
import { Document, NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { weld, simplify, prune, quantize, dedup } from '@gltf-transform/functions';
import { MeshoptSimplifier } from 'meshoptimizer';

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read('varlik/tourneo-kaynak.glb');
const buf = doc.getRoot().listBuffers()[0];
// kapı kutuları: z aralığı, taraf (+1 sol)
const KAPI = [];
for (const [on, z0, z1] of [['On', 0.06, 0.93], ['Arka', -0.98, 0.05]]) for (const [yon, s] of [['Sol', 1], ['Sag', -1]]) KAPI.push({ ad: 'Kapi' + on + yon, s, z0, z1, x: 0.74, y0: 0.42, y1: 1.72 });

const govdeDugum = doc.getRoot().listNodes().find((n) => n.getName() === 'Body'), govde = govdeDugum.getMesh();
/** Çokgeni düzlemle böler: [f>=0 parçası, f<0 parçası]. Köşe: 6 sayı (konum, normal). */
function bol(p, f) {
  const a = [], b = [];
  for (let i = 0; i < p.length; i++) {
    const u = p[i], v = p[(i + 1) % p.length], fu = f(u), fv = f(v);
    (fu >= 0 ? a : b).push(u);
    if ((fu >= 0) !== (fv >= 0)) { const t = fu / (fu - fv), k = u.map((x, j) => x + (v[j] - x) * t); a.push(k); b.push(k); }
  }
  return [a.length > 2 ? a : null, b.length > 2 ? b : null];
}
const yeni = new Map(KAPI.map((k) => [k.ad, []])); // kapı -> [ilkel]
// camlar dolu kaportanın üstüne giydirilmiş: içerisi görünsün diye camın hemen arkası oyulur
const cam = [];
for (const pr of govde.listPrimitives()) if (pr.getMaterial().getName() === 'Smoke') {
  const pos = pr.getAttribute('POSITION'), nor = pr.getAttribute('NORMAL'), ix = pr.getIndices(), say = ix ? ix.getCount() : pos.getCount();
  for (let i = 0; i < say; i += 3) {
    const j = [0, 1, 2].map((k) => (ix ? ix.getScalar(i + k) : i + k)), v = j.map((q) => pos.getElement(q, [])), n = nor.getElement(j[0], []);
    const fark = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]], capraz = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], ic = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
    // kenar düzlemleri: üçgenin içi artı
    const kenar = v.map((a, k) => { let m = capraz(n, fark(v[(k + 1) % 3], a)); const L = Math.hypot(...m); if (L < 1e-9) return null; m = m.map((x) => x / L); if (ic(m, fark(v[(k + 2) % 3], a)) < 0) m = m.map((x) => -x); return (p) => ic(m, fark(p, a)); });
    // yansıtılmış parçalarda normal içe bakabilir: aracın merkezinden dışarı çevrilir
    if (ic(n, fark(v[0], [0, 1.1, 0])) < 0) n.forEach((x, k) => (n[k] = -x));
    if (kenar.every(Boolean)) cam.push({ n, uzaklik: (p) => ic(n, fark(p, v[0])), kenar });
  }
}
function oy(ucgenler) {
  let kalan = ucgenler;
  for (const c of cam) {
    const sonraki = [];
    for (let p of kalan) {
      const arkada = p.every((v) => { const d = c.uzaklik(v); return d < -0.001 && d > -0.05; }) && Math.abs(p[0][3] * c.n[0] + p[0][4] * c.n[1] + p[0][5] * c.n[2]) > 0.9;
      if (!arkada || c.kenar.some((f) => p.every((v) => f(v) <= 0.0005))) { sonraki.push(p); continue; }
      for (const f of c.kenar) { const [ic, dis] = bol(p, f); if (dis) sonraki.push(dis); if (!(p = ic)) break; }
    }
    kalan = sonraki;
  }
  // çokgenler yeniden üçgenlenir
  return kalan.flatMap((c) => c.slice(2).map((_, i) => [c[0], c[i + 1], c[i + 2]]));
}
for (const pr of govde.listPrimitives()) {
  const pos = pr.getAttribute('POSITION'), nor = pr.getAttribute('NORMAL'), ix = pr.getIndices(), say = ix ? ix.getCount() : pos.getCount();
  const kose = (i) => { const j = ix ? ix.getScalar(i) : i; return [...pos.getElement(j, []), ...nor.getElement(j, [])]; };
  let kalan = []; for (let i = 0; i < say; i += 3) kalan.push([kose(i), kose(i + 1), kose(i + 2)]);
  if (pr.getMaterial().getName() !== 'Smoke') kalan = oy(kalan);
  const ayrilan = new Map();
  for (const k of KAPI) {
    const duzlemler = [(v) => v[0] * k.s - k.x, (v) => v[2] - k.z0, (v) => k.z1 - v[2], (v) => v[1] - k.y0, (v) => k.y1 - v[1]];
    const sonraki = [], icerde = [];
    for (let p of kalan) {
      // hızlı eleme
      if (duzlemler.some((f) => p.every((v) => f(v) < 0))) { sonraki.push(p); continue; }
      for (const f of duzlemler) { const [ic, dis] = bol(p, f); if (dis) sonraki.push(dis); if (!(p = ic)) break; }
      if (p) icerde.push(p);
    }
    kalan = sonraki; ayrilan.set(k.ad, icerde);
  }
  const yap = (cokgenler, kayX = 0, kayZ = 0) => {
    const P = [], N = [];
    for (const c of cokgenler) for (let i = 1; i < c.length - 1; i++) for (const v of [c[0], c[i], c[i + 1]]) { P.push(v[0] - kayX, v[1], v[2] - kayZ); N.push(v[3], v[4], v[5]); }
    const acc = (d) => doc.createAccessor().setType('VEC3').setArray(new Float32Array(d)).setBuffer(buf);
    return doc.createPrimitive().setMaterial(pr.getMaterial()).setAttribute('POSITION', acc(P)).setAttribute('NORMAL', acc(N));
  };
  for (const k of KAPI) if (ayrilan.get(k.ad).length) yeni.get(k.ad).push(yap(ayrilan.get(k.ad), k.s * 0.93, k.z1));
  govde.addPrimitive(yap(kalan)); govde.removePrimitive(pr);
}
const sahne = doc.getRoot().listScenes()[0];
for (const k of KAPI) {
  const m = doc.createMesh(k.ad); for (const p of yeni.get(k.ad)) m.addPrimitive(p);
  sahne.addChild(doc.createNode(k.ad).setMesh(m).setTranslation([k.s * 0.93, 0, k.z1])); // menteşe: ön kenar
}
// düz gölgeli parçalar kaynaşmıyor: konuma göre yumuşatılmış normal (keskin kenar korunur)
for (const m of doc.getRoot().listMeshes()) for (const pr of m.listPrimitives()) {
  const pos = pr.getAttribute('POSITION'), nor = pr.getAttribute('NORMAL'); if (!nor) continue;
  const grup = new Map(), v = [], n = [];
  for (let i = 0; i < pos.getCount(); i++) {
    const p = pos.getElement(i, []), q = nor.getElement(i, []), k = p.map((x) => Math.round(x * 1000)).join();
    let g = grup.get(k); if (!g) grup.set(k, (g = []));
    let h = g.find((h) => h.yon[0] * q[0] + h.yon[1] * q[1] + h.yon[2] * q[2] > 0.6); if (!h) g.push((h = { yon: q.slice(), top: [0, 0, 0] }));
    for (let j = 0; j < 3; j++) h.top[j] += q[j]; v.push(h);
  }
  const d = new Float32Array(pos.getCount() * 3);
  v.forEach((h, i) => { const L = Math.hypot(...h.top) || 1; d.set(h.top.map((x) => x / L), i * 3); });
  nor.setArray(d);
}
await MeshoptSimplifier.ready;
await doc.transform(weld({}), simplify({ simplifier: MeshoptSimplifier, ratio: 0.3, error: 0.006 }), prune(), dedup(), quantize({ quantizePosition: 14, quantizeNormal: 8 }));
await io.write('varlik/TourneoPolis.glb', doc);
for (const n of doc.getRoot().listNodes()) { const m = n.getMesh(); if (!m) continue; let t = 0; for (const p of m.listPrimitives()) t += p.getIndices().getCount() / 3; console.log(n.getName(), t); }
