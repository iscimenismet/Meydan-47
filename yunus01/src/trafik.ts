// Trafik: şerit takibi, ışıklar, kavşak sırası, sirene yol verme, şüpheli ve ambulans davranışı.
import { AYAR } from './ayar.ts';
import { Yol, type Nokta, Izgara, uzak, sinirla, aciFark } from './yol.ts';

export const TURLER: Record<string, { en: number; boy: number; ivme: number; fren: number; hiz: number; agirlik: number }> = {
  otomobil: { en: 1.8, boy: 4.3, ivme: 2.6, fren: 4.5, hiz: 1, agirlik: 40 },
  taksi: { en: 1.8, boy: 4.4, ivme: 2.8, fren: 4.6, hiz: 1.08, agirlik: 14 },
  minibus: { en: 2.05, boy: 5.9, ivme: 1.9, fren: 3.8, hiz: 0.92, agirlik: 9 },
  otobus: { en: 2.5, boy: 10.5, ivme: 1.3, fren: 3, hiz: 0.85, agirlik: 4 },
  panelvan: { en: 2, boy: 5.2, ivme: 2.1, fren: 4, hiz: 0.95, agirlik: 9 },
  kurye: { en: 0.75, boy: 1.9, ivme: 3.4, fren: 5, hiz: 1.1, agirlik: 9 },
  scooter: { en: 0.75, boy: 1.8, ivme: 3.2, fren: 5, hiz: 1, agirlik: 8 },
  ambulans: { en: 2.1, boy: 5.6, ivme: 2.4, fren: 4.5, hiz: 1.15, agirlik: 0 },
  polis: { en: 1.85, boy: 4.5, ivme: 3, fren: 4.8, hiz: 1.2, agirlik: 0 },
  trafik: { en: 1.85, boy: 4.5, ivme: 3, fren: 4.8, hiz: 1.2, agirlik: 0 },
  cekici: { en: 2.2, boy: 6, ivme: 1.8, fren: 3.8, hiz: 1, agirlik: 0 },
  zirhli: { en: 2.45, boy: 5.6, ivme: 2, fren: 4, hiz: 1, agirlik: 0 },
  yunus: { en: 0.8, boy: 2.2, ivme: 4, fren: 6, hiz: 1.3, agirlik: 0 },
};
const SINIF_HIZ = [14.5, 13.5, 11.5, 10, 8, 5];
const RENKLER = [0xd9d9dc, 0x2b2f36, 0x8a8f96, 0xb8312f, 0x2f5da8, 0xe8e6e0, 0x3d6b4f, 0x74736e];

export interface Parca { l: number; s0: number; s1: number; son: number; vmax: number; hat: boolean; }
export interface Arac {
  id: number; tur: string; renk: number; ozel: any;
  x: number; z: number; a: number; v: number; en: number; boy: number;
  pts: Nokta[]; cum: number[]; parcalar: Parca[]; s: number; serit: number; rota: number[];
  yan: number; yanHedef: number; yanTaban: number; ver: number; tepki: number; verT: number; bekle: number; sikisma: number; durakT: number; sonrakiDurak: number;
  mod: 'normal' | 'bekleyen' | 'kacan' | 'teslim' | 'duracak' | 'ambulans' | 'bos';
  hizAzami: number; fren: boolean; sinyal: number; gecmis: number[]; kilit: number[]; sofor: number; isik: boolean; parkT: number; plT: number; kilitT: number;
}

export class Trafik {
  yol: Yol; araclar: Arac[] = []; park: Arac[] = []; parkIz = new Izgara<Arac>(24);
  iz = new Izgara<Arac>(12);
  kilitler = new Map<number, Map<number, number>>(); // düğüm -> araç -> yaklaşma açısı
  /** Yol kesme noktaları: ekip araçları dışındakiler önünde durur. */
  engeller: { x: number; z: number; r: number }[] = [];
  isikKume = new Map<number, { x: number; z: number; aci: number; faz: number }>();
  t = 0; sayac = 1; rast: () => number;
  siren = false; oyuncu = { x: 0, z: 0, a: 0, v: 0, ex: 1e9 }; bakis = 0;
  yayalar: { x: number; z: number; yolda: boolean }[] = [];
  olay: (a: Arac, ne: string) => void = () => {};

