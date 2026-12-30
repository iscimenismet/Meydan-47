// Destek ekipleri: haritanın uzak bir noktasından yol ağıyla gelir, park eder, personel iner, iş bitince ayrılır.
import { uzak, sinirla, aciFark, type Nokta } from './yol.ts';
import type { Benzetim } from './benzetim.ts';
import type { Arac } from './trafik.ts';

export const EKIPLER = {
  yunus: { ad: 'Yunus ekibi', arac: 'yunus', renk: 0x16202e, kisi: 2, iste: 'Merkez, Yunus 01. Bulunduğum konuma destek ekibi talep ediyorum.', cevap: 'Yunus 01, anlaşıldı. En yakın ekip yönlendirildi.' },
  polis: { ad: 'Polis aracı', arac: 'polis', renk: 0xf1f3f6, kisi: 2, iste: 'Merkez, Yunus 01. Bulunduğum noktaya bir ekip otosu gönderebilir misiniz?', cevap: 'Anlaşıldı Yunus 01, ekip otosu yola çıktı.' },
  trafik: { ad: 'Trafik polisi', arac: 'trafik', renk: 0xf1f3f6, kisi: 2, iste: 'Merkez, Yunus 01. Trafik ekibi talep ediyorum.', cevap: 'Anlaşıldı, trafik ekibi yönlendirildi.' },
  ambulans: { ad: 'Ambulans', arac: 'ambulans', renk: 0xf4f4f4, kisi: 2, iste: 'Merkez, bir ambulans yönlendirebilir misiniz?', cevap: 'Anlaşıldı, sağlık ekibi yola çıktı.' },
  cekici: { ad: 'Çekici', arac: 'cekici', renk: 0xe8a317, kisi: 1, iste: 'Merkez, Yunus 01. Konumuma bir çekici rica ediyorum.', cevap: 'Anlaşıldı Yunus 01, çekici yönlendirildi.' },
} as const;
export type EkipTuru = keyof typeof EKIPLER;
export interface Personel { x: number; z: number; a: number; v: number; hedef: Nokta; }
export interface Ekip { id: number; tur: EkipTuru; arac: Arac; durum: 'yolda' | 'olayda' | 'donuyor' | 'ayriliyor'; hedef: Nokta; kalan: number; eta: number; t: number; kisiler: Personel[]; gorevVardi: boolean; }

