// Dış varlıklar: motor modeli (kullanıcıya ait) ve Poly Haven CC0 dokuları/gökyüzü. Hepsi pakete gömülür.
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { HDRLoader } from 'three/examples/jsm/loaders/HDRLoader.js';
import motorGlb from '../varlik/yunus.glb?inline';
import surucuGlb from '../varlik/YunusSurucu.glb?inline';
import maviGlb from '../varlik/PolisMavi.glb?inline';
import tourneoGlb from '../varlik/TourneoPolis.glb?inline';
import gokHdr from '../varlik/web/gok.hdr?inline';
import asfaltR from '../varlik/web/asfalt_renk.jpg?inline';
import asfaltN from '../varlik/web/asfalt_normal.jpg?inline';
import kaldirimR from '../varlik/web/kaldirim_renk.jpg?inline';
import kaldirimN from '../varlik/web/kaldirim_normal.jpg?inline';
import sivaR from '../varlik/web/siva_renk.jpg?inline';
import sivaN from '../varlik/web/siva_normal.jpg?inline';
import cimR from '../varlik/web/cim_renk.jpg?inline';
import cimN from '../varlik/web/cim_normal.jpg?inline';
import betonR from '../varlik/web/beton_renk.jpg?inline';
import betonN from '../varlik/web/beton_normal.jpg?inline';
import kiremitR from '../varlik/web/kiremit_renk.jpg?inline';
import kiremitN from '../varlik/web/kiremit_normal.jpg?inline';

const ham = (uri: string) => Uint8Array.from(atob(uri.slice(uri.indexOf(',') + 1)), (c) => c.charCodeAt(0)).buffer;
async function doku(uri: string, renk: boolean) {
  const im = new Image(); im.src = uri; await im.decode();
  const t = new THREE.Texture(im); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 8; t.needsUpdate = true;
  if (renk) t.colorSpace = THREE.SRGBColorSpace;
  return t;
}
export interface Varlik {
  motor: THREE.Group; surucu: { scene: THREE.Group; animations: THREE.AnimationClip[] }; mavi: { scene: THREE.Group; animations: THREE.AnimationClip[] }; tourneo: { scene: THREE.Group }; gok: THREE.DataTexture; gunesYonu: THREE.Vector3;
  d: Record<'asfalt' | 'kaldirim' | 'siva' | 'cim' | 'beton' | 'kiremit', { renk: THREE.Texture; normal: THREE.Texture }>;
}
export async function yukleVarlik(): Promise<Varlik> {
  const cift = async (r: string, n: string) => ({ renk: await doku(r, true), normal: await doku(n, false) });
  const [asfalt, kaldirim, siva, cim, beton, kiremit] = await Promise.all([cift(asfaltR, asfaltN), cift(kaldirimR, kaldirimN), cift(sivaR, sivaN), cift(cimR, cimN), cift(betonR, betonN), cift(kiremitR, kiremitN)]);
  const g = await new GLTFLoader().parseAsync(ham(motorGlb), '');
  const surucu = await new GLTFLoader().parseAsync(ham(surucuGlb), '');
  const mavi = await new GLTFLoader().parseAsync(ham(maviGlb), ''), tourneo = await new GLTFLoader().parseAsync(ham(tourneoGlb), '');
  const h = new HDRLoader().setDataType(THREE.FloatType).parse(ham(gokHdr)) as any;
  // güneşin yönü: en parlak piksel
  const v: Float32Array = h.data; let en = 0, ei = 0;
  for (let i = 0; i < v.length; i += 4) { const p = v[i] + v[i + 1] + v[i + 2]; if (p > en) { en = p; ei = i / 4; } }
  const yukseklik = (0.5 - Math.floor(ei / h.width) / h.height) * Math.PI, aci = ((ei % h.width) / h.width - 0.5) * Math.PI * 2;
  // güneş diski ayrıca yönlü ışıkla verildiği için ortam haritasında kırpılır
  for (let i = 0; i < v.length; i++) if (v[i] > 6) v[i] = 6;
  const gok = new THREE.DataTexture(v, h.width, h.height, THREE.RGBAFormat, THREE.FloatType);
  gok.mapping = THREE.EquirectangularReflectionMapping; gok.colorSpace = THREE.LinearSRGBColorSpace; gok.magFilter = gok.minFilter = THREE.LinearFilter; gok.flipY = true; gok.needsUpdate = true;
  return { motor: g.scene, surucu, mavi, tourneo, gok, gunesYonu: new THREE.Vector3(Math.cos(aci) * Math.cos(yukseklik), Math.sin(yukseklik), Math.sin(aci) * Math.cos(yukseklik)), d: { asfalt, kaldirim, siva, cim, beton, kiremit } };
}
