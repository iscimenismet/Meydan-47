// Araç ve insan modelleri koddan; oyuncunun motosikleti kullanıcının GLB modelidir. Hepsi +z'ye bakar.
import * as THREE from 'three';
import { mergeGeometries, mergeVertices } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { clone as cloneSkeleton } from 'three/examples/jsm/utils/SkeletonUtils.js';
import { model as v3Model, sahne as v3Sahne, insanlik } from './v3.ts';
import { Iskelet, poz } from './anim/iskelet.ts';
import { yazi } from './geo.ts';

/** Araç boyası; renge göre cam parlak, lastik mat olur. */
export const MAT = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.32, metalness: 0.45, envMapIntensity: 1.1 });
MAT.onBeforeCompile = (s) => {
  s.fragmentShader = s.fragmentShader.replace('#include <metalnessmap_fragment>', `#include <metalnessmap_fragment>
  { float l = dot(vColor.rgb, vec3(0.3,0.6,0.1));
    if (l < 0.009) { roughnessFactor = 0.92; metalnessFactor = 0.0; }                                  // lastik, plastik
    else if (vColor.b > vColor.r*1.6 && l < 0.04) { roughnessFactor = 0.04; metalnessFactor = 0.92; } } // cam`);
};
const INSAN = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.78, metalness: 0 });

const onbellek = new Map<string, THREE.BufferGeometry>();
type Parcalar = THREE.BufferGeometry[];
const tmp = new THREE.Color();
function boya(g: THREE.BufferGeometry, renk: number) {
  const o = g.index ? g.toNonIndexed() : g;
  o.deleteAttribute('uv');
  tmp.set(renk);
  const n = o.getAttribute('position').count, c = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) c.set([tmp.r, tmp.g, tmp.b], i * 3);
  o.setAttribute('color', new THREE.BufferAttribute(c, 3));
  return o;
}
const kutu = (p: Parcalar, x: number, y: number, z: number, w: number, h: number, d: number, renk: number, rx = 0, rz = 0) => { const g = new THREE.BoxGeometry(w, h, d); if (rx) g.rotateX(rx); if (rz) g.rotateZ(rz); p.push(boya(g.translate(x, y, z), renk)); };
const kapsul = (p: Parcalar, a: number[], b: number[], r: number, renk: number) => {
  const v = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = v.length();
  const g = new THREE.CapsuleGeometry(r, L, 3, 8);
  g.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), v.normalize()));
  p.push(boya(g.translate((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2), renk));
};
const kure = (p: Parcalar, x: number, y: number, z: number, r: number, renk: number, sy = 1, sz = 1) => p.push(boya(new THREE.SphereGeometry(r, 14, 10).scale(1, sy, sz).translate(x, y, z), renk));
/** Yandan profil (z, y) çizilir, genişlik boyunca yuvarlatılarak uzatılır. */
function profil(p: Parcalar, noktalar: number[][], gen: number, renk: number, pah: number, detay: number, x = 0) {
  const s = new THREE.Shape(); s.moveTo(noktalar[0][0], noktalar[0][1]);
  for (const q of noktalar.slice(1)) q.length === 4 ? s.quadraticCurveTo(q[2], q[3], q[0], q[1]) : s.lineTo(q[0], q[1]);
  const g = new THREE.ExtrudeGeometry(s, { depth: gen - pah * 2, bevelEnabled: detay > 0, bevelThickness: pah, bevelSize: pah * 0.8, bevelOffset: -pah * 0.8, bevelSegments: detay, curveSegments: Math.max(2, detay * 3), ...(detay ? {} : { depth: gen }) });
  g.rotateY(-Math.PI / 2).translate((detay ? gen - pah * 2 : gen) / 2 + x, 0, 0);
  p.push(boya(g, renk));
}
function teker(p: Parcalar, x: number, y: number, z: number, r: number, gen: number, dilim: number, jant = true) {
  const sil = (rr: number, w: number, renk: number, dx: number, d = dilim) => p.push(boya(new THREE.CylinderGeometry(rr, rr, w, d).rotateZ(Math.PI / 2).translate(x + dx, y, z), renk));
  if (dilim < 10) { sil(r, gen, 0x0c0d0e, 0); sil(r * 0.6, gen * 1.04, 0xc3c8ce, 0); return; }
  p.push(boya(new THREE.TorusGeometry(r - gen * 0.4, gen * 0.4, 6, dilim).rotateY(Math.PI / 2).scale(1.25, 1, 1).translate(x, y, z), 0x0c0d0e));
  sil(r * 0.66, gen * 0.6, 0x14161a, 0);
  if (jant) { sil(r * 0.6, gen * 0.9, 0xc3c8ce, 0); sil(r * 0.47, gen * 0.92, 0x2b2e33, 0); for (let i = 0; i < 5; i++) kutu(p, x, y, z, gen * 0.96, r * 1.12, r * 0.11, 0xc3c8ce, (i / 5) * Math.PI); sil(r * 0.14, gen, 0xd8dce0, 0, 8); }
}
/** Ortak köşeleri birleştirir, renk ve normali bayta indirir (telefon belleği için). */
function sikistir(g: THREE.BufferGeometry) {
  for (const [ad, T] of [['normal', Int8Array], ['color', Uint8Array]] as const) {
    const a = g.getAttribute(ad).array as Float32Array, k = ad === 'normal' ? 127 : 255, y = new T(a.length);
    for (let i = 0; i < a.length; i++) y[i] = Math.round(Math.min(1, a[i]) * k);
    g.setAttribute(ad, new THREE.BufferAttribute(y, 3, true));
  }
  return mergeVertices(g);
}
function geo(ad: string, f: (p: Parcalar) => void) { let g = onbellek.get(ad); if (!g) { const p: Parcalar = []; f(p); const b = mergeGeometries(p)!; p.forEach((q) => q.dispose()); g = sikistir(b); b.dispose(); onbellek.set(ad, g); } return g; }
export function parca(ad: string, f: (p: Parcalar) => void, mat: THREE.Material = MAT) { const m = new THREE.Mesh(geo(ad, f), mat); m.castShadow = true; m.receiveShadow = true; return m; }

