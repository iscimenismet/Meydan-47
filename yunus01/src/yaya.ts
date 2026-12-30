// Yayalar: kaldırımda yürür, vitrin ve durakta bekler, kavşakta karşıya geçer, tehlikeden kaçınır.
import { Yol, uzak, sinirla } from './yol.ts';
import type { Trafik } from './trafik.ts';

export interface Yaya { id: number; x: number; z: number; a: number; v: number; e: number; yon: number; s: number; taraf: number; bekle: number; gecis: null | [number, number]; yolda: boolean; renk: number; kacis: number; tepki?: string; tepkiT?: number; }

/** Kişiye özel sabit zar: ortak rastgele diziyi bozmaz. */
const zar = (id: number, n: number) => Math.abs(Math.sin(id * 12.9898 + n * 78.233) * 43758.5453) % 1;
export class Yayalar {
  yol: Yol; liste: Yaya[] = []; sayac = 1; rast: () => number;
  constructor(yol: Yol, rast: () => number) { this.yol = yol; this.rast = rast; }
  nokta(e: number, s: number, taraf: number): [number, number, number] {
    const k = this.yol.kenar[e], p = k.pts;
    let top = 0, i = 1, L = 0;
    for (; i < p.length; i++) { L = uzak(p[i - 1][0], p[i - 1][1], p[i][0], p[i][1]); if (top + L >= s || i === p.length - 1) break; top += L; }
    const a = p[i - 1], b = p[i], dx = (b[0] - a[0]) / (L || 1), dz = (b[1] - a[1]) / (L || 1), t = sinirla(s - top, 0, L), y = (k.gen / 2 + 1.7) * taraf;
    return [a[0] + dx * t - dz * y, a[1] + dz * t + dx * y, Math.atan2(dx, dz)];
  }
  uret(x: number, z: number, hedef: number, enAz: number) {
    for (let i = this.liste.length - 1; i >= 0; i--) if (uzak(this.liste[i].x, this.liste[i].z, x, z) > 190) this.liste.splice(i, 1);
    if (this.liste.length >= hedef) return;
    const kenarlar = [...new Set([...this.yol.ag.cevre(x, z, 130)].map((v) => v[0]))].filter((k) => k.sinif > 0 && k.boy > 12);
    for (let d = 0; d < 20 && this.liste.length < hedef && kenarlar.length; d++) {
      const k = kenarlar[Math.floor(this.rast() * kenarlar.length)];
      const y: Yaya = { id: this.sayac++, x: 0, z: 0, a: 0, v: 1 + this.rast() * 0.5, e: k.i, yon: this.rast() < 0.5 ? 1 : -1, s: this.rast() * k.boy, taraf: this.rast() < 0.5 ? 1 : -1, bekle: 0, gecis: null, yolda: false, renk: Math.floor(this.rast() * 8), kacis: 0 };
      const p = this.nokta(y.e, y.s, y.taraf);
      if (uzak(p[0], p[1], x, z) < enAz) continue;
      y.x = p[0]; y.z = p[1]; this.liste.push(y);
    }
  }
  adim(dt: number, tr: Trafik) {
    const o = tr.oyuncu;
    for (const y of this.liste) {
      const od = uzak(y.x, y.z, o.x, o.z);
      // yaklaşan motordan sakın
      if (od < 6 && Math.abs(o.v) > 4) { const dx = y.x - o.x, dz = y.z - o.z; if (dx * Math.sin(o.a) + dz * Math.cos(o.a) > 0) y.kacis = 0.5; }
      if (y.kacis > 0) {
        y.kacis -= dt;
        const yan = -(y.x - o.x) * Math.cos(o.a) + (y.z - o.z) * Math.sin(o.a) >= 0 ? 1 : -1;
        const nx = y.x - Math.cos(o.a) * yan * 3.6 * dt, nz = y.z + Math.sin(o.a) * yan * 3.6 * dt;
        if (this.yol.gorur(y.x, y.z, nx, nz)) { y.x = nx; y.z = nz; }
        continue;
      }
      // siren duyunca herkes aynı tepkiyi aynı anda vermez
      if (tr.siren && od < 32) {
        if (y.tepkiT === undefined) { y.tepkiT = 0.3 + zar(y.id, 1) * 1.8; }
        else if (y.tepkiT > 0 && (y.tepkiT -= dt) <= 0) {
          const r = zar(y.id, 2); y.tepki = r < 0.35 ? 'bak' : r < 0.55 ? 'telefon' : r < 0.7 ? 'cekil' : 'aldirma';
          if (y.tepki === 'cekil') y.kacis = 0.35; else if (y.tepki !== 'aldirma' && !y.gecis) { y.bekle = 3 + zar(y.id, 3) * 3; y.a = Math.atan2(o.x - y.x, o.z - y.z); }
        }
      } else if (od > 45) { y.tepkiT = undefined; y.tepki = undefined; }
      if (y.bekle > 0) { y.bekle -= dt; if (y.bekle <= 0 && y.tepki !== 'cekil') y.tepki = undefined; continue; }
      const [hx, hz] = y.gecis || this.nokta(y.e, y.s, y.taraf);
      const d = uzak(y.x, y.z, hx, hz);
      if (y.gecis || d > 0.3) {
        // hedefe düz yürü (geçit ya da kaldırıma dönüş)
        if (y.gecis && !y.yolda) {
          if (tr.siren && od < 55) continue;
          let tehlike = false;
          for (const a of tr.araclar) if (a.v > 1 && uzak(a.x, a.z, (y.x + hx) / 2, (y.z + hz) / 2) < 14) { tehlike = true; break; }
          if (tehlike) continue;
          y.yolda = true;
        }
        const hiz = y.yolda && tr.siren && od < 55 ? 3.4 : y.v;
        const ad = Math.min(d, hiz * dt);
        y.a = Math.atan2(hx - y.x, hz - y.z); y.x += Math.sin(y.a) * ad; y.z += Math.cos(y.a) * ad;
        if (d < 0.35) { y.gecis = null; y.yolda = false; }
        continue;
      }
      y.yolda = false;
      y.s += y.v * dt * y.yon;
      const k = this.yol.kenar[y.e];
      const p = this.nokta(y.e, y.s, y.taraf);
      y.x = p[0]; y.z = p[1]; y.a = y.yon > 0 ? p[2] : p[2] + Math.PI;
      if (this.rast() < dt * 0.012) y.bekle = 2 + this.rast() * 7;
      if (y.s <= 3 || y.s >= k.boy - 3) {
        const dg = y.yon > 0 ? k.b : k.a, sec = this.yol.komsu[dg].filter((q) => q.i !== k.i && q.sinif > 0);
        if (!sec.length) { y.yon *= -1; y.s = sinirla(y.s, 3.1, k.boy - 3.1); continue; }
        const q = sec[Math.floor(this.rast() * sec.length)];
        y.e = q.i; y.yon = q.a === dg ? 1 : -1; y.s = y.yon > 0 ? Math.min(6, q.boy / 2) : Math.max(q.boy - 6, q.boy / 2);
        y.taraf = this.rast() < 0.5 ? 1 : -1;
        const h = this.nokta(y.e, y.s, y.taraf); y.gecis = [h[0], h[1]];
      }
    }
    tr.yayalar = this.liste;
  }
}