  constructor(yol: Yol, rast: () => number) {
    this.yol = yol; this.rast = rast;
    this.isiklariKur(); this.parkKur();
  }
  isiklariKur() {
    const y = this.yol, kumeler: { x: number; z: number; aci: number; faz: number }[] = [];
    const aday: number[] = [];
    for (const [x, z] of y.veri.isik) { const d = y.enYakinDugum(x, z); if (uzak(x, z, y.dugum[d][0], y.dugum[d][1]) < 30) aday.push(d); }
    y.dugum.forEach((_, i) => { if (y.komsu[i].length >= 4 && y.komsu[i].filter((k) => k.sinif <= 2 && k.boy > 8).length >= 4) aday.push(i); });
    for (const d of aday) {
      const [x, z] = y.dugum[d];
      let k = kumeler.find((c) => uzak(c.x, c.z, x, z) < 34);
      if (!k) { const e = y.komsu[d][0]; k = { x, z, aci: y.bagAci(e.i * 2), faz: this.rast() * 36 }; kumeler.push(k); }
      y.dugum.forEach((p, i) => { if (uzak(p[0], p[1], x, z) < 16 && y.komsu[i].length >= 3) this.isikKume.set(i, k!); });
    }
  }
  /** 0 yeşil, 1 sarı, 2 kırmızı */
  lamba(dugum: number, aci: number): number {
    const k = this.isikKume.get(dugum); if (!k) return 0;
    const g = Math.abs(Math.cos(aci - k.aci)) > 0.707 ? 0 : 1, f = (this.t + k.faz + (g ? 18 : 0)) % 36;
    return f < 14 ? 0 : f < 17 ? 1 : 2;
  }
  parkKur() {
    const y = this.yol;
    for (const k of y.kenar) {
      if (k.sinif !== 4 || k.boy < 30) continue;
      const hat = k.pts;
      let s = 0;
      for (let i = 1; i < hat.length; i++) {
        const a = hat[i - 1], b = hat[i], L = uzak(a[0], a[1], b[0], b[1]), dx = (b[0] - a[0]) / L, dz = (b[1] - a[1]) / L;
        for (let t = 4; t < L - 4; t += 11) {
          if (s + t < 13 || s + t > k.boy - 13 || this.rast() > 0.3) continue;
          const yan = k.gen / 2 + 0.25, x = a[0] + dx * t - dz * yan, z = a[1] + dz * t + dx * yan;
          const c = y.enYakin(x, z, (o) => o !== k);
          if (c && c.d < c.e.gen / 2 + 1.4) continue;
          const ar = this.bosArac(this.rast() < 0.15 ? 'scooter' : this.rast() < 0.2 ? 'panelvan' : 'otomobil');
          ar.x = x; ar.z = z; ar.a = Math.atan2(dx, dz); ar.mod = 'bos';
          this.park.push(ar); this.parkIz.ekle(x - 4, z - 4, x + 4, z + 4, ar);
        }
        s += L;
      }
    }
  }
  bosArac(tur: string, renk?: number): Arac {
    const T = TURLER[tur];
    return {
      id: this.sayac++, tur, renk: renk ?? (tur === 'taksi' ? 0xf2c016 : tur === 'minibus' ? 0xe9e9e4 : tur === 'otobus' ? 0x2a78b5 : tur === 'ambulans' ? 0xf4f4f4 : RENKLER[Math.floor(this.rast() * RENKLER.length)]), ozel: {},
      x: 0, z: 0, a: 0, v: 0, en: T.en, boy: T.boy, pts: [], cum: [], parcalar: [], s: 0, serit: 0, rota: [], yan: 0, yanHedef: 0, yanTaban: 0, ver: 0, tepki: 0, verT: 0, bekle: 0, sikisma: 0,
      durakT: 0, sonrakiDurak: 20 + this.rast() * 60, mod: 'normal', hizAzami: 0, fren: false, sinyal: 0, gecmis: [], kilit: [], parkT: 0, plT: 0, kilitT: 0, sofor: 0.85 + this.rast() * 0.3, isik: false,
    };
  }
  turSec() {
    let t = this.rast() * Object.values(TURLER).reduce((s, v) => s + v.agirlik, 0);
    for (const [ad, v] of Object.entries(TURLER)) if ((t -= v.agirlik) < 0) return ad;
    return 'otomobil';
  }
  /** Aracı bir bağlantının üzerine yerleştirir. */
  yerlestir(a: Arac, l: number, oran = 0.3, serit?: number) {
    a.serit = serit ?? (this.yol.seritSayisi(l) > 1 ? (this.rast() < 0.5 ? 0 : 1) : 0);
    const hat = this.yol.seritHatti(l, a.serit);
    a.pts = [hat[0]]; a.cum = [0];
    for (let i = 1; i < hat.length; i++) this.noktaEkle(a, hat[i]);
    a.parcalar = [{ l, s0: 0, s1: a.cum[a.cum.length - 1], son: this.yol.son(l), vmax: SINIF_HIZ[this.yol.kenarOf(l).sinif], hat: true }];
    a.s = a.parcalar[0].s1 * oran; a.yan = a.yanHedef = a.yanTaban = 0; a.v = 0; a.kilit = []; a.a = this.konum(a, a.s)[2];
    this.konumla(a);
  }
  noktaEkle(a: Arac, p: Nokta) {
    const q = a.pts[a.pts.length - 1], d = uzak(q[0], q[1], p[0], p[1]);
    if (d < 0.05) return;
    a.pts.push(p); a.cum.push(a.cum[a.cum.length - 1] + d);
  }
  konum(a: Arac, s: number): [number, number, number] {
    const c = a.cum, n = c.length;
    let lo = 1, hi = n - 1;
    while (lo < hi) { const m = (lo + hi) >> 1; if (c[m] < s) lo = m + 1; else hi = m; }
    const p = a.pts[lo - 1], q = a.pts[lo], t = sinirla((s - c[lo - 1]) / (c[lo] - c[lo - 1] || 1), 0, 1);
    return [p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t, Math.atan2(q[0] - p[0], q[1] - p[1])];
  }
  konumla(a: Arac) {
    const [x, z, h] = this.konum(a, a.s), y = a.yan + a.yanTaban;
    a.x = x - Math.cos(h) * y; a.z = z + Math.sin(h) * y;
    a.a += aciFark(h, a.a) * (a.v < 0.1 && a.s > 0 && Math.abs(aciFark(h, a.a)) < 0.01 ? 1 : 0.35);
  }
  simdiki(a: Arac): Parca { for (const p of a.parcalar) if (a.s <= p.s1) return p; return a.parcalar[a.parcalar.length - 1]; }

