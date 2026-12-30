// İskelet ve poz çözücü. Bir "poz" kalça/gövde/baş açıları ile el ve ayak hedefleridir;
// kollar ve bacaklar iki kemikli IK ile çözülür. Diz ve dirsek yönünü kutup vektörü belirler,
// böylece eklemler ters bükülemez. Model uzayı: x sol, y yukarı, z ileri (metre).
import * as THREE from 'three';

export type V = [number, number, number];
export interface Poz {
  kalca: V; kalcaR: V; govde: V; bas: V;
  elL: V; elR: V; dirsekL: V; dirsekR: V; elLR: V; elRR: V; elLW: number; elRW: number;
  ayL: V; ayR: V; dizL: V; dizR: V; ayLR: V; ayRR: V;
  omuzL: number; omuzR: number; parmakL: number; parmakR: number; isaretL: number; isaretR: number; basL: number; basR: number; vizor: number; kese: number;
}
export type KemikTanimi = [string, string | null, V];

export const DURUS: Poz = {
  kalca: [0, 0.965, 0], kalcaR: [0, 0, 0], govde: [0.02, 0, 0], bas: [0, 0, 0],
  elL: [0.31, 0.80, 0.06], elR: [-0.31, 0.80, 0.06], dirsekL: [0.5, 0, -1], dirsekR: [-0.5, 0, -1], elLR: [1.45, 0, 0], elRR: [1.45, 0, 0], elLW: 0, elRW: 0,
  ayL: [0.14, 0.11, 0], ayR: [-0.14, 0.11, 0], dizL: [0.12, 0, 1], dizR: [-0.12, 0, 1], ayLR: [0, 0.08, 0], ayRR: [0, -0.08, 0],
  omuzL: 0, omuzR: 0, parmakL: -0.45, parmakR: -0.45, isaretL: 0, isaretR: 0, basL: 0, basR: 0, vizor: 0, kese: 0,
};
export const kopya = (p: Poz): Poz => { const o: any = {}; for (const [k, v] of Object.entries(p)) o[k] = Array.isArray(v) ? [...v] : v; return o; };
export const poz = (d: Partial<Poz>, taban: Poz = DURUS): Poz => Object.assign(kopya(taban), d);
/** İki poz arasında doğrusal geçiş. */
export function karis(a: Poz, b: Poz, t: number): Poz {
  if (t <= 0) return a; if (t >= 1) return b;
  const o: any = {};
  for (const [k, v] of Object.entries(a)) { const w = (b as any)[k]; o[k] = Array.isArray(v) ? v.map((x, i) => x + (w[i] - x) * t) : (v as number) + (w - (v as number)) * t; }
  return o;
}
/** x sol/sağ aynası: sağdan iniş için. */
export function ayna(p: Poz): Poz {
  const o = kopya(p), c = (v: V): V => [-v[0], v[1], v[2]], r = (v: V): V => [v[0], -v[1], -v[2]];
  o.kalca = c(p.kalca); o.kalcaR = r(p.kalcaR); o.govde = r(p.govde); o.bas = r(p.bas);
  for (const [L, R] of [['elL', 'elR'], ['dirsekL', 'dirsekR'], ['ayL', 'ayR'], ['dizL', 'dizR']] as const) { o[L] = c(p[R]); o[R] = c(p[L]); }
  for (const [L, R] of [['elLR', 'elRR'], ['ayLR', 'ayRR']] as const) { o[L] = r(p[R]); o[R] = r(p[L]); }
  for (const [L, R] of [['elLW', 'elRW'], ['omuzL', 'omuzR'], ['parmakL', 'parmakR'], ['isaretL', 'isaretR'], ['basL', 'basR']] as const) { o[L] = p[R]; o[R] = p[L]; }
  return o;
}

const E = new THREE.Euler(), Y = new THREE.Vector3();
const dondur = (q: THREE.Quaternion, r: V, k = 1) => q.setFromEuler(E.set(r[0] * k, r[1] * k, r[2] * k, 'YXZ'));
function cerceve(u: THREE.Vector3, n: THREE.Vector3, m: THREE.Matrix4) { Y.crossVectors(n, u).normalize(); return m.makeBasis(u, Y, new THREE.Vector3().crossVectors(u, Y)); }

