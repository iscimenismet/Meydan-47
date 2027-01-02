// Şehir sahnesi: yollar, kaldırımlar, binalar, parklar, ağaçlar, işaretler ve ışık düzeni.
import yerlesim from '../data/v3-yerlesim.json';
import { sahne as paketSahne } from './v3.ts';
import * as THREE from 'three';
import { Kur, yazi } from './geo.ts';
import { Yol, Nokta, uzak, kutuKose } from './yol.ts';
import { tohumlu } from './benzetim.ts';
import { malzemeler, yapraklar, tacGeometrisi, palmiyeGeometrisi, type Malzeme } from './kaplama.ts';
import type { Varlik } from './varlik.ts';

const PARCA = 170;
const CEPHE = [0xf4e6c8, 0xf0ceaa, 0xe4ded0, 0xfbf6ec, 0xd6e8e4, 0xeebda6, 0xd6c3a2, 0xe8ecf4, 0xf7dc90, 0xc99c84];
const SINIRLAR = { asfalt: 7, kaldirim: 3.2, cizgi: 0, cim: 9, su: 12, duz: 0, cati: 4 } as const;
type Kurlar = Record<keyof typeof SINIRLAR, Kur>;
const yeniKurlar = () => Object.fromEntries(Object.entries(SINIRLAR).map(([a, o]) => [a, new Kur(o)])) as Kurlar;

export class Dunya {
  sahne = new THREE.Scene();
  gunes = new THREE.DirectionalLight(0xffe2b8, 3.1);
  gok = new THREE.HemisphereLight(0xbcd6ff, 0xa08868, 0.35);
  mz: Malzeme;
  v: Varlik;
  yaprak = yapraklar();
  geceMi = false;

  bekleyen = new Map<string, { bx: number; bz: number; binalar: [number[], number, boolean, number][] }>();
  kurulu = new Map<string, THREE.Mesh[]>();
  private binaKur!: (p: number[], h: number, gercek: boolean, tohum: number, al: () => { duz: Kur; cati: Kur; cephe: Kur; dukkan: Kur }) => void;
  lambaTopu!: THREE.InstancedMesh; lambaYeri: { d: number; aci: number }[] = [];

