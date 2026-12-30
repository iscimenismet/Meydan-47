// Malzemeler ve shader yamaları.
import * as THREE from 'three';
import type { Varlik } from './varlik.ts';
import { tohumlu } from './benzetim.ts';

export const zaman = { value: 0 };
const GURULTU = `
float k_hash(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
float k_noise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
  return mix(mix(k_hash(i),k_hash(i+vec2(1,0)),f.x), mix(k_hash(i+vec2(0,1)),k_hash(i+vec2(1,1)),f.x), f.y); }`;
/** Dünya konumuna bağlı ton değişimi (doku tekrarını gizler) ve zemine yakın gölgelenme. */
export function yama(m: THREE.Material, { leke = 0, ao = false, asfalt = false } = {}) {
  m.onBeforeCompile = (s) => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vDunya;')
      .replace('#include <project_vertex>', '#include <project_vertex>\n{ vec4 w = vec4(transformed,1.0);\n#ifdef USE_INSTANCING\n w = instanceMatrix * w;\n#endif\n vDunya = (modelMatrix * w).xyz; }');
    let f = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vDunya;\n' + GURULTU);
    let ek = '';
    if (leke) ek += `{ float n = k_noise(vDunya.xz*0.09)*0.65 + k_noise(vDunya.xz*0.53)*0.35; diffuseColor.rgb *= 1.0 + (n-0.5)*${leke.toFixed(2)}; }\n`;
    if (ao) ek += 'diffuseColor.rgb *= mix(0.55, 1.0, smoothstep(0.0, 2.6, vDunya.y));\n';
    f = f.replace('#include <color_fragment>', '#include <color_fragment>\n' + ek);
    // asfaltta yer yer parlayan, cilalanmış bölgeler
    if (asfalt) f = f.replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\n roughnessFactor = clamp(0.92 - smoothstep(0.55, 0.85, k_noise(vDunya.xz*0.21))*0.38, 0.4, 1.0);');
    s.fragmentShader = f;
  };
  m.customProgramCacheKey = () => `yama${leke}${ao}${asfalt}`;
  return m;
}

function tuval(w: number, h: number) { const c = document.createElement('canvas'); c.width = w; c.height = h; return [c, c.getContext('2d')!] as const; }
function dokuYap(c: HTMLCanvasElement, renk: boolean) {
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 8;
  if (renk) t.colorSpace = THREE.SRGBColorSpace;
  return t;
}
/** Yükseklik tuvalinden normal haritası. */
function normalCikar(c: HTMLCanvasElement, guc: number) {
  const w = c.width, h = c.height, v = c.getContext('2d')!.getImageData(0, 0, w, h).data;
  const [n, x] = tuval(w, h), o = x.createImageData(w, h);
  const y = (i: number, j: number) => v[(((j + h) % h) * w + ((i + w) % w)) * 4] / 255;
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const dx = (y(i - 1, j) - y(i + 1, j)) * guc, dy = (y(i, j + 1) - y(i, j - 1)) * guc, L = Math.hypot(dx, dy, 1), k = (j * w + i) * 4;
    o.data[k] = (dx / L) * 127 + 128; o.data[k + 1] = (dy / L) * 127 + 128; o.data[k + 2] = (1 / L) * 127 + 128; o.data[k + 3] = 255;
  }
  x.putImageData(o, 0, 0);
  return dokuYap(n, false);
}

