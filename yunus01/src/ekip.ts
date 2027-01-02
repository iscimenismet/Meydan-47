// Sahnedeki polisler: sürücü, arka koltuktaki polis ve destek ekipleri; yanında yaya model davranışları.
import * as THREE from 'three';
import { Karakter, DURGUN } from './anim/karakter.ts';
import * as P from './anim/pozlar.ts';
import { insan, aracModel, type Insan, type PolisModel, type AracModel } from './model.ts';
import { motorNokta } from './hareket.ts';
import { uzak, aciFark, sinirla } from './yol.ts';
import type { Benzetim } from './benzetim.ts';
import { insanlik, sivil, model } from './v3.ts';
import type { Ekip } from './destek.ts';
import { otolu } from './destek.ts';
import { POLIS_BOSTA } from './anim/karakter.ts';
import { uyarla } from './anim/uyarla.ts';
import * as A from './anim/arac-poz.ts';
import { tasi } from './anim/arac-poz.ts';
import { ekipAraci, CakarIsigi, type EkipAraci } from './ekip-araci.ts';
import type { Sahis } from './asayis.ts';

const DIREKSIYON_DURAN = 1;

export class Polisler {
  surucu: Karakter; yolcu: Karakter; t = 0;
  private ivme = 0; private onceV = 0; private titre = 0; private yerde = 0; private sehpa = 0; private onceA = 0; private donus = 0;
  private ekipler = new Map<number, { kisiler: (Karakter | Insan)[]; faz: number[] }>();
  private siviller = new Map<number, Karakter>(); private kacan?: { sahis: Sahis | null; k: Karakter };
  private koniler: THREE.InstancedMesh; private isik: CakarIsigi; private oncekiA = new Map<number, number>();
  /** Trafikteki ekip otolarının modelleri (araç kimliğine göre). */
  araclar = new Map<number, EkipAraci>();
  dugme = 0; surucuYaw = 0; cakarModu = 0;

