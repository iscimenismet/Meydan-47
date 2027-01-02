// Yayayken ekipman: tabanca çek, nişan al, tek tek ateş et, doldur, kılıfa koy.
// Yalnız eğitim hedefinin yanında ya da açık silahlı tehdit varken açılır; kişilere ateş edilemez.
import * as THREE from 'three';
import { uzak } from './yol.ts';
import { ozelGerekli } from './olaylar.ts';
import { model } from './v3.ts';
import type { Benzetim } from './benzetim.ts';
import type { Ses } from './ses.ts';

export const SARJOR = 12;
export interface SilahBag { sim: Benzetim; ses: Ses; sahne: THREE.Scene; katman: HTMLElement; ac: () => void; kapat: () => void; }

export class Silah {
  kamera = new THREE.PerspectiveCamera(55, 1, 0.05, 300);
  mermi = SARJOR; isabet = 0; atis = 0;
  /** eğitim hedefi: başlangıçta motorun ilerisinde, yol kenarında */
  hedef: { x: number; z: number; a: number };
  private tabanca: THREE.Group; private hedefM: THREE.Group; private yon = 0; private egim = 0; private tepme = 0; private doluyor = 0;
  private kovanlar: { m: THREE.Mesh; v: THREE.Vector3; t: number }[] = []; private izler: THREE.Mesh[] = [];
  private bag: SilahBag;
  constructor(bag: SilahBag) {
    this.bag = bag;
    const m = bag.sim.motor, sag = [-Math.cos(m.a), Math.sin(m.a)];
    this.hedef = { x: m.x + Math.sin(m.a) * 14 + sag[0] * 3.2, z: m.z + Math.cos(m.a) * 14 + sag[1] * 3.2, a: m.a + Math.PI };
    this.hedefM = this.hedefKur(); bag.sahne.add(this.hedefM);
    this.tabanca = new THREE.Group();
    const p = model('Pistol'), koyu = new THREE.MeshStandardMaterial({ color: 0x16181c, metalness: 0.75, roughness: 0.38 }); p.traverse((o: any) => { if (o.isMesh) o.material = koyu; }); this.tabanca.add(p); this.tabanca.visible = false; this.kamera.add(this.tabanca); bag.sahne.add(this.kamera);
  }
  private hedefKur() {
    const g = new THREE.Group(); g.position.set(this.hedef.x, 0, this.hedef.z); g.rotation.y = this.hedef.a;
    const c = document.createElement('canvas'); c.width = c.height = 256; const x = c.getContext('2d')!;
    x.fillStyle = '#e9e4d6'; x.fillRect(0, 0, 256, 256);
    for (const [r, renk] of [[120, '#222'], [90, '#eee'], [60, '#222'], [30, '#c62828']] as const) { x.fillStyle = renk; x.beginPath(); x.arc(128, 128, r, 0, Math.PI * 2); x.fill(); }
    x.fillStyle = '#222'; x.font = '700 18px sans-serif'; x.textAlign = 'center'; x.fillText('EĞİTİM', 128, 250);
    const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
    const levha = new THREE.Mesh(new THREE.BoxGeometry(0.8, 0.8, 0.05), [0, 1, 2, 3, 4, 5].map((i) => new THREE.MeshStandardMaterial(i === 4 ? { map: t, roughness: 0.9 } : { color: 0x6d5b45 })));
    levha.position.y = 1.35; levha.name = 'levha'; levha.castShadow = true;
    const ayak = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.95, 0.08), new THREE.MeshStandardMaterial({ color: 0x4a3f33 })); ayak.position.y = 0.47;
    g.add(levha, ayak); g.updateMatrixWorld(true);
    return g;
  }
  /** Açılabilir mi; açılamazsa nedeni. */
  engel(): string {
    const s = this.bag.sim;
    if (!s.yayaModu || s.gecis) return 'Ekipman yalnız yayayken kullanılır.';
    if (ozelGerekli(s)) return '';
    if (uzak(s.yaya.x, s.yaya.z, this.hedef.x, this.hedef.z) < 12) return '';
    return 'Açık bir silahlı tehdit yok. Atış yalnız eğitim hedefinde yapılır.';
  }
  ac() {
    const s = this.bag.sim;
    this.bag.ac(); this.yon = Math.atan2(this.hedef.x - s.yaya.x, this.hedef.z - s.yaya.z); this.egim = 0; this.tabanca.visible = true;
    this.bag.katman.innerHTML = `<div class="ortu kamera" id="telefon"><div class="ic"><div class="nisan">+</div><p class="kamera-ipucu" id="s-durum"></p><div class="kamera-alt"><button id="s-birak">Kılıfa koy</button><button id="s-doldur">Doldur</button><button id="s-ates" class="ana">ATEŞ</button></div></div></div>`;
    const o = this.bag.katman.querySelector<HTMLElement>('#telefon')!;
    let son: { x: number; y: number; id: number } | null = null;
    o.onpointerdown = (e) => { if ((e.target as HTMLElement).closest('button')) return; son = { x: e.clientX, y: e.clientY, id: e.pointerId }; };
    o.onpointermove = (e) => { if (!son || son.id !== e.pointerId) return; this.yon -= (e.clientX - son.x) * 0.002; this.egim = Math.max(-0.5, Math.min(0.35, this.egim - (e.clientY - son.y) * 0.0016)); son = { x: e.clientX, y: e.clientY, id: e.pointerId }; this.yaz(); };
    o.onpointerup = o.onpointercancel = () => (son = null);
    const bas = (id: string, f: () => void) => (o.querySelector<HTMLElement>(id)!.onpointerdown = (e) => { e.preventDefault(); f(); });
    bas('#s-birak', () => this.birak()); bas('#s-doldur', () => this.doldur()); bas('#s-ates', () => this.ates());
    this.bag.ses.cal('canta'); this.yerlestir(0); this.yaz();
  }
  birak() { this.tabanca.visible = false; this.bag.ses.cal('kilif'); this.bag.kapat(); }
  doldur() { if (this.mermi === SARJOR || this.doluyor > 0) return; this.doluyor = 1.1; this.bag.ses.cal('sarjor'); this.yaz(); }
  /** Nişan çizgisinde kişi var mı? Varsa ateş engellenir. */
  sivilNisanda(): boolean {
    const s = this.bag.sim, k = this.kamera.position, d = this.yonVektoru(), v = new THREE.Vector3();
    const kisiler = [...s.yayalar.liste, ...(s.gorev?.olay?.kisiler ?? []), ...(s.kacak ? [s.kacak] : []), ...s.destek.liste.flatMap((e) => e.kisiler), ...s.asayis.sahislar];
    return kisiler.some((p) => { v.set(p.x - k.x, 1.1 - k.y, p.z - k.z); const t = v.dot(d); return t > 0 && t < 80 && Math.sqrt(Math.max(0, v.lengthSq() - t * t)) < 0.9; });
  }
  private yonVektoru() { return new THREE.Vector3(Math.sin(this.yon) * Math.cos(this.egim), Math.sin(this.egim), Math.cos(this.yon) * Math.cos(this.egim)); }
  ates(): 'bos' | 'engel' | 'iska' | 'isabet' {
    if (this.doluyor > 0) return 'bos';
    if (this.sivilNisanda()) { this.yaz('Ateş engellendi: nişan hattında kişi var.'); this.bag.ses.cal('iptal'); return 'engel'; }
    if (!this.mermi) { this.yaz('Şarjör boş: Doldur.'); this.bag.ses.cal('anahtar'); return 'bos'; }
    this.mermi--; this.atis++; this.tepme = 1; this.bag.ses.cal('atis');
    // kovan sağa fırlar
    const kovan = new THREE.Mesh(new THREE.CylinderGeometry(0.006, 0.006, 0.022, 8), new THREE.MeshStandardMaterial({ color: 0xc9a227, metalness: 0.9, roughness: 0.3 }));
    const sag = new THREE.Vector3(-Math.cos(this.yon), 0, Math.sin(this.yon));
    kovan.position.copy(this.kamera.position).addScaledVector(this.yonVektoru(), 0.45).addScaledVector(sag, 0.12); kovan.position.y -= 0.12;
    this.bag.sahne.add(kovan); this.kovanlar.push({ m: kovan, v: sag.multiplyScalar(1.4).setY(1.6), t: 2 });
    // yalnız eğitim levhası iz alır; arada duvar varsa mermi geçmez
    const ray = new THREE.Raycaster(this.kamera.position.clone(), this.yonVektoru(), 0.3, 60);
    const vurus = ray.intersectObject(this.hedefM.getObjectByName('levha')!, false)[0];
    let sonuc: 'iska' | 'isabet' = 'iska';
    if (vurus && this.bag.sim.yol.gorur(this.kamera.position.x, this.kamera.position.z, vurus.point.x, vurus.point.z)) {
      sonuc = 'isabet'; this.isabet++;
      const iz = new THREE.Mesh(new THREE.CircleGeometry(0.025, 10), new THREE.MeshBasicMaterial({ color: 0x050505 }));
      iz.position.copy(vurus.point).addScaledVector(this.yonVektoru(), -0.006); iz.rotation.y = this.hedef.a; this.bag.sahne.add(iz); this.izler.push(iz);
      if (this.izler.length > 24) this.bag.sahne.remove(this.izler.shift()!);
    }
    this.yaz();
    return sonuc;
  }
  private yaz(not = '') { const e = this.bag.katman.querySelector('#s-durum'); if (e) e.textContent = not || (this.doluyor > 0 ? 'Dolduruluyor…' : `Mermi ${this.mermi}/${SARJOR} · isabet ${this.isabet}/${this.atis} · sürükleyerek nişan al`); }
  private yerlestir(dt: number) {
    const s = this.bag.sim, y = s.yaya, k = this.kamera;
    k.aspect = innerWidth / innerHeight; k.fov = innerHeight > innerWidth ? 66 : 50; k.updateProjectionMatrix();
    k.position.set(y.x + Math.sin(this.yon) * 0.25, 1.58, y.z + Math.cos(this.yon) * 0.25);
    const d = this.yonVektoru(); k.lookAt(k.position.x + d.x, k.position.y + d.y, k.position.z + d.z);
    this.tepme = Math.max(0, this.tepme - dt * 5);
    // tabanca ekranın sağ altında; ateşte geri teper, doldururken eğilir
    const dar = innerHeight > innerWidth;
    this.tabanca.position.set(dar ? 0.06 : 0.17, (dar ? -0.13 : -0.085) - (this.doluyor > 0 ? 0.06 : 0), -0.42 + this.tepme * 0.06);
    this.tabanca.rotation.set(this.tepme * 0.35, Math.PI, this.doluyor > 0 ? 0.6 : 0);
    k.updateMatrixWorld(true);
  }
  adim(dt: number, acik: boolean) {
    for (let i = this.kovanlar.length - 1; i >= 0; i--) {
      const c = this.kovanlar[i]; c.t -= dt; c.v.y -= 9.8 * dt; c.m.position.addScaledVector(c.v, dt); c.m.rotation.x += dt * 14;
      if (c.m.position.y < 0.02) { c.m.position.y = 0.02; c.v.set(0, 0, 0); c.m.rotation.x = Math.PI / 2; }
      if (c.t <= 0) { this.bag.sahne.remove(c.m); this.kovanlar.splice(i, 1); }
    }
    if (this.doluyor > 0 && (this.doluyor -= dt) <= 0) { this.mermi = SARJOR; this.doluyor = 0; this.yaz(); }
    if (acik) this.yerlestir(dt);
  }
}