  /** Rotaya bir sonraki bağlantıyı kavşak eğrisiyle ekler. */
  uzat(a: Arac): boolean {
    const son = a.parcalar[a.parcalar.length - 1], y = this.yol;
    let l = a.rota.length ? a.rota.shift()! : -1;
    if (l < 0 || y.bas(l) !== son.son) {
      if (a.mod === 'ambulans') return false;
      l = a.mod === 'kacan' ? this.kacisSec(a, son.l) : a.mod === 'bekleyen' ? this.yakinSec(a, son.l) : this.rastSec(son.l);
    }
    if (l === undefined || l < 0) return false;
    const n = y.seritSayisi(l), serit = n > 1 ? a.serit : 0, hat = y.seritHatti(l, serit);
    const p0 = a.pts[a.pts.length - 1], o = a.pts[a.pts.length - 2] || p0, p2 = hat[0], q = hat[1];
    const d0 = [p0[0] - o[0], p0[1] - o[1]], d1 = [q[0] - p2[0], q[1] - p2[1]], L0 = Math.hypot(d0[0], d0[1]) || 1, L1 = Math.hypot(d1[0], d1[1]) || 1;
    const ux = d0[0] / L0, uz = d0[1] / L0, vx = d1[0] / L1, vz = d1[1] / L1, det = ux * vz - uz * vx, mes = uzak(p0[0], p0[1], p2[0], p2[1]);
    let c: Nokta = [(p0[0] + p2[0]) / 2, (p0[1] + p2[1]) / 2];
    if (Math.abs(det) > 0.2) { const t = ((p2[0] - p0[0]) * vz - (p2[1] - p0[1]) * vx) / det; if (t > 0 && t < mes * 1.5) c = [p0[0] + ux * t, p0[1] + uz * t]; }
    else if (ux * vx + uz * vz < -0.8) c = [p0[0] + ux * 6, p0[1] + uz * 6];
    const s0 = a.cum[a.cum.length - 1], donus = aciFark(Math.atan2(vx, vz), Math.atan2(ux, uz));
    for (let i = 1; i <= 8; i++) { const t = i / 8, m = 1 - t; this.noktaEkle(a, [m * m * p0[0] + 2 * m * t * c[0] + t * t * p2[0], m * m * p0[1] + 2 * m * t * c[1] + t * t * p2[1]]); }
    const s1 = a.cum[a.cum.length - 1], vd = Math.abs(donus) > 2.2 ? 2.5 : Math.abs(donus) > 1 ? (a.en < 1 ? 6.5 : 4.8) : Math.abs(donus) > 0.45 ? 8 : 20;
    a.parcalar.push({ l, s0, s1, son: y.son(l), vmax: vd, hat: false });
    for (let i = 1; i < hat.length; i++) this.noktaEkle(a, hat[i]);
    a.parcalar.push({ l, s0: s1, s1: a.cum[a.cum.length - 1], son: y.son(l), vmax: SINIF_HIZ[y.kenarOf(l).sinif], hat: true });
    a.serit = serit;
    return true;
  }
  rastSec(l: number) {
    const c = this.yol.devam(l);
    const w = c.map((m) => [6, 6, 5, 3, 1.2, 0.3][this.yol.kenarOf(m).sinif]);
    let t = this.rast() * w.reduce((s, v) => s + v, 0);
    for (let i = 0; i < c.length; i++) if ((t -= w[i]) < 0) return c[i];
    return c[0];
  }
  yakinSec(a: Arac, l: number) {
    const y = this.yol, m = a.ozel.merkez, c = y.devam(l);
    let en = c[0], p = -1e9;
    for (const k of c) { const n = y.dugum[y.son(k)]; const s = -uzak(n[0], n[1], m[0], m[1]) + this.rast() * 90 - (y.devam(k).length < 2 ? 80 : 0); if (s > p) { p = s; en = k; } }
    return en;
  }
  /** Kaçan sürücünün kavşak kararı. */
  kacisSec(a: Arac, l: number) {
    const y = this.yol, o = this.oyuncu, c = y.devam(l), bas = y.dugum[y.son(l)];
    const goruyor = uzak(o.x, o.z, a.x, a.z) < 70 && y.gorur(a.x, a.z, o.x, o.z);
    let en = c[0], puan = -1e9;
    for (const m of c) {
      const k = y.kenarOf(m), n = y.dugum[y.son(m)];
      let p = sinirla((uzak(n[0], n[1], o.x, o.z) - uzak(bas[0], bas[1], o.x, o.z)) / 30, -2, 2);
      p += a.en < 1 ? [0, 0.3, 0.8, 1, 1, -0.4][k.sinif] : [1, 1.2, 1, 0.4, -0.3, -1.5][k.sinif];
      p -= a.gecmis.filter((g) => g === y.son(m)).length * 1.8;
      if (y.devam(m).length < 2 || y.devam(m).every((x) => x >> 1 === m >> 1)) p -= 5;
      const al = this.yol.veri.alan; if (n[0] < al[0] + 120 || n[0] > al[2] - 120 || n[1] < al[1] + 120 || n[1] > al[3] - 120) p -= 6;
      let kuyruk = 0; for (const x of this.araclar) if (x !== a && x.v < 2 && x.parcalar.length && this.simdiki(x).l === m) kuyruk++;
      p -= kuyruk * 0.5;
      if (goruyor && Math.abs(aciFark(Math.atan2(o.x - bas[0], o.z - bas[1]), y.bagAci(m))) < 0.6) p -= 2.5;
      const don = Math.abs(aciFark(y.bagAci(m), y.bagAci(l, true)));
      p -= don > 2.4 ? 4 : 0;
      p += this.rast() * (a.ozel.panik ?? 0.9);
      if (p > puan) { puan = p; en = m; }
    }
    a.gecmis.push(y.son(l)); if (a.gecmis.length > 8) a.gecmis.shift();
    return en;
  }