const isik = (renk: number) => new THREE.MeshBasicMaterial({ color: renk });
const STOP = isik(0x7a0c0c), STOP_A = new THREE.MeshBasicMaterial({ color: new THREE.Color(5, 0.25, 0.15) }), SINYAL = new THREE.MeshBasicMaterial({ color: new THREE.Color(4, 1.9, 0) });
const FAR = new THREE.MeshBasicMaterial({ color: new THREE.Color(5, 4.6, 3.6) }), FAR_SONUK = new THREE.MeshStandardMaterial({ color: 0xdfe4e8, roughness: 0.05, metalness: 0.8 }), SIYAH = isik(0x151515);
const kup = new THREE.BoxGeometry(1, 1, 1);
const lamba = (mat: THREE.Material, x: number, y: number, z: number, w: number, h: number, d: number) => { const m = new THREE.Mesh(kup, mat); m.position.set(x, y, z); m.scale.set(w, h, d); return m; };
const CAM = 0x1b3048;

export interface AracModel { kok: THREE.Group; surucu?: THREE.Object3D; guncelle(d: { fren: boolean; sinyal: number; gece: boolean; t: number }): void; }

function eskiArac(tur: string, renk: number, en: number, boy: number, ozel: any, ince = true, kaba = false): AracModel {
  const kok = new THREE.Group();
  const iki = en < 1, det = kaba ? 0 : ince ? 3 : 1, dl = kaba ? 8 : ince ? 18 : 10;
  const ad = [tur, renk, en, boy, ozel.kask ?? '', ozel.serit ?? '', ozel.plaka !== undefined, ince, kaba].join('/');
  let surucu: THREE.Object3D | undefined;
  if (iki) {
    kok.add(parca('2t' + ince, (p) => { teker(p, 0, 0.27, 0.66, 0.27, 0.11, dl); teker(p, 0, 0.27, -0.6, 0.27, 0.13, dl); }));
    kok.add(parca(ad, (p) => {
      profil(p, [[-0.85, 0.5], [-0.8, 0.72, -0.86, 0.66], [-0.2, 0.74], [0.02, 0.45, -0.02, 0.62], [0.3, 0.38], [0.36, 0.3], [-0.45, 0.3], [-0.85, 0.5]], 0.34, renk, 0.07, det);
      profil(p, [[0.34, 0.36], [0.62, 0.62, 0.62, 0.42], [0.56, 0.98], [0.45, 1.0], [0.38, 0.6, 0.44, 0.7], [0.26, 0.36]], 0.38, renk, 0.08, det);
      kutu(p, 0, 0.77, -0.3, 0.26, 0.09, 0.66, 0x121316); kutu(p, 0, 1.06, 0.48, 0.66, 0.035, 0.035, 0x1b1c1f);
      for (const s of [-1, 1]) { kapsul(p, [s * 0.09, 0.3, 0.66], [s * 0.09, 0.95, 0.5], 0.028, 0x9aa0a8); kutu(p, s * 0.34, 1.08, 0.48, 0.08, 0.06, 0.05, 0x101010); }
      kapsul(p, [0.19, 0.34, -0.1], [0.2, 0.34, -0.75], 0.055, 0xaeb3b9);
      if (ozel.hedef !== undefined || ozel.serit !== undefined || tur === 'kurye') {
        const c = tur === 'kurye' ? 0x2e9c5a : 0x1d1f23;
        profil(p, [[-0.86, 0.82], [-0.48, 0.82], [-0.5, 1.16, -0.46, 1.1], [-0.84, 1.18], [-0.86, 0.82]], 0.44, c, 0.07, det);
        if (ozel.serit) kutu(p, 0, 1.0, -0.67, 0.46, 0.09, 0.4, 0xe0201c);
      }
    }));
    const kask = ozel.kask ?? (tur === 'kurye' ? 0xd32f2f : 0x30343a);
    surucu = parca('s' + kask + ince, (p) => {
      kapsul(p, [0, 0.9, -0.22], [0, 1.3, -0.1], 0.17, 0x39414f);
      for (const s of [-1, 1]) {
        kapsul(p, [s * 0.11, 0.86, -0.2], [s * 0.15, 0.8, 0.2], 0.085, 0x252a33); kapsul(p, [s * 0.15, 0.8, 0.2], [s * 0.14, 0.4, 0.3], 0.065, 0x252a33); kutu(p, s * 0.14, 0.35, 0.34, 0.11, 0.09, 0.22, 0x111214);
        kapsul(p, [s * 0.21, 1.3, -0.1], [s * 0.3, 1.12, 0.12], 0.065, 0x39414f); kapsul(p, [s * 0.3, 1.12, 0.12], [s * 0.3, 1.08, 0.46], 0.052, 0x39414f); kure(p, s * 0.3, 1.07, 0.48, 0.055, 0x17181a);
      }
      kure(p, 0, 1.54, -0.07, 0.165, kask, 0.98, 1.1); kure(p, 0, 1.535, 0.035, 0.125, CAM, 0.6, 0.75);
    });
    kok.add(surucu);
  } else {
    kok.add(parca('dt' + en + boy + ince + kaba, (p) => { const r = en > 2.3 ? 0.5 : 0.34; for (const x of [-en / 2 + 0.13, en / 2 - 0.13]) for (const z of [boy / 2 - 0.85, -boy / 2 + 0.95]) teker(p, x, r, z, r, 0.23, dl, true); }));
    kok.add(parca(ad, (p) => {
      const L = boy / 2, W = en;
      const govde = (n: number[][], gen: number, c: number, pah = 0.13) => profil(p, n, gen, c, pah, det);
      for (const z of [boy / 2 - 0.85, -boy / 2 + 0.95]) kutu(p, 0, 0.42, z, W - 0.3, 0.55, 0.82, 0x0a0b0c); // davlumbaz
      if (tur === 'otobus') {
        govde([[-L, 0.45], [L, 0.45], [L, 1.2], [L - 0.15, 2.9, L, 2.7], [-L + 0.1, 2.95], [-L, 0.45]], W, renk, 0.18);
        kutu(p, 0, 2.02, -0.2, W + 0.02, 0.86, boy - 1.1, CAM); kutu(p, 0, 1.9, L - 0.01, W - 0.3, 1.3, 0.1, CAM, -0.05);
        for (let z = -L + 1.4; z < L - 0.6; z += 1.3) kutu(p, 0, 2.02, z, W + 0.04, 0.9, 0.09, renk);
        kutu(p, 0, 3.02, -1, W - 0.6, 0.2, boy * 0.4, 0xdfe3e7); kutu(p, 0, 1.25, 0, W + 0.03, 0.12, boy - 0.4, 0xf2f2f2);
      } else if (tur === 'minibus' || tur === 'panelvan' || tur === 'ambulans') {
        govde([[-L, 0.42], [L - 0.1, 0.42], [L, 0.95, L, 0.55], [L - 0.55, 1.28, L - 0.1, 1.2], [L - 1.15, 2.14], [-L + 0.15, 2.18], [-L, 1.8, -L, 2.15], [-L, 0.42]], W, renk, 0.16);
        profil(p, [[L - 0.62, 1.34], [L - 1.13, 2.04], [L - 1.75, 2.04], [L - 1.75, 1.34], [L - 0.62, 1.34]], W + 0.012, CAM, 0.04, 1);
        kutu(p, 0, 1.73, L - 0.87, W - 0.28, 0.82, 0.03, CAM, -0.62);
        if (tur === 'minibus') { for (let i = 0; i < 3; i++) kutu(p, 0, 1.72, L - 2.35 - i * 0.98, W + 0.014, 0.6, 0.86, CAM); kutu(p, 0, 1.2, -0.25, W + 0.02, 0.12, boy - 0.7, 0x2a62b8); kutu(p, 0, 1.08, -0.25, W + 0.02, 0.05, boy - 0.7, 0x2a62b8); }
        if (tur === 'ambulans') { kutu(p, 0, 1.22, -0.35, W + 0.02, 0.26, boy - 0.9, 0xd4232a); kutu(p, 0, 1.78, -0.9, W + 0.03, 0.56, 0.17, 0xd4232a); kutu(p, 0, 1.78, -0.9, W + 0.035, 0.17, 0.56, 0xd4232a); }
        kutu(p, 0, 0.75, -L - 0.005, W - 0.5, 0.05, 0.02, 0x0c0d0e);
      } else if (tur === 'cekici') {
        govde([[L - 2.1, 0.5], [L - 0.05, 0.5], [L, 1.2, L, 0.6], [L - 0.45, 1.55, L - 0.05, 1.45], [L - 0.9, 2.3], [L - 2.1, 2.34], [L - 2.1, 0.5]], W, renk, 0.12);
        kutu(p, 0, 1.92, L - 0.62, W - 0.24, 0.7, 0.04, CAM, -0.55); profil(p, [[L - 1.0, 1.55], [L - 1.2, 2.16], [L - 1.9, 2.16], [L - 1.9, 1.55], [L - 1.0, 1.55]], W + 0.012, CAM, 0.04, 1);
        kutu(p, 0, 0.82, -1.0, W, 0.16, L + 1.2, 0x2c2f35); for (const s of [-1, 1]) kutu(p, s * (W / 2 - 0.06), 1.0, -1.0, 0.1, 0.22, L + 1.2, renk);
        kutu(p, 0, 1.5, -0.15, 0.2, 1.3, 0.2, renk, -0.3); kutu(p, 0, 2.0, -1.15, 0.16, 0.16, 2.0, renk, -0.18); kutu(p, 0, 1.3, -2.1, 0.04, 1.0, 0.04, 0x16181b);
      } else {
        const hb = ozel.plaka !== undefined || tur === 'taksi';
        govde([[-L, 0.42], [L - 0.08, 0.4], [L, 0.68, L + 0.02, 0.46], [L - 0.5, 0.86, L - 0.02, 0.84], [L * 0.36, 0.95], [-L * 0.62, 0.99], [-L, 0.82, -L - 0.02, 1.0], [-L, 0.42]], W, renk, 0.16);
        const arka = hb ? -L + 0.1 : -L * 0.56;
        profil(p, [[L * 0.4, 0.9], [L * 0.08, 1.38, L * 0.2, 1.3], [-L * 0.34, 1.42, -L * 0.1, 1.46], [arka, 0.92, hb ? -L + 0.12 : -L * 0.5, 1.3], [L * 0.4, 0.9]], W - 0.16, CAM, 0.14, det);
        profil(p, [[L * 0.08, 1.385], [-L * 0.34, 1.425, -L * 0.1, 1.475], [-L * 0.36, 1.36], [L * 0.09, 1.33], [L * 0.08, 1.385]], W - 0.3, renk, 0.06, det);
        kutu(p, 0, 1.15, -L * 0.12, W - 0.14, 0.46, 0.07, renk);
        for (const s of [-1, 1]) kutu(p, s * (W / 2 + 0.06), 1.02, L * 0.34, 0.12, 0.11, 0.2, renk);
        if (tur === 'taksi') { profil(p, [[-0.42, 1.47], [-0.15, 1.47], [-0.17, 1.65], [-0.4, 1.65], [-0.42, 1.47]], 0.6, 0xffe36a, 0.05, det); kutu(p, 0, 0.76, 0, W + 0.012, 0.09, boy * 0.66, 0x151515); }
        kutu(p, 0, 0.62, L - 0.02, W * 0.42, 0.16, 0.05, 0x0c0d0e);
        if (tur === 'polis' || tur === 'trafik') { // beyaz kasa, mavi (trafik: turuncu) şerit
          const c = tur === 'polis' ? 0x1646a8 : 0xe86a10;
          kutu(p, 0, 0.72, -0.05, W + 0.014, 0.2, boy * 0.78, c); kutu(p, 0, 0.58, -0.05, W + 0.016, 0.05, boy * 0.78, 0xc81e28); kutu(p, 0, 1.5, -L * 0.14, 1.0, 0.06, 0.26, 0x22252b);
        }
      }
      kutu(p, 0, 0.45, L - 0.03, W - 0.14, 0.17, 0.12, 0x222428); kutu(p, 0, 0.45, -L + 0.03, W - 0.14, 0.17, 0.12, 0x222428);
      if (det && tur !== 'otobus' && tur !== 'cekici') { // davlumbaz kemerleri, marşpiyel, kapı çizgileri, kulplar, ızgara, plaka
        const arklar = [boy / 2 - 0.85, -boy / 2 + 0.95];
        for (const x of [-W / 2 - 0.004, W / 2 + 0.004]) {
          for (const z of arklar) p.push(boya(new THREE.TorusGeometry(0.4, 0.045, 5, 14, Math.PI).rotateY(Math.PI / 2).translate(x, 0.34, z), 0x17181b));
          kutu(p, x, 0.43, 0, 0.03, 0.11, Math.max(0.6, boy - 2.6), 0x1b1d21);
          for (const z of [L * 0.34, -L * 0.08, -L * 0.48]) kutu(p, x, 0.76, z, 0.008, 0.46, 0.014, 0x2a2c31);
          for (const z of [L * 0.04, -L * 0.36]) kutu(p, x * 1.006, 0.86, z, 0.02, 0.035, 0.15, 0x1a1b1f);
        }
        for (let i = 0; i < 3; i++) kutu(p, 0, 0.56 + i * 0.045, L + 0.012, W * 0.4, 0.014, 0.02, 0xb9bec5);
        for (const [z, yon] of [[L + 0.035, 1], [-L - 0.035, -1]]) { kutu(p, 0, 0.47, z, 0.5, 0.12, 0.012, 0xf2f2f2); kutu(p, -0.215 * yon, 0.47, z + 0.002 * yon, 0.07, 0.12, 0.012, 0x1646a8); for (let i = 0; i < 6; i++) kutu(p, (-0.12 + i * 0.06) * yon, 0.47, z + 0.008 * yon, 0.03, 0.06, 0.003, 0x151515); }
      }
    }));
  }
  const y = iki ? 0.68 : 0.8, ax = iki ? 0.14 : en / 2 - 0.34, arka = iki ? -0.84 : -boy / 2 - 0.015, on = iki ? 0.62 : boy / 2 + 0.005;
  const stoplar: THREE.Mesh[] = [];
  for (const x of iki ? [0] : [ax, -ax]) { const m = lamba(STOP, x, y, arka, iki ? 0.14 : 0.36, iki ? 0.08 : 0.14, 0.05); stoplar.push(m); kok.add(m); }
  // kırık sol stop: modelin +x tarafı aracın soludur
  if (ozel.kirikStop) { const m = stoplar[0]; m.material = SIYAH; stoplar.shift(); kok.add(lamba(isik(0xdddddd), ax + 0.05, y + 0.02, arka - 0.03, 0.09, 0.04, 0.02)); }
  const farlar = (iki ? [0] : [ax, -ax]).map((x) => lamba(FAR_SONUK, x, iki ? 0.88 : 0.72, on, iki ? 0.14 : 0.34, 0.11, 0.05));
  kok.add(...farlar);
  const sinyaller = [1, -1].map((s) => { const g = new THREE.Group(); g.add(lamba(SINYAL, s * (iki ? 0.2 : en / 2 - 0.1), y, arka + 0.02, 0.09, 0.09, 0.07), lamba(SINYAL, s * (iki ? 0.2 : en / 2 - 0.1), y, on - 0.02, 0.09, 0.09, 0.07)); g.visible = false; kok.add(g); return g; });
  if (ozel.plaka) {
    const pm = new THREE.MeshBasicMaterial({ map: yazi(ozel.plaka, '#111', '#f4f4f4', 256, 56, 40) });
    for (const [z, a] of [[arka - 0.03, Math.PI], [on + 0.03, 0]]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(0.66, 0.15), pm); p.position.set(0, 0.56, z); p.rotation.y = a; kok.add(p); }
  }
  let cakar: THREE.Mesh[] = [];
  if (tur === 'polis' || tur === 'trafik' || tur === 'cekici') {
    const h = tur === 'cekici' ? 2.42 : 1.6, z = tur === 'cekici' ? boy / 2 - 1.5 : -boy * 0.07;
    cakar = [lamba(new THREE.MeshBasicMaterial({ color: tur === 'cekici' ? new THREE.Color(4, 2, 0) : new THREE.Color(5, 0.2, 0.2) }), 0.28, h, z, 0.4, 0.11, 0.2), lamba(new THREE.MeshBasicMaterial({ color: tur === 'cekici' ? new THREE.Color(4, 2, 0) : new THREE.Color(0.2, 0.6, 5) }), -0.28, h, z, 0.4, 0.11, 0.2)];
    kok.add(...cakar);
    if (tur !== 'cekici') for (const [x, a] of [[en / 2 + 0.012, Math.PI / 2], [-en / 2 - 0.012, -Math.PI / 2]]) { const y = new THREE.Mesh(new THREE.PlaneGeometry(1.1, 0.22), new THREE.MeshBasicMaterial({ map: yazi(tur === 'polis' ? 'POLİS' : 'TRAFİK', '#ffffff', tur === 'polis' ? '#1646a8' : '#e86a10', 256, 56, 46) })); y.position.set(x, 0.73, -0.2); y.rotation.y = a; kok.add(y); }
  }
  if (tur === 'ambulans') { cakar = [lamba(new THREE.MeshBasicMaterial({ color: new THREE.Color(5, 0.2, 0.2) }), 0.45, 2.26, boy / 2 - 1.5, 0.45, 0.13, 0.22), lamba(new THREE.MeshBasicMaterial({ color: new THREE.Color(0.2, 0.6, 5) }), -0.45, 2.26, boy / 2 - 1.5, 0.45, 0.13, 0.22)]; kok.add(...cakar); }
  return {
    kok, surucu,
    guncelle({ fren, sinyal, gece, t }) {
      for (const s of stoplar) s.material = fren ? STOP_A : STOP;
      for (const f of farlar) f.material = gece ? FAR : FAR_SONUK;
      const yanik = (t * 2.6) % 1 < 0.5;
      sinyaller[0].visible = sinyal < 0 && yanik; sinyaller[1].visible = sinyal > 0 && yanik;
      if (cakar.length) { cakar[0].visible = (t * 5) % 1 < 0.5; cakar[1].visible = !cakar[0].visible; }
    },
  };
}