export class Iskelet {
  adlar: string[]; ust: number[]; bag: THREE.Vector3[]; no: Record<string, number> = {};
  yerel: THREE.Vector3[]; // üst kemiğe göre konum
  q: THREE.Quaternion[]; w: THREE.Quaternion[]; p: THREE.Vector3[]; // yerel dönüş, dünya dönüş, dünya konum
  constructor(tanim: KemikTanimi[]) {
    this.adlar = tanim.map((t) => t[0]); this.adlar.forEach((a, i) => (this.no[a] = i));
    this.ust = tanim.map((t) => (t[1] === null ? -1 : this.no[t[1]])); this.bag = tanim.map((t) => new THREE.Vector3(...t[2]));
    this.yerel = tanim.map((_, i) => this.ust[i] < 0 ? this.bag[i].clone() : this.bag[i].clone().sub(this.bag[this.ust[i]]));
    this.q = tanim.map(() => new THREE.Quaternion()); this.w = tanim.map(() => new THREE.Quaternion()); this.p = tanim.map(() => new THREE.Vector3());
  }
  private yerlestir(ad: string, dunya: THREE.Quaternion | null) {
    const i = this.no[ad], u = this.ust[i];
    if (u < 0) { this.p[i].copy(this.yerel[i]); if (dunya) this.q[i].copy(dunya); this.w[i].copy(this.q[i]); return i; }
    this.p[i].copy(this.yerel[i]).applyQuaternion(this.w[u]).add(this.p[u]);
    if (dunya) this.q[i].copy(this.w[u]).invert().multiply(dunya);
    this.w[i].copy(this.w[u]).multiply(this.q[i]);
    return i;
  }
  /** İki kemikli IK: kök -> orta -> uç. Uç hedefe, orta eklem kutup yönüne doğru. */
  private uzuv(kok: string, orta: string, uc: string, hedef: V, kutup: V) {
    const a = this.no[kok], b = this.no[orta], c = this.no[uc];
    this.yerlestir(kok, null);
    const S = this.p[a].clone(), L1 = this.yerel[b].length(), L2 = this.yerel[c].length();
    const yon = new THREE.Vector3(...hedef).sub(S); const d = THREE.MathUtils.clamp(yon.length(), Math.abs(L1 - L2) + 0.02, (L1 + L2) * 0.998); yon.normalize();
    const k = new THREE.Vector3(...kutup); k.addScaledVector(yon, -k.dot(yon)).normalize();
    const co = THREE.MathUtils.clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1);
    const E1 = S.clone().addScaledVector(yon, L1 * co).addScaledVector(k, L1 * Math.sqrt(1 - co * co)), W = S.clone().addScaledVector(yon, d);
    const u1 = this.yerel[b].clone().normalize(), u2 = this.yerel[c].clone().normalize(), n0 = new THREE.Vector3().crossVectors(u1, u2).normalize();
    const v1 = E1.clone().sub(S).normalize(), v2 = W.clone().sub(E1).normalize();
    // menteşe ekseni: bükülme düzlemi kutup ve hedeften bulunur (kol düzken de tanımlı)
    const n1 = new THREE.Vector3().crossVectors(yon, k).negate().normalize();
    const m0 = new THREE.Matrix4(), m1 = new THREE.Matrix4();
    const Qa = new THREE.Quaternion().setFromRotationMatrix(cerceve(v1, n1, m1).multiply(cerceve(u1, n0, m0).transpose()));
    this.yerlestir(kok, Qa);
    const Qb = new THREE.Quaternion().setFromRotationMatrix(cerceve(v2, n1, m1).multiply(cerceve(u2, n0, m0).transpose()));
    this.yerlestir(orta, Qb);
  }
  coz(z: Poz) {
    const N = this.no, Q = new THREE.Quaternion();
    for (const q of this.q) q.identity();
    const kalca = N.kalca; this.p[kalca].set(...z.kalca); dondur(this.q[kalca], z.kalcaR); this.w[kalca].copy(this.q[kalca]);
    dondur(this.q[N.bel], z.govde, 0.5); this.yerlestir('bel', null);
    dondur(this.q[N.gogus], z.govde, 0.5); this.yerlestir('gogus', null);
    dondur(this.q[N.boyun], z.bas, 0.45); this.yerlestir('boyun', null);
    dondur(this.q[N.kafa], z.bas, 0.55); this.yerlestir('kafa', null);
    this.q[N.vizor].setFromEuler(E.set(-0.75 * z.vizor, 0, 0)); this.yerlestir('vizor', null);
    this.q[N.techizat].setFromEuler(E.set(z.kese, 0, 0)); this.yerlestir('techizat', null);
    for (const s of ['L', 'R'] as const) {
      const yan = s === 'L' ? 1 : -1;
      this.q[N['kopru' + s]].setFromEuler(E.set(0, 0, yan * z[s === 'L' ? 'omuzL' : 'omuzR'])); this.yerlestir('kopru' + s, null);
      this.uzuv('kolUst' + s, 'kolAlt' + s, 'el' + s, s === 'L' ? z.elL : z.elR, s === 'L' ? z.dirsekL : z.dirsekR);
      // el: ön kolu izler ya da verilen dünya açısını alır
      const onkol = this.w[N['kolAlt' + s]], acik = dondur(Q, s === 'L' ? z.elLR : z.elRR), agr = s === 'L' ? z.elLW : z.elRW;
      this.yerlestir('el' + s, onkol.clone().slerp(acik, agr));
      const kivir = s === 'L' ? z.parmakL : z.parmakR, isaret = s === 'L' ? z.isaretL : z.isaretR;
      for (let i = 1; i <= 4; i++) { this.q[N[`parmak${s}${i}`]].setFromEuler(E.set(kivir * 1.25 + (i === 1 ? isaret : 0), 0, 0)); this.yerlestir(`parmak${s}${i}`, null); }
      this.q[N['basparmak' + s]].setFromEuler(E.set(s === 'L' ? z.basL : z.basR, 0, 0)); this.yerlestir('basparmak' + s, null);
      this.uzuv('bacakUst' + s, 'bacakAlt' + s, 'ayak' + s, s === 'L' ? z.ayL : z.ayR, s === 'L' ? z.dizL : z.dizR);
      this.yerlestir('ayak' + s, dondur(new THREE.Quaternion(), s === 'L' ? z.ayLR : z.ayRR));
    }
  }
}
