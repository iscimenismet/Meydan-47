// V3 paketinin modelleri: tools/v3.mjs çıktısı (gzip'li GLB) tarayıcıda açılır.
// Köşe renkleri karekök ile saklandığı için burada karesi alınır; malzemeler bütün modellerde ortaktır.
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { clone as cloneSkeleton } from 'three/examples/jsm/utils/SkeletonUtils.js';
import { pisir } from './anim/klip.ts';
import { klipListesi } from './anim/pozlar.ts';
import type { KemikTanimi } from './anim/iskelet.ts';
import iskeletler from '../data/v3-iskelet.json';

const DOSYA = import.meta.glob('../varlik/v3/*.gzbin', { query: '?inline', import: 'default', eager: true }) as Record<string, string>;
export const bayt = (uri: string) => Uint8Array.from(atob(uri.slice(uri.indexOf(',') + 1)), (c) => c.charCodeAt(0));
async function ac(uri: string): Promise<ArrayBuffer> {
  return new Response(new Blob([bayt(uri)]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
}

export const MALZEME = {
  mat: new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.8, metalness: 0, envMapIntensity: 1 }),
  parlak: new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.28, metalness: 0.35, envMapIntensity: 1.25 }),
  isik: new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.4, emissive: 0x667788, emissiveIntensity: 0.6 }),
};
const doku = new Map<string, THREE.MeshStandardMaterial>();

export interface Insanlik { scene: THREE.Group; animations: THREE.AnimationClip[]; tanim: KemikTanimi[]; }
const sahneler = new Map<string, THREE.Group>(), klipler = new Map<string, THREE.AnimationClip[]>();

function hazirla(kok: THREE.Object3D, insanMi = false) {
  kok.traverse((o: any) => {
    if (!o.isMesh) return;
    const g: THREE.BufferGeometry = o.geometry, c = g.getAttribute('color');
    if (c && !g.userData.cozuldu) {
      const a = new Float32Array(c.count * 3);
      for (let i = 0; i < c.count; i++) { a[i * 3] = c.getX(i) ** 2; a[i * 3 + 1] = c.getY(i) ** 2; a[i * 3 + 2] = c.getZ(i) ** 2; }
      g.setAttribute('color', new THREE.BufferAttribute(a, 3)); g.userData.cozuldu = true;
    }
    const ad: string = insanMi ? 'mat' : o.material.name; // yayalar parlak metal gibi soluk görünmesin
    if (ad.startsWith('doku:')) { let m = doku.get(ad); if (!m) doku.set(ad, (m = o.material)); o.material = m; }
    else o.material = (MALZEME as any)[ad] ?? MALZEME.parlak;
    o.castShadow = o.receiveShadow = true;
  });
}

export async function yukleModeller() {
  const yukleyici = new GLTFLoader();
  await Promise.all(Object.entries(DOSYA).map(async ([yol, uri]) => {
    const ad = yol.split('/').pop()!.replace('.gzbin', '');
    const g = await yukleyici.parseAsync(await ac(uri), '');
    hazirla(g.scene, /^(Pedestrian|Suspect)/.test(ad)); sahneler.set(ad, g.scene);
  }));
}

/** Modelin kopyası (geometri ve malzemeler paylaşılır). */
export const model = (ad: string): THREE.Group => sahneler.get(ad)!.clone(true);
export const sahne = (ad: string): THREE.Group => sahneler.get(ad)!;

/** İnsan modeli, iskeleti ve o iskelete pişirilmiş klipler. Aynı ölçüdekiler klipleri paylaşır. */
export function insanlik(ad: string): Insanlik {
  const tanim = (iskeletler as unknown as Record<string, KemikTanimi[]>)[ad], anahtar = JSON.stringify(tanim);
  let k = klipler.get(anahtar);
  // klipler sürücü ölçüsüne yazıldı: V3 kalçası 4 cm daha aşağıda
  if (!k) klipler.set(anahtar, (k = klipListesi().map((c) => pisir(tanim, c.ad, c.sure, (t) => {
    const p = c.f(t); p.kalca = [p.kalca[0], p.kalca[1] - 0.045, p.kalca[2]]; return p;
  }, 20))));
  return { scene: sahneler.get(ad)!, animations: k, tanim };
}

