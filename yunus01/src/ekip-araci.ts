// V3 ekip otosu (asayiş / trafik): açılan kapılar, iç döşeme, direksiyon, emniyet kemerleri ve tepe lambası.
import * as THREE from 'three';
import { KOLTUK, TABAN } from './anim/arac-poz.ts';
import { model as v3Model } from './v3.ts';
import { olcu, cakarMalzemesi } from './model.ts';

export type Kapi = 'OnSol' | 'OnSag' | 'ArkaSol' | 'ArkaSag';
export interface EkipAraci {
  kok: THREE.Group;
  /** a: 0 kapalı, 1 açık */
  kapi(ad: Kapi, a: number): void;
  kemer(i: number, takili: boolean): void;
  guncelle(d: { fren: boolean; sinyal: number; gece: boolean; t: number; v?: number; dire?: number; cakar?: boolean }): void;
}
const MENTESE: Record<Kapi, [number, number]> = { OnSol: [0.93, 0.93], OnSag: [-0.93, 0.93], ArkaSol: [0.93, 0.05], ArkaSag: [-0.93, 0.05] };

/** V3 gövdesinin kapı bölgesindeki üçgenleri menteşeli gruplara ayırır (bir model için bir kez). */
const kesik = new Map<string, Record<string, THREE.Group>>();
function kapilariKes(ad: string) {
  let h = kesik.get(ad); if (h) return h;
  const kaynak = v3Model(ad), olc = 4.5 / (olcu(ad).max.z - olcu(ad).min.z);
  kaynak.scale.setScalar(olc); kaynak.updateMatrixWorld(true);
  const parcalar: Record<string, THREE.Group> = { OnSol: new THREE.Group(), OnSag: new THREE.Group(), ArkaSol: new THREE.Group(), ArkaSag: new THREE.Group(), govde: new THREE.Group() };
  kaynak.getObjectByName('Body')!.traverse((o: any) => {
    if (!o.isMesh) return;
    const g: THREE.BufferGeometry = o.geometry, p = g.getAttribute('position'), ix = g.index!, sec: Record<string, number[]> = { OnSol: [], OnSag: [], ArkaSol: [], ArkaSag: [], govde: [] };
    const v = new THREE.Vector3();
    for (let i = 0; i < ix.count; i += 3) {
      const u = [ix.getX(i), ix.getX(i + 1), ix.getX(i + 2)]; let x = 0, y = 0, z = 0;
      for (const j of u) { v.fromBufferAttribute(p, j).applyMatrix4(o.matrixWorld); x += v.x / 3; y += v.y / 3; z += v.z / 3; }
      const kapi = Math.abs(x) > 0.72 && y > 0.42 && y < 1.82 && z > -0.95 && z < 0.95 ? (z > 0.04 ? 'On' : 'Arka') + (x > 0 ? 'Sol' : 'Sag') : 'govde';
      sec[kapi].push(...u);
    }
    for (const [k, u] of Object.entries(sec)) {
      if (!u.length) continue;
      const yeni = new THREE.BufferGeometry(); for (const [n, a] of Object.entries(g.attributes)) yeni.setAttribute(n, a as THREE.BufferAttribute); yeni.setIndex(u);
      const m = new THREE.Mesh(yeni, o.material); m.applyMatrix4(o.matrixWorld); m.castShadow = m.receiveShadow = true; parcalar[k].add(m);
    }
  });
  kesik.set(ad, (h = parcalar)); return h;
}

export function ekipAraci(ad: 'Police' | 'TrafficCar'): EkipAraci {
  const kok = new THREE.Group(), kesilmis = kapilariKes(ad), tum = v3Model(ad), olc = 4.5 / (olcu(ad).max.z - olcu(ad).min.z);
  tum.scale.setScalar(olc); tum.getObjectByName('Body')!.removeFromParent(); kok.add(tum, kesilmis.govde.clone());
  const [kirmizi, mavi] = cakarMalzemesi(tum);
  // kapılar menteşe düğümlerine asılır; açılınca görünen yüz için iç kaplama eklenir
  const kapilar = {} as Record<Kapi, THREE.Group>;
  const icKaplama = new THREE.MeshStandardMaterial({ color: 0x23262d, roughness: 0.9, side: THREE.DoubleSide });
  for (const [k, [x, z]] of Object.entries(MENTESE) as [Kapi, [number, number]][]) {
    const g = new THREE.Group(); g.position.set(x, 0, z); const ic = kesilmis[k].clone(); ic.position.set(-x, 0, -z); g.add(ic);
    const pano = new THREE.Mesh(new THREE.PlaneGeometry(0.86, 0.6), icKaplama); pano.rotation.y = Math.PI / 2; pano.position.set(-Math.sign(x) * 0.08, 0.82, -0.44); g.add(pano);
    kok.add(g); kapilar[k] = g;
  }
  const tekerler = ['FrontL', 'FrontR', 'RearL', 'RearR'].map((n) => tum.getObjectByName(n)!);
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
      for (const g of tekerler.slice(0, 2)) { g.rotation.order = 'YXZ'; g.rotation.y = -(d.dire || 0) * 0.45; }
      volan.rotation.z = (d.dire || 0) * 1.6;
      const yak = d.cakar ?? false, f = (d.t * 2.2) % 1, cift = (x: number) => (yak && ((x > 0 ? f < 0.5 : f >= 0.5) && (d.t * 17) % 1 < 0.6) ? 9 : yak ? 0.15 : 0);
      mavi.emissiveIntensity = cift(1); kirmizi.emissiveIntensity = cift(-1);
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