export class Destek {
  liste: Ekip[] = []; sayac = 1; private sim: Benzetim;
  constructor(sim: Benzetim) { this.sim = sim; }
  /** Olayın yeri: kaçan kişi, hedef araç ya da oyuncu. */
  olayYeri(): Nokta {
    const s = this.sim, g = s.gorev;
    if (s.kacak) return [s.kacak.x, s.kacak.z];
    if (g?.hedef && g.durum === 'durdu') return [g.hedef.x, g.hedef.z];
    const b = s.yayaModu ? s.yaya : s.motor;
    return [b.x, b.z];
  }
  cagir(tur: EkipTuru): Ekip | null {
    const s = this.sim, y = s.yol, tr = s.trafik, E = EKIPLER[tur];
    if (this.liste.some((e) => e.tur === tur && e.durum !== 'ayriliyor')) { s.anons('Merkez', `${E.ad} zaten yolda.`); return null; }
    const hedef = this.olayYeri(), q = y.enYakin(hedef[0], hedef[1]);
    if (!q) return null;
    const sonlar = q.e.tek ? [q.e.i * 2] : s.rast() < 0.5 ? [q.e.i * 2, q.e.i * 2 + 1] : [q.e.i * 2 + 1, q.e.i * 2];
    for (const son of sonlar) {
      for (const aday of this.baslangiclar(son, hedef)) {
        const a = tr.bosArac(E.arac, E.renk);
        tr.yerlestir(a, aday.yol[0], 0.2, 0);
        if (tr.araclar.some((b) => uzak(a.x, a.z, b.x, b.z) < 9)) continue;
        a.mod = 'ambulans'; a.hizAzami = 14; a.rota = aday.yol.slice(1); a.ozel = { destek: tur, acil: true }; tr.araclar.push(a);
        const ekip: Ekip = { id: this.sayac++, tur, arac: a, durum: 'yolda', hedef: [q.x, q.z], kalan: aday.boy, eta: Math.round(aday.boy / 9 + 3), t: 0, kisiler: [], gorevVardi: !!s.gorev };
        this.liste.push(ekip);
        return ekip;
      }
    }
    s.anons('Merkez', 'Yunus 01, şu an uygun ekip yok.');
    return null;
  }
  /** Hedef bağlantıdan geriye doğru arar: oraya kesin ulaşabilen, uzaktaki başlangıçlar (en uygunu önde). */
  private baslangiclar(son: number, hedef: Nokta) {
    const s = this.sim, y = s.yol;
    if (!this.onceki) {
      this.onceki = Array.from({ length: y.kenar.length * 2 }, () => [] as number[]);
      for (let l = 0; l < y.kenar.length * 2; l++) { if (y.kenar[l >> 1].tek && l & 1) continue; for (const m of y.devam(l)) this.onceki[m].push(l); }
    }
    const boy = new Map<number, number>([[son, 0]]), sonraki = new Map<number, number>(), acik = [son], aday: { l: number; boy: number; puan: number }[] = [];
    while (acik.length && boy.size < 900) {
      let en = 0; for (let i = 1; i < acik.length; i++) if (boy.get(acik[i])! < boy.get(acik[en])!) en = i;
      const m = acik.splice(en, 1)[0];
      for (const l of this.onceki[m]) {
        const b = boy.get(m)! + y.kenarOf(l).boy;
        if (b > 900 || b >= (boy.get(l) ?? 1e18)) continue;
        if (!boy.has(l)) acik.push(l);
        boy.set(l, b); sonraki.set(l, m);
      }
    }
    for (const [l, b] of boy) {
      const k = y.kenarOf(l), p = y.dugum[y.bas(l)], u = uzak(p[0], p[1], hedef[0], hedef[1]);
      if (k.boy < 18 || l >> 1 === son >> 1) continue;
      // tercih: kuş uçuşu 180 m'den uzak, yolu kısa
      aday.push({ l, boy: b, puan: (u < 180 ? (180 - u) * 8 : 0) + b + (k.sinif > 3 ? 200 : 0) + s.rast() * 120 });
    }
    aday.sort((a, b) => a.puan - b.puan);
    return aday.slice(0, 6).map((a) => {
      const yol = [a.l];
      while (yol[yol.length - 1] !== son) yol.push(sonraki.get(yol[yol.length - 1])!);
      return { yol, boy: a.boy };
    });
  }
  private onceki: number[][] | null = null;
  iptal() {
    let n = 0;
    for (const e of this.liste) if (e.durum === 'yolda' || e.durum === 'olayda') { n++; if (e.durum === 'olayda') e.durum = 'donuyor'; else this.ayril(e); }
    return n;
  }
  temizle() { for (const e of this.liste) this.sim.trafik.sil(e.arac); this.liste = []; }
  private ayril(e: Ekip) { e.durum = 'ayriliyor'; e.t = 0; e.kisiler = []; e.arac.mod = 'normal'; e.arac.rota = []; e.arac.sikisma = 0; }
  private var_(e: Ekip) {
    const a = e.arac;
    e.durum = 'olayda'; e.t = 0; e.kalan = 0; e.eta = 0; a.mod = 'bos'; a.v = 0;
    const o = this.olayYeri(), n = EKIPLER[e.tur].kisi;
    for (let i = 0; i < n; i++) {
      // sürücü soldan, diğeri sağdan iner
      const yan = i ? -1 : 1, kx = a.x + Math.cos(a.a) * yan * (a.en / 2 + 0.45), kz = a.z - Math.sin(a.a) * yan * (a.en / 2 + 0.45);
      const u = uzak(kx, kz, o[0], o[1]) || 1, geri = 1.8 + i * 0.9;
      let h: Nokta = u > geri ? [o[0] + (kx - o[0]) / u * geri, o[1] + (kz - o[1]) / u * geri] : [kx, kz];
      if (!this.sim.yol.gorur(kx, kz, h[0], h[1])) h = [kx, kz];
      e.kisiler.push({ x: kx, z: kz, a: a.a, v: 0, hedef: h });
    }
    const s = this.sim; s.sonMesaj = ''; s.anons(EKIPLER[e.tur].ad, 'Olay yerine geldik.');
  }
  adim(dt: number) {
    const s = this.sim;
    for (let i = this.liste.length - 1; i >= 0; i--) {
      const e = this.liste[i], a = e.arac;
      e.t += dt;
      if (e.durum === 'yolda') {
        const d = uzak(a.x, a.z, e.hedef[0], e.hedef[1]);
        e.kalan = Math.max(d, e.kalan - a.v * dt);
        e.eta = Math.ceil(e.kalan / Math.max(5, a.v * 0.4 + 6));
        const bitti = !a.rota.length && a.cum[a.cum.length - 1] - a.s < 4;
        if (d < 9 || bitti || (d < 40 && a.sikisma > 5) || (d < 60 && e.t > 120)) this.var_(e);
        else if (e.t > 200) { s.anons('Merkez', `${EKIPLER[e.tur].ad} trafikte kaldı, görev iptal edildi.`); this.ayril(e); }
        else if (a.sikisma > 14 && uzak(a.x, a.z, s.motor.x, s.motor.z) > 80) { a.sikisma = 0; a.verT = 6; }
      } else if (e.durum === 'olayda' || e.durum === 'donuyor') {
        const o = this.olayYeri();
        let hepsi = true;
        for (const [j, k] of e.kisiler.entries()) {
          const h: Nokta = e.durum === 'donuyor' ? [a.x + Math.cos(a.a) * (j ? -1 : 1) * (a.en / 2 + 0.45), a.z - Math.sin(a.a) * (j ? -1 : 1) * (a.en / 2 + 0.45)] : k.hedef;
          const d = uzak(k.x, k.z, h[0], h[1]);
          if (d > 0.12) {
            hepsi = false; k.v = e.durum === 'olayda' && d > 6 ? 2.6 : 1.5;
            const yon = Math.atan2(h[0] - k.x, h[1] - k.z), ad = Math.min(d, k.v * dt);
            k.x += Math.sin(yon) * ad; k.z += Math.cos(yon) * ad; k.a += aciFark(yon, k.a) * Math.min(1, dt * 9);
          } else { k.v = 0; k.a += aciFark(Math.atan2(o[0] - k.x, o[1] - k.z), k.a) * Math.min(1, dt * 4); }
        }
        const isBitti = e.gorevVardi ? !s.gorev && e.t > 6 : e.t > 30;
        if (e.durum === 'olayda' && (isBitti || e.t > 150)) e.durum = 'donuyor';
        else if (e.durum === 'donuyor' && hepsi) this.ayril(e);
      } else if (e.t > 8 && uzak(a.x, a.z, s.motor.x, s.motor.z) > 110) { s.trafik.sil(a); this.liste.splice(i, 1); }
      else if (e.t > 45) { this.liste.splice(i, 1); }
    }
  }
}