  uretilebilir(x: number, z: number, ilk: boolean) {
    const o = this.oyuncu, d = uzak(x, z, o.x, o.z);
    if (ilk) return d > 16;
    if (d > 170) return true;
    return d > 75 && Math.abs(aciFark(Math.atan2(x - o.x, z - o.z), this.bakis)) > 1.3;
  }
  doldur(hedef: number, ilk = false) {
    const o = this.oyuncu;
    let n = 0;
    for (let i = this.araclar.length - 1; i >= 0; i--) {
      const a = this.araclar[i];
      if (a.mod !== 'normal') continue;
      const d = uzak(a.x, a.z, o.x, o.z);
      if ((d > 320 || (a.sikisma > 16 && this.uretilebilir(a.x, a.z, false)))) this.sil(a); else n++;
    }
    if (n >= hedef) return;
    const kenarlar = [...this.yol.ag.cevre(o.x, o.z, 230)].map((v) => v[0]).filter((k) => k.boy > 14 && k.sinif < 5);
    if (!kenarlar.length) return;
    // ana yollar daha kalabalık
    const agir = kenarlar.map((k) => k.boy * [3, 3, 2.5, 1.6, 0.5, 0][k.sinif]), top = agir.reduce((s, v) => s + v, 0);
    for (let deneme = 0; deneme < (ilk ? 400 : 12) && n < hedef; deneme++) {
      let t = this.rast() * top, i = 0; while ((t -= agir[i]) > 0 && i < kenarlar.length - 1) i++;
      const k = kenarlar[i], l = k.i * 2 + (!k.tek && this.rast() < 0.5 ? 1 : 0);
      const a = this.bosArac(this.turSec());
      this.yerlestir(a, l, 0.15 + this.rast() * 0.7);
      if (!this.uretilebilir(a.x, a.z, ilk) || this.araclar.some((b) => uzak(a.x, a.z, b.x, b.z) < (a.boy + b.boy) / 2 + 4)) continue;
      a.v = 4; this.araclar.push(a); n++;
    }
  }
  sil(a: Arac) { this.kilitBirak(a, true); const i = this.araclar.indexOf(a); if (i >= 0) this.araclar.splice(i, 1); }
  kilitBirak(a: Arac, hepsi = false) {
    for (let i = a.kilit.length - 1; i >= 0; i--) {
      const d = a.kilit[i], p = this.yol.dugum[d];
      if (hepsi || uzak(a.x, a.z, p[0], p[1]) > 9 + a.boy / 2) {
        const par = this.simdiki(a);
        if (!hepsi && par.son === d) continue;
        this.kilitler.get(d)?.delete(a.id); a.kilit.splice(i, 1);
      }
    }
  }
  /** Yol üzerinde ilerideki ilk engele olan boşluk (m). */
  bosluk(a: Arac, bakMesafe: number, yanEk = 0): { m: number; kim: Arac | null; oyuncu?: boolean } {
    const o = this.oyuncu;
    for (let d = a.boy / 2 + 0.3; d < bakMesafe + a.boy / 2; d += 1.4) {
      const [px, pz, h] = this.konum(a, a.s + d), y = a.yan + a.yanTaban + yanEk, x = px - Math.cos(h) * y, z = pz + Math.sin(h) * y;
      const m = d - a.boy / 2;
      for (const b of this.iz.al(x, z)) {
        if (b === a) continue;
        const dx = x - b.x, dz = z - b.z; if (Math.abs(dx) > 8 || Math.abs(dz) > 8) continue;
        const s = Math.sin(b.a), c = Math.cos(b.a);
        if (Math.abs(dx * s + dz * c) < b.boy / 2 + 0.3 && Math.abs(-dx * c + dz * s) < b.en / 2 + a.en / 2 + 0.15) return { m, kim: b };
      }
      if (Math.abs(x - o.x) < a.en / 2 + 0.75 && Math.abs(z - o.z) < a.en / 2 + 0.75) return { m, kim: null, oyuncu: true };
      if (Math.abs(x - o.ex) < a.en / 2 + 0.6) return { m, kim: null };
      if (!a.ozel.destek) for (const e of this.engeller) if (Math.abs(x - e.x) < e.r && Math.abs(z - e.z) < e.r) return { m, kim: null };
      for (const p of this.yayalar) if (p.yolda && Math.abs(x - p.x) < a.en / 2 + 0.6 && Math.abs(z - p.z) < a.en / 2 + 0.6) return { m, kim: null };
    }
    return { m: 999, kim: null };
  }