  constructor(private sim: Benzetim, private sahne: THREE.Scene, private motor: PolisModel) {
    this.surucu = yunus(); this.yolcu = yunus({ telsiz: false });
    sahne.add(this.surucu.kok, this.yolcu.kok);
    const koni = model('Cone').getObjectByProperty('isMesh', true) as THREE.Mesh;
    this.koniler = new THREE.InstancedMesh(koni.geometry, koni.material as THREE.Material, 24); this.koniler.frustumCulled = false; this.koniler.count = 0; this.koniler.castShadow = true; sahne.add(this.koniler);
    this.isik = new CakarIsigi(sahne);
  }
  guncelle(dt: number, d: { fren: number; gaz: number; bakis: number; gizle: boolean; kask: boolean; gece: boolean; parlaklik: number; bakHedef: [number, number] | null }) {
    const s = this.sim, m = s.motor, gc = s.gecis, A = 1;
    this.t += dt;
    const ivme = dt > 0 ? (m.v - this.onceV) / dt : 0; this.onceV = m.v;
    this.ivme += (sinirla(ivme, -14, 9) - this.ivme) * Math.min(1, dt * 7);
    this.titre = (m.kaldirim ? 0.008 : 0.0012) * Math.min(1, Math.abs(m.v) / 8);
    const durmus = !s.yayaModu && Math.abs(m.v) < 0.35;
    this.yerde = sinirla(this.yerde + (durmus ? dt / 0.35 : -dt / 0.25), 0, 1);
    this.dugme = Math.max(0, this.dugme - dt * 3);
    // yan sehpa: inişte 0.5-0.9 arasında açılır, binişte sonda kapanır
    let sehpa = s.yayaModu ? 1 : 0;
    if (gc?.tur === 'in') sehpa = P.yumusak((gc.t - 0.55) / 0.35);
    if (gc?.tur === 'bin') sehpa = 1 - P.yumusak((gc.t - 1.75) / 0.35);
    this.sehpa = sehpa;
    this.motor.kok.position.set(m.x, 0, m.z); this.motor.kok.rotation.y = m.a;
    this.motor.guncelle({ v: m.v, yatis: m.yatis, yunuslama: m.yunuslama, dire: m.dire, fren: d.fren > 0, cakar: s.cakar, mod: this.cakarModu, t: s.t, gece: d.gece, parlaklik: d.parlaklik, dt, sehpa: sehpa * A });
    const lean = this.motor.egim.rotation.z;
    const surus = { v: m.v, ivme: this.ivme, dire: m.dire, fren: d.fren, gaz: d.gaz, t: s.t, yatis: m.yatis, yerde: this.yerde, bak: d.bakis, titre: this.titre, dugme: this.dugme };
    const b = this.surucu, y = this.yolcu;
    // ---- sürücü ----
    if (s.yayaModu && !gc) this.yaya(dt, d.bakHedef);
    else if (gc?.tur === 'yaklas') { this.yaya(dt, [m.x, m.z]); }
    else {
      b.kok.position.set(m.x, 0, m.z); b.kok.rotation.y = m.a;
      let poz, egim = lean;
      if (gc) {
        const t = gc.tur === 'in' ? gc.t : P.INIS_SURE - gc.t;
        poz = P.inis(t); if (gc.yan < 0) poz = P.ayna(poz);
        egim = lean * (1 - P.yumusak((t - 0.9) / 0.6));
      } else {
        poz = P.surucuPozu(surus, this.motor.gidonAci);
        // aynalara bakış
        if (Math.abs(m.v) > 4 && !d.bakis) { const u = (s.t % 9) / 9; if (u < 0.12) poz.bas = [poz.bas[0], 0.75 * Math.sin((u / 0.12) * Math.PI), poz.bas[2]]; else if (u > 0.5 && u < 0.62) poz.bas = [poz.bas[0], -0.75 * Math.sin(((u - 0.5) / 0.12) * Math.PI), poz.bas[2]]; }
        if (this.dugme > 0) poz.elL = [poz.elL[0] - 0.03 * Math.sin(this.dugme * Math.PI), poz.elL[1] + 0.02 * Math.sin(this.dugme * Math.PI), poz.elL[2]];
      }
      b.ic.rotation.z = egim; b.ic.rotation.x = 0;
      b.bak(0, 0, dt); b.poz(poz, dt);
    }
    // ---- arkadaki polis ----
    const taraf = gc ? gc.yan : this.sonYan;
    if (gc) this.sonYan = gc.yan;
    if (s.yayaModu && !gc || gc?.tur === 'yaklas') { // motorun başında bekler
      const [x, z] = motorNokta(m, P.DURAN_YER.yolcu[0] * taraf, P.DURAN_YER.yolcu[1]);
      y.kok.position.set(x, 0, z);
      const h = s.kacak ? [s.kacak.x, s.kacak.z] : s.gorev?.gorunur && s.gorev.hedef ? [s.gorev.hedef.x, s.gorev.hedef.z] : null;
      y.kok.rotation.y = h ? Math.atan2(h[0] - x, h[1] - z) : m.a;
      y.ic.rotation.z = 0; y.hareket(DURGUN, dt);
    } else {
      y.kok.position.set(m.x, 0, m.z); y.kok.rotation.y = m.a;
      let poz, egim = lean;
      if (gc) {
        const t = gc.tur === 'in' ? gc.t : P.INIS_SURE - gc.t;
        poz = P.yolcuInis(t); if (gc.yan < 0) poz = P.ayna(poz);
        egim = lean * (1 - P.yumusak((t - 0.4) / 0.6));
      } else poz = P.yolcuPozu(surus);
      y.ic.rotation.z = egim; y.poz(poz, dt);
    }
    b.kok.visible = y.kok.visible = !d.gizle;
    b.kaskKapali(!s.yayaModu || !!gc); y.kaskKapali(true);
    // kask kamerası: sürücünün elleri, gidon ve gösterge görünür
    if (d.kask) { b.basGoster(false); y.kok.visible = false; }
    this.ekipCiz(dt, d);
    this.sivilCiz(dt);
    this.koniCiz();
  }
  /** Telsiz konuşması duyulunca o ekibin ilk ayaktaki polisi telsizini kullanır. */
  ekipKonus(ad: (e: Ekip) => boolean) {
    for (const e of this.sim.destek.liste) if (ad(e)) { const k = this.ekipler.get(e.id), i = e.kisiler.findIndex((p) => p.asama === 'ayakta'), c = k?.kisiler[i]; if (c instanceof Karakter) c.telsizKonus(2.6, 0); }
  }
  aracOlustur(id: number, tur = 'polis'): EkipAraci { let a = this.araclar.get(id); if (!a) this.araclar.set(id, (a = ekipAraci(tur === 'trafik' ? 'TrafficCar' : 'Police'))); return a; }
  private polisKarakteri(ad = 'Patrol') { return new Karakter(insanlik(ad), insanlik(ad).tanim, { kemer: [-0.235, 1.0, 0.06], bosta: POLIS_BOSTA }); }
  private sivilKarakteri(s: Sahis | null) {
    const ins = s ? sivil(s.kimlik.tip ?? 2) : insanlik(this.sim.gorev?.olay?.kacakModel ?? 'Suspect');
    return new Karakter(ins, ins.tanim, { telsiz: false, bosta: [] });
  }
  private koniCiz() {
    const a = this.sim.asayis, m = new THREE.Matrix4(); let n = 0;
    const koy = (x: number, z: number) => { if (n < 24) this.koniler.setMatrixAt(n++, m.makeTranslation(x, 0, z)); };
    for (const [x, z] of a.cevirme?.koniler ?? []) koy(x, z);
    const bl = a.blok, e = bl && this.sim.destek.liste.find((e) => e.id === bl.ekip);
    if (bl && e?.durum === 'olayda') for (let i = -2; i <= 2; i++) koy(bl.x + Math.cos(bl.a) * i * 1.3, bl.z - Math.sin(bl.a) * i * 1.3);
    this.koniler.count = n; this.koniler.instanceMatrix.needsUpdate = true;
  }
  private sivilCiz(dt: number) {
    const s = this.sim, b = s.yayaModu ? s.yaya : s.motor, kc = s.kacak, gorulen = new Set<number>();
    // kaçan şahıs
    if (kc) {
      const sh = kc.sahis ?? null;
      if (!this.kacan || this.kacan.sahis !== sh) { if (this.kacan) this.sahne.remove(this.kacan.k.kok); this.kacan = { sahis: sh, k: this.sivilKarakteri(sh) }; this.sahne.add(this.kacan.k.kok); }
      const c = this.kacan.k; c.kok.visible = true; c.kok.position.set(kc.x, 0, kc.z); c.kok.rotation.y = kc.a;
      c.bak(kc.bak ? 1.4 : 0, 0, dt);
      c.hareket({ ...DURGUN, ileri: kc.v, sendele: kc.durum === 'sendele' ? Math.max(0.01, kc.durumT) : 0, kovalama: kc.v > 3.5, ust: kc.durum === 'teslim' ? 'HandsUp' : kc.durum === 'konus' ? 'Talk' : undefined }, dt);
    } else if (this.kacan) this.kacan.k.kok.visible = false;
    for (const p of s.asayis.sahislar) {
      gorulen.add(p.id);
      let c = this.siviller.get(p.id); if (!c) { c = this.sivilKarakteri(p); this.siviller.set(p.id, c); this.sahne.add(c.kok); }
      c.kok.visible = uzak(p.x, p.z, b.x, b.z) < 90;
      if (!c.kok.visible) continue;
      const a = p.arac;
      if ((p.durum === 'arabada' || p.durum === 'biniyor') && a) {
        const e = s.destek.liste.find((e) => e.arac === a);
        c.kok.position.set(a.x, 0, a.z); c.kok.rotation.y = a.a;
        const t = p.durum === 'arabada' ? 0 : A.INME_SURE * (1 - Math.min(1, (e?.bindirT ?? 0) / 2.6));
        c.poz(p.durum === 'arabada' ? A.yolcuKoltuk({ dire: 0, fren: 0, t: s.t, bak: 0, duran: 1 }, -A.KOLTUK.x, A.KOLTUK.arka, true) : tasi(A.inmeSag(t), 0, A.KOLTUK.arka - A.KOLTUK.on, 0), dt);
        continue;
      }
      c.kok.position.set(p.x, 0, p.z); c.kok.rotation.y = p.a;
      c.hareket({ ...DURGUN, ileri: p.v, ust: p.ust ?? (p.durum === 'duruyor' || p.durum === 'gidiyor' ? undefined : 'Cuffed') }, dt);
    }
    for (const [id, c] of this.siviller) if (!gorulen.has(id)) { this.sahne.remove(c.kok); this.siviller.delete(id); }
  }
  private sonYan: 1 | -1 = 1;
  private yaya(dt: number, hedef: [number, number] | null) {
    const s = this.sim, y = s.yaya, b = this.surucu, k = s.kacak;
    const da = aciFark(y.a, this.onceA) / Math.max(dt, 0.001); this.onceA = y.a; this.donus += (da - this.donus) * Math.min(1, dt * 8);
    b.kok.position.set(y.x, y.y, y.z); b.kok.rotation.y = y.a;
    b.ic.rotation.z = sinirla(this.donus * y.v * 0.012, -0.16, 0.16); b.ic.rotation.x = 0; // dönüşte ağırlık içe
    let yaw = 0, pitch = 0;
    if (hedef && y.v < 2) { const f = aciFark(Math.atan2(hedef[0] - y.x, hedef[1] - y.z), y.a); if (Math.abs(f) < 2) yaw = f; }
    b.bak(yaw, pitch, dt);
    b.hareket({ ileri: y.ileri, yanal: y.yanal, havada: y.y > 0, sendele: y.sendele, frenT: y.frenT, yorgun: y.yorgun && y.v < 0.5, kovalama: !!k && y.v > 3.5, donus: this.donus }, dt);
  }

