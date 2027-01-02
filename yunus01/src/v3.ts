// V3 paketinin modelleri: tools/v3.mjs çıktısı (gzip'li GLB) tarayıcıda açılır.
// Köşe renkleri karekök ile saklandığı için burada karesi alınır; malzemeler bütün modellerde ortaktır.
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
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

function hazirla(kok: THREE.Object3D) {
  kok.traverse((o: any) => {
    if (!o.isMesh) return;
    const g: THREE.BufferGeometry = o.geometry, c = g.getAttribute('color');
    if (c && !g.userData.cozuldu) {
      const a = new Float32Array(c.count * 3);
      for (let i = 0; i < c.count; i++) { a[i * 3] = c.getX(i) ** 2; a[i * 3 + 1] = c.getY(i) ** 2; a[i * 3 + 2] = c.getZ(i) ** 2; }
      g.setAttribute('color', new THREE.BufferAttribute(a, 3)); g.userData.cozuldu = true;
    }
    const ad: string = o.material.name;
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
    hazirla(g.scene); sahneler.set(ad, g.scene);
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