// ---- V3 araçları ----
// paketin Car/Taxi/Van/Bus/Minibus modelleri ~1500 üçgenlik kutular olduğu için sivil trafikte ayrıntılı gövdeler kullanılır
const V3_AD: Record<string, string> = { ambulans: 'Ambulance', polis: 'Police', trafik: 'TrafficCar', zirhli: 'Armored', scooter: 'Scooter', kurye: 'Scooter' };
const boyaOnbellek = new Map<string, THREE.BufferGeometry>();
/** Gövdenin en çok kullanılan açık rengini istenen boyayla değiştirir. */
function boyali(g: THREE.BufferGeometry, renk: number) {
  const ad = g.uuid + renk; let y = boyaOnbellek.get(ad); if (y) return y;
  const c = g.getAttribute('color'), say = new Map<string, number>();
  for (let i = 0; i < c.count; i++) if (c.getX(i) + c.getY(i) + c.getZ(i) > 0.25) { const k = `${c.getX(i).toFixed(3)},${c.getY(i).toFixed(3)},${c.getZ(i).toFixed(3)}`; say.set(k, (say.get(k) || 0) + 1); }
  const en = [...say].sort((a, b) => b[1] - a[1])[0];
  y = g.clone();
  if (en) {
    const h = en[0].split(',').map(Number), yeni = new THREE.Color(renk), d = y.getAttribute('color');
    for (let i = 0; i < d.count; i++) if (Math.abs(d.getX(i) - h[0]) + Math.abs(d.getY(i) - h[1]) + Math.abs(d.getZ(i) - h[2]) < 0.02) d.setXYZ(i, yeni.r, yeni.g, yeni.b);
  }
  boyaOnbellek.set(ad, y); return y;
}
const olcuOnbellek = new Map<string, THREE.Box3>();
export function olcu(ad: string) { let b = olcuOnbellek.get(ad); if (!b) { const s = v3Sahne(ad); s.updateMatrixWorld(true); olcuOnbellek.set(ad, (b = new THREE.Box3().setFromObject(s.getObjectByName('Body') ?? s))); } return b; }
/** Red/Blue düğümlerine bu araca özel çakar malzemesi verir. */
export function cakarMalzemesi(kok: THREE.Object3D) {
  const yap = (ad: string, renk: THREE.Color) => { const m = new THREE.MeshStandardMaterial({ color: renk.clone().multiplyScalar(0.25), roughness: 0.2, emissive: renk, emissiveIntensity: 0 }); kok.getObjectByName(ad)?.traverse((o: any) => { if (o.isMesh) o.material = m; }); return m; };
  return [yap('Red', new THREE.Color(1, 0.02, 0.03)), yap('Blue', new THREE.Color(0.03, 0.2, 1))];
}