  private ekipCiz(dt: number, d: { gece: boolean }) {
    const s = this.sim, gorulen = new Set<number>(), b = s.yayaModu ? s.yaya : s.motor;
    let yakinCakar: { x: number; z: number; a: number } | null = null, yakin = 80;
    for (const e of s.destek.liste) {
      gorulen.add(e.id);
      let k = this.ekipler.get(e.id);
      if (!k) { k = { kisiler: [], faz: [] }; this.ekipler.set(e.id, k); }
      while (k.kisiler.length < e.kisiler.length) {
        const i = k.kisiler.length;
        let c: Karakter | Insan;
        if (otolu(e.tur)) c = this.polisKarakteri(e.tur === 'trafik' ? 'Traffic' : 'Patrol');
        else if (e.tur === 'yunus') c = yunus({ telsiz: false });
        else c = e.tur === 'ozel' ? this.polisKarakteri('SpecialOps') : insan(e.tur === 'ambulans' ? 2 : 4);
        this.sahne.add(c.kok); k.kisiler.push(c); k.faz.push(i);
      }
      while (k.kisiler.length > e.kisiler.length) this.sahne.remove(k.kisiler.pop()!.kok);
      const a = e.arac, md = otolu(e.tur) ? this.aracOlustur(a.id) : undefined, cakar = e.durum !== 'ayriliyor';
      const ud = uzak(a.x, a.z, b.x, b.z);
      if (cakar && ud < yakin) { yakin = ud; yakinCakar = a; }
      // direksiyon: aracın dönüş hızından
      const onceki = this.oncekiA.get(a.id) ?? a.a, dire = sinirla(-aciFark(a.a, onceki) / Math.max(dt, 0.001) * 1.6, -1, 1); this.oncekiA.set(a.id, a.a);
      const acik = { OnSol: 0, OnSag: 0, ArkaSol: 0, ArkaSag: 0 };
      for (const [i, p] of e.kisiler.entries()) {
        const c = k.kisiler[i];
        const icinde = p.asama !== 'ayakta';
        const kapi = p.yan > 0 ? 'OnSol' : 'OnSag';
        if (p.asama === 'iniyor' || p.asama === 'biniyor') acik[kapi] = Math.max(acik[kapi], A.kapiAcik(p.at));
        md?.kemer(p.yan > 0 ? 0 : 1, !(p.asama === 'arabada' && e.durum === 'olayda' && p.at > -0.25) && (p.asama === 'arabada' || p.asama === 'bindi'));
        if (icinde) c.kok.position.set(a.x, 0, a.z); else c.kok.position.set(p.x, 0, p.z);
        c.kok.rotation.y = icinde ? a.a : p.a;
        c.kok.scale.setScalar(icinde ? 1 : p.boy); // küçük boy farkı
        c.kok.visible = uzak(c.kok.position.x, c.kok.position.z, b.x, b.z) < 110;
        if (!c.kok.visible) continue; // uzakta animasyon hesaplanmaz
        if (!(c instanceof Karakter)) { k.faz[i] += dt * p.v * 3.6; c.yuru(k.faz[i], p.v); continue; }
        if (p.asama === 'arabada' || p.asama === 'bindi') {
          const dur = { dire, fren: a.fren && a.v > 0.5 ? 1 : 0, t: s.t + i * 3, bak: 0, duran: a.v < 0.3 && e.durum !== 'yolda' ? DIREKSIYON_DURAN : 0 };
          const u = (s.t * 0.13 + i * 0.47 + e.id) % 1; dur.bak = u < 0.14 ? Math.sin(u / 0.14 * Math.PI) * (i ? -0.8 : 0.75) : u > 0.6 && u < 0.72 && i ? Math.sin((u - 0.6) / 0.12 * Math.PI) * 0.9 : 0;
          c.poz(i === 0 ? A.surucuKoltuk(dur) : A.yolcuKoltuk(dur, -A.KOLTUK.x, A.KOLTUK.on), dt);
        } else if (p.asama === 'iniyor' || p.asama === 'biniyor') {
          c.poz(p.yan > 0 ? A.inme(p.at) : A.inmeSag(p.at), dt);
        } else if (e.tur === 'yunus' && e.durum === 'yolda') c.poz(P.surucuPozu(P.SURUS_SIFIR, 0), dt);
        else c.hareket({ ...DURGUN, ileri: p.v, kovalama: p.v > 3.5, ust: p.ust }, dt);
      }
      // yan ve arka sürgülü kapı: gözaltındaki bindirilirken
      if (e.bindirT) acik.ArkaSag = Math.min(1, e.bindirT / 0.6) * Math.min(1, (2.6 - e.bindirT) / 0.4);
      if (md) {
        for (const [ad, v] of Object.entries(acik)) md.kapi(ad as 'OnSol', Math.max(0, v));
        md.kemer(3, s.asayis.sahislar.some((p) => p.durum === 'arabada' && p.arac === a));
        md.kemer(2, false);
      }
    }
    this.isik.guncelle(yakinCakar, s.t, d.gece);
    for (const [id, k] of this.ekipler) if (!gorulen.has(id)) { for (const c of k.kisiler) this.sahne.remove(c.kok); this.ekipler.delete(id); }
  }
}

/** Yunus personeli: sürüşte kapalı kask. */
function yunus(sec: ConstructorParameters<typeof Karakter>[2] = {}) { const ins = insanlik('Yunus'); return new Karakter(ins, ins.tanim, sec); }

/** Destek aracı modeli; Yunus ekibi motosikletle gelir (sürücülü). */
export function destekAraci(e: Ekip['tur'] | string, motorKopya: () => THREE.Group): AracModel | null {
  if (e !== 'yunus') return null;
  const kok = motorKopya(), surucu = yunus({ telsiz: false });
  surucu.kaskKapali(true);
  surucu.poz(P.surucuPozu(P.SURUS_SIFIR, 0), 1); kok.add(surucu.kok);
  const isik = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.08, 0.08), new THREE.MeshBasicMaterial({ color: 0x111111 })); isik.position.set(0, 1.08, -1); kok.add(isik);
  return { kok, surucu: surucu.kok, guncelle({ t }) { (isik.material as THREE.MeshBasicMaterial).color.setRGB((t * 6) % 1 < 0.5 ? 6 : 0.1, 0.1, (t * 6) % 1 < 0.5 ? 0.1 : 6); } };
}
