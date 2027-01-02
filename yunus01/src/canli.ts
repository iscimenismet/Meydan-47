// Sokak hayatı: bayrak, çamaşır, klima fanı, çay içenler, durakta bekleyenler, kedi ve güvercin.
// Her türden sabit sayıda nesne vardır; oyuncu ilerledikçe en yakın noktalara taşınır (bellek büyümez).
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { insan, type Insan } from './model.ts';
import { zaman } from './kaplama.ts';
import { uzak, type Yol } from './yol.ts';

interface Nokta3 { x: number; z: number; a: number; h: number; no: number; }
const zar = (n: number) => Math.abs(Math.sin(n * 127.1 + 11.7) * 43758.5453) % 1;
const HUCRE = 40;

function boyali(g: THREE.BufferGeometry, renk: number) {
  const n = g.getAttribute('position').count, c = new THREE.Color(renk), a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) a.set([c.r, c.g, c.b], i * 3);
  g.setAttribute('color', new THREE.BufferAttribute(a, 3)); g.deleteAttribute('uv');
  return g.index ? g.toNonIndexed() : g;
}
const kutu = (w: number, h: number, d: number, x: number, y: number, z: number, renk: number) => boyali(new THREE.BoxGeometry(w, h, d).translate(x, y, z), renk);
const kure = (r: number, x: number, y: number, z: number, renk: number, sy = 1, sz = 1) => boyali(new THREE.SphereGeometry(r, 8, 6).scale(1, sy, sz).translate(x, y, z), renk);
const DUZ = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.75 });
/** Rüzgârda dalgalanan kumaş: uv.y=1 kenarı (ya da bayrakta uv.x=0) sabit kalır. */
function kumas(m: THREE.MeshStandardMaterial, bayrak: boolean) {
  m.onBeforeCompile = (s) => {
    s.uniforms.uZaman = zaman;
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nuniform float uZaman;').replace('#include <begin_vertex>', `#include <begin_vertex>
    { float g = ${bayrak ? 'uv.x' : '1.0-uv.y'}; float f = modelMatrix[3].x*0.37+modelMatrix[3].z*0.53; transformed.z += sin(uZaman*${bayrak ? '5.0' : '2.3'} + f + position.x*${bayrak ? '5.0' : '2.0'}) * ${bayrak ? '0.12' : '0.09'} * g; }`);
  };
  m.customProgramCacheKey = () => 'kumas' + bayrak;
  return m;
}
function bayrakDoku() {
  const c = document.createElement('canvas'); c.width = 192; c.height = 128; const x = c.getContext('2d')!;
  x.fillStyle = '#e30a17'; x.fillRect(0, 0, 192, 128);
  x.fillStyle = '#fff'; x.beginPath(); x.arc(68, 64, 32, 0, 6.3); x.fill();
  x.fillStyle = '#e30a17'; x.beginPath(); x.arc(76, 64, 26, 0, 6.3); x.fill();
  x.fillStyle = '#fff'; x.beginPath(); for (let i = 0; i < 10; i++) { const a = Math.PI + (i * Math.PI) / 5, r = i % 2 ? 6 : 16; x.lineTo(114 + Math.cos(a) * r, 64 + Math.sin(a) * r); } x.fill();
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}

type Parca = { kok: THREE.Group; nokta: Nokta3 | null; adim?: (dt: number, t: number, ben: { x: number; z: number; v: number; siren: boolean }) => void };
type Tur = 'bayrak' | 'camasir' | 'klima' | 'cay' | 'durak' | 'kedi' | 'guvercin';

export class Canli {
  private hucre = new Map<string, Record<string, Nokta3[]>>(); private havuz = {} as Record<Tur, Parca[]>; private zaman_ = 0; private t = 0;
  private duraklar: Nokta3[] = [];
  constructor(private yol: Yol, sahne: THREE.Scene, veri: any) {
    for (const [i, d] of (veri.durak as number[][]).entries()) {
      const q = yol.enYakin(d[0], d[1]); if (!q) continue;
      const yan = q.e.gen / 2 + 1.5, nx = -Math.cos(q.aci), nz = Math.sin(q.aci); // yolun dikmesi (önce sağ taraf)
      // yalnız hiçbir yolun üstüne düşmeyen kaldırım tarafı
      for (const s of [1, -1]) {
        const x = q.x + nx * yan * s, z = q.z + nz * yan * s, k = yol.enYakin(x, z)!;
        if (k.d < k.e.gen / 2 + 1.1 || !yol.gorur(q.x, q.z, x, z)) continue;
        this.duraklar.push({ x, z, a: Math.atan2(q.x - x, q.z - z), h: 0, no: i * 31 + 5 }); break;
      }
    }
    const bayrakMat = kumas(new THREE.MeshStandardMaterial({ map: bayrakDoku(), side: THREE.DoubleSide, roughness: 0.8 }), true);
    const bezler = [0xf2f2ee, 0x3a6ea8, 0xb0433a, 0xe8c34a, 0x5a8f62].map((c) => kumas(new THREE.MeshStandardMaterial({ color: c, side: THREE.DoubleSide, roughness: 0.9 }), false));
    const bezGeo = new THREE.PlaneGeometry(0.5, 0.65, 4, 4).translate(0, -0.33, 0), bayrakGeo = new THREE.PlaneGeometry(1.5, 1, 10, 4).translate(0.75, 0, 0);
    const mesh = (g: THREE.BufferGeometry, m: THREE.Material = DUZ) => { const o = new THREE.Mesh(g, m); o.castShadow = true; return o; };
    const birles = (...g: THREE.BufferGeometry[]) => mergeGeometries(g)!;
    const yap: Record<Tur, [number, (i: number) => Parca]> = {
      bayrak: [8, () => { const kok = new THREE.Group(), b = mesh(bayrakGeo, bayrakMat); b.position.set(0.02, -0.55, 0.55); kok.add(mesh(birles(kutu(0.04, 0.04, 0.7, 0, 0, 0.3, 0x8a8f98), kutu(0.04, 1.2, 0.04, 0, -0.55, 0.6, 0x8a8f98))), b); b.position.set(0.03, -0.6, 0.6); return { kok, nokta: null }; }],
      camasir: [5, (i) => { const kok = new THREE.Group(); kok.add(mesh(birles(kutu(2.6, 0.015, 0.015, 0, 0, 1.1, 0x33363b), kutu(0.04, 0.04, 1.1, -1.3, 0, 0.55, 0x8a8f98), kutu(0.04, 0.04, 1.1, 1.3, 0, 0.55, 0x8a8f98)))); for (let j = 0; j < 4; j++) { const b = mesh(bezGeo, bezler[(i + j * 2) % bezler.length]); b.position.set(-0.93 + j * 0.62, 0, 1.1); b.scale.y = 0.7 + zar(i * 9 + j) * 0.6; kok.add(b); } return { kok, nokta: null }; }],
      klima: [6, () => { const kok = new THREE.Group(), fan = mesh(birles(kutu(0.34, 0.06, 0.015, 0, 0, 0, 0x2b2f36), kutu(0.06, 0.34, 0.015, 0, 0, 0, 0x2b2f36))); fan.position.set(0.12, 0, 0.335); kok.add(mesh(birles(kutu(0.86, 0.58, 0.3, 0, 0, 0.17, 0xdfe2e6), boyali(new THREE.CircleGeometry(0.22, 18).translate(0.12, 0, 0.322), 0x555b66))), fan); return { kok, nokta: null, adim: (dt) => (fan.rotation.z -= dt * 9) }; }],
      cay: [3, (i) => {
        const kok = new THREE.Group(), g = [boyali(new THREE.CylinderGeometry(0.34, 0.34, 0.04, 14).translate(0, 0.66, 0), 0x8a5a32), kutu(0.06, 0.66, 0.06, 0, 0.33, 0, 0x4a3524)];
        for (const x of [-0.11, 0.1]) g.push(boyali(new THREE.CylinderGeometry(0.028, 0.02, 0.085, 8).translate(x, 0.725, 0.03), 0xb0451c), boyali(new THREE.CylinderGeometry(0.055, 0.055, 0.008, 10).translate(x, 0.684, 0.03), 0xe8e8e8));
        const kisiler: Insan[] = [];
        for (const [j, yan] of [-0.72, 0.72].entries()) { g.push(kutu(0.36, 0.05, 0.36, yan, 0.44, 0, 0x2f5f8a), kutu(0.32, 0.42, 0.04, yan, 0.21, 0, 0x2f5f8a)); const k = insan((i * 2 + j + 3) % 8); k.kok.position.set(yan, -0.4, 0); k.kok.rotation.y = -Math.sign(yan) * Math.PI / 2; for (const b of k.bacak) b.rotation.x = -1.5; for (const b of k.diz) b.rotation.x = 1.5; kok.add(k.kok); kisiler.push(k); }
        kok.add(mesh(birles(...g)));
        return { kok, nokta: null, adim: (_dt, t) => kisiler.forEach((k, j) => { const u = (t * (0.7 + j * 0.23) + i * 2.1 + j * 3) % 9; const ic = u < 2 ? Math.sin((u / 2) * Math.PI) : 0; k.kol[j].rotation.x = -0.75 - ic * 1.45; k.kol[1 - j].rotation.x = -0.6; k.bas.rotation.set(-ic * 0.15, Math.sin(t * 0.5 + j * 2 + i) * 0.35, 0); }) };
      }],
      durak: [2, (i) => {
        const kok = new THREE.Group();
        kok.add(mesh(birles(kutu(2.8, 0.08, 1.2, 0, 2.45, -0.1, 0x1f6fb0), kutu(0.07, 2.45, 0.07, -1.35, 1.22, -0.65, 0x8a8f98), kutu(0.07, 2.45, 0.07, 1.35, 1.22, -0.65, 0x8a8f98), kutu(2.7, 1.3, 0.03, 0, 1.45, -0.68, 0x9fc4d8), kutu(1.9, 0.07, 0.4, 0, 0.48, -0.42, 0x8a5a32), kutu(0.55, 0.4, 0.05, 1.5, 2.2, 0.35, 0xf4c20d), kutu(0.05, 2.2, 0.05, 1.5, 1.1, 0.35, 0x8a8f98))));
        const k = [0, 1, 2].map((j) => { const p = insan((i * 3 + j + 1) % 8); p.kok.position.set(-0.85 + j * 0.85, 0, 0.05 + (j === 1 ? 0.25 : 0)); kok.add(p.kok); return p; });
        return { kok, nokta: null, adim: (_dt, t) => k.forEach((p, j) => { p.bas.rotation.set(j === 2 ? 0.45 : 0, j === 2 ? 0 : Math.sin(t * (0.4 + j * 0.21) + j * 2 + i) * 0.9, 0); if (j === 2) p.kol[1].rotation.set(-1.0, 0, 0.3); else p.kol[j].rotation.x = Math.sin(t * 0.9 + j) * 0.08; }) };
      }],
      kedi: [4, (i) => {
        const renk = [0xd58a3c, 0x2b2b2e, 0xbab6ad, 0x8a6a4a][i % 4], kok = new THREE.Group();
        const govde = mesh(birles(kure(0.1, 0, 0.2, 0, renk, 0.9, 1.9), kure(0.075, 0, 0.29, 0.2, renk), boyali(new THREE.ConeGeometry(0.028, 0.06, 5).translate(-0.042, 0.37, 0.2), renk), boyali(new THREE.ConeGeometry(0.028, 0.06, 5).translate(0.042, 0.37, 0.2), renk), ...[[-0.06, 0.12], [0.06, 0.12], [-0.06, -0.12], [0.06, -0.12]].map(([x, z]) => kutu(0.035, 0.17, 0.035, x, 0.085, z, renk))));
        const kuyruk = mesh(birles(kutu(0.03, 0.26, 0.03, 0, 0.13, 0, renk))); kuyruk.position.set(0, 0.22, -0.18); kok.add(govde, kuyruk);
        let s = 0;
        return { kok, nokta: null, adim(dt, t, ben) {
          const n = this.nokta!; const yakin = uzak(kok.position.x, kok.position.z, ben.x, ben.z) < 3.5;
          // yaklaşınca duvar boyunca kaçar, sonra ağır ağır dolaşır
          s += dt * (yakin ? 3 : Math.sin(t * 0.23 + i) > 0.5 ? 0.35 : 0);
          const u = ((s % 8) + 8) % 8, ileri = u < 4 ? u - 2 : 6 - u, yon = u < 4 ? 1 : -1;
          kok.position.set(n.x + Math.cos(n.a) * ileri + Math.sin(n.a) * 0.35, 0, n.z - Math.sin(n.a) * ileri + Math.cos(n.a) * 0.35); kok.rotation.y = n.a + yon * Math.PI / 2;
          kuyruk.rotation.set(-0.5 + Math.sin(t * 2 + i) * 0.25, 0, Math.sin(t * 1.4 + i) * 0.3);
        } };
      }],
      guvercin: [3, (i) => {
        const kok = new THREE.Group();
        const gv = birles(kure(0.065, 0, 0.1, 0, 0x7c8290, 0.95, 1.6), kure(0.036, 0, 0.17, 0.09, 0x56606e), kutu(0.012, 0.012, 0.045, 0, 0.165, 0.135, 0xd9a441), kutu(0.05, 0.012, 0.09, 0, 0.1, -0.13, 0x4a5261), kutu(0.012, 0.06, 0.012, -0.025, 0.03, 0, 0xc4574a), kutu(0.012, 0.06, 0.012, 0.025, 0.03, 0, 0xc4574a));
        const kn = birles(kutu(0.17, 0.008, 0.09, 0.085, 0, 0, 0x8b92a0));
        const kuslar = Array.from({ length: 7 }, (_, j) => { const g = new THREE.Group(); g.add(mesh(gv)); const k = [1, -1].map((s) => { const w = mesh(kn); w.position.set(s * 0.04, 0.12, 0); w.scale.x = s; g.add(w); return w; }); kok.add(g); return { g, k, x: (zar(i * 20 + j) - 0.5) * 2.4, z: (zar(i * 20 + j + 7) - 0.5) * 1.6, a: zar(j + i) * 6.3 }; });
        let uc = 0;
        return { kok, nokta: null, adim(dt, t, ben) {
          const d = uzak(kok.position.x, kok.position.z, ben.x, ben.z);
          if (d < (ben.siren ? 16 : ben.v > 3 ? 8 : 3.5)) uc = Math.max(uc, 0.01);
          if (uc > 0) { uc += dt; if (uc > 14 && d > 18) uc = 0; }
          for (const [j, q] of kuslar.entries()) {
            const h = uc > 0 ? Math.min(uc * (2 + j * 0.3), 9) : 0, u = uc > 0 ? Math.min(uc, 4) : 0;
            q.g.visible = uc < 4.5;
            q.g.position.set(q.x + Math.sin(q.a) * u * 2.2, h, q.z + Math.cos(q.a) * u * 2.2); q.g.rotation.y = q.a;
            q.g.rotation.x = uc > 0 ? -0.3 : Math.max(0, Math.sin(t * (2.6 + j * 0.37) + j * 1.9)) ** 6 * 0.9; // yem gagalar
            const kanat = uc > 0 ? Math.sin(t * 28 + j) * 0.9 : -1.45; q.k[0].rotation.z = kanat; q.k[1].rotation.z = -kanat;
          }
        } };
      }],
    };
    for (const [ad, [n, f]] of Object.entries(yap) as [Tur, [number, (i: number) => Parca]][]) {
      this.havuz[ad] = Array.from({ length: n }, (_, i) => { const p = f(i); p.kok.visible = false; sahne.add(p.kok); return p; });
    }
  }
  /** Bir hücredeki duvar diplerinden sokağa bakan bağlantı noktaları. */
  private hucreAl(i: number, j: number) {
    const ad = i + ',' + j; let h = this.hucre.get(ad);
    if (h) return h;
    this.hucre.set(ad, (h = { bayrak: [], camasir: [], klima: [], cay: [], kedi: [], guvercin: [] }));
    const cx = (i + 0.5) * HUCRE, cz = (j + 0.5) * HUCRE;
    for (let n = 0; n < 14; n++) {
      const no = i * 7919 + j * 104729 + n * 131, q = this.yol.enYakin(cx + (zar(no) - 0.5) * HUCRE, cz + (zar(no + 1) - 0.5) * HUCRE);
      if (!q) continue;
      const yan = zar(no + 2) < 0.5 ? 1 : -1, nx = Math.cos(q.aci) * yan, nz = -Math.sin(q.aci) * yan;
      // yoldan dışa doğru ilk duvarı bul
      let d = q.e.gen / 2; while (d < q.e.gen / 2 + 9 && this.yol.gorur(q.x, q.z, q.x + nx * (d + 0.4), q.z + nz * (d + 0.4))) d += 0.4;
      if (d >= q.e.gen / 2 + 9 || d < q.e.gen / 2 + 0.8) continue;
      const p: Nokta3 = { x: q.x + nx * d, z: q.z + nz * d, a: Math.atan2(-nx, -nz), h: 0, no };
      const tur = n % 7;
      if (tur === 0) h.bayrak.push({ ...p, h: 5.4 + zar(no + 3) * 2 });
      else if (tur === 1) h.camasir.push({ ...p, h: 6.2 + (zar(no + 3) < 0.5 ? 0 : 3.1) });
      else if (tur === 2) h.klima.push({ ...p, h: 4.4 + zar(no + 3) * 3 });
      else if (tur === 3 && d > q.e.gen / 2 + 2) h.cay.push({ ...p, x: p.x - nx * 0.75, z: p.z - nz * 0.75 });
      else if (tur === 4) h.kedi.push(p);
      else if (tur === 5) h.guvercin.push({ ...p, x: p.x - nx * 1.1, z: p.z - nz * 1.1 });
    }
    return h;
  }
  private yerlestir(x: number, z: number, az: boolean) {
    const ci = Math.floor(x / HUCRE), cj = Math.floor(z / HUCRE), aday: Record<string, Nokta3[]> = { bayrak: [], camasir: [], klima: [], cay: [], kedi: [], guvercin: [], durak: this.duraklar };
    for (let i = -2; i <= 2; i++) for (let j = -2; j <= 2; j++) { const h = this.hucreAl(ci + i, cj + j); for (const ad in h) aday[ad].push(...h[ad]); }
    for (const [ad, havuz] of Object.entries(this.havuz)) {
      const n = az ? Math.ceil(havuz.length / 2) : havuz.length;
      const yakin = aday[ad].filter((p) => uzak(p.x, p.z, x, z) < 75).sort((a, b) => uzak(a.x, a.z, x, z) - uzak(b.x, b.z, x, z)).slice(0, n);
      // yerinde kalanlar taşınmaz
      const bos = havuz.filter((p) => !p.nokta || !yakin.includes(p.nokta));
      for (const p of bos) { p.nokta = null; p.kok.visible = false; }
      for (const q of yakin) if (!havuz.some((p) => p.nokta === q)) {
        const p = bos.shift(); if (!p) break;
        p.nokta = q; p.kok.visible = true;
        if (ad !== 'kedi') { p.kok.position.set(q.x, q.h, q.z); p.kok.rotation.y = q.a; }
      }
    }
  }
  adim(dt: number, ben: { x: number; z: number; v: number; siren: boolean }, az: boolean) {
    this.t += dt;
    if ((this.zaman_ -= dt) <= 0) { this.zaman_ = 0.6; this.yerlestir(ben.x, ben.z, az); }
    for (const havuz of Object.values(this.havuz)) for (const p of havuz) if (p.nokta && p.adim && uzak(p.nokta.x, p.nokta.z, ben.x, ben.z) < 60) p.adim(dt, this.t, ben);
  }
  /** Denetim için: görünen nesne sayısı. */
  sayim() { return Object.fromEntries(Object.entries(this.havuz).map(([ad, h]) => [ad, h.filter((p) => p.nokta).length])); }
}