/** İki tekerliye oturan sürücü: yaya modeli sele pozunda, istenen renkte kaskla. */
function binici(kask: number, no: number) {
  const ins = insanlik('Pedestrian' + (1 + (no % 6))), kok = cloneSkeleton(ins.scene) as THREE.Group, is = new Iskelet(ins.tanim);
  is.coz(poz({ kalca: [0, 0.84, -0.22], govde: [0.24, 0, 0], bas: [-0.18, 0, 0], elL: [0.24, 1.04, 0.36], elR: [-0.24, 1.04, 0.36], dirsekL: [1, -0.5, -0.2], dirsekR: [-1, -0.5, -0.2], ayL: [0.15, 0.4, 0.22], ayR: [-0.15, 0.4, 0.22], dizL: [0.2, 0.4, 1], dizR: [-0.2, 0.4, 1] }));
  is.adlar.forEach((a, i) => { const k = kok.getObjectByName(a)!; k.quaternion.copy(is.q[i]); if (!i) k.position.copy(is.p[0]); });
  kok.traverse((o: any) => { if (o.isSkinnedMesh) { o.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, 1, 0), 1.3); o.castShadow = true; } });
  const m = new THREE.MeshStandardMaterial({ color: kask, roughness: 0.25, metalness: 0.2 });
  const kafa = kok.getObjectByName('kafa')!;
  const h = new THREE.Mesh(new THREE.SphereGeometry(0.17, 20, 14, 0, Math.PI * 2, 0, Math.PI * 0.66), m); h.position.set(0, 0.13, -0.005); h.castShadow = true; kafa.add(h);
  const viz = new THREE.Mesh(new THREE.SphereGeometry(0.174, 20, 8, Math.PI * 0.18, Math.PI * 0.64, Math.PI * 0.36, Math.PI * 0.24), new THREE.MeshStandardMaterial({ color: 0x0b1420, roughness: 0.08, metalness: 0.6 })); viz.position.copy(h.position); kafa.add(viz);
  return kok;
}