/** Yelek cepleri, kemer ve kılıf gibi gövdeye sonradan takılmış küçük parçaları ayıklar. */
function techizatSil(geo: THREE.BufferGeometry) {
  const p = geo.getAttribute('position'), dizin = geo.index!, ata = new Int32Array(p.count).map((_, i) => i);
  const kok = (i: number): number => { while (ata[i] !== i) i = ata[i] = ata[ata[i]]; return i; };
  const birlestir = (a: number, b: number) => { ata[kok(a)] = kok(b); };
  const yer = new Map<string, number>();
  for (let i = 0; i < p.count; i++) { const k = `${p.getX(i).toFixed(3)},${p.getY(i).toFixed(3)},${p.getZ(i).toFixed(3)}`, e = yer.get(k); if (e === undefined) yer.set(k, i); else birlestir(i, e); }
  for (let i = 0; i < dizin.count; i += 3) { birlestir(dizin.getX(i), dizin.getX(i + 1)); birlestir(dizin.getX(i), dizin.getX(i + 2)); }
  const kutu = new Map<number, THREE.Box3>(), v = new THREE.Vector3();
  for (let i = 0; i < p.count; i++) { const k = kok(i); let b = kutu.get(k); if (!b) kutu.set(k, (b = new THREE.Box3())); b.expandByPoint(v.fromBufferAttribute(p, i)); }
  const at = new Set<number>(), boyut = new THREE.Vector3(), orta = new THREE.Vector3();
  for (const [k, b] of kutu) {
    b.getSize(boyut); b.getCenter(orta);
    const govdede = orta.y > 0.6 && orta.y < 1.45 && Math.abs(orta.x) < 0.24;
    if (govdede && (Math.max(boyut.x, boyut.y, boyut.z) < 0.2 || boyut.y < 0.09)) at.add(k);
  }
  const kalan: number[] = [];
  for (let i = 0; i < dizin.count; i += 3) if (!at.has(kok(dizin.getX(i)))) kalan.push(dizin.getX(i), dizin.getX(i + 1), dizin.getX(i + 2));
  geo.setIndex(kalan);
}
/** Yaya modellerinden hangileri uzun saçlı kadın. */
export const KADIN_TIP = [3, 5];
const SIVIL_RENK: Record<number, [number, number, number | null]> = { 1: [0x2f6f73, 0x2b303b, 0x22252b], 2: [0xc9a15a, 0x35476b, null], 4: [0x4a4d55, 0x1d1f25, null], 6: [0x35577f, 0x4b3f33, 0x7a1f1f] };
const siviller = new Map<number, THREE.Group>();
/**
 * Durdurulan erkek: paketin ayrıntılı polis gövdesi ve dokulu yüzü, teçhizat renkleri silinip sivil giydirilir.
 * Kadın tipleri paketin yaya modeliyle kalır.
 */
export function sivil(tip: number): Insanlik {
  if (KADIN_TIP.includes(tip)) return insanlik('Pedestrian' + tip);
  const taban = insanlik('Patrol'), t = SIVIL_RENK[tip] ? tip : 2;
  let g = siviller.get(t);
  if (!g) {
    const [gomlek, pantolon, sapka] = SIVIL_RENK[t].map((c) => (c === null ? null : new THREE.Color(c)));
    g = cloneSkeleton(taban.scene) as THREE.Group;
    const at: THREE.Object3D[] = [];
    g.traverse((o: any) => {
      if (!o.isMesh || !o.geometry.getAttribute('color')) return; // yüz ve gözler dokulu kalır
      const geo: THREE.BufferGeometry = o.geometry.clone(), p = geo.getAttribute('position'), c = geo.getAttribute('color');
      geo.computeBoundingBox();
      const kafada = geo.boundingBox!.min.y > 1.6;
      if (kafada && !sapka) { at.push(o); return; } // şapkasız
      if (!kafada) techizatSil(geo);
      for (let i = 0; i < c.count; i++) {
        const x = p.getX(i), r = c.getX(i), yesil = c.getY(i), b = c.getZ(i), y = p.getY(i);
        if (!kafada && r > 0.2 && yesil > r * 0.42 && yesil < r * 0.85 && b > r * 0.22 && b < yesil) continue; // ten
        if (!kafada && Math.abs(x) > 0.23 && y > 0.6 && y < 0.95) { c.setXYZ(i, 0.42, 0.24, 0.16); continue; } // eldiven yerine el
        const renk = kafada ? sapka! : y < 0.11 ? null : y < 0.99 ? pantolon! : gomlek!;
        if (renk) c.setXYZ(i, renk.r, renk.g, renk.b); else c.setXYZ(i, 0.02, 0.018, 0.016);
      }
      o.geometry = geo; o.material = MALZEME.mat;
    });
    for (const o of at) o.removeFromParent();
    siviller.set(t, g);
  }
  return { scene: g, animations: taban.animations, tanim: taban.tanim };
}
