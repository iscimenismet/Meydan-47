// Sahnedeki polisler: sürücü, arka koltuktaki polis ve destek ekipleri; yanında yaya model davranışları.
import * as THREE from 'three';
import { Karakter, DURGUN } from './anim/karakter.ts';
import * as P from './anim/pozlar.ts';
import type { KemikTanimi } from './anim/iskelet.ts';
import iskelet from '../data/iskelet.json';
import { insan, aracModel, type Insan, type PolisModel, type AracModel } from './model.ts';
import { motorNokta } from './hareket.ts';
import { uzak, aciFark, sinirla } from './yol.ts';
import type { Benzetim } from './benzetim.ts';
import type { Varlik } from './varlik.ts';
import type { Ekip } from './destek.ts';

const TANIM = iskelet.kemik as unknown as KemikTanimi[];

export class Polisler {
  surucu: Karakter; yolcu: Karakter; t = 0;
  private ivme = 0; private onceV = 0; private titre = 0; private yerde = 0; private sehpa = 0; private onceA = 0; private donus = 0;
  private ekipler = new Map<number, { kisiler: (Karakter | Insan)[]; faz: number[] }>();
  dugme = 0; surucuYaw = 0;

  constructor(private sim: Benzetim, private v: Varlik, private sahne: THREE.Scene, private motor: PolisModel) {
    this.surucu = new Karakter(v.surucu, TANIM); this.yolcu = new Karakter(v.surucu, TANIM, false);
    sahne.add(this.surucu.kok, this.yolcu.kok);
  }
  guncelle(dt: number, d: { fren: number; gaz: number; bakis: number; gizle: boolean; gece: boolean; parlaklik: number; bakHedef: [number, number] | null }) {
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
    this.motor.guncelle({ v: m.v, yatis: m.yatis, yunuslama: m.yunuslama, dire: m.dire, fren: d.fren > 0, cakar: s.cakar, t: s.t, gece: d.gece, parlaklik: d.parlaklik, dt, sehpa: sehpa * A });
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
    this.ekipCiz(dt, d);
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
    for (const e of s.destek.liste) {
      gorulen.add(e.id);
      let k = this.ekipler.get(e.id);
      if (!k) {
        k = { kisiler: [], faz: [] }; this.ekipler.set(e.id, k);
      }
      while (k.kisiler.length < e.kisiler.length) {
        const i = k.kisiler.length;
        let c: Karakter | Insan;
        if (e.tur === 'yunus') { c = new Karakter(this.v.surucu, TANIM, false); this.sahne.add(c.kok); }
        else { c = insan(e.tur === 'ambulans' ? 2 : e.tur === 'cekici' ? 4 : 1 + i, e.tur === 'polis' || e.tur === 'trafik'); this.sahne.add(c.kok); }
        k.kisiler.push(c); k.faz.push(i);
      }
      while (k.kisiler.length > e.kisiler.length) this.sahne.remove(k.kisiler.pop()!.kok);
      for (const [i, p] of e.kisiler.entries()) {
        const c = k.kisiler[i];
        c.kok.position.set(p.x, 0, p.z); c.kok.rotation.y = p.a;
        c.kok.visible = uzak(p.x, p.z, b.x, b.z) < 110;
        if (!c.kok.visible) continue; // uzakta animasyon hesaplanmaz
        if (c instanceof Karakter) c.hareket({ ...DURGUN, ileri: p.v }, dt);
        else { k.faz[i] += dt * p.v * 3.6; c.yuru(k.faz[i], p.v); }
      }
    }
    for (const [id, k] of this.ekipler) if (!gorulen.has(id)) { for (const c of k.kisiler) this.sahne.remove(c.kok); this.ekipler.delete(id); }
  }
}

/** Destek aracı modeli; Yunus ekibi motosikletle gelir (sürücülü). */
export function destekAraci(e: Ekip['tur'] | string, v: Varlik, motorKopya: () => THREE.Group): AracModel | null {
  if (e !== 'yunus') return null;
  const kok = motorKopya(), surucu = new Karakter(v.surucu, TANIM, false);
  surucu.poz(P.surucuPozu(P.SURUS_SIFIR, 0), 1); kok.add(surucu.kok);
  const isik = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.08, 0.08), new THREE.MeshBasicMaterial({ color: 0x111111 })); isik.position.set(0, 1.08, -1); kok.add(isik);
  return { kok, surucu: surucu.kok, guncelle({ t }) { (isik.material as THREE.MeshBasicMaterial).color.setRGB((t * 6) % 1 < 0.5 ? 6 : 0.1, 0.1, (t * 6) % 1 < 0.5 ? 0.1 : 6); } };
}