export function aracModel(tur: string, renk: number, en: number, boy: number, ozel: any, ince = true, kaba = false): AracModel {
  const ad = V3_AD[tur];
  if (!ad) return eskiArac(tur, renk, en, boy, ozel, ince, kaba);
  const kok = new THREE.Group(), m = v3Model(ad), iki = en < 1, b = olcu(ad);
  const olc = iki ? 1.05 : boy / (b.max.z - b.min.z);
  m.scale.setScalar(olc); kok.add(m);
  // scooter'lar istenen renge boyanır; polis, ambulans ve zırhlı kendi boyasında kalır
  if (tur === 'kurye') m.getObjectByName('Body')!.traverse((o: any) => { if (o.isMesh) o.geometry = boyali(o.geometry, 0x2e9c5a); });
  if (iki && ozel.renkli !== false) m.getObjectByName('Body')!.traverse((o: any) => { if (o.isMesh) o.geometry = boyali(o.geometry, renk); });
  let surucu: THREE.Object3D | undefined;
  if (iki && !kaba) { surucu = binici(ozel.kask ?? (tur === 'kurye' ? 0xd32f2f : 0x30343a), Math.round(renk % 97)); kok.add(surucu); }
  if (iki && (ozel.serit !== undefined || tur === 'kurye')) {
    const canta = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.3, 0.36), new THREE.MeshStandardMaterial({ color: tur === 'kurye' ? 0x2e9c5a : 0x17191d, roughness: 0.5 })); canta.position.set(0, 1.08, -0.68); canta.castShadow = true; kok.add(canta);
    if (ozel.serit) { const s = new THREE.Mesh(new THREE.BoxGeometry(0.41, 0.08, 0.37), new THREE.MeshStandardMaterial({ color: 0xe0201c, roughness: 0.5 })); s.position.set(0, 1.08, -0.68); kok.add(s); }
  }
  const L = boy / 2, W = (b.max.x - b.min.x) * olc / 2;
  const y = iki ? 0.72 : 0.78, ax = iki ? 0 : W * 0.62, arka = iki ? -0.9 : b.min.z * olc - 0.01, on = iki ? 0.72 : b.max.z * olc + 0.005;
  const stoplar: THREE.Mesh[] = [];
  for (const x of iki ? [0] : [ax, -ax]) { const s = lamba(STOP, x, y, arka, iki ? 0.12 : 0.3, iki ? 0.06 : 0.1, 0.03); stoplar.push(s); kok.add(s); }
  if (ozel.kirikStop) { const s = stoplar[0]; s.material = SIYAH; stoplar.shift(); kok.add(lamba(isik(0xdddddd), ax + 0.05, y + 0.02, arka - 0.03, 0.09, 0.04, 0.02)); }
  const farlar = iki ? [] : [ax, -ax].map((x) => lamba(FAR_SONUK, x, 0.68, on - 0.03, 0.26, 0.07, 0.03));
  if (farlar.length) kok.add(...farlar);
  const sinyaller = [1, -1].map((s) => { const g = new THREE.Group(); g.add(lamba(SINYAL, s * (iki ? 0.2 : W * 0.86), y, arka + 0.02, 0.08, 0.08, 0.05), lamba(SINYAL, s * (iki ? 0.2 : W * 0.86), y - 0.06, on - 0.04, 0.08, 0.08, 0.05)); g.visible = false; kok.add(g); return g; });
  if (ozel.plaka) {
    const pm = new THREE.MeshBasicMaterial({ map: yazi(ozel.plaka, '#111', '#f4f4f4', 256, 56, 40) });
    for (const [z, a] of [[arka - 0.03, Math.PI], [on + 0.02, 0]]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(0.62, 0.14), pm); p.position.set(0, 0.52, z); p.rotation.y = a; kok.add(p); }
  }
  const tekerler: THREE.Object3D[] = []; for (const t of ['FrontL', 'FrontR', 'RearL', 'RearR', 'FrontWheel', 'RearWheel']) { const n = m.getObjectByName(t); if (n) tekerler.push(n); }
  const r = (iki ? 0.23 : ad === 'Armored' ? 0.58 : 0.36) * olc;
  const cakarlar = m.getObjectByName('Red') ? cakarMalzemesi(m) : [];
  let onceT = 0;
  void L;
  return {
    kok, surucu,
    guncelle(d: { fren: boolean; sinyal: number; gece: boolean; t: number; v?: number; cakar?: boolean }) {
      const dt = Math.min(0.05, Math.max(0, d.t - onceT)); onceT = d.t;
      for (const w of tekerler) w.rotation.x += ((d.v || 0) * dt) / r;
      for (const s of stoplar) s.material = d.fren ? STOP_A : STOP;
      for (const f of farlar) f.material = d.gece ? FAR : FAR_SONUK;
      const yanik = (d.t * 2.6) % 1 < 0.5;
      sinyaller[0].visible = d.sinyal < 0 && yanik; sinyaller[1].visible = d.sinyal > 0 && yanik;
      const f = (d.t * 2.2) % 1, cift = (bir: boolean) => (d.cakar && (bir ? f < 0.5 : f >= 0.5) && (d.t * 17) % 1 < 0.6 ? 7 : 0);
      if (cakarlar.length) { cakarlar[0].emissiveIntensity = cift(true); cakarlar[1].emissiveIntensity = cift(false); }
    },
  };
}