/** 4×4 bölmeli apartman cephesi: sıva fotoğrafı üstüne pencere; ayrıca kabartma, parlaklık ve gece ışığı. */
function cephe(v: Varlik) {
  const r = tohumlu(9), B = 256, S = B * 4;
  const [renk, c] = tuval(S, S), [yuk, y] = tuval(S / 2, S / 2), [pur, p] = tuval(S / 2, S / 2), [gece, g] = tuval(S / 2, S / 2);
  const siva = v.d.siva.renk.image as HTMLImageElement;
  c.filter = 'grayscale(1) brightness(1.55) contrast(0.8)';
  for (let i = 0; i < 2; i++) for (let j = 0; j < 2; j++) c.drawImage(siva, i * S / 2, j * S / 2, S / 2, S / 2);
  c.filter = 'none';
  y.fillStyle = '#808080'; y.fillRect(0, 0, S, S);
  p.fillStyle = 'rgb(0,235,0)'; p.fillRect(0, 0, S, S); // G: pürüz, B: metallik
  g.fillStyle = '#000'; g.fillRect(0, 0, S, S);
  const her = (x: number, yy: number, w: number, h: number, renkK: string, yukK?: string, purK?: string) => {
    c.fillStyle = renkK; c.fillRect(x, yy, w, h);
    if (yukK) { y.fillStyle = yukK; y.fillRect(x / 2, yy / 2, w / 2, h / 2); }
    if (purK) { p.fillStyle = purK; p.fillRect(x / 2, yy / 2, w / 2, h / 2); }
  };
  for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) {
    const x = i * B, o = j * B;
    her(x, o + 238, B, 18, 'rgba(120,112,100,.55)', '#b0b0b0'); // kat silmesi
    her(x + 56, o + 40, 144, 156, '#d9d5cc', '#c8c8c8'); // söve
    const gr = c.createLinearGradient(x, o + 50, x, o + 186); gr.addColorStop(0, '#5d7890'); gr.addColorStop(1, '#1d2a36');
    c.fillStyle = gr; c.fillRect(x + 66, o + 50, 124, 136); y.fillStyle = '#303030'; y.fillRect((x + 66) / 2, (o + 50) / 2, 62, 68); p.fillStyle = 'rgb(0,22,200)'; p.fillRect((x + 66) / 2, (o + 50) / 2, 62, 68);
    if (r() < 0.6) her(x + 70 + (r() < 0.5 ? 0 : 58), o + 52, 58, 132, ['#e8e0cf', '#b9563f', '#6f8f86', '#d7c39a'][Math.floor(r() * 4)] + 'b0', undefined, 'rgb(0,200,0)'); // perde
    her(x + 126, o + 50, 5, 136, '#eceae4', '#d0d0d0', 'rgb(0,150,0)'); her(x + 66, o + 92, 124, 4, '#eceae4', '#d0d0d0');
    if (r() < 0.4) { const h = 30 + r() * 80; her(x + 64, o + 46, 128, h, r() < 0.5 ? '#bdb4a2' : '#86988c', '#d8d8d8', 'rgb(0,180,0)'); for (let k = 6; k < h; k += 10) her(x + 64, o + 46 + k, 128, 2, 'rgba(0,0,0,.25)', '#909090'); }
    her(x + 50, o + 196, 156, 12, '#bfb9ad', '#ffffff');
    const ak = c.createLinearGradient(x, o + 208, x, o + 238); ak.addColorStop(0, 'rgba(70,60,48,.35)'); ak.addColorStop(1, 'rgba(70,60,48,0)'); c.fillStyle = ak; c.fillRect(x + 60 + r() * 30, o + 208, 40 + r() * 60, 30); // akıntı izi
    if (r() < 0.42) { g.fillStyle = r() < 0.7 ? '#ffc36a' : '#cfe4ff'; g.fillRect((x + 66) / 2, (o + 50) / 2, 62, 68); }
  }
  return new THREE.MeshStandardMaterial({
    vertexColors: true, map: dokuYap(renk, true), normalMap: normalCikar(yuk, 2.2), roughnessMap: dokuYap(pur, false), metalnessMap: dokuYap(pur, false), roughness: 1, metalness: 1,
    emissiveMap: dokuYap(gece, true), emissive: 0xffffff, emissiveIntensity: 0,
  });
}

