// Yol ağı: yönlü bağlantılar, şeritler, rota bulma, en yakın yol ve görüş sınaması.
export type Nokta = [number, number];
export interface Kenar { i: number; a: number; b: number; sinif: number; tek: number; gen: number; ad: number; pts: Nokta[]; boy: number; }
export interface Yakin { e: Kenar; d: number; s: number; x: number; z: number; aci: number; }

export const uzak = (ax: number, az: number, bx: number, bz: number) => Math.hypot(ax - bx, az - bz);
export const sinirla = (v: number, a: number, b: number) => (v < a ? a : v > b ? b : v);
export const aciFark = (a: number, b: number) => { let d = (a - b) % (Math.PI * 2); if (d > Math.PI) d -= Math.PI * 2; if (d < -Math.PI) d += Math.PI * 2; return d; };

export class Izgara<T> {
  h: number; m = new Map<number, T[]>();
  constructor(h: number) { this.h = h; }
  an(x: number, z: number) { return (Math.floor(x / this.h) + 2000) * 4096 + Math.floor(z / this.h) + 2000; }
  ekle(x0: number, z0: number, x1: number, z1: number, o: T) {
    for (let x = Math.floor(x0 / this.h); x <= Math.floor(x1 / this.h); x++)
      for (let z = Math.floor(z0 / this.h); z <= Math.floor(z1 / this.h); z++) {
        const k = (x + 2000) * 4096 + z + 2000; let d = this.m.get(k); if (!d) this.m.set(k, d = []); d.push(o);
      }
  }
  al(x: number, z: number): T[] { return this.m.get(this.an(x, z)) || []; }
  cevre(x: number, z: number, r: number): Set<T> {
    const s = new Set<T>();
    for (let i = Math.floor((x - r) / this.h); i <= Math.floor((x + r) / this.h); i++)
      for (let j = Math.floor((z - r) / this.h); j <= Math.floor((z + r) / this.h); j++)
        for (const o of this.m.get((i + 2000) * 4096 + j + 2000) || []) s.add(o);
    return s;
  }
}