// ---- insanlar (V3 yaya modelleri, iskelete bağlı) ----
export interface Insan { kok: THREE.Group; yuru(faz: number, hiz: number): void; bas: THREE.Object3D; kol: THREE.Object3D[]; bacak: THREE.Object3D[]; diz: THREE.Object3D[]; }
export function insan(renk: number, polis = false, model?: string): Insan {
  const ad = model ?? (polis ? 'Patrol' : 'Pedestrian' + (1 + (renk % 6)));
  const kok = new THREE.Group(), ic = cloneSkeleton(v3Sahne(ad)) as THREE.Group; kok.add(ic);
  kok.scale.setScalar(0.95 + (renk % 5) * 0.022);
  ic.traverse((o: any) => { if (o.isSkinnedMesh) { o.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, 1, 0), 1.3); o.castShadow = true; } });
  const al = (n: string) => ic.getObjectByName(n)!;
  const bacak = [al('bacakUstL'), al('bacakUstR')], diz = [al('bacakAltL'), al('bacakAltR')], kol = [al('kolUstL'), al('kolUstR')], dirsek = [al('kolAltL'), al('kolAltR')];
  return {
    kok, bas: al('kafa'), kol, bacak, diz,
    yuru(faz, hiz) {
      const g = Math.min(1, hiz / 1.5) * (hiz > 2.5 ? 0.9 : 0.5), s = Math.sin(faz) * g;
      bacak[0].rotation.x = s; bacak[1].rotation.x = -s; kol[0].rotation.x = -s * 0.8; kol[1].rotation.x = s * 0.8;
      diz[0].rotation.x = Math.max(0, -Math.cos(faz)) * g * 1.4; diz[1].rotation.x = Math.max(0, Math.cos(faz)) * g * 1.4;
      dirsek[0].rotation.x = dirsek[1].rotation.x = hiz > 2.5 ? -1.2 : -0.18;
      kok.rotation.x = hiz > 2.5 ? 0.12 : 0;
    },
  };
}