  adim(dt: number) {
    this.t += dt;
    this.iz.m.clear();
    for (const a of this.araclar) this.iz.ekle(a.x - a.boy / 2 - 1.5, a.z - a.boy / 2 - 1.5, a.x + a.boy / 2 + 1.5, a.z + a.boy / 2 + 1.5, a);
    for (const a of this.park) if (Math.abs(a.x - this.oyuncu.x) < 260 && Math.abs(a.z - this.oyuncu.z) < 260) this.iz.ekle(a.x - 3, a.z - 3, a.x + 3, a.z + 3, a);
    const ambulans = this.araclar.find((a) => a.mod === 'ambulans');
    for (const a of this.araclar) this.aracAdim(a, dt, ambulans);
  }

  aracAdim(a: Arac, dt: number, ambulans?: Arac) {
    if (a.mod === 'bos') { a.v = 0; return; }
    const T = TURLER[a.tur], y = this.yol, o = this.oyuncu;
    while (a.cum[a.cum.length - 1] - a.s < 45) if (!this.uzat(a)) break;
    // geçilen parçaları at
    if (a.parcalar.length > 2 && a.parcalar[1].s1 < a.s - 12) {
      a.parcalar.shift();
      let n = 0; while (n < a.cum.length - 2 && a.cum[n + 1] < a.s - 14) n++;
      if (n) { a.pts.splice(0, n); a.cum.splice(0, n); }
    }
    const par = this.simdiki(a), kacan = a.mod === 'kacan', amb = a.mod === 'ambulans';
    let hedef = kacan ? a.hizAzami : a.mod === 'bekleyen' ? 6 : Math.min(20, par.vmax) * T.hiz * a.sofor;
    if (amb) hedef = Math.min(a.hizAzami, 15);
    if (kacan && !par.hat) hedef = Math.min(hedef, par.vmax * 1.25);
    else if (amb && !par.hat) hedef = Math.min(hedef, par.vmax);
    // ilerideki dönüş için yavaşla
    for (const p of a.parcalar) if (!p.hat && p.s0 > a.s && p.s0 - a.s < 30) hedef = Math.min(hedef, Math.sqrt((p.vmax * (kacan ? 1.25 : 1)) ** 2 + 2 * T.fren * Math.max(0, p.s0 - a.s - 1)));

    // sirene yol verme
    const oncul = amb ? false : this.yolVerSinama(a, dt, ambulans);
    let durus = 999; // zorunlu durma mesafesi
    const kavsagaKalan = par.hat ? par.s1 - a.s - a.boy / 2 : 999;
    // ambulansın önünde olup yeterince açılamayan araç durmaz, yol açılana kadar ilerler
    const ambIleri = ambulans && a !== ambulans ? (a.x - ambulans.x) * Math.sin(ambulans.a) + (a.z - ambulans.z) * Math.cos(ambulans.a) : -1;
    const tikar = !!oncul && ambIleri > 0 && ambIleri < 45 && Math.abs(a.yanHedef) < 1.9 && uzak(a.x, a.z, ambulans!.x, ambulans!.z) < 45;
    if (tikar) hedef = Math.min(hedef, 9);
    else if (oncul) {
      hedef = Math.min(hedef, a.ver === 2 ? 1.2 : 2.6);
      if (Math.abs(a.yan - a.yanHedef) < 0.2 && Math.abs(o.x - a.x) + Math.abs(o.z - a.z) < 32) hedef = 0;
    }
    // ışık ve kavşak sırası
    const ambArkada = this.siren && ambIleri > 0 && ambIleri < 45 && Math.cos(a.a - ambulans!.a) > 0.7 && uzak(a.x, a.z, ambulans!.x, ambulans!.z) < 45;
    const amIsik = ambArkada || a.ozel.ihlal === 'isik' || (amb && (a.ozel.acil || (this.siren && uzak(o.x, o.z, a.x, a.z) < 60)));
    let isikta = false;
    if (!kacan && !amIsik && par.hat && kavsagaKalan < 28 && kavsagaKalan > -1) {
      const d = par.son, dg = y.komsu[d].length;
      const aci = a.a;
      const l = this.lamba(d, aci);
      const kume = this.isikKume.get(d);
      // ışıklı kavşağın iç bağlantısındaki araç zaten geçmiştir, kavşağı boşaltır
      const ic = !!kume && this.isikKume.get(y.bas(par.l)) === kume && y.kenarOf(par.l).boy < 45;
      if (kume && !ic) {
        if (l === 2 || (l === 1 && kavsagaKalan > a.v * 1.2)) { durus = Math.min(durus, kavsagaKalan); isikta = true; }
      }
      if (!isikta && !ic && dg >= 3 && kavsagaKalan < 12 && !a.kilit.includes(d)) {
        let k = this.kilitler.get(d); if (!k) this.kilitler.set(d, k = new Map());
        let bos = true;
        for (const [, ac] of k) if (kume ? Math.abs(Math.sin(ac - aci)) > 0.5 : Math.abs(aciFark(ac, aci)) > 0.6) bos = false;
        // çıkış doluysa kavşağa girme
        if (bos) for (const b of this.iz.cevre(y.dugum[d][0], y.dugum[d][1], 14)) if (b !== a && b.mod !== 'bos' && b.v < 0.4 && Math.abs(aciFark(b.a, this.konum(a, par.s1 + 9)[2])) < 0.5 && uzak(b.x, b.z, ...(this.konum(a, par.s1 + 9).slice(0, 2) as [number, number])) < 6) bos = false;
        // sirenli oyuncu kavşağa yaklaşıyorsa girme
        if (this.siren && o.v > 2 && uzak(o.x, o.z, y.dugum[d][0], y.dugum[d][1]) < 40 && Math.abs(aciFark(o.a, aci)) > 0.8) bos = false;
        if (bos) { k.set(a.id, aci); a.kilit.push(d); } else durus = Math.min(durus, kavsagaKalan);
      }
    }
    if (a.kilit.length) this.kilitBirak(a);

    // duraklar: minibüs, otobüs, taksi, kurye
    if (a.mod === 'normal' && (a.tur === 'minibus' || a.tur === 'otobus' || a.tur === 'taksi' || a.tur === 'kurye')) {
      a.sonrakiDurak -= dt;
      if (a.durakT > 0) { a.durakT -= dt; hedef = 0; a.sinyal = 1; if (a.durakT <= 0) { a.sinyal = 0; a.sonrakiDurak = 45 + this.rast() * 90; } }
      else if (a.sonrakiDurak < 0 && par.hat && par.s1 - a.s > 14 && a.s - par.s0 > 4) a.durakT = 4 + this.rast() * 5;
    }
    if (a.mod === 'teslim' || a.mod === 'duracak') {
      a.bekle += dt;
      a.yanHedef = this.kenarPayi(a, 1);
      hedef = a.bekle < (a.mod === 'duracak' ? 3 : 2) && kavsagaKalan > 4 ? Math.min(hedef, 4.5) : 0;
    }

    const bakis = 7 + a.v * a.v / (2 * T.fren) + a.v * 0.4;
    let bos = this.bosluk(a, bakis);
    // kaçan sürücü aralardan sıyrılır
    if (kacan && bos.m < bakis - 1 && a.en < 2) {
      const pay = y.kenarOf(par.l).gen / 2 - a.en / 2, taban = y.seritYeri(par.l, a.serit);
      for (const d of [-1.7, 1.7, -3, 3]) {
        const yeni = a.yan + a.yanTaban + d;
        if (Math.abs(taban + yeni) > pay + 0.6) continue;
        const b = this.bosluk(a, bakis, d);
        if (b.m > bos.m + 4) { a.yanHedef = a.yan + d; bos = { m: Math.max(bos.m, 3), kim: bos.kim }; break; }
      }
    } else if (kacan && bos.m >= bakis - 1 && Math.abs(a.yanHedef) > 0.1 && this.bosluk(a, bakis, -a.yanHedef).m >= bakis - 1) a.yanHedef = 0;
    // çok sıkışan araç, karşılıklı kilidi çözmek için kesişen araçları sırayla yok sayar
    if (a.sikisma > 9 && bos.kim && Math.abs(aciFark(bos.kim.a, a.a)) > 0.9 && a.id < bos.kim.id) bos = { m: 999, kim: null };
    // duran motorun yanından dolaş
    if (bos.oyuncu && Math.abs(o.v) < 0.5 && !this.siren && a.mod === 'normal') {
      a.plT += dt;
      if (a.plT > 3) for (const d of [-2, 2, -2.8, 2.8]) if (this.bosluk(a, bakis, d).m > bos.m + 3) { a.yanHedef = a.yan + d; a.plT = 0; break; }
      if (Math.abs(a.yanHedef - a.yan) > 0.15 && bos.m > 0.5) hedef = Math.min(hedef, 2);
    } else {
      a.plT = 0;
      if (!a.ver && a.mod === 'normal' && Math.abs(a.yanHedef) > 0.1 && a.v > 1 && this.bosluk(a, bakis, -a.yan).m >= bakis - 1) a.yanHedef = 0;
    }
    // duran araç, içinde olmadığı kavşağın sırasını tutmaz
    a.kilitT = a.v < 0.3 && a.kilit.length ? a.kilitT + dt : 0;
    if (a.kilitT > 6 && par.hat) { this.kilitBirak(a, true); a.kilitT = 0; }
    // yol ağzına taşan park etmiş aracın yanından dikkatle geç
    if (bos.kim && bos.kim.mod === 'bos') {
      a.parkT += dt; if (a.ver) a.yanHedef = 0;
      if (a.parkT > 2) { hedef = Math.min(hedef, 2.5); bos = { m: 999, kim: null }; }
    } else if (a.v > 3) a.parkT = 0;
    // ambulans uzun süre sıkışırsa kaldırım kenarından ağır ağır sıyrılır
    if (amb) { a.bekle = a.v < 0.5 ? a.bekle + dt : 0; if (a.bekle > 12) a.verT = 4; if (a.verT > 0) { a.verT -= dt; if (bos.kim) { hedef = Math.min(hedef, 2.5); bos = { m: 999, kim: null }; } } }
    const engel = Math.min(bos.m - 1.4, durus - 0.3);
    if (engel < 900) hedef = Math.min(hedef, Math.sqrt(Math.max(0, 2 * T.fren * engel)));
    a.fren = hedef < a.v - 0.3 || a.v < 0.2;
    const ivme = kacan ? T.ivme * 1.3 : T.ivme;
    a.v += sinirla(hedef - a.v, -(engel < 2 ? 12 : T.fren * 1.3) * dt, ivme * dt);
    if (a.v < 0.05) a.v = 0;
    const ilerle = Math.min(a.v * dt, Math.max(0, a.cum[a.cum.length - 1] - a.s));
    if (bos.m <= 0.4 && bos.kim) a.v = 0; else a.s += ilerle;
    a.sikisma = a.v < 0.3 && !isikta && !oncul && a.durakT <= 0 && (a.mod === 'normal' || a.mod === 'kacan' || amb) ? a.sikisma + dt : 0;
    // şerit kaydırma
    a.yan += sinirla(a.yanHedef - a.yan, -dt * (kacan ? 3.5 : 1.3) * Math.min(1, a.v / 2 + 0.25), dt * (kacan ? 3.5 : 1.3) * Math.min(1, a.v / 2 + 0.25));
    // dönüş sinyali
    if (a.durakT <= 0) {
      a.sinyal = 0;
      const d = a.parcalar.find((p) => !p.hat && p.s1 > a.s && p.s0 - a.s < 22 && p.vmax < 9);
      if (d) a.sinyal = aciFark(this.konum(a, d.s1 + 1)[2], this.konum(a, d.s0 - 1)[2]) < 0 ? 1 : -1;
      if (a.ver && a.mod === 'normal') a.sinyal = a.yanHedef >= 0 ? 1 : -1;
    }
    this.konumla(a);
  }
  /** Yol kenarına doğru kayılabilecek en büyük ek mesafe. yon: +1 sağ, -1 sol */
  kenarPayi(a: Arac, yon: number) {
    const p = this.simdiki(a), k = this.yol.kenarOf(p.l), taban = this.yol.seritYeri(p.l, a.serit) + a.yanTaban;
    return yon * Math.max(0, k.gen / 2 - a.en / 2 - 0.05 - yon * taban);
  }
  yolVerSinama(a: Arac, dt: number, amb?: Arac): boolean {
    if (a.mod !== 'normal') return false;
    const o = this.oyuncu, dx = a.x - o.x, dz = a.z - o.z, s = Math.sin(o.a), c = Math.cos(o.a);
    const ileri = dx * s + dz * c, yanal = -dx * c + dz * s;
    const menzil = sinirla(AYAR.siren.enAz + Math.max(0, o.v) * 2.2, AYAR.siren.enAz, AYAR.siren.enCok);
    const onde = this.siren && ileri > 1 && ileri < menzil && Math.abs(yanal) < 9 && Math.cos(a.a - o.a) > 0.65;
    let ambOnde = false;
    if (amb && this.siren && a.ver) { const e = a.x - amb.x, f = a.z - amb.z, i = e * Math.sin(amb.a) + f * Math.cos(amb.a); ambOnde = i > -6 && i < 60 && Math.hypot(e, f) < 60; }
    if (onde && a.ver === 0) {
      if (a.tepki <= 0) a.tepki = 0.4 + this.rast() * 1.4;
      a.tepki -= dt;
      if (a.tepki <= 0) {
        if (!this.yol.gorur(o.x, o.z, a.x, a.z)) return false;
        const p = this.simdiki(a), iki = this.yol.seritSayisi(p.l) > 1;
        let yon = iki && a.serit === 0 ? -1 : 1;
        const k = this.yol.kenarOf(p.l); if (yon < 0 && !k.tek) yon = 0; // karşı şeride taşma
        a.yanHedef = yon ? this.kenarPayi(a, yon) : 0;
        a.ver = Math.abs(a.yanHedef) > 0.4 ? 1 : 2;
        this.olay(a, 'yolverdi');
      }
    }
    if (a.ver) {
      if (onde || ambOnde) a.verT = 1.6 + (a.id % 3) * 0.4;
      else { a.verT -= dt; if (a.verT <= 0) { a.ver = 0; a.tepki = 0; a.yanHedef = 0; return false; } }
      return true;
    }
    return false;
  }
}