export class Yol {
  dugum: Nokta[]; kenar: Kenar[]; adlar: string[];
  cikis: number[][]; // düğümden çıkan bağlantılar (bağlantı = kenar*2 + ters)
  komsu: Kenar[][];
  ag = new Izgara<[Kenar, number]>(48);
  duvar = new Izgara<number[]>(24);
  veri: any;
  constructor(veri: any) {
    this.veri = veri; this.dugum = veri.N; this.adlar = veri.adlar;
    this.cikis = this.dugum.map(() => []); this.komsu = this.dugum.map(() => []);
    this.kenar = veri.E.map((v: any[], i: number) => {
      const [a, b, sinif, tek, gen, ad, p] = v, pts: Nokta[] = [];
      for (let j = 0; j < p.length; j += 2) pts.push([p[j], p[j + 1]]);
      let boy = 0;
      for (let j = 1; j < pts.length; j++) {
        const q = pts[j - 1], r = pts[j]; boy += uzak(q[0], q[1], r[0], r[1]);
      }
      const k: Kenar = { i, a, b, sinif, tek, gen, ad, pts, boy };
      for (let j = 1; j < pts.length; j++) {
        const q = pts[j - 1], r = pts[j];
        this.ag.ekle(Math.min(q[0], r[0]) - 16, Math.min(q[1], r[1]) - 16, Math.max(q[0], r[0]) + 16, Math.max(q[1], r[1]) + 16, [k, j]);
      }
      this.cikis[a].push(i * 2); if (!tek) this.cikis[b].push(i * 2 + 1);
      this.komsu[a].push(k); this.komsu[b].push(k);
      return k;
    });
    for (const b of veri.binalar) this.duvarEkle(b.p);
    for (const u of veri.uretilen) this.duvarEkle(kutuKose(u));
  }
  duvarEkle(p: number[]) {
    for (let i = 0; i < p.length; i += 2) {
      const j = (i + 2) % p.length, s = [p[i], p[i + 1], p[j], p[j + 1]];
      this.duvar.ekle(Math.min(s[0], s[2]) - 1, Math.min(s[1], s[3]) - 1, Math.max(s[0], s[2]) + 1, Math.max(s[1], s[3]) + 1, s);
    }
  }
  kenarOf(l: number) { return this.kenar[l >> 1]; }
  bas(l: number) { const k = this.kenar[l >> 1]; return l & 1 ? k.b : k.a; }
  son(l: number) { const k = this.kenar[l >> 1]; return l & 1 ? k.a : k.b; }
  noktalar(l: number): Nokta[] { const p = this.kenar[l >> 1].pts; return l & 1 ? [...p].reverse() : p; }
  seritSayisi(l: number) { const k = this.kenarOf(l); return k.tek ? (k.gen >= 7.5 ? 2 : 1) : (k.gen >= 12.5 ? 2 : 1); }
  /** Orta çizgiden sağa doğru şerit merkezi (m). 0 = soldaki şerit. */
  seritYeri(l: number, serit: number) {
    const k = this.kenarOf(l), n = this.seritSayisi(l);
    if (k.tek) return n === 2 ? (serit ? 1 : -1) * k.gen / 4 : 0;
    return n === 2 ? k.gen * (serit ? 3 / 8 : 1 / 8) : k.gen / 4;
  }
  /** Şerit çizgisi: sağa kaydırılmış ve kavşak ağızlarından kırpılmış. */
  seritHatti(l: number, serit: number): Nokta[] {
    const p = this.noktalar(l), yan = this.seritYeri(l, serit), c: Nokta[] = [];
    for (let i = 0; i < p.length; i++) {
      const a = p[Math.max(0, i - 1)], b = p[Math.min(p.length - 1, i + 1)];
      const L = uzak(a[0], a[1], b[0], b[1]) || 1, dx = (b[0] - a[0]) / L, dz = (b[1] - a[1]) / L;
      c.push([p[i][0] - dz * yan, p[i][1] + dx * yan]);
    }
    const r = Math.min(this.kenarOf(l).boy * 0.35, 6.5);
    return kirp(c, r, r);
  }
  bagAci(l: number, sonda = false) {
    const p = this.noktalar(l), a = sonda ? p[p.length - 2] : p[0], b = sonda ? p[p.length - 1] : p[1];
    return Math.atan2(b[0] - a[0], b[1] - a[1]);
  }
  /** Bağlantının ardından gidilebilecekler; U dönüşü yalnız çıkmazda. */
  devam(l: number): number[] {
    const n = this.son(l), h = this.cikis[n].filter((m) => m >> 1 !== l >> 1);
    return h.length ? h : this.cikis[n];
  }
  enYakin(x: number, z: number, suz?: (k: Kenar) => boolean): Yakin | null {
    let en: Yakin | null = null;
    const bak = (liste: Iterable<[Kenar, number]>) => {
      for (const [k, j] of liste) {
        if (suz && !suz(k)) continue;
        const a = k.pts[j - 1], b = k.pts[j], dx = b[0] - a[0], dz = b[1] - a[1], L2 = dx * dx + dz * dz || 1;
        const t = sinirla(((x - a[0]) * dx + (z - a[1]) * dz) / L2, 0, 1), px = a[0] + dx * t, pz = a[1] + dz * t, d = uzak(x, z, px, pz);
        if (!en || d < en.d) {
          let s = 0; for (let i = 1; i < j; i++) s += uzak(k.pts[i - 1][0], k.pts[i - 1][1], k.pts[i][0], k.pts[i][1]);
          en = { e: k, d, s: s + Math.sqrt(L2) * t, x: px, z: pz, aci: Math.atan2(dx, dz) };
        }
      }
    };
    bak(this.ag.al(x, z));
    if (!en) bak(this.ag.cevre(x, z, 150));
    return en;
  }
  /** A*: verilen bağlantıdan hedef düğüme bağlantı dizisi (ilk eleman başlangıç bağlantısı). */
  rota(basL: number, hedefD: number): number[] | null {
    const h = this.dugum[hedefD], acik: [number, number][] = [[0, basL]], g = new Map<number, number>([[basL, 0]]), once = new Map<number, number>();
    const it = () => { const s = acik.pop()!; if (acik.length) { let i = 0; acik[0] = s; for (;;) { let c = i * 2 + 1; if (c >= acik.length) break; if (c + 1 < acik.length && acik[c + 1][0] < acik[c][0]) c++; if (acik[c][0] >= acik[i][0]) break; [acik[c], acik[i]] = [acik[i], acik[c]]; i = c; } } };
    const koy = (o: [number, number]) => { acik.push(o); for (let i = acik.length - 1; i > 0;) { const u = (i - 1) >> 1; if (acik[u][0] <= acik[i][0]) break; [acik[u], acik[i]] = [acik[i], acik[u]]; i = u; } };
    while (acik.length) {
      const l = acik[0][1]; it();
      if (this.son(l) === hedefD) { const c = [l]; while (once.has(c[0])) c.unshift(once.get(c[0])!); return c; }
      for (const m of this.devam(l)) {
        const k = this.kenarOf(m), donus = Math.abs(aciFark(this.bagAci(m), this.bagAci(l, true)));
        const yeni = g.get(l)! + k.boy * [0.85, 0.85, 0.95, 1.05, 1.25, 1.6][k.sinif] + donus * 6;
        if (yeni < (g.get(m) ?? 1e18)) { g.set(m, yeni); once.set(m, l); const p = this.dugum[this.son(m)]; koy([yeni + uzak(p[0], p[1], h[0], h[1]) * 0.85, m]); }
      }
    }
    return null;
  }
  enYakinDugum(x: number, z: number) {
    let en = 0, m = 1e18;
    for (let i = 0; i < this.dugum.length; i++) { const d = (this.dugum[i][0] - x) ** 2 + (this.dugum[i][1] - z) ** 2; if (d < m) { m = d; en = i; } }
    return en;
  }
  /** İki nokta arasında bina duvarı yoksa true. */
  gorur(ax: number, az: number, bx: number, bz: number): boolean {
    const L = uzak(ax, az, bx, bz), n = Math.ceil(L / 18) || 1, bakildi = new Set<number[]>();
    for (let i = 0; i <= n; i++) {
      for (const s of this.duvar.al(ax + (bx - ax) * i / n, az + (bz - az) * i / n)) {
        if (bakildi.has(s)) continue; bakildi.add(s);
        if (kesisir(ax, az, bx, bz, s[0], s[1], s[2], s[3])) return false;
      }
    }
    return true;
  }
}