// ---- oyuncunun polis motosikleti ----
export interface PolisModel {
  kok: THREE.Group; egim: THREE.Group; gidonAci: number;
  guncelle(d: { v: number; yatis: number; yunuslama: number; dire: number; fren: boolean; cakar: boolean; mod?: number; t: number; gece: boolean; parlaklik: number; dt: number; sehpa: number }): void;
}
export function polisMotoru(m: THREE.Group = v3Model('Motor')): PolisModel {
  const kok = new THREE.Group(), egim = new THREE.Group(), govde = new THREE.Group();
  kok.add(egim); egim.add(govde);
  const al = (n: string) => m.getObjectByName(n)!;
  const onW = al('FrontWheel'), arkaW = al('RearWheel');
  // tekerler süspansiyonla oynamaz; ön teker direksiyon sapına, gidon gövdedeki eksene bağlanır
  const onSap = new THREE.Group(); onSap.position.copy(onW.position); onW.position.set(0, 0, 0); onSap.add(onW); egim.add(onSap, arkaW);
  const gidon = new THREE.Group(); gidon.position.set(0, 0, 0.5); govde.add(gidon);
  const g = m.getObjectByName('Gidon'); if (g) { gidon.add(g); g.position.z -= 0.5; }
  const [kirmizi, mavi] = cakarMalzemesi(m);
  for (const n of ['Body', 'Red', 'Blue']) govde.add(al(n));
  const sehpaMat = new THREE.MeshStandardMaterial({ color: 0x2a2d33, roughness: 0.4, metalness: 0.7 });
  const sehpa = new THREE.Group(); sehpa.position.set(0.17, 0.33, -0.12);
  const ayak = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.022, 0.4, 8).translate(0, -0.2, 0), sehpaMat);
  const taban = new THREE.Mesh(new THREE.BoxGeometry(0.11, 0.025, 0.08).translate(0.02, -0.4, 0), sehpaMat);
  ayak.castShadow = true; sehpa.add(ayak, taban); govde.add(sehpa);
  const rk = new THREE.MeshBasicMaterial({ color: 0x55080c }), mv = new THREE.MeshBasicMaterial({ color: 0x081455 });
  const arkaCakar = [lamba(rk, -0.13, 1.185, -1.02, 0.09, 0.035, 0.03), lamba(mv, 0.13, 1.185, -1.02, 0.09, 0.035, 0.03)];
  govde.add(...arkaCakar);
  const stop = lamba(STOP, 0, 0.86, -1.075, 0.16, 0.045, 0.02); govde.add(stop);
  const far = lamba(FAR, 0, 0.94, 1.0, 0.16, 0.05, 0.02); far.visible = false; govde.add(far);
  const nokta = new THREE.PointLight(0xff0000, 0, 14, 1.6); nokta.position.set(0, 1.7, -0.6); kok.add(nokta);
  const huzme = new THREE.SpotLight(0xfff2d0, 0, 55, 0.5, 0.55, 1); huzme.position.set(0, 1.0, 1.1); huzme.target.position.set(0, 0, 13); kok.add(huzme, huzme.target);
  let tekerA = 0;
  const model_: PolisModel = {
    kok, egim, gidonAci: 0,
    guncelle(d) {
      // duruşta sola yaslanır; sehpadayken biraz daha
      egim.rotation.z = -d.yatis - (Math.abs(d.v) < 0.3 ? 0.075 + d.sehpa * 0.06 : 0);
      govde.rotation.x = d.yunuslama; govde.position.y = (Math.abs(d.v) > 0.3 ? Math.sin(d.t * 34) * 0.0025 : Math.sin(d.t * 52) * 0.0016) - Math.abs(d.yunuslama) * 0.12;
      const donus = -d.dire * 0.3 / (1 + Math.abs(d.v) / 5);
      model_.gidonAci = gidon.rotation.y = donus; onSap.rotation.y = donus * 0.8;
      tekerA += (d.v * d.dt) / 0.328; onW.rotation.x = arkaW.rotation.x = tekerA;
      sehpa.rotation.set((1 - d.sehpa) * 1.45, 0, d.sehpa * 0.62);
      stop.material = d.fren ? STOP_A : STOP;
      far.visible = d.gece;
      // mod 0: dönüşümlü, 1: çift vuruş (hızlı), 2: yalnız arka uyarı
      const md = d.mod || 0, f = md === 1 ? Math.floor(d.t * 3.5) % 2 : Math.floor(d.t * 7) % 2, vur = md === 1 ? Math.floor(d.t * 18) % 2 === 0 : true;
      const yan = (renk: number) => d.cakar && vur && f === renk;
      if (yan(0)) rk.color.setRGB(6, 0.15, 0.2).multiplyScalar(d.parlaklik); else rk.color.set(0x55080c);
      if (yan(1)) mv.color.setRGB(0.15, 0.7, 6).multiplyScalar(d.parlaklik); else mv.color.set(0x081455);
      kirmizi.emissiveIntensity = yan(0) && md !== 2 ? 7 * d.parlaklik : 0; mavi.emissiveIntensity = yan(1) && md !== 2 ? 7 * d.parlaklik : 0;
      nokta.color.set(f ? 0x2040ff : 0xff1020); nokta.intensity = d.cakar && vur ? (d.gece ? 30 : 12) * d.parlaklik : 0;
      huzme.intensity = d.gece ? 90 : 0;
    },
  };
  return model_;
}

