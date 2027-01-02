// V3 paketindeki modelleri oyuna hazırlar (assets/models -> varlik/v3).
// Yaptıkları: ileri yönü +z'ye çevirir, yüzlerce parçayı malzeme sınıfına göre birleştirir (renk köşeye yazılır),
// üçgen azaltır, insan modellerini oyunun iskeletine giydirir (klipler tarayıcıda pişirilir).
// Kullanım: node tools/v3.mjs
import { writeFileSync, readFileSync, mkdirSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { gzipSync } from 'node:zlib';
import * as THREE from 'three';
import { Document, NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { weld, simplify, prune, quantize } from '@gltf-transform/functions';
import { MeshoptSimplifier } from 'meshoptimizer';

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const CEVIR = new THREE.Matrix4().makeRotationY(Math.PI); // modeller -z'ye bakar, oyun +z
mkdirSync('varlik/v3', { recursive: true });
await MeshoptSimplifier.ready;

/** Modelin üçgenlerini dünya uzayında, bağlı oldukları adlı parça ile birlikte okur. */
async function oku(ad, parcalar) {
  const doc = await io.read(`assets/models/${ad}.glb`);
  const ust = new Map();
  for (const n of doc.getRoot().listNodes()) for (const c of n.listChildren()) ust.set(c, n);
  const parcaAdi = (n) => { for (let k = n; k; k = ust.get(k)) if (parcalar.includes(k.getName())) return k.getName(); return 'Body'; };
  const dunya = (n) => { const m = new THREE.Matrix4(); for (let k = n; k; k = ust.get(k)) m.premultiply(new THREE.Matrix4().compose(V(...k.getTranslation()), new THREE.Quaternion(...k.getRotation()), V(...k.getScale()))); return m.premultiply(CEVIR); };
  const ucgen = [], yer = {};
  for (const n of doc.getRoot().listNodes()) {
    const w = dunya(n);
    if (parcalar.includes(n.getName())) yer[n.getName()] = V().setFromMatrixPosition(w);
    const ag = n.getMesh(); if (!ag) continue;
    const nm = new THREE.Matrix3().getNormalMatrix(w), parca = parcaAdi(n);
    for (const pr of ag.listPrimitives()) {
      const pos = pr.getAttribute('POSITION'), nor = pr.getAttribute('NORMAL'), uv = pr.getAttribute('TEXCOORD_0'), col = pr.getAttribute('COLOR_0'), ix = pr.getIndices(), mat = pr.getMaterial();
      const say = ix ? ix.getCount() : pos.getCount();
      for (let i = 0; i < say; i += 3) {
        const t = [0, 1, 2].map((k) => {
          const v = ix ? ix.getScalar(i + k) : i + k;
          return {
            p: V(...pos.getElement(v, [])).applyMatrix4(w), n: nor ? V(...nor.getElement(v, [])).applyMatrix3(nm).normalize() : V(0, 1, 0),
            uv: uv ? uv.getElement(v, []) : [0, 0], c: col ? col.getElement(v, []) : null,
          };
        });
        ucgen.push({ t, parca, mat });
      }
    }
  }
  return { ucgen, yer };
}

const doku = new Map();
/** Gömülü dokuyu küçültüp JPEG yapar. */
function kucult(tex, boy = 256) {
  const ham = Buffer.from(tex.getImage());
  let d = doku.get(ham.length);
  if (!d) doku.set(ham.length, (d = execFileSync('ffmpeg', ['-loglevel', 'error', '-i', 'pipe:0', '-vf', `scale=${boy}:-2`, '-q:v', '4', '-f', 'mjpeg', 'pipe:1'], { input: ham, maxBuffer: 1 << 24 })));
  return d;
}
const srgbDogrusal = (v) => (v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4);
const SINIF = { mat: [0.82, 0], parlak: [0.28, 0.35], isik: [0.4, 0] };
/** Üçgeni malzeme sınıfına ve köşe rengine çevirir. */
function sinifla(mat) {
  if (!mat) return { g: 'parlak', renk: null };
  const ad = mat.getName(), c = mat.getBaseColorFactor(), m = mat.getMetallicFactor(), r = mat.getRoughnessFactor(), e = mat.getEmissiveFactor();
  if (mat.getBaseColorTexture()) return { g: 'doku:' + ad, renk: [1, 1, 1] };
  if (e[0] + e[1] + e[2] > 0.1) return { g: 'isik', renk: c };
  const g = m > 0.6 || r < 0.55 ? 'parlak' : 'mat';
  return { g, renk: c };
}

/** Gruplanmış köşe havuzu. */
class Havuz {
  constructor() { this.g = new Map(); }
  al(ad, mat) { let c = this.g.get(ad); if (!c) this.g.set(ad, (c = { p: [], n: [], c: [], uv: [], j: [], w: [], mat })); return c; }
  ekle(u, kay, eklem) {
    const s = sinifla(u.mat), c = this.al(s.g, u.mat);
    for (const v of u.t) {
      c.p.push(v.p.x - (kay?.x || 0), v.p.y - (kay?.y || 0), v.p.z - (kay?.z || 0)); c.n.push(v.n.x, v.n.y, v.n.z);
      const r = s.renk || (v.c ? v.c.slice(0, 3).map(srgbDogrusal) : [0.5, 0.5, 0.5]);
      c.c.push(r[0], r[1], r[2]); c.uv.push(...v.uv);
      if (eklem) { const [a, b, t] = eklem(v.p); c.j.push(a, b, 0, 0); c.w.push(1 - t, t, 0, 0); }
    }
  }
}

function belge() { const doc = new Document(); return { doc, buf: doc.createBuffer(), sahne: doc.createScene('s'), mat: new Map() }; }
const erisim = (b, tur, dizi) => b.doc.createAccessor().setType(tur).setArray(dizi).setBuffer(b.buf);
function malzeme(b, ad, kaynak) {
  let m = b.mat.get(ad); if (m) return m;
  const [r, metal] = SINIF[ad] || [kaynak.getRoughnessFactor(), 0];
  m = b.doc.createMaterial(ad).setRoughnessFactor(r).setMetallicFactor(metal).setBaseColorFactor([1, 1, 1, 1]);
  if (ad === 'isik') m.setEmissiveFactor([0.5, 0.55, 0.6]);
  if (ad.startsWith('doku:')) m.setBaseColorTexture(b.doc.createTexture(ad).setMimeType('image/jpeg').setImage(kucult(kaynak.getBaseColorTexture())));
  b.mat.set(ad, m); return m;
}
function ag(b, ad, havuz, deri) {
  const mesh = b.doc.createMesh(ad);
  for (const [g, c] of havuz.g) {
    const n = c.p.length / 3, pr = b.doc.createPrimitive().setMaterial(malzeme(b, g, c.mat))
      .setAttribute('POSITION', erisim(b, 'VEC3', new Float32Array(c.p))).setAttribute('NORMAL', erisim(b, 'VEC3', new Float32Array(c.n)))
      .setIndices(erisim(b, 'SCALAR', Uint32Array.from({ length: n }, (_, i) => i)));
    if (g.startsWith('doku:')) pr.setAttribute('TEXCOORD_0', erisim(b, 'VEC2', new Float32Array(c.uv)));
    else pr.setAttribute('COLOR_0', erisim(b, 'VEC3', Uint8Array.from(c.c, (v) => Math.round(Math.sqrt(Math.max(0, v)) * 255))).setNormalized(true));
    if (deri) pr.setAttribute('JOINTS_0', erisim(b, 'VEC4', new Uint8Array(c.j))).setAttribute('WEIGHTS_0', erisim(b, 'VEC4', new Float32Array(c.w)));
    mesh.addPrimitive(pr);
  }
  const d = b.doc.createNode(ad).setMesh(mesh); if (deri) d.setSkin(deri);
  return d;
}
// Köşe renkleri 8 bitte koyu tonlar kaybolmasın diye karekök ile saklanır; oyunda karesi alınır (bkz. varlik.ts).

async function yaz(b, ad, oran, hata = 0.004) {
  await b.doc.transform(weld(), ...(oran < 1 ? [simplify({ simplifier: MeshoptSimplifier, ratio: oran, error: hata })] : []), prune({ keepAttributes: true, keepLeaves: true }), quantize({ pattern: /^NORMAL$/, quantizeNormal: 8 }));
  const veri = await io.writeBinary(b.doc);
  writeFileSync(`varlik/v3/${ad}.gzbin`, gzipSync(veri, { level: 9 }));
  let u = 0, p = 0; for (const m of b.doc.getRoot().listMeshes()) for (const q of m.listPrimitives()) { u += q.getIndices().getCount() / 3; p++; }
  console.log(ad.padEnd(12), 'üçgen', u, 'çizim', p, (readFileSync(`varlik/v3/${ad}.gzbin`).length / 1024 | 0) + ' KB');
}

// ---------------- insanlar ----------------
const UZUV = ['Torso', 'Head', 'ArmL', 'ArmR', 'ForearmL', 'ForearmR', 'ThighL', 'ThighR', 'ShinL', 'ShinR'];
function iskelet(yer) {
  const taraf = {};
  for (const ad of ['Arm', 'Forearm', 'Thigh', 'Shin']) for (const k of [yer[ad + 'L'], yer[ad + 'R']]) taraf[ad + (k.x > 0 ? 'L' : 'R')] = k;
  const kalcaY = taraf.ThighL.y, omuzY = taraf.ArmL.y, basY = yer.Head.y;
  const K = [['kalca', null, [0, kalcaY, 0]], ['bel', 'kalca', [0, kalcaY + 0.13, 0]], ['gogus', 'bel', [0, kalcaY + 0.27, 0]], ['boyun', 'gogus', [0, basY - 0.03, 0]], ['kafa', 'boyun', [0, basY + 0.04, 0]], ['vizor', 'kafa', [0, basY + 0.17, 0.1]], ['techizat', 'kalca', [0, kalcaY + 0.08, 0]]];
  for (const [s, y] of [['L', 1], ['R', -1]]) {
    const o = taraf['Arm' + s], d = taraf['Forearm' + s], kal = taraf['Thigh' + s], diz = taraf['Shin' + s];
    const bilek = [y * (Math.abs(d.x) + 0.012), d.y - 0.262, d.z + 0.02];
    K.push(['kopru' + s, 'gogus', [y * 0.06, omuzY + 0.015, 0]], ['kolUst' + s, 'kopru' + s, o.toArray()], ['kolAlt' + s, 'kolUst' + s, d.toArray()], ['el' + s, 'kolAlt' + s, bilek],
      ['bacakUst' + s, 'kalca', kal.toArray()], ['bacakAlt' + s, 'bacakUst' + s, diz.toArray()], ['ayak' + s, 'bacakAlt' + s, [y * 0.145, 0.11, 0]],
      ...[0.03, 0.01, -0.01, -0.03].map((z, i) => [`parmak${s}${i + 1}`, 'el' + s, [bilek[0], bilek[1] - 0.06, bilek[2] + z]]), ['basparmak' + s, 'el' + s, [bilek[0] - y * 0.015, bilek[1] - 0.03, bilek[2] + 0.035]]);
  }
  return K.map(([a, u, p]) => [a, u, p.map((x) => Math.round(x * 1e4) / 1e4)]);
}
const yumusak = (v) => Math.max(0, Math.min(1, v));
const iskeletler = {};
async function insanYap(ad, { oran, ekBas }) {
  const { ucgen, yer } = await oku(ad, UZUV);
  const K = iskelet(yer), NO = Object.fromEntries(K.map(([a], i) => [a, i])), P = Object.fromEntries(K.map(([a, , p]) => [a, V(...p)]));
  iskeletler[ad] = K;
  const b = belge();
  const dugum = {};
  for (const [a, u, p] of K) { dugum[a] = b.doc.createNode(a).setTranslation(u ? p.map((v, i) => v - P[u].getComponent(i)) : p); if (u) dugum[u].addChild(dugum[a]); }
  const deri = b.doc.createSkin('iskelet').setSkeleton(dugum.kalca), ibm = new Float32Array(K.length * 16);
  K.forEach(([a, , p], i) => { deri.addJoint(dugum[a]); ibm.set([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -p[0], -p[1], -p[2], 1], i * 16); });
  deri.setInverseBindMatrices(erisim(b, 'MAT4', ibm));
  const eklem = (parca, mx) => (p) => {
    const s = mx > 0 ? 'L' : 'R';
    if (parca === 'Head') return [NO.boyun, NO.kafa, yumusak((p.y - P.boyun.y - 0.02) / 0.05)];
    if (parca.startsWith('Arm')) return [NO['kolUst' + s], NO['kolUst' + s], 0];
    if (parca.startsWith('Forearm')) { const j = p.y < P['el' + s].y + 0.005 ? NO['el' + s] : NO['kolAlt' + s]; return [j, j, 0]; }
    if (parca.startsWith('Thigh')) return [NO['bacakUst' + s], NO.kalca, yumusak((p.y - P.kalca.y + 0.05) / 0.12) * 0.6];
    if (parca.startsWith('Shin')) { const j = p.y < 0.12 ? NO['ayak' + s] : NO['bacakAlt' + s]; return [j, j, 0]; }
    return p.y < P.bel.y + 0.06 ? [NO.kalca, NO.bel, yumusak((p.y - P.bel.y + 0.06) / 0.12)] : [NO.bel, NO.gogus, yumusak((p.y - P.gogus.y + 0.08) / 0.14)];
  };
  const taraf = (parca) => { const o = ucgen.filter((u) => u.parca === parca); return o.length ? o.reduce((t, u) => t + u.t[0].p.x, 0) / o.length : 0; };
  const mx = Object.fromEntries(UZUV.map((p) => [p, taraf(p)]));
  const govde = new Havuz(), bas = new Havuz();
  for (const u of ucgen) (u.parca === 'Head' ? bas : govde).ekle(u, null, eklem(u.parca, mx[u.parca] ?? 0));
  b.sahne.addChild(ag(b, 'govde', govde, deri)).addChild(ag(b, 'bas', bas, deri));
  if (ekBas) { // sürüşte kapalı vizörlü kask: sürücü modelinin başı, aynı boyun noktasına taşınır
    const e = await oku(ekBas, UZUV), h = new Havuz(), kay = e.yer.Head.clone().sub(yer.Head);
    for (const u of e.ucgen) if (u.parca === 'Head') { for (const v of u.t) v.p.sub(kay); h.ekle(u, null, eklem('Head', 0)); }
    b.sahne.addChild(ag(b, 'basKapali', h, deri));
  }
  b.sahne.addChild(dugum.kalca);
  await yaz(b, ad, oran);
}

// ---------------- araçlar ve eşyalar ----------------
const TEKER = ['FrontL', 'FrontR', 'RearL', 'RearR', 'FrontWheel', 'RearWheel'], ARAC = [...TEKER, 'Body', 'Red', 'Blue', 'Roof', 'Stop', 'Wait', 'Go'];
async function aracYap(ad, { oran, gidon }) {
  const { ucgen, yer } = await oku(ad, ARAC), b = belge(), gruplar = new Map();
  for (const u of ucgen) {
    let parca = u.parca;
    // gidon, ayna ve elcikler ön tekerle döner
    if (gidon && parca === 'Body' && u.t.every((v) => v.p.y > 1.0 && v.p.z > 0.24 && v.p.z < 0.66 && Math.abs(v.p.x) > 0.16)) parca = 'Gidon';
    if (parca === 'Roof') parca = 'Body';
    let h = gruplar.get(parca); if (!h) gruplar.set(parca, (h = new Havuz()));
    h.ekle(u, TEKER.includes(parca) ? yer[parca] : null);
  }
  for (const [parca, h] of gruplar) { const n = ag(b, parca, h); if (TEKER.includes(parca)) n.setTranslation(yer[parca].toArray()); b.sahne.addChild(n); }
  await yaz(b, ad, oran);
}
/** Bina modeli tek parça: örneklemeli çizilir. */
async function binaYap(ad, oran) {
  const { ucgen } = await oku(ad, []), b = belge(), h = new Havuz();
  for (const u of ucgen) h.ekle(u);
  b.sahne.addChild(ag(b, ad, h));
  await yaz(b, ad, oran, 0.01);
}

await insanYap('Yunus', { oran: 0.34, ekBas: 'Driver' });
for (const a of ['Patrol', 'Traffic', 'SpecialOps', 'Riot']) await insanYap(a, { oran: 0.24 });
for (const a of ['Pedestrian1', 'Pedestrian2', 'Pedestrian3', 'Pedestrian4', 'Pedestrian5', 'Pedestrian6', 'Suspect']) await insanYap(a, { oran: 0.5 });
await aracYap('Motor', { oran: 0.55, gidon: true });
await aracYap('Police', { oran: 0.34 });
await aracYap('TrafficCar', { oran: 0.34 });
await aracYap('Armored', { oran: 0.22 });
for (const a of ['Ambulance', 'Car', 'Taxi', 'Van', 'Bus', 'Minibus', 'Scooter', 'Signal']) await aracYap(a, { oran: 1 });
for (const a of ['Bag', 'Cone', 'Phone', 'Pistol', 'Radio']) await aracYap(a, { oran: 1 });
for (const [a, o] of [['Market', 1], ['Eczane', 1], ['Cafe', 1], ['Bank', 1]]) await binaYap(a, o);
writeFileSync('data/v3-iskelet.json', JSON.stringify(iskeletler));