export function kesisir(ax: number, ay: number, bx: number, by: number, cx: number, cy: number, dx: number, dy: number) {
  const o = (px: number, py: number, qx: number, qy: number, rx: number, ry: number) => (qx - px) * (ry - py) - (qy - py) * (rx - px);
  return o(ax, ay, bx, by, cx, cy) * o(ax, ay, bx, by, dx, dy) < 0 && o(cx, cy, dx, dy, ax, ay) * o(cx, cy, dx, dy, bx, by) < 0;
}
export function kutuKose(u: number[]): number[] {
  const [x, z, w, d, a] = u, c = Math.cos(a), s = Math.sin(a);
  return [[-w / 2, -d / 2], [w / 2, -d / 2], [w / 2, d / 2], [-w / 2, d / 2]].flatMap(([lx, lz]) => [x + lx * c - lz * s, z + lx * s + lz * c]);
}
export function kirp(p: Nokta[], bas: number, son: number): Nokta[] {
  const cum = [0]; for (let i = 1; i < p.length; i++) cum.push(cum[i - 1] + uzak(p[i - 1][0], p[i - 1][1], p[i][0], p[i][1]));
  const T = cum[cum.length - 1], a = Math.min(bas, T * 0.45), b = Math.max(T - son, T * 0.55);
  const at = (s: number): Nokta => { let i = 1; while (i < p.length - 1 && cum[i] < s) i++; const t = (s - cum[i - 1]) / (cum[i] - cum[i - 1] || 1); return [p[i - 1][0] + (p[i][0] - p[i - 1][0]) * t, p[i - 1][1] + (p[i][1] - p[i - 1][1]) * t]; };
  const c: Nokta[] = [at(a)];
  for (let i = 1; i < p.length - 1; i++) if (cum[i] > a + 0.3 && cum[i] < b - 0.3) c.push(p[i]);
  c.push(at(b));
  return c;
}
