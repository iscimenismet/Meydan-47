// PolisMavi.glb'yi (parçalı, iskeletsiz, eller arkada) iskeletli ve animasyonlu GLB yapar.
// Kollar parça parça döndürülüp yana indirilir; pantolon diz çevresinde yumuşak ağırlıklanır.
// Kemer ve armalar "kemer:" / "rozet:" adlı ayrı malzemelerde kalır: sivil kopyada çıkarılabilsin.
// Kullanım: node --experimental-strip-types tools/rig-mavi.mjs
import { readFileSync } from 'node:fs';
import * as THREE from 'three';
import { Document, NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { weld, simplify, prune, quantize } from '@gltf-transform/functions';
import { MeshoptSimplifier } from 'meshoptimizer';
import { klipListesi } from '../src/anim/pozlar.ts';
import { uyarla } from '../src/anim/uyarla.ts';
import { pisir } from '../src/anim/klip.ts';

const kemik = JSON.parse(readFileSync('data/iskelet-mavi.json', 'utf8')).kemik;
const sira = kemik.map((k) => k[0]), NO = Object.fromEntries(sira.map((a, i) => [a, i])), K = Object.fromEntries(kemik.map(([a, , p]) => [a, new THREE.Vector3(...p)]));
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const kaynak = await io.read('varlik/polis-kaynak.glb');

const cikis = new Map(); // malzeme adı -> {renk, puruz, metal, p, n, j, w, t}
function malzeme(ad, m) {
  let c = cikis.get(ad);
  if (!c) cikis.set(ad, (c = { renk: m.getBaseColorFactor(), puruz: m.getRoughnessFactor(), metal: m.getMetallicFactor(), p: [], n: [], j: [], w: [], t: [] }));
  return c;
}

for (const dugum of kaynak.getRoot().listNodes()) {
  const mesh = dugum.getMesh(); if (!mesh) continue;
  const parca = dugum.getName();
  // konuma göre kaynaklayıp bağlı bileşenlere ayır
  const P = [], N = [], T = [], M = [], anahtar = new Map(), ust = [];
  const bul = (i) => (ust[i] === i ? i : (ust[i] = bul(ust[i])));
  const baglanti = [];
  for (const pr of mesh.listPrimitives()) {
    const pos = pr.getAttribute('POSITION'), nor = pr.getAttribute('NORMAL'), ix = pr.getIndices(), bas = P.length;
    for (let i = 0; i < pos.getCount(); i++) {
      const p = pos.getElement(i, []), k = p.map((x) => Math.round(x * 5000)).join();
      P.push(V(...p)); N.push(V(...nor.getElement(i, [])));
      let j = anahtar.get(k); if (j === undefined) { j = ust.length; anahtar.set(k, j); ust.push(j); }
      baglanti.push(j);
    }
    const c = ix ? ix.getCount() : pos.getCount();
    for (let i = 0; i < c; i += 3) {
      const t = [0, 1, 2].map((k) => bas + (ix ? ix.getScalar(i + k) : i + k)); T.push(t); M.push(pr.getMaterial());
      ust[bul(baglanti[t[1]])] = bul(baglanti[t[0]]); ust[bul(baglanti[t[2]])] = bul(baglanti[t[0]]);
    }
  }
  const bilesen = new Map();
  T.forEach((t, i) => { const r = bul(baglanti[t[0]]); let c = bilesen.get(r); if (!c) bilesen.set(r, (c = { t: [], v: new Set() })); c.t.push(i); for (const v of t) c.v.add(v); });
  const J = P.map(() => [0, 0, 0, 0]), W = P.map(() => [1, 0, 0, 0]), ek = new Map();
  for (const c of bilesen.values()) {
    const kutu = new THREE.Box3(); for (const v of c.v) kutu.expandByPoint(P[v]);
    const o = kutu.getCenter(V()), boy = kutu.getSize(V()), mad = M[c.t[0]].getName(), say = c.t.length;
    const bagla = (ad) => { for (const v of c.v) J[v][0] = NO[ad]; };
    const karisik = (f) => { for (const v of c.v) { const [a, b, u] = f(P[v]); J[v] = [NO[a], NO[b], 0, 0]; W[v] = [1 - u, u, 0, 0]; } };
    if (parca === 'SagKol' || parca === 'SolKol') {
      const s = parca === 'SolKol' ? 'L' : 'R', y = s === 'L' ? 1 : -1;
      const S = V(y * 0.2, 1.405, -0.002), E = V(y * 0.269, 1.102, -0.055), Wk = V(y * 0.043, s === 'L' ? 1.056 : 0.992, -0.187);
      let kem, A, B, A2, B2;
      if (say === 76 || o.distanceTo(Wk) < 0.04) { kem = 'el' + s; A = Wk; B = Wk.clone().add(V(-y, 0, 0)); A2 = K['el' + s]; B2 = A2.clone().add(V(0, -1, 0)); }
      else if (o.y < 1.1 && boy.x > 0.2) { kem = 'kolAlt' + s; A = E; B = Wk; A2 = K['kolAlt' + s]; B2 = K['el' + s]; }
      else { kem = 'kolUst' + s; A = S; B = E; A2 = K['kolUst' + s]; B2 = K['kolAlt' + s]; }
      const q = new THREE.Quaternion().setFromUnitVectors(B.clone().sub(A).normalize(), B2.clone().sub(A2).normalize());
      for (const v of c.v) { P[v].sub(A).applyQuaternion(q).add(A2); N[v].applyQuaternion(q); }
      bagla(kem);
      if (/M172339|Medb948|Mbfc7d2|Mcd1634/.test(mad)) ek.set(c, 'rozet:');
    } else if (parca === 'SagBacak' || parca === 'SolBacak') {
      const s = parca === 'SolBacak' ? 'L' : 'R';
      if (o.y < 0.2) bagla('ayak' + s);
      else karisik((p) => p.y > 0.8 ? ['bacakUst' + s, 'kalca', Math.min(1, (p.y - 0.8) / 0.16) * 0.7] : ['bacakAlt' + s, 'bacakUst' + s, THREE.MathUtils.clamp((p.y - 0.46) / 0.11, 0, 1)]);
    } else if (parca === 'Bas') {
      karisik((p) => ['boyun', 'kafa', THREE.MathUtils.clamp((p.y - 1.56) / 0.05, 0, 1)]);
    } else if (parca === 'Kemer') { bagla(boy.x < 0.15 ? 'techizat' : 'kalca'); ek.set(c, 'kemer:'); }
    else if (parca === 'Pantolon') bagla('kalca');
    else { // Polo: küçük parçalar (yazı, arma) göğse rijit; gövde yüksekliğe göre
      if (boy.x < 0.12 && boy.y < 0.09) { bagla(o.y > 1.22 ? 'gogus' : 'bel'); if (o.z > 0.08 && mad !== 'M244582' && mad !== 'M193365') ek.set(c, 'rozet:'); }
      else karisik((p) => p.y < 1.2 ? ['kalca', 'bel', THREE.MathUtils.clamp((p.y - 1.02) / 0.14, 0, 1)] : ['bel', 'gogus', THREE.MathUtils.clamp((p.y - 1.18) / 0.14, 0, 1)]);
    }
  }
  for (const c of bilesen.values()) {
    const on = ek.get(c) || '', yeni = new Map();
    for (const i of c.t) {
      const hedef = malzeme(on + M[i].getName(), M[i]);
      let harita = yeni.get(hedef); if (!harita) yeni.set(hedef, (harita = new Map()));
      for (const v of T[i]) {
        let k = harita.get(v);
        if (k === undefined) { k = hedef.p.length / 3; harita.set(v, k); hedef.p.push(P[v].x, P[v].y, P[v].z); hedef.n.push(N[v].x, N[v].y, N[v].z); hedef.j.push(...J[v]); hedef.w.push(...W[v]); }
        hedef.t.push(k);
      }
    }
  }
}

const doc = new Document(), buf = doc.createBuffer(), sahne = doc.createScene('PolisMavi');
const erisim = (ad, tur, dizi) => doc.createAccessor(ad).setType(tur).setArray(dizi).setBuffer(buf);
const dugum = {};
for (const [ad, u, p] of kemik) { dugum[ad] = doc.createNode(ad).setTranslation(u ? p.map((v, i) => v - kemik[sira.indexOf(u)][2][i]) : p); if (u) dugum[u].addChild(dugum[ad]); }
const deri = doc.createSkin('iskelet').setSkeleton(dugum.kalca), ibm = new Float32Array(sira.length * 16);
kemik.forEach(([ad, , p], i) => { deri.addJoint(dugum[ad]); ibm.set([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -p[0], -p[1], -p[2], 1], i * 16); });
deri.setInverseBindMatrices(erisim('ibm', 'MAT4', ibm));
const ag = doc.createMesh('PolisMavi');
for (const [ad, c] of cikis) {
  const m = doc.createMaterial(ad).setBaseColorFactor(c.renk).setRoughnessFactor(c.puruz).setMetallicFactor(c.metal);
  ag.addPrimitive(doc.createPrimitive().setMaterial(m)
    .setAttribute('POSITION', erisim('p', 'VEC3', new Float32Array(c.p))).setAttribute('NORMAL', erisim('n', 'VEC3', new Float32Array(c.n)))
    .setAttribute('JOINTS_0', erisim('j', 'VEC4', new Uint8Array(c.j))).setAttribute('WEIGHTS_0', erisim('w', 'VEC4', new Float32Array(c.w)))
    .setIndices(erisim('i', 'SCALAR', c.p.length / 3 > 65535 ? new Uint32Array(c.t) : new Uint16Array(c.t))));
}
sahne.addChild(doc.createNode('PolisMavi').setMesh(ag).setSkin(deri)).addChild(dugum.kalca);
await MeshoptSimplifier.ready;
await doc.transform(weld(), simplify({ simplifier: MeshoptSimplifier, ratio: 0.3, error: 0.0016 }), prune({ keepAttributes: true, keepLeaves: true }));
for (const k of klipListesi()) {
  const klip = pisir(kemik, k.ad, k.sure, (t) => uyarla(k.f(t)), 20), a = doc.createAnimation(k.ad), z = erisim('t', 'SCALAR', new Float32Array(klip.tracks[0].times));
  for (const iz of klip.tracks) {
    const [ad, ozellik] = iz.name.split('.'), dort = ozellik === 'quaternion', deger = new Float32Array(iz.values);
    const cik = erisim('o', dort ? 'VEC4' : 'VEC3', dort ? Int16Array.from(deger, (v) => Math.round(v * 32767)) : deger); if (dort) cik.setNormalized(true);
    const s = doc.createAnimationSampler().setInput(z).setOutput(cik);
    a.addSampler(s).addChannel(doc.createAnimationChannel().setTargetNode(dugum[ad]).setTargetPath(dort ? 'rotation' : 'translation').setSampler(s));
  }
}
await doc.transform(quantize({ pattern: /^NORMAL$/, quantizeNormal: 8 }));
await io.write('varlik/PolisMavi.glb', doc);
let ucgen = 0; for (const p of ag.listPrimitives()) ucgen += p.getIndices().getCount() / 3;
console.log('üçgen', ucgen, 'malzeme', cikis.size, [...cikis.keys()].join(' '));
