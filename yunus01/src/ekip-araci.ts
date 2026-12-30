// Tourneo ekip otosu: açılan kapılar, iç döşeme, direksiyon, emniyet kemerleri ve tepe lambası.
import * as THREE from 'three';
import { KOLTUK, TABAN } from './anim/arac-poz.ts';

export type Kapi = 'OnSol' | 'OnSag' | 'ArkaSol' | 'ArkaSag';
export interface EkipAraci {
  kok: THREE.Group;
  /** a: 0 kapalı, 1 açık */
  kapi(ad: Kapi, a: number): void;
  kemer(i: number, takili: boolean): void;
  guncelle(d: { fren: boolean; sinyal: number; gece: boolean; t: number; v?: number; dire?: number; cakar?: boolean }): void;
}
const MENTESE: Record<Kapi, [number, number]> = { OnSol: [0.93, 0.93], OnSag: [-0.93, 0.93], ArkaSol: [0.93, 0.05], ArkaSag: [-0.93, 0.05] };

export function ekipAraci(sahne: { scene: THREE.Group }): EkipAraci {
  const kok = new THREE.Group(), m = sahne.scene.clone(true);
  kok.add(m); m.updateMatrixWorld(true);
  const mavi: THREE.MeshStandardMaterial[] = [], kirmizi: THREE.MeshStandardMaterial[] = [];
  const kopya = new Map<THREE.Material, THREE.Material>();
  m.traverse((o: any) => {
    if (!o.isMesh) return;
    o.castShadow = o.receiveShadow = true;
    let mat: THREE.MeshStandardMaterial = o.material, k = kopya.get(mat) as THREE.MeshStandardMaterial | undefined;
    if (!k) {
      k = mat.clone(); k.envMapIntensity = 1.2; kopya.set(mat, k);
      if (k.name === 'Smoke') { k.transparent = true; k.opacity = 0.42; k.depthWrite = false; k.roughness = 0.08; }
      else if (k.name === 'Blue') { mavi.push(k); k.emissive.set(0x1550ff); }
      else if (k.name === 'Red') { kirmizi.push(k); k.emissive.set(0xff1520); }
      else k.side = THREE.DoubleSide; // kapı açılınca içi görünür
    }
    o.material = k; if (k.transparent) o.castShadow = false;
  });
  // kapılar menteşe düğümlerine asılır (nicemlenmiş düğümlerin kendi dönüşümü bozulmasın)
  const kapilar = {} as Record<Kapi, THREE.Group>;
  for (const [ad, [x, z]] of Object.entries(MENTESE) as [Kapi, [number, number]][]) {
    const g = new THREE.Group(); g.position.set(x, 0, z); kok.add(g); g.updateMatrixWorld(true);
    const k = m.getObjectByName('Kapi' + ad); if (k) g.attach(k);
    kapilar[ad] = g;
  }
  const tekerler = ['Wheel_LF', 'Wheel_RF', 'Wheel_LB', 'Wheel_RB'].map((ad) => {
    const t = m.getObjectByName(ad)!, g = new THREE.Group(); g.position.copy(t.position); m.add(g); t.position.set(0, 0, 0); g.add(t); return g;
  });
  // ---- iç mekân ----
  const std = (renk: number, p = 0.8) => new THREE.MeshStandardMaterial({ color: renk, roughness: p });
  const doseme = std(0x1b1d22), koltuk = std(0x2b3040), ic = std(0x3a3d44);
  const kutu = (w: number, h: number, d: number, x: number, y: number, z: number, mat: THREE.Material = koltuk, rx = 0) => { const o = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat); o.position.set(x, y, z); o.rotation.x = rx; o.receiveShadow = true; kok.add(o); return o; };
  kutu(1.7, 0.04, 2.3, 0, TABAN - 0.03, -0.25, doseme);
  for (const [x, z] of [[KOLTUK.x, KOLTUK.on], [-KOLTUK.x, KOLTUK.on]]) { kutu(0.5, 0.13, 0.46, x, 0.67, z - 0.02); kutu(0.48, 0.66, 0.1, x, 1.03, z - 0.3, koltuk, -0.1); kutu(0.22, 0.16, 0.08, x, 1.48, z - 0.34); kutu(0.44, 0.18, 0.4, x, 0.52, z - 0.05, doseme); }
  kutu(1.55, 0.13, 0.46, 0, 0.67, KOLTUK.arka - 0.02); kutu(1.55, 0.62, 0.1, 0, 1.02, KOLTUK.arka - 0.29, koltuk, -0.1);
  kutu(1.66, 0.22, 0.3, 0, 0.98, 0.86, ic); kutu(0.3, 0.3, 0.5, 0, 0.68, 0.55, ic); kutu(0.3, 0.16, 0.03, 0, 1.02, 0.7, std(0x1d6b8f, 0.3));
  const volan = new THREE.Group(); volan.position.set(KOLTUK.x, 1.1, KOLTUK.on + 0.45); volan.rotation.x = -0.35;
  const simit = new THREE.Mesh(new THREE.TorusGeometry(0.18, 0.022, 8, 28), std(0x101114, 0.6));
  volan.add(simit, new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.035, 0.02), doseme)); kok.add(volan);
  // emniyet kemerleri: omuzdan karşı kalçaya
  const bant = std(0x15161a, 0.7);
  const kemerler = [[KOLTUK.x, KOLTUK.on, 1], [-KOLTUK.x, KOLTUK.on, -1], [KOLTUK.x, KOLTUK.arka, 1], [-KOLTUK.x, KOLTUK.arka, -1]].map(([x, z, yan]) => {
    const g = new THREE.Group(), a = new THREE.Vector3(x + yan * 0.2, 1.36, z - 0.02), b = new THREE.Vector3(x - yan * 0.17, 0.86, z + 0.12), orta = a.clone().lerp(b, 0.5); orta.z += 0.09;
    for (const [p, q] of [[a, orta], [orta, b]]) { const s = new THREE.Mesh(new THREE.BoxGeometry(0.05, p.distanceTo(q), 0.008), bant); s.position.copy(p).lerp(q, 0.5); s.lookAt(s.position.clone().add(new THREE.Vector3(0, 0, 1))); s.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), q.clone().sub(p).normalize()); g.add(s); }
    kok.add(g); return g;
  });
  return {
    kok,
    kapi(ad, a) {
      const g = kapilar[ad], yan = MENTESE[ad][0] > 0 ? 1 : -1, z0 = MENTESE[ad][1];
      if (ad.startsWith('On')) g.rotation.y = -yan * a * 1.15;
      else { g.position.z = z0 - a * 0.82; g.position.x = yan * (0.93 + Math.min(1, a * 4) * 0.09); } // sürgülü kapı
    },
    kemer(i, v) { kemerler[i].visible = v; },
    guncelle(d) {
      for (const g of tekerler) g.rotation.x += (d.v || 0) / 0.34 / 60;
      tekerler[0].rotation.y = tekerler[1].rotation.y = -(d.dire || 0) * 0.45;
      volan.rotation.z = (d.dire || 0) * 1.6;
      const yak = d.cakar ?? false, f = (d.t * 2.2) % 1, cift = (x: number) => (yak && ((x > 0 ? f < 0.5 : f >= 0.5) && (d.t * 17) % 1 < 0.6) ? 9 : yak ? 0.15 : 0);
      for (const k of mavi) k.emissiveIntensity = cift(1);
      for (const k of kirmizi) k.emissiveIntensity = cift(-1);
    },
  };
}

/** Çakar ışığının çevreye yansıması: sahnede sabit iki ışık, en yakın çakarlı araca taşınır. */
export class CakarIsigi {
  private m = new THREE.PointLight(0x2a5cff, 0, 26, 1.6); private k = new THREE.PointLight(0xff2a30, 0, 26, 1.6);
  constructor(sahne: THREE.Scene) { sahne.add(this.m, this.k); }
  guncelle(yer: { x: number; z: number; a: number; y?: number } | null, t: number, gece: boolean) {
    const f = (t * 2.2) % 1, g = (gece ? 46 : 16) * ((t * 17) % 1 < 0.6 ? 1 : 0.25);
    this.m.intensity = yer && f < 0.5 ? g : 0; this.k.intensity = yer && f >= 0.5 ? g : 0;
    if (yer) { const sx = Math.cos(yer.a) * 0.6, sz = -Math.sin(yer.a) * 0.6, y = yer.y ?? 2.3; this.m.position.set(yer.x + sx, y, yer.z + sz); this.k.position.set(yer.x - sx, y, yer.z - sz); }
  }
}