// ---- olay eşyaları: çanta ve park yasağı işaretleri ----
export function canta(renk: number) {
  const g = v3Model('Bag'), m = new THREE.MeshStandardMaterial({ color: renk, roughness: 0.6 });
  g.traverse((o: any) => { if (o.isMesh) o.material = m; });
  return g;
}
export function parkIsareti(ihlal: string, b: { x: number; z: number; a: number; en: number; boy: number }, tabela: [number, number]) {
  const g = new THREE.Group(), zemin = new THREE.Group(); zemin.position.set(b.x, 0, b.z); zemin.rotation.y = b.a; g.add(zemin);
  const boya = new THREE.MeshBasicMaterial({ color: ihlal === 'gecit' ? 0xf2f2ee : 0xf2c200, polygonOffset: true, polygonOffsetFactor: -3 });
  const serit = (x: number, z: number, en: number, boy: number) => { const p = new THREE.Mesh(new THREE.PlaneGeometry(en, boy).rotateX(-Math.PI / 2), boya); p.position.set(x, ihlal === 'kaldirim' ? 0.2 : 0.035, z); zemin.add(p); };
  if (ihlal === 'gecit') for (let i = -3; i <= 3; i++) serit(i * 0.9, 0, 0.5, 3);
  else { for (const s of [-1, 1]) { serit(s * b.en / 2, 0, 0.14, b.boy); serit(0, (s * b.boy) / 2, b.en, 0.14); } if (ihlal === 'cift') serit(0, 0, 0.1, b.boy); }
  const yazilar: Record<string, string> = { gecit: 'YAYA GEÇİDİ', durak: 'DURAK · PARK YASAK', kaldirim: 'KALDIRIM · PARK YASAK', cift: 'ÇİFT SIRA YASAK' };
  const direk = new THREE.Mesh(new THREE.CylinderGeometry(0.035, 0.035, 2.4, 8), new THREE.MeshStandardMaterial({ color: 0x8a8f96, metalness: 0.6, roughness: 0.4 })); direk.position.set(tabela[0], 1.2, tabela[1]); g.add(direk);
  const levha = new THREE.MeshBasicMaterial({ map: yazi('🚫 ' + yazilar[ihlal], '#fff', '#b3202a', 384, 96, 30), side: THREE.FrontSide });
  for (const t of [0, Math.PI]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(1.2, 0.3), levha); p.position.set(tabela[0], 2.35, tabela[1]); p.rotation.y = b.a + t; g.add(p); }
  return g;
}