const DUKKAN = ['BÜFE', 'ECZANE', 'FIRIN', 'KEBAP SALONU', 'OTO LASTİK', 'MARKET', 'KAHVE EVİ', 'BERBER'];
function dukkan() {
  const zemin = ['#a8302a', '#1c6f43', '#b86c24', '#7f2a1f', '#283a5e', '#1a619a', '#523628', '#43434b'];
  const [c, x] = tuval(4096, 512), [pur, p] = tuval(1024, 128), r = tohumlu(31);
  p.fillStyle = 'rgb(0,220,0)'; p.fillRect(0, 0, 1024, 128);
  DUKKAN.forEach((ad, i) => {
    const o = i * 512;
    x.fillStyle = '#8b847a'; x.fillRect(o, 0, 512, 512);
    x.fillStyle = zemin[i]; x.fillRect(o + 12, 14, 488, 118);
    x.strokeStyle = 'rgba(255,255,255,.5)'; x.lineWidth = 5; x.strokeRect(o + 24, 26, 464, 94);
    x.fillStyle = '#fff'; x.font = 'bold 66px system-ui, Arial'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(ad, o + 256, 76, 440);
    // vitrin
    const g = x.createLinearGradient(o, 210, o, 480); g.addColorStop(0, '#2c4152'); g.addColorStop(1, '#10171e');
    x.fillStyle = g; x.fillRect(o + 26, 206, 308, 276); x.fillRect(o + 350, 206, 134, 306);
    p.fillStyle = 'rgb(0,25,180)'; p.fillRect((o + 26) / 4, 206 / 4, 308 / 4, 276 / 4); p.fillRect((o + 350) / 4, 206 / 4, 134 / 4, 306 / 4);
    x.fillStyle = 'rgba(255,224,170,.28)'; x.fillRect(o + 30, 300, 300, 178);
    for (let raf = 0; raf < 3; raf++) { x.fillStyle = '#6b5a46'; x.fillRect(o + 36, 356 + raf * 44, 288, 5); for (let k = 0; k < 14; k++) { x.fillStyle = `hsl(${Math.floor(r() * 360)},55%,${40 + r() * 25}%)`; const h = 16 + r() * 22; x.fillRect(o + 40 + k * 20.5, 356 + raf * 44 - h, 14, h); } }
    x.fillStyle = 'rgba(255,255,255,.10)'; x.beginPath(); x.moveTo(o + 40, 206); x.lineTo(o + 150, 206); x.lineTo(o + 60, 482); x.lineTo(o + 26, 482); x.fill();
    x.strokeStyle = '#d5d7da'; x.lineWidth = 8; x.strokeRect(o + 26, 206, 308, 276); x.strokeRect(o + 350, 206, 134, 306); x.beginPath(); x.moveTo(o + 180, 206); x.lineTo(o + 180, 482); x.stroke();
    x.fillStyle = '#e8e8e8'; x.fillRect(o + 456, 350, 10, 46);
    for (let k = 0; k < 12; k++) { x.fillStyle = k % 2 ? '#efe9dd' : zemin[i]; x.fillRect(o + 12 + k * 40.7, 138, 40.7, 58); }
    x.fillStyle = 'rgba(0,0,0,.35)'; x.fillRect(o + 12, 196, 488, 10);
  });
  const t = dokuYap(c, true);
  return new THREE.MeshStandardMaterial({ map: t, emissiveMap: t, emissive: 0xffffff, emissiveIntensity: 0.02, roughnessMap: dokuYap(pur, false), metalnessMap: dokuYap(pur, false), roughness: 1, metalness: 1 });
}

export function malzemeler(v: Varlik) {
  const yer = (d: { renk: THREE.Texture; normal: THREE.Texture }, derinlik: number, ek: THREE.MeshStandardMaterialParameters = {}) =>
    new THREE.MeshStandardMaterial({ vertexColors: true, map: d.renk, normalMap: d.normal, normalScale: new THREE.Vector2(derinlik, derinlik), roughness: 0.93, metalness: 0, envMapIntensity: 0.6, ...ek });
  const m = {
    asfalt: yama(yer(v.d.asfalt, 0.9), { leke: 0.5, asfalt: true }) as THREE.MeshStandardMaterial,
    kaldirim: yama(yer(v.d.kaldirim, 0.8), { leke: 0.3 }) as THREE.MeshStandardMaterial,
    cizgi: yama(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.6 }), { leke: 0.55 }) as THREE.MeshStandardMaterial,
    cim: yama(yer(v.d.cim, 1, { color: new THREE.Color(0.75, 1.55, 0.6) }), { leke: 0.6 }) as THREE.MeshStandardMaterial,
    su: new THREE.MeshStandardMaterial({ color: 0x2f5f72, roughness: 0.08, metalness: 0.7, normalMap: v.d.beton.normal, normalScale: new THREE.Vector2(0.25, 0.25) }),
    duz: yama(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.82 }), { ao: true }) as THREE.MeshStandardMaterial,
    cati: yama(yer(v.d.beton, 0.7), { leke: 0.5 }) as THREE.MeshStandardMaterial,
    cephe: yama(cephe(v), { leke: 0.22, ao: true }) as THREE.MeshStandardMaterial,
    dukkan: yama(dukkan(), { ao: false }) as THREE.MeshStandardMaterial,
  };
  return m;
}
export type Malzeme = ReturnType<typeof malzemeler>;

