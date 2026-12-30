// Poz fonksiyonlarını three.js animasyon klibine pişirir.
import * as THREE from 'three';
import { Iskelet, type KemikTanimi, type Poz } from './iskelet.ts';

export function pisir(tanim: KemikTanimi[], ad: string, sure: number, f: (t: number) => Poz, hz = 30): THREE.AnimationClip {
  const is = new Iskelet(tanim), n = Math.max(2, Math.ceil(sure * hz) + 1), zaman = new Float32Array(n);
  const q = is.adlar.map(() => new Float32Array(n * 4)), kalca = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) {
    const t = (i / (n - 1)) * sure; zaman[i] = t; is.coz(f(t));
    is.q.forEach((x, k) => x.toArray(q[k], i * 4)); is.p[0].toArray(kalca, i * 3);
  }
  const izler: THREE.KeyframeTrack[] = is.adlar.map((a, k) => new THREE.QuaternionKeyframeTrack(a + '.quaternion', zaman as any, q[k] as any));
  izler.push(new THREE.VectorKeyframeTrack('kalca.position', zaman as any, kalca as any));
  return new THREE.AnimationClip(ad, sure, izler);
}