  constructor(yol: Yol, v: Varlik) {
    const sc = this.sahne;
    this.v = v; this.mz = malzemeler(v);
    sc.background = v.gok; sc.environment = v.gok;
    sc.environmentIntensity = 0.85; sc.backgroundIntensity = 0.95;
    sc.fog = new THREE.Fog(0xb9c8d8, 120, 470);
    this.gunes.castShadow = true;
    const g = this.gunes.shadow.camera; g.left = g.bottom = -38; g.right = g.top = 38; g.near = 1; g.far = 260;
    this.gunes.shadow.mapSize.set(2048, 2048); this.gunes.shadow.bias = -0.0004; this.gunes.shadow.normalBias = 0.04; this.gunes.shadow.radius = 2.5;
    sc.add(this.gunes, this.gunes.target, this.gok);
    this.kur(yol);
  }
  kur(yol: Yol) {
    const r = tohumlu(1923), veri = yol.veri;
    const bolum = new Map<string, Kurlar>();
    const al = (x: number, z: number) => { const a = Math.floor(x / PARCA) + ',' + Math.floor(z / PARCA); let b = bolum.get(a); if (!b) bolum.set(a, b = yeniKurlar()); return b; };
    const agaclar: [number, number, number, boolean][] = [];

    // zemin
    const [x0, z0, x1, z1] = veri.alan;
    const yer = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0 + 800, z1 - z0 + 800), new THREE.MeshStandardMaterial({ color: 0xb0a48e, roughness: 1, map: (() => { const t = this.v.d.beton.renk.clone(); t.repeat.set((x1 - x0 + 800) / 6, (z1 - z0 + 800) / 6); t.needsUpdate = true; return t; })() }));
    yer.rotation.x = -Math.PI / 2; yer.position.set((x0 + x1) / 2, -0.03, (z0 + z1) / 2); yer.receiveShadow = true; this.sahne.add(yer);

    // kaldırım, asfalt, çizgiler
    const serit = (k: Kur, a: Nokta, b: Nokta, gen: number, y: number, renk: number, kay = 0) => {
      const L = uzak(a[0], a[1], b[0], b[1]) || 1, nx = -(b[1] - a[1]) / L, nz = (b[0] - a[0]) / L, h = gen / 2;
      const p = (q: Nokta, o: number) => [q[0] + nx * (kay + o), y, q[1] + nz * (kay + o)];
      k.dort(p(a, h), p(b, h), p(b, -h), p(a, -h), renk);
    };
    const daire = (k: Kur, x: number, z: number, rr: number, y: number, renk: number) => { for (let i = 0; i < 12; i++) { const a = i / 12 * 6.2832, b = (i + 1) / 12 * 6.2832; k.ucgen([x, y, z], [x + Math.sin(a) * rr, y, z + Math.cos(a) * rr], [x + Math.sin(b) * rr, y, z + Math.cos(b) * rr], renk); } };
    for (const e of yol.kenar) {
      const asf = [0xb9bbc0, 0xbcbec2, 0xc4c5c8, 0xcfd0d2, 0xdad9d6, 0xe2dfd8][e.sinif], y = 0.02 + (5 - e.sinif) * 0.0015;
      let gecen = 0;
      for (let i = 1; i < e.pts.length; i++) {
        const a = e.pts[i - 1], b = e.pts[i], k = al(a[0], a[1]);
        serit(k.kaldirim, a, b, e.gen + 4.6, 0.004, 0xfff4e2);
        serit(k.kaldirim, a, b, e.gen + 0.36, 0.008, 0x8d877c);
        serit(k.asfalt, a, b, e.gen, y, asf);
        const L = uzak(a[0], a[1], b[0], b[1]), ux = (b[0] - a[0]) / L, uz = (b[1] - a[1]) / L;
        // yükseltilmiş bordür (kavşak ağızlarından uzakta); ana yollarda boyalı
        const bas = Math.max(0, 9 - gecen), son = Math.min(L, e.boy - 9 - gecen);
        for (let t = bas; t < son - 0.2; t += 2.4) {
          const u = Math.min(son, t + 2.4), renk = e.sinif <= 2 ? (Math.floor(t / 2.4) % 2 ? 0xe9e4d8 : 0x9b3b32) : 0xb9b2a4;
          for (const yan of [1, -1]) {
            const o = (e.gen / 2 + 0.2) * yan, P = (s: number, ek: number, h: number) => [a[0] + ux * s - uz * (o + ek * yan), h, a[1] + uz * s + ux * (o + ek * yan)];
            const ic = [P(t, -0.1, 0.01), P(u, -0.1, 0.01), P(u, -0.1, 0.13), P(t, -0.1, 0.13)], ust = [P(t, -0.1, 0.13), P(u, -0.1, 0.13), P(u, 0.14, 0.13), P(t, 0.14, 0.13)];
            if (yan > 0) { k.cizgi.dort(ic[1], ic[0], ic[3], ic[2], renk); k.cizgi.dort(ust[1], ust[0], ust[3], ust[2], renk); }
            else { k.cizgi.dort(ic[0], ic[1], ic[2], ic[3], renk); k.cizgi.dort(ust[0], ust[1], ust[2], ust[3], renk); }
          }
        }
        gecen += L;
        if (e.sinif <= 4 && e.gen >= 6.5) for (let t = 3; t < L - 3; t += 7) {
          const p: Nokta = [a[0] + ux * t, a[1] + uz * t], q: Nokta = [p[0] + ux * 3, p[1] + uz * 3];
          if (!e.tek) serit(k.cizgi, p, q, 0.13, 0.036, e.gen > 10 ? 0xf0c541 : 0xe6e4dc);
          if (e.gen >= 12) for (const o of [-e.gen / 4, e.gen / 4]) serit(k.cizgi, p, q, 0.11, 0.036, 0xe6e4dc);
          if (e.tek && e.gen >= 7.5) serit(k.cizgi, p, q, 0.12, 0.036, 0xe6e4dc);
        }
        if (i < e.pts.length - 1) { daire(k.kaldirim, b[0], b[1], e.gen / 2 + 2.3, 0.003, 0xfff4e2); daire(k.asfalt, b[0], b[1], e.gen / 2, y - 0.001, asf); }
        // rögar
        if (r() < 0.25) daire(k.cizgi, a[0] + ux * L * r() - uz * (e.gen / 4), a[1] + uz * L * r() + ux * (e.gen / 4), 0.36, 0.037, 0x3a3b3f);
      }
      // sokak ağaçları, lambalar, çöp kutuları
      let s = 0;
      for (let i = 1; i < e.pts.length; i++) {
        const a = e.pts[i - 1], b = e.pts[i], L = uzak(a[0], a[1], b[0], b[1]) || 1, ux = (b[0] - a[0]) / L, uz = (b[1] - a[1]) / L;
        const bulvar = yol.adlar[e.ad].includes('Ziyapaşa') || yol.adlar[e.ad].includes('Atatürk') || e.sinif <= 2;
        for (let t = (s % 2) + 3; t < L; t += bulvar ? 9 : 19) {
          if (s + t < 10 || s + t > e.boy - 10) continue;
          for (const yan of [1, -1]) {
            if (r() < (bulvar ? 0.25 : 0.6)) continue;
            const o = (e.gen / 2 + 0.9) * yan, x = a[0] + ux * t - uz * o, z = a[1] + uz * t + ux * o;
            const c = yol.enYakin(x, z, (q) => q !== e); if (c && c.d < c.e.gen / 2 + 0.8) continue;
            const tur = r();
            if (tur < 0.72) agaclar.push([x, z, 0.8 + r() * 0.5, r() < 0.45]);
            else if (tur < 0.9) { const q = al(x, z).duz; q.kutu(x, 2.6, z, 0.12, 5.2, 0.12, 0x52575c); q.kutu(x + uz * yan * 0.5, 5.2, z - ux * yan * 0.5, 0.35, 0.14, 0.35, 0xfff0c0); }
            else al(x, z).duz.kutu(x, 0.5, z, 0.55, 0.95, 0.55, 0x2f6b4f);
          }
        }
        s += L;
      }
    }
    // kavşak dolguları
    yol.komsu.forEach((ks, i) => {
      if (ks.length < 2) return;
      const [x, z] = yol.dugum[i], gen = Math.max(...ks.map((k) => k.gen)), min = Math.min(...ks.map((k) => k.sinif));
      daire(al(x, z).asfalt, x, z, Math.min(gen, Math.min(...ks.map((k) => k.gen)) + 2) / 2, 0.02 + (5 - min) * 0.0015 + 0.0004, 0xc4c5c8);
    });
    // yaya geçitleri
    for (const [x, z] of veri.gecit) {
      const y = yol.enYakin(x, z); if (!y || y.d > 4) continue;
      const ux = Math.sin(y.aci), uz = Math.cos(y.aci), k = al(y.x, y.z).cizgi;
      for (let o = -y.e.gen / 2 + 0.5; o < y.e.gen / 2 - 0.3; o += 1) serit(k, [y.x - ux * 1.4, y.z - uz * 1.4], [y.x + ux * 1.4, y.z + uz * 1.4], 0.5, 0.038, 0xecebe4, o);
    }
    // duraklar
    for (const [x, z] of veri.durak) {
      const y = yol.enYakin(x, z); if (!y) continue;
      const nx = -Math.cos(y.aci), nz = Math.sin(y.aci), o = y.e.gen / 2 + 1.5, sx = y.x + nx * o, sz = y.z + nz * o, q = al(sx, sz).duz;
      q.kutu(sx, 2.35, sz, 1.4, 0.1, 3, 0x2a62b8, y.aci); q.kutu(sx + nx * 0.6, 1.2, sz + nz * 0.6, 0.08, 2.2, 2.8, 0x9fc3d8, y.aci); q.kutu(sx, 0.45, sz, 0.45, 0.1, 2, 0x7a5236, y.aci);
    }
    // parklar ve su
    for (const [liste, renk, y, tur] of [[veri.parklar.map((p: any) => p.p), 0xc4e39a, 0.012, 'cim'], [veri.sular, 0xffffff, 0.014, 'su']] as any[]) {
      for (const p of liste) {
        const pts: THREE.Vector2[] = []; for (let i = 0; i < p.length; i += 2) pts.push(new THREE.Vector2(p[i], p[i + 1]));
        const k = al(p[0], p[1])[tur as 'cim' | 'su'];
        for (const t of THREE.ShapeUtils.triangulateShape(pts, [])) {
          let [a, b, c] = t.map((i) => pts[i]);
          if ((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) > 0) [b, c] = [c, b];
          k.ucgen([a.x, y, a.y], [b.x, y, b.y], [c.x, y, c.y], renk);
        }
      }
    }
    const icinde = (x: number, z: number, p: number[]) => { let ic = false; for (let i = 0, j = p.length - 2; i < p.length; j = i, i += 2) if ((p[i + 1] > z) !== (p[j + 1] > z) && x < (p[j] - p[i]) * (z - p[i + 1]) / (p[j + 1] - p[i + 1]) + p[i]) ic = !ic; return ic; };
    for (const park of veri.parklar) {
      const p = park.p; let a = 1e9, b = 1e9, c = -1e9, d = -1e9;
      for (let i = 0; i < p.length; i += 2) { a = Math.min(a, p[i]); c = Math.max(c, p[i]); b = Math.min(b, p[i + 1]); d = Math.max(d, p[i + 1]); }
      for (let x = a + 4; x < c; x += 9) for (let z = b + 4; z < d; z += 9) {
        const px = x + r() * 5, pz = z + r() * 5, y = yol.enYakin(px, pz);
        if (r() < 0.7 && icinde(px, pz, p) && (!y || y.d > y.e.gen / 2 + 2)) agaclar.push([px, pz, 1 + r() * 0.8, r() < 0.15]);
      }
      if (park.ad.startsWith('Atatürk')) {
        const x = (a + c) / 2, z = (b + d) / 2, t = new THREE.Sprite(new THREE.SpriteMaterial({ map: yazi('ATATÜRK PARKI', '#fff', '#2e6b3a', 512, 80, 52) }));
        t.position.set(x, 9, z); t.scale.set(14, 2.2, 1); this.sahne.add(t);
        const q = al(x, z).duz; q.kutu(x, 4, z, 0.3, 8, 0.3, 0x8a8f96); daire(al(x, z).kaldirim, x, z, 7, 0.02, 0xfff4e2);
      }
    }
    for (const [x, z] of veri.agac) agaclar.push([x, z, 1, false]);

    // binalar
    this.binaKur = (p, h, gercek, tohum, parcaAl) => {
      const r = tohumlu(tohum), n = p.length / 2; let alan = 0;
      for (let i = 0; i < p.length; i += 2) { const j = (i + 2) % p.length; alan += p[i] * p[j + 1] - p[j] * p[i + 1]; }
      const k = parcaAl(), renk = CEPHE[Math.floor(r() * CEPHE.length)], zemin = 3.6;
      let dukkanli = false, merkez = [0, 0];
      for (let i = 0; i < p.length; i += 2) { merkez[0] += p[i] / n; merkez[1] += p[i + 1] / n; }
      for (let i = 0; i < p.length; i += 2) {
        const j = (i + 2) % p.length;
        let ax = p[i], az = p[i + 1], bx = p[j], bz = p[j + 1];
        if (alan > 0) { [ax, bx] = [bx, ax]; [az, bz] = [bz, az]; }
        // dışa bakan yüz: a→b, normal dışarı
        const L = uzak(ax, az, bx, bz), nx = -(bz - az) / (L || 1), nz = (bx - ax) / (L || 1);
        const dis = (nx * ((ax + bx) / 2 - merkez[0]) + nz * ((az + bz) / 2 - merkez[1])) >= 0;
        if (!dis) { [ax, bx] = [bx, ax]; [az, bz] = [bz, az]; }
        const ox = -(bz - az) / (L || 1), oz = (bx - ax) / (L || 1);
        const bay = Math.max(1, Math.round(L / 3.2)), kat = Math.max(1, Math.round((h - zemin) / 3.1));
        const u0 = Math.floor(r() * 4) / 4;
        k.cephe.dort([ax, zemin, az], [bx, zemin, bz], [bx, h, bz], [ax, h, az], renk, [u0, 0, u0 + bay / 4, kat / 4]);
        const yola = yol.enYakin((ax + bx) / 2 + ox * 4, (az + bz) / 2 + oz * 4);
        const caddeye = !!yola && yola.d < yola.e.gen / 2 + 7;
        if (caddeye && L > 4) {
          dukkanli = true;
          const adet = Math.max(1, Math.round(L / 5.5));
          for (let q = 0; q < adet; q++) {
            const t0 = q / adet, t1 = (q + 1) / adet, d = Math.floor(r() * 8);
            k.dukkan.dort([ax + (bx - ax) * t0, 0, az + (bz - az) * t0], [ax + (bx - ax) * t1, 0, az + (bz - az) * t1], [ax + (bx - ax) * t1, zemin, az + (bz - az) * t1], [ax + (bx - ax) * t0, zemin, az + (bz - az) * t0], 0xffffff, [d / 8, 0, (d + 1) / 8, 1]);
            if (r() < 0.45) { // tente
              const m0 = t0 + 0.06 / adet, m1 = t1 - 0.06 / adet, c = [0xb8362f, 0x2f7a52, 0xe0a63a, 0x2b4f86][Math.floor(r() * 4)];
              const A = [ax + (bx - ax) * m0, 2.75, az + (bz - az) * m0], B = [ax + (bx - ax) * m1, 2.75, az + (bz - az) * m1];
              k.duz.dort([A[0] + ox * 1.2, 2.3, A[2] + oz * 1.2], [B[0] + ox * 1.2, 2.3, B[2] + oz * 1.2], B, A, c);
              k.duz.dort(A, B, [B[0] + ox * 1.2, 2.3, B[2] + oz * 1.2], [A[0] + ox * 1.2, 2.3, A[2] + oz * 1.2], c);
            }
          }
        } else k.cephe.dort([ax, 0, az], [bx, 0, bz], [bx, zemin, bz], [ax, zemin, az], renk, [0, 0, bay / 4, 0.25]);
        // balkonlar, klima üniteleri
        if (caddeye && L > 6 && (yola!.e.sinif <= 3 || r() < 0.3)) {
          const aci = Math.atan2(ox, oz), adim = L / bay, sutun = r() < 0.5 ? 0 : 1, balkon = r() < 0.5 ? renk : 0xe8e4da;
          for (let q = 0; q < bay; q++) for (let f = 0; f < kat && f < 5; f++) {
            const t = (q + 0.5) * adim / L, x = ax + (bx - ax) * t, z = az + (bz - az) * t, yy = zemin + f * (h - zemin) / kat;
            if (q % 2 === sutun) {
              const ex = (bx - ax) / L * 1.15, ez = (bz - az) / L * 1.15, P = (u: number, o: number, v: number) => [x + ex * u + ox * o, yy + v, z + ez * u + oz * o];
              k.duz.dort(P(-1, 0.9, 0), P(1, 0.9, 0), P(1, 0.9, 0.16), P(-1, 0.9, 0.16), 0xcfcac0);
              k.duz.dort(P(-1, 0, 0), P(1, 0, 0), P(1, 0.9, 0), P(-1, 0.9, 0), 0x8f8a80);
              k.duz.dort(P(-1, 0.88, 0.16), P(1, 0.88, 0.16), P(1, 0.88, 1.05), P(-1, 0.88, 1.05), balkon);
            }
            else if (r() < 0.16) k.duz.kutu(x + ox * 0.18, yy + 0.55, z + oz * 0.18, 0.8, 0.52, 0.34, 0xdfe2e4, aci);
          }
        }
        k.duz.dort([ax, h, az], [bx, h, bz], [bx, h + 0.7, bz], [ax, h + 0.7, az], renk);
        k.duz.dort([bx, h, bz], [ax, h, az], [ax, h + 0.7, az], [bx, h + 0.7, bz], 0xb9ad9a);
      }
      // çatı
      const pts: THREE.Vector2[] = []; for (let i = 0; i < p.length; i += 2) pts.push(new THREE.Vector2(p[i], p[i + 1]));
      for (const t of THREE.ShapeUtils.triangulateShape(pts, [])) { let [a, b, c] = t.map((i) => pts[i]); if ((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) > 0) [b, c] = [c, b]; k.cati.ucgen([a.x, h + 0.02, a.y], [b.x, h + 0.02, b.y], [c.x, h + 0.02, c.y], gercek ? 0xd8ccb8 : 0xe6dac6); }
      // güneş enerjisi depoları
      if (r() < 0.75) for (let q = 0; q < 1 + r() * 2; q++) {
        const x = merkez[0] + (r() - 0.5) * 4, z = merkez[1] + (r() - 0.5) * 4, a = dukkanli ? r() : 0;
        k.duz.kutu(x, h + 1.25, z, 1.5, 0.55, 0.55, 0xe9edf0, a); k.duz.kutu(x, h + 0.55, z + 0.7, 1.5, 0.08, 1.2, 0x24344a, a); k.duz.kutu(x, h + 0.5, z, 1.2, 0.9, 0.08, 0x6d7178, a);
      }
    };
    let no = 0;
    const kaydet = (p: number[], h: number, gercek: boolean) => {
      const bx = Math.floor(p[0] / PARCA), bz = Math.floor(p[1] / PARCA), a = bx + ',' + bz;
      let q = this.bekleyen.get(a); if (!q) this.bekleyen.set(a, q = { bx, bz, binalar: [] });
      q.binalar.push([p, h, gercek, ++no * 7919]);
    };
    // paket binalarının oturduğu yere ayrıca yordamsal bina kurulmaz
    const bos = (p: number[]) => {
      let x = 0, z = 0; for (let i = 0; i < p.length; i += 2) { x += p[i] * 2 / p.length; z += p[i + 1] * 2 / p.length; }
      const bk = yerlesim.banka; // bankanın önü yola kadar açık kalır
      return Math.hypot((bk.x + bk.kapi[0]) / 2 - x, (bk.z + bk.kapi[1]) / 2 - z) > 22 && !yerlesim.binalar.some((q) => Math.hypot(q.x - x, q.z - z) < Math.max(q.w, q.d) * 7.5 + 7);
    };
    for (const b of veri.binalar) if (bos(b.p)) kaydet(b.p, Math.max(6.7, b.h), true);
    for (const u of veri.uretilen) { const p = kutuKose(u); if (bos(p)) kaydet(p, u[5], false); }
    this.paketBinalari();

    for (const [a, b] of bolum) {
      for (const tur of Object.keys(SINIRLAR) as (keyof typeof SINIRLAR)[]) {
        const k = b[tur], golge = tur === 'duz', uvli = tur !== 'duz' && tur !== 'cizgi', mat = this.mz[tur];
        if (!k.p.length) continue;
        const m = new THREE.Mesh(k.geo(uvli), mat); m.receiveShadow = true; m.castShadow = golge; m.name = a; m.matrixAutoUpdate = false; this.sahne.add(m);
      }
    }
    this.agacDik(agaclar, r);
    this.levhalar(yol, r);
  }
  private paket: THREE.InstancedMesh[] = [];
  /** Market, eczane, kafe ve banka: paketin cepheleri, haritadaki yerlerine örneklenir. */
  paketBinalari() {
    const grup = new Map<string, typeof yerlesim.binalar>();
    for (const b of yerlesim.binalar) { const k = b.m + Math.floor(b.x / 130) + ',' + Math.floor(b.z / 130); if (!grup.has(k)) grup.set(k, []); grup.get(k)!.push(b); }
    const m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), Y = new THREE.Vector3(0, 1, 0), P = new THREE.Vector3(), S = new THREE.Vector3();
    // binaların altı toprak kalmasın: parke zemin
    const zemin = new THREE.InstancedMesh(new THREE.PlaneGeometry(20, 20).rotateX(-Math.PI / 2), undefined, yerlesim.binalar.length);
    zemin.material = new THREE.MeshStandardMaterial({ color: 0x8d877c, roughness: 0.95, normalMap: this.v.d.beton.normal });
    yerlesim.binalar.forEach((b, i) => zemin.setMatrixAt(i, m4.compose(P.set(b.x, 0.015, b.z), q.setFromAxisAngle(Y, b.a), S.set(b.w, 1, b.d))));
    zemin.receiveShadow = true; zemin.computeBoundingSphere(); this.sahne.add(zemin);
    for (const liste of grup.values()) {
      const kaynak = paketSahne(liste[0].m); kaynak.updateMatrixWorld(true);
      kaynak.traverse((o: any) => {
        if (!o.isMesh) return;
        const m = new THREE.InstancedMesh(o.geometry, o.material, liste.length);
        liste.forEach((b, i) => { m.setMatrixAt(i, m4.compose(P.set(b.x, 0, b.z), q.setFromAxisAngle(Y, b.a), S.set(b.w, (b as any).h ?? 1, b.d)).multiply(o.matrixWorld)); });
        m.castShadow = m.receiveShadow = true; m.computeBoundingSphere(); this.sahne.add(m); this.paket.push(m);
      });
    }
  }
  agacDik(a: [number, number, number, boolean][], r: () => number) {
    const govdeG = new THREE.CylinderGeometry(0.11, 0.19, 2.8, 8).translate(0, 1.4, 0);
    const tacG = tacGeometrisi(), palmG = palmiyeGeometrisi(), palmGovde = new THREE.CylinderGeometry(0.16, 0.25, 6.2, 9).translate(0, 3.1, 0);
    const meyveG = new THREE.BufferGeometry(); { const p: number[] = [], k = new THREE.OctahedronGeometry(0.1, 0); for (let i = 0; i < 12; i++) { const q = k.clone(); const t = r() * 6.28, u = r() * 2 - 1, s = Math.sqrt(1 - u * u); q.translate(Math.cos(t) * s * 1.25, 3.2 + u * 1.05, Math.sin(t) * s * 1.25); p.push(...(q.getAttribute('position').array as any)); } meyveG.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); meyveG.computeVertexNormals(); }
    const gm = new THREE.MeshStandardMaterial({ color: 0x7a5a3e, roughness: 1, normalMap: this.v.d.siva.normal, normalScale: new THREE.Vector2(3, 3) }), mm = new THREE.MeshStandardMaterial({ color: 0xff9a14, roughness: 0.45, emissive: 0x3a1a00 });
    const grup = new Map<string, [number, number, number, boolean][]>();
    for (const t of a) { const k = Math.floor(t[0] / 200) + ',' + Math.floor(t[1] / 200); if (!grup.has(k)) grup.set(k, []); grup.get(k)!.push(t); }
    const m4 = new THREE.Matrix4(), c = new THREE.Color(), q = new THREE.Quaternion(), Y = new THREE.Vector3(0, 1, 0), P = new THREE.Vector3(), S = new THREE.Vector3();
    for (const tum of grup.values()) {
      const palm = tum.filter((t, i) => !t[3] && i % 9 === 4), liste = tum.filter((t) => !palm.includes(t)), turunc = liste.filter((t) => t[3]);
      const g = new THREE.InstancedMesh(govdeG, gm, liste.length), tac = new THREE.InstancedMesh(tacG, this.yaprak.agac, liste.length), me = new THREE.InstancedMesh(meyveG, mm, turunc.length);
      const pg = new THREE.InstancedMesh(palmGovde, gm, palm.length), pt = new THREE.InstancedMesh(palmG, this.yaprak.palmiye, palm.length);
      const yerlestir = ([x, z, s]: [number, number, number, boolean]) => { q.setFromAxisAngle(Y, (x * 13 + z * 7) % 6.28); m4.compose(P.set(x, 0, z), q, S.set(s, s, s)); return m4; };
      liste.forEach((t, i) => { yerlestir(t); g.setMatrixAt(i, m4); tac.setMatrixAt(i, m4); tac.setColorAt(i, c.setHSL(0.2 + r() * 0.12, 0.25, 0.72 + r() * 0.25)); });
      turunc.forEach((t, i) => me.setMatrixAt(i, yerlestir(t)));
      palm.forEach((t, i) => { yerlestir(t); pg.setMatrixAt(i, m4); pt.setMatrixAt(i, m4); });
      tac.castShadow = pt.castShadow = g.castShadow = pg.castShadow = true; tac.receiveShadow = pt.receiveShadow = true;
      for (const x of [g, tac, me, pg, pt]) { if (!x.count) continue; x.computeBoundingSphere(); this.sahne.add(x); }
    }
  }
  levhalar(yol: Yol, r: () => number) {
    const doku = new Map<number, THREE.MeshBasicMaterial>(), geo = new THREE.PlaneGeometry(2.3, 0.5), direk = new THREE.BoxGeometry(0.09, 3, 0.09), dm = new THREE.MeshLambertMaterial({ color: 0x777c82 });
    const son = new Map<number, Nokta[]>();
    for (const e of yol.kenar) {
      if (!e.ad || e.boy < 25) continue;
      const a = e.pts[0], b = e.pts[1], L = uzak(a[0], a[1], b[0], b[1]) || 1, ux = (b[0] - a[0]) / L, uz = (b[1] - a[1]) / L;
      const x = a[0] + ux * 9 - uz * (e.gen / 2 + 0.7), z = a[1] + uz * 9 + ux * (e.gen / 2 + 0.7);
      const l = son.get(e.ad) || []; if (l.some((p) => uzak(p[0], p[1], x, z) < 160)) continue; l.push([x, z]); son.set(e.ad, l);
      let m = doku.get(e.ad);
      if (!m) doku.set(e.ad, m = new THREE.MeshBasicMaterial({ map: yazi(yol.adlar[e.ad].toLocaleUpperCase('tr'), '#fff', '#1c4fa8', 384, 84, 36) }));
      const aci = Math.atan2(ux, uz);
      for (const t of [Math.PI / 2, -Math.PI / 2]) { const p = new THREE.Mesh(geo, m); p.position.set(x + Math.cos(aci) * Math.sign(t) * 0.02, 3.05, z - Math.sin(aci) * Math.sign(t) * 0.02); p.rotation.y = aci + t; this.sahne.add(p); }
      const d = new THREE.Mesh(direk, dm); d.position.set(x, 1.5, z); this.sahne.add(d);
    }
  }
  /** Trafik lambaları: kavşak kümesine giren her yola bir direk. */
  lambaKur(yol: Yol, kume: Map<number, unknown>) {
    const k = new Kur();
    for (const [d] of kume) {
      for (const e of yol.komsu[d]) {
        const giren = e.b === d, p = giren ? e.pts : [...e.pts].reverse();
        if (e.tek && !giren) continue;
        if (kume.has(giren ? e.a : e.b) && e.boy < 20) continue;
        const a = p[p.length - 2], b = p[p.length - 1], L = uzak(a[0], a[1], b[0], b[1]) || 1, ux = (b[0] - a[0]) / L, uz = (b[1] - a[1]) / L;
        const geri = Math.min(6.5, e.boy * 0.4), o = e.gen / 2 + 0.5, x = b[0] - ux * geri - uz * o, z = b[1] - uz * geri + ux * o;
        k.kutu(x, 1.6, z, 0.12, 3.2, 0.12, 0x3c4046); k.kutu(x, 3.5, z, 0.34, 0.8, 0.3, 0x1b1d21, Math.atan2(ux, uz));
        this.lambaYeri.push({ d, aci: Math.atan2(ux, uz) });
        (this.lambaPos ||= []).push([x - ux * 0.17, z - uz * 0.17]);
      }
    }
    const m = new THREE.Mesh(k.geo(false), this.mz.duz); m.castShadow = true; this.sahne.add(m);
    this.lambaTopu = new THREE.InstancedMesh(new THREE.SphereGeometry(0.13, 8, 6), new THREE.MeshBasicMaterial({ color: 0xffffff }), this.lambaYeri.length || 1);
    this.lambaTopu.frustumCulled = false; this.sahne.add(this.lambaTopu);
    const sonuk = new THREE.InstancedMesh(new THREE.SphereGeometry(0.095, 10, 8), new THREE.MeshBasicMaterial({ color: 0xffffff }), this.lambaYeri.length * 3 || 1);
    const sm = new THREE.Matrix4(), sc = new THREE.Color();
    this.lambaPos?.forEach(([x, z], i) => [0x3a0a08, 0x3a2c05, 0x063316].forEach((renk, j) => { sonuk.setMatrixAt(i * 3 + j, sm.makeTranslation(x, 3.74 - (2 - j) * 0.24, z)); sonuk.setColorAt(i * 3 + j, sc.set(renk)); }));
    sonuk.frustumCulled = false; this.sahne.add(sonuk);
  }
  lambaPos?: [number, number][];
  /** Oyuncunun çevresindeki bina parçalarını kurar, uzaktakileri boşaltır. */
  akis(x: number, z: number, hepsi = false) {
    let kalan = hepsi ? 99 : 1;
    // uzaktaki paket binaları çizilmez
    for (const m of this.paket) { const c = m.boundingSphere!; m.visible = Math.hypot(c.center.x - x, c.center.z - z) - c.radius < 280; }
    const liste = [...this.bekleyen].map(([a, q]) => [a, q, Math.hypot((q.bx + 0.5) * PARCA - x, (q.bz + 0.5) * PARCA - z)] as const).sort((a, b) => a[2] - b[2]);
    for (const [a, q, d] of liste) {
      const var_ = this.kurulu.get(a);
      if (var_ && d > 470) { for (const m of var_) { this.sahne.remove(m); m.geometry.dispose(); } this.kurulu.delete(a); }
      else if (!var_ && d < 390 && kalan > 0) {
        kalan--;
        const k = { duz: new Kur(), cati: new Kur(4), cephe: new Kur(), dukkan: new Kur() };
        for (const [p, h, gercek, t] of q.binalar) this.binaKur(p, h, gercek, t, () => k);
        const ms: THREE.Mesh[] = [];
        for (const [g, mat, golge, uvli] of [[k.duz, this.mz.duz, true, false], [k.cati, this.mz.cati, false, true], [k.cephe, this.mz.cephe, true, true], [k.dukkan, this.mz.dukkan, false, true]] as [Kur, THREE.Material, boolean, boolean][]) {
          if (!g.p.length) continue;
          const m = new THREE.Mesh(g.geo(uvli), mat); m.receiveShadow = true; m.castShadow = golge; m.matrixAutoUpdate = false; this.sahne.add(m); ms.push(m);
        }
        this.kurulu.set(a, ms);
      }
    }
  }
  lambaGuncelle(durum: (d: number, aci: number) => number) {
    const m = new THREE.Matrix4(), c = new THREE.Color();
    this.lambaYeri.forEach((l, i) => {
      const s = durum(l.d, l.aci), [x, z] = this.lambaPos![i];
      m.makeTranslation(x, 3.74 - s * 0.24, z); this.lambaTopu.setMatrixAt(i, m);
      this.lambaTopu.setColorAt(i, c.set(s === 0 ? 0x22ff66 : s === 1 ? 0xffc400 : 0xff2a1a).multiplyScalar(this.geceMi ? 3 : 1.7));
    });
    this.lambaTopu.instanceMatrix.needsUpdate = true; if (this.lambaTopu.instanceColor) this.lambaTopu.instanceColor.needsUpdate = true;
  }
  gece(v: boolean) {
    if (v === this.geceMi) return; this.geceMi = v;
    const sc = this.sahne, fog = sc.fog as THREE.Fog;
    sc.backgroundIntensity = v ? 0.035 : 0.95; sc.environmentIntensity = v ? 0.12 : 0.85;
    fog.color.set(v ? 0x0d1326 : 0xb9c8d8);
    this.gunes.color.set(v ? 0x8ea6e8 : 0xffe2b8); this.gunes.intensity = v ? 0.45 : 3.1;
    this.gok.color.set(v ? 0x52669e : 0xbcd6ff); this.gok.groundColor.set(v ? 0x4a3a24 : 0xa08868); this.gok.intensity = v ? 0.8 : 0.35;
    this.mz.cephe.emissiveIntensity = v ? 1.6 : 0; this.mz.dukkan.emissiveIntensity = v ? 1.1 : 0.02;
  }
  golgeTakip(x: number, z: number) {
    const d = this.v.gunesYonu;
    this.gunes.position.set(x + d.x * 120, d.y * 120, z + d.z * 120); this.gunes.target.position.set(x, 0, z);
  }
}
