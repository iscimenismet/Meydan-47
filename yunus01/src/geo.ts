// Köşe renkli, birleştirilmiş geometri kurucu.
import * as THREE from 'three';
const tmp = new THREE.Color();
export class Kur {
  p: number[] = []; n: number[] = []; c: number[] = []; uv: number[] = [];
  /** 0'dan büyükse doku koordinatı dünya düzleminden alınır (metre / olcek). */
  dunya: number;
  constructor(dunya = 0) { this.dunya = dunya; }
  dort(a: number[], b: number[], c: number[], d: number[], renk: number, uv?: number[]) {
    const ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2], vx = c[0] - a[0], vy = c[1] - a[1], vz = c[2] - a[2];
    let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx; const L = Math.hypot(nx, ny, nz) || 1; nx /= L; ny /= L; nz /= L;
    tmp.set(renk);
    const [u0, v0, u1, v1] = uv || [0, 0, 1, 1], U = [[u0, v0], [u1, v0], [u1, v1], [u0, v1]], K = [a, b, c, d];
    for (const i of [0, 1, 2, 0, 2, 3]) { this.p.push(...K[i]); this.n.push(nx, ny, nz); this.c.push(tmp.r, tmp.g, tmp.b); if (this.dunya) this.uv.push(K[i][0] / this.dunya, -K[i][2] / this.dunya); else this.uv.push(...U[i]); }
  }
  ucgen(a: number[], b: number[], c: number[], renk: number) {
    tmp.set(renk);
    for (const k of [a, b, c]) { this.p.push(...k); this.n.push(0, 1, 0); this.c.push(tmp.r, tmp.g, tmp.b); if (this.dunya) this.uv.push(k[0] / this.dunya, -k[2] / this.dunya); else this.uv.push(0, 0); }
  }
  /** Merkezi (x,y,z), boyutu (w,h,d), y ekseninde a kadar dönük kutu. */
  kutu(x: number, y: number, z: number, w: number, h: number, d: number, renk: number, a = 0, ust?: number) {
    const s = Math.sin(a), c = Math.cos(a);
    const k = (lx: number, ly: number, lz: number) => [x + lx * c + lz * s, y + ly, z - lx * s + lz * c];
    const X = w / 2, Y = h / 2, Z = d / 2, t = ust ?? 1;
    // ust: üst yüzün daralma oranı (araç kabinleri için)
    const A = k(-X, -Y, Z), B = k(X, -Y, Z), C = k(X * t, Y, Z * t), D = k(-X * t, Y, Z * t), E = k(-X, -Y, -Z), F = k(X, -Y, -Z), G = k(X * t, Y, -Z * t), H = k(-X * t, Y, -Z * t);
    this.dort(A, B, C, D, renk); this.dort(F, E, H, G, renk); this.dort(B, F, G, C, renk); this.dort(E, A, D, H, renk); this.dort(D, C, G, H, renk); this.dort(E, F, B, A, renk);
    return this;
  }
  /** x ekseni boyunca silindir (tekerlek). */
  teker(x: number, y: number, z: number, r: number, gen: number, renk: number, dilim = 14) {
    for (let i = 0; i < dilim; i++) {
      const a = i / dilim * Math.PI * 2, b = (i + 1) / dilim * Math.PI * 2;
      const p = (t: number, q: number) => [x + q, y + Math.sin(t) * r, z + Math.cos(t) * r];
      this.dort(p(a, -gen / 2), p(a, gen / 2), p(b, gen / 2), p(b, -gen / 2), renk);
      this.dort([x + gen / 2, y, z], p(b, gen / 2), p(a, gen / 2), [x + gen / 2, y, z], renk);
      this.dort([x - gen / 2, y, z], p(a, -gen / 2), p(b, -gen / 2), [x - gen / 2, y, z], renk);
    }
    return this;
  }
  geo(uvli = true) {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3));
    g.setAttribute('normal', new THREE.BufferAttribute(Int8Array.from(this.n, (v) => Math.round(v * 127)), 3, true));
    g.setAttribute('color', new THREE.BufferAttribute(Uint8Array.from(this.c, (v) => Math.min(255, Math.round(v * 255))), 3, true));
    if (uvli) g.setAttribute('uv', new THREE.Float32BufferAttribute(this.uv, 2));
    g.computeBoundingSphere();
    return g;
  }
}
export function yazi(metin: string, renk: string, zemin: string | null, w = 256, h = 64, boy = 44) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  const x = c.getContext('2d')!;
  if (zemin) { x.fillStyle = zemin; x.fillRect(0, 0, w, h); }
  x.fillStyle = renk; x.font = `bold ${boy}px system-ui, Arial`; x.textAlign = 'center'; x.textBaseline = 'middle';
  x.fillText(metin, w / 2, h / 2 + 2, w - 8);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
  return t;
}