// ---- ağaçlar ----
function yaprakDokusu(palmiye: boolean) {
  const [c, x] = tuval(256, 256), r = tohumlu(palmiye ? 5 : 3);
  if (palmiye) {
    x.strokeStyle = '#6f7d3a'; x.lineWidth = 5; x.beginPath(); x.moveTo(0, 128); x.lineTo(250, 128); x.stroke();
    for (let i = 6; i < 244; i += 7) for (const y of [-1, 1]) { const u = 90 * Math.sin((i / 256) * Math.PI) * (0.6 + r() * 0.4) + 8; x.strokeStyle = `hsl(${80 + r() * 25},45%,${24 + r() * 16}%)`; x.lineWidth = 5; x.beginPath(); x.moveTo(i, 128); x.quadraticCurveTo(i + 16, 128 + y * u * 0.5, i + 34, 128 + y * u); x.stroke(); }
  } else {
    for (let i = 0; i < 520; i++) {
      const a = r() * 6.28, u = Math.sqrt(r()) * 112, px = 128 + Math.cos(a) * u, py = 128 + Math.sin(a) * u;
      x.save(); x.translate(px, py); x.rotate(r() * 6.28); x.fillStyle = `hsl(${78 + r() * 40},${38 + r() * 22}%,${16 + r() * 26}%)`; x.beginPath(); x.ellipse(0, 0, 13, 6, 0, 0, 6.29); x.fill(); x.restore();
    }
  }
  const t = dokuYap(c, true); t.wrapS = t.wrapT = THREE.ClampToEdgeWrapping; return t;
}
function yaprakMalzeme(palmiye: boolean) {
  const m = new THREE.MeshStandardMaterial({ map: yaprakDokusu(palmiye), alphaTest: 0.45, side: THREE.DoubleSide, roughness: 0.75, envMapIntensity: 0.7 });
  m.onBeforeCompile = (s) => {
    s.uniforms.uZaman = zaman;
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nuniform float uZaman;').replace('#include <begin_vertex>', `#include <begin_vertex>
#ifdef USE_INSTANCING
{ float f = instanceMatrix[3].x*0.21 + instanceMatrix[3].z*0.17; transformed.x += sin(uZaman*1.6+f+position.y)*0.07*uv.x; transformed.z += cos(uZaman*1.3+f+position.x)*0.05*uv.x; }
#endif`);
    // arka yüz de taç dışına bakan normali kullansın
    s.fragmentShader = s.fragmentShader.replace('#include <normal_fragment_begin>', THREE.ShaderChunk.normal_fragment_begin.replace('gl_FrontFacing ? 1.0 : - 1.0', '1.0'));
  };
  return m;
}
/** Yaprak kartlarından ağaç tacı; normaller merkezden dışarı bakar. */
export function tacGeometrisi() {
  const r = tohumlu(77), P: number[] = [], N: number[] = [], U: number[] = [];
  const q = new THREE.Quaternion(), e = new THREE.Euler(), a = new THREE.Vector3(), n = new THREE.Vector3();
  for (let i = 0; i < 22; i++) {
    const t = r() * 6.28, u = r() * 2 - 1, s = Math.sqrt(1 - u * u), d = 0.45 + r() * 0.75;
    const cx = Math.cos(t) * s * d, cy = 3.25 + u * d * 0.85, cz = Math.sin(t) * s * d;
    q.setFromEuler(e.set(r() * 6.28, r() * 6.28, r() * 6.28));
    const b = 0.62 + r() * 0.3;
    const k = [[-b, -b, 0, 0], [b, -b, 1, 0], [b, b, 1, 1], [-b, b, 0, 1]];
    for (const j of [0, 1, 2, 0, 2, 3]) {
      a.set(k[j][0], k[j][1], 0).applyQuaternion(q); a.x += cx; a.y += cy; a.z += cz;
      P.push(a.x, a.y, a.z); n.set(a.x, (a.y - 3.0) * 1.1, a.z).normalize(); N.push(n.x, n.y, n.z); U.push(k[j][2], k[j][3]);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(N, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(U, 2));
  return g;
}
export function palmiyeGeometrisi() {
  const P: number[] = [], N: number[] = [], U: number[] = [], r = tohumlu(12);
  for (let i = 0; i < 9; i++) {
    const a = (i / 9) * 6.28 + r() * 0.4, c = Math.cos(a), s = Math.sin(a), boy = 2.6 + r() * 0.6;
    const nokta = (t: number) => [c * boy * t, 6.1 + Math.sin(t * 2.4) * 0.9 - t * t * 0.9, s * boy * t];
    for (let j = 0; j < 4; j++) {
      const t0 = j / 4, t1 = (j + 1) / 4, p = nokta(t0), q = nokta(t1), w = 0.55;
      const A = [p[0] - s * w, p[1], p[2] + c * w], B = [q[0] - s * w, q[1], q[2] + c * w], C = [q[0] + s * w, q[1], q[2] - c * w], D = [p[0] + s * w, p[1], p[2] - c * w];
      for (const [k, u, v] of [[A, t0, 0], [B, t1, 0], [C, t1, 1], [A, t0, 0], [C, t1, 1], [D, t0, 1]] as [number[], number, number][]) { P.push(...k); N.push(c * 0.3, 0.95, s * 0.3); U.push(u, v); }
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(N, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(U, 2));
  return g;
}
export const yapraklar = () => ({ agac: yaprakMalzeme(false), palmiye: yaprakMalzeme(true) });
