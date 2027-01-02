// Oyundaki iskeletli polis: AnimationMixer ile alt ve üst beden ayrı karıştırılır; motosiklet üstünde ve
// iniş-binişte pozlar canlı çözülür. Telsiz tek bir nesnedir: ya kemerdedir ya sağ elde.
import * as THREE from 'three';
import { clone } from 'three/examples/jsm/utils/SkeletonUtils.js';
import { Iskelet, type KemikTanimi, type Poz } from './iskelet.ts';
import { YURUYUS, cevrimYolu, JESTLER, BOSTA, TELSIZ_KEMER } from './pozlar.ts';

const ALT = /^(kalca|bacak|ayak)/;
export interface Hareket { ileri: number; yanal: number; havada: boolean; sendele: number; frenT: number; yorgun: boolean; kovalama: boolean; donus: number;
  /** Üst bedende tutulan duruş (eller havada, kelepçeli, not yazma...). */
  ust?: string; }
export interface Secenek { telsiz?: boolean; kemer?: [number, number, number]; sivil?: { gomlek: number; pantolon: number; sac: number; ten: number }; bosta?: string[]; }
/** Ekip polislerinin boştayken rastgele yaptıkları; sivillerde liste boştur. */
export const POLIS_BOSTA = ['LookAround', 'CheckBelt', 'ShiftWeight', 'Shoulders', 'Watch', 'HandsBehind', 'HandsBelt', 'ArmsCross', 'Notes', 'Tablet', 'TelsizDinle'];
const DONGU = ['Idle', 'Exhausted', 'RadioTalk', 'RadioListen', 'Talk', 'Notes', 'Tablet'];
const UZUN = ['HandsBehind', 'HandsBelt', 'ArmsCross'];
export const DURGUN: Hareket = { ileri: 0, yanal: 0, havada: false, sendele: 0, frenT: 0, yorgun: false, kovalama: false, donus: 0 };
type Telsiz = { asama: 'cek' | 'konus' | 'dinle' | 'tak'; t: number; konus: number; dinle: number; cevapOl?: () => void; bitti?: () => void };

export function telsizYap() {
  const g = new THREE.Group(); g.name = 'telsiz';
  const m = (renk: number, p = 0.55, metal = 0.2) => new THREE.MeshStandardMaterial({ color: renk, roughness: p, metalness: metal });
  const govde = m(0x101114, 0.5), ek = m(0x26282d, 0.35, 0.5);
  const ekle = (geo: THREE.BufferGeometry, mat: THREE.Material, x: number, y: number, z: number) => { const o = new THREE.Mesh(geo, mat); o.position.set(x, y, z); o.castShadow = true; g.add(o); return o; };
  const K = (w: number, h: number, d: number) => new THREE.BoxGeometry(w, h, d), S = (r: number, h: number) => new THREE.CylinderGeometry(r, r, h, 10);
  ekle(K(0.062, 0.135, 0.036), govde, 0, 0, 0);
  ekle(S(0.0065, 0.085), ek, -0.018, 0.108, 0); ekle(S(0.0085, 0.02), govde, -0.018, 0.15, 0); // anten
  ekle(S(0.011, 0.022), ek, 0.018, 0.078, 0); // kanal düğmesi
  ekle(K(0.044, 0.03, 0.004), new THREE.MeshBasicMaterial({ color: 0x2f9e6a }), 0, 0.032, 0.019); // ekran
  for (let i = 0; i < 5; i++) ekle(K(0.042, 0.0045, 0.004), ek, 0, -0.006 - i * 0.012, 0.019); // hoparlör ızgarası
  ekle(K(0.008, 0.045, 0.022), ek, 0.035, 0.012, 0); // konuşma düğmesi
  const led = ekle(S(0.0055, 0.006), new THREE.MeshBasicMaterial({ color: 0x3a0606 }), 0.004, 0.07, 0.004);
  ekle(K(0.03, 0.05, 0.008), ek, 0, 0.02, -0.022); // kemer klipsi
  return { g, led: led.material as THREE.MeshBasicMaterial };
}

export class Karakter {
  kok = new THREE.Group(); ic = new THREE.Group();
  private model: THREE.Object3D; private kemik: THREE.Object3D[]; private is: Iskelet;
  private mixer: THREE.AnimationMixer; private alt = new Map<string, THREE.AnimationAction>(); private ust = new Map<string, THREE.AnimationAction>();
  private agirlikAlt = new Map<string, number>(); private agirlikUst = new Map<string, number>();
  private faz = 0; private t = 0; private jest: { ad: string; t: number } | null = null; private bostaT = 4; private frenT = -1; private inisT = -1; private zipT = -1; private sendT = -1;
  private canli = false; private onceki: THREE.Quaternion[]; private oncekiP = new THREE.Vector3(); private gecisT = 1;
  private bakYaw = 0; private bakPitch = 0;
  telsiz = telsizYap(); tel: Telsiz | null = null; private elde = false;
  adimSesi: (kosu: number) => void = () => {};
  private ustAd = ''; private ustT = 0; private bostaListe: string[]; private kemerYeri: [number, number, number];

  constructor(gltf: { scene: THREE.Object3D; animations: THREE.AnimationClip[] }, tanim: KemikTanimi[], sec: Secenek = {}) {
    const telsizli = sec.telsiz !== false;
    this.bostaListe = sec.bosta || BOSTA; this.kemerYeri = sec.kemer || TELSIZ_KEMER;
    this.model = clone(gltf.scene);
    const at: THREE.Object3D[] = [];
    this.model.traverse((o: any) => {
      if (!o.isMesh) return;
      o.castShadow = o.receiveShadow = true; o.frustumCulled = false; o.material.envMapIntensity = 1.2;
      const v = sec.sivil; if (!v) return;
      const ad: string = o.material.name;
      if (ad.startsWith('rozet:') || ad.startsWith('kemer:')) { at.push(o); return; }
      const renk = ad === 'M244582' || ad === 'M193365' || ad === 'M172339' ? v.gomlek : ad === 'M181e2c' ? v.pantolon : ad === 'M241d20' ? v.sac : ad === 'Md89570' ? v.ten : undefined;
      if (renk !== undefined) { o.material = o.material.clone(); o.material.color.set(renk); }
    });
    for (const o of at) o.removeFromParent();
    this.kaskKapali(false);
    this.kok.add(this.ic); this.ic.add(this.model);
    this.is = new Iskelet(tanim);
    this.kemik = this.is.adlar.map((a) => this.model.getObjectByName(a)!);
    this.onceki = this.kemik.map((k) => k.quaternion.clone());
    this.mixer = new THREE.AnimationMixer(this.model);
    for (const k of gltf.animations) {
      for (const [harita, altMi] of [[this.alt, true], [this.ust, false]] as const) {
        const a = this.mixer.clipAction(new THREE.AnimationClip(k.name + (altMi ? ':alt' : ':ust'), k.duration, k.tracks.filter((iz) => ALT.test(iz.name) === altMi)));
        a.play(); a.setEffectiveWeight(0); a.timeScale = 0; harita.set(k.name, a);
      }
    }
    if (telsizli) { this.telsizYerlestir(false); } else this.telsiz.g.visible = false;
  }
  /** Sürüşte kapalı vizörlü kask; yaya iken yüz görünür. */
  kaskKapali(v: boolean) {
    const kapali = this.model.getObjectByName('basKapali'), acik = this.model.getObjectByName('bas');
    if (kapali && acik) { kapali.visible = v; acik.visible = !v; }
  }
  /** Kask kamerasında kendi başı çizilmez. */
  basGoster(v: boolean) { if (!v) { const a = this.model.getObjectByName('bas'), k = this.model.getObjectByName('basKapali'); if (a) a.visible = false; if (k) k.visible = false; } }
  private kemikNo(ad: string) { return this.kemik[this.is.no[ad]]; }
  private telsizYerlestir(elde: boolean) {
    this.elde = elde; const g = this.telsiz.g;
    if (elde) {
      const el = this.is.no.elR, k = this.kemik[el];
      // çene önündeki el açısında telsiz dik dursun
      const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(-0.9, 0.55, -0.35, 'YXZ')).invert().multiply(new THREE.Quaternion().setFromEuler(new THREE.Euler(-0.15, 0.25, 0.3)));
      k.add(g); g.quaternion.copy(q); g.position.set(0.006, -0.012, 0.062);
    } else {
      const k = this.kemikNo('kalca'), b = this.is.bag[this.is.no.kalca];
      k.add(g); g.position.set(this.kemerYeri[0] - 0.005 - b.x, this.kemerYeri[1] - 0.01 - b.y, this.kemerYeri[2] + 0.055 - b.z); g.rotation.set(0, -0.35, 0);
    }
  }
  get telsizElde() { return this.elde; }
  telsizKonus(konus: number, dinle: number, cevapOl?: () => void, bitti?: () => void) {
    if (this.tel) return false;
    this.jest = null; this.tel = { asama: 'cek', t: 0, konus, dinle, cevapOl, bitti }; return true;
  }
  telsizIptal() { this.tel = null; this.telsizYerlestir(false); this.telsiz.led.color.set(0x3a0606); }
  jestYap(ad: string) { if (this.tel) return; this.jest = { ad, t: 0 }; }
  private telsizAdim(dt: number): [string, number] | null {
    const s = this.tel; if (!s) return null;
    s.t += dt;
    if (s.asama === 'cek') { if (s.t >= 0.6 && !this.elde) this.telsizYerlestir(true); if (s.t >= 1.1) { s.asama = 'konus'; s.t = 0; } }
    else if (s.asama === 'konus') { if (s.t >= s.konus) { s.asama = 'dinle'; s.t = 0; s.cevapOl?.(); } }
    else if (s.asama === 'dinle') { if (s.t >= s.dinle) { s.asama = 'tak'; s.t = 0; } }
    else { if (s.t >= 0.62 && this.elde) this.telsizYerlestir(false); if (s.t >= 1.15) { this.tel = null; s.bitti?.(); return null; } }
    this.telsiz.led.color.set(s.asama === 'konus' ? 0xff2018 : 0x3a0606);
    return [{ cek: 'RadioDraw', konus: 'RadioTalk', dinle: 'RadioListen', tak: 'RadioHolster' }[s.asama], s.t];
  }

  private fotograf() { this.kemik.forEach((k, i) => this.onceki[i].copy(k.quaternion)); this.oncekiP.copy(this.kemik[0].position); this.gecisT = 0; }

  /** Canlı poz (motosiklet üstü, iniş-biniş). */
  poz(p: Poz, dt: number) {
    if (!this.canli) { this.canli = true; this.fotograf(); this.jest = null; for (const a of [...this.alt.values(), ...this.ust.values()]) a.setEffectiveWeight(0); this.agirlikAlt.clear(); this.agirlikUst.clear(); this.mixer.update(0); }
    const tel = this.telsizAdim(dt);
    this.is.coz(p);
    this.kemik.forEach((k, i) => k.quaternion.copy(this.is.q[i])); this.kemik[0].position.copy(this.is.p[0]);
    if (tel) this.telsizUstPoz(tel);
    this.son(dt);
  }
  /** Motosiklet üstünde telsiz: sağ kol ve baş telsiz klibinden alınır. */
  private telsizUstPoz([ad, t]: [string, number]) {
    const iz = this.ust.get(ad)!.getClip().tracks;
    for (const tr of iz) {
      const [k] = tr.name.split('.'); if (!/^(kopruR|kolUstR|kolAltR|elR|parmakR|basparmakR|boyun|kafa)/.test(k)) continue;
      const n = tr.times.length, sure = tr.times[n - 1], u = ad === 'RadioTalk' || ad === 'RadioListen' ? t % sure : Math.min(t, sure), i = Math.min(n - 1, Math.round((u / sure) * (n - 1)));
      this.kemikNo(k).quaternion.fromArray(tr.values as any, i * 4).normalize();
    }
  }

  /** Yaya hareketi: hızdan klip karışımı seçilir; adım fazı alınan yola bağlıdır, ayak kaymaz. */
  hareket(h: Hareket, dt: number) {
    if (this.canli) { this.canli = false; this.fotograf(); }
    this.t += dt;
    const hiz = Math.hypot(h.ileri, h.yanal), alt = new Map<string, number>();
    const koy = (ad: string, w: number) => w > 0.001 && alt.set(ad, (alt.get(ad) || 0) + w);
    let yol = 1.2;
    if (h.havada) this.zipT = this.zipT < 0 ? 0 : this.zipT + dt;
    else if (this.zipT >= 0) { this.zipT = -1; this.inisT = 0; }
    if (this.inisT >= 0 && (this.inisT += dt) > 0.35) this.inisT = -1;
    this.sendT = h.sendele > 0 ? (this.sendT < 0 ? 0 : this.sendT + dt) : -1;
    this.frenT = h.frenT > 0 ? (this.frenT < 0 ? 0 : this.frenT + dt) : -1;
    let tek: [string, number] | null = this.sendT >= 0 ? ['Stumble', this.sendT] : h.havada ? ['Jump', this.zipT] : this.inisT >= 0 && hiz < 1.5 ? ['Land', this.inisT] : this.frenT >= 0 && hiz < 3.6 ? ['Stop', this.frenT] : null;
    if (tek) koy(tek[0], 1);
    else {
      // yön bileşenleri
      const yanP = Math.min(1, Math.abs(h.yanal) / (hiz || 1)), ileriHiz = Math.abs(h.ileri);
      const hareketli = Math.min(1, hiz / 0.35);
      if (hareketli < 1) koy(h.donus > 0.4 ? 'TurnLeft' : h.donus < -0.4 ? 'TurnRight' : h.yorgun ? 'Exhausted' : 'Idle', 1 - hareketli);
      if (hareketli > 0) {
        if (yanP > 0.7) { koy(h.yanal > 0 ? 'StrafeLeft' : 'StrafeRight', hareketli); }
        else if (h.ileri < 0) koy('WalkBack', hareketli);
        else {
          const sira: [string, number][] = [['Walk', 1.4], ['FastWalk', 2.4], ['Jog', 3.4], [h.kovalama ? 'Chase' : 'Sprint', 5.0]];
          if (ileriHiz <= sira[0][1]) koy('Walk', hareketli);
          else if (ileriHiz >= 5.0) koy(sira[3][0], hareketli);
          else for (let i = 1; i < 4; i++) if (ileriHiz < sira[i][1]) { const u = (ileriHiz - sira[i - 1][1]) / (sira[i][1] - sira[i - 1][1]); koy(sira[i - 1][0], (1 - u) * hareketli); koy(sira[i][0], u * hareketli); break; }
        }
      }
      let top = 0, w = 0;
      for (const [ad, g] of alt) { const a = YURUYUS[ad === 'Chase' ? 'Sprint' : ad]; if (a) { top += cevrimYolu(a) * g; w += g; } }
      if (w) yol = top / w;
    }
    const once = this.faz;
    if (hiz > 0.15 && !tek) this.faz = (this.faz + (hiz * dt) / yol) % 1;
    if (hiz > 0.4 && !tek && !h.havada && Math.floor(once * 2) !== Math.floor(this.faz * 2)) this.adimSesi(Math.min(1, hiz / 5));
    // üst beden: telsiz > jest > boşta > hareket
    let ust: [string, number] | null = this.telsizAdim(dt);
    if ((h.ust || '') !== this.ustAd) { this.ustAd = h.ust || ''; this.ustT = 0; }
    if (!ust && h.ust && this.ust.has(h.ust)) { this.ustT += dt; this.jest = null; ust = [h.ust, this.ustT]; }
    const bosta = hiz < 0.15 && !h.havada && !this.tel;
    if (!ust && this.jest) { const j = JESTLER[this.jest.ad], sure = this.jest.ad === 'ShiftWeight' ? 5.2 : this.jest.ad === 'TelsizDinle' ? 2.6 : UZUN.includes(this.jest.ad) ? 8 : j.sure; this.jest.t += dt; if (this.jest.t >= sure) this.jest = null; else ust = [this.jest.ad === 'TelsizDinle' ? 'RadioListen' : this.jest.ad, this.jest.t]; }
    if (bosta && !this.jest && !h.yorgun && !h.ust && this.bostaListe.length) { if ((this.bostaT -= dt) <= 0) { this.bostaT = 4 + Math.random() * 7; const ad = this.bostaListe[Math.floor(Math.random() * this.bostaListe.length)]; if (ad !== 'TelsizDinle') this.jest = { ad, t: 0 }; } } else if (!bosta) { this.bostaT = 4; if (this.jest && hiz > 1.6) this.jest = null; }
    const beden = this.jest && bosta && this.jest.ad === 'ShiftWeight' ? 'ShiftWeight' : null;
    if (beden) { alt.clear(); alt.set(beden, 1); tek = [beden, this.jest!.t]; }
    const sureli = (a: THREE.AnimationAction, ad: string, t: number) => { const s = a.getClip().duration; return DONGU.includes(ad) ? t % s : Math.min(t, s - 0.001); };
    const uygula = (hedef: Map<string, number>, simdi: Map<string, number>, harita: Map<string, THREE.AnimationAction>, ozel: [string, number] | null) => {
      const k = Math.min(1, dt / 0.2); let top = 0;
      for (const ad of new Set([...hedef.keys(), ...simdi.keys()])) { const w = (simdi.get(ad) || 0) + ((hedef.get(ad) || 0) - (simdi.get(ad) || 0)) * k; if (w < 0.004 && !hedef.has(ad)) { simdi.delete(ad); harita.get(ad)!.setEffectiveWeight(0); } else { simdi.set(ad, w); top += w; } }
      for (const [ad, w] of simdi) {
        const a = harita.get(ad)!; a.setEffectiveWeight(w / (top || 1));
        a.time = ozel && ozel[0] === ad ? sureli(a, ad, ozel[1]) : YURUYUS[ad] || ad === 'Chase' ? this.faz * a.getClip().duration : ad === 'Idle' || ad === 'Exhausted' ? this.t % a.getClip().duration : a.time;
      }
    };
    uygula(alt, this.agirlikAlt, this.alt, tek);
    uygula(ust ? new Map([[ust[0], 1]]) : alt, this.agirlikUst, this.ust, ust || tek);
    this.mixer.update(0);
    this.son(dt);
  }
  /** Başı çevir (radyan); anatomik sınırlar içinde kalır. */
  bak(yaw: number, pitch: number, dt: number) {
    const k = Math.min(1, dt * 5);
    this.bakYaw += (THREE.MathUtils.clamp(yaw, -1.15, 1.15) - this.bakYaw) * k; this.bakPitch += (THREE.MathUtils.clamp(pitch, -0.5, 0.5) - this.bakPitch) * k;
  }
  private son(dt: number) {
    if (this.gecisT < 1) {
      this.gecisT = Math.min(1, this.gecisT + dt / 0.22);
      this.kemik.forEach((k, i) => { const q = this.onceki[i].clone().slerp(k.quaternion, this.gecisT); k.quaternion.copy(q); });
      this.kemik[0].position.lerpVectors(this.oncekiP, this.kemik[0].position.clone(), this.gecisT);
    }
    if (Math.abs(this.bakYaw) + Math.abs(this.bakPitch) > 0.002) {
      const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(this.bakPitch * 0.5, this.bakYaw * 0.5, 0, 'YXZ'));
      this.kemikNo('boyun').quaternion.premultiply(q); this.kemikNo('kafa').quaternion.premultiply(q);
    }
  }
}
