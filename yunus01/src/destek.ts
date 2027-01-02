// Destek ekipleri: yol ağıyla gelir, kenara park eder. Ekip otosundakiler kapıyı açıp iner, komut alır,
// şüpheliyi kovalar, gözaltındakini araca bindirir, sonra geri biner ve devriyeye döner.
import { uzak, sinirla, aciFark, type Nokta } from './yol.ts';
import { disariIt, motorNokta } from './hareket.ts';
import { INME_SURE, CIKIS } from './anim/arac-poz.ts';
import { replik } from './replik.ts';
import type { Benzetim } from './benzetim.ts';
import type { Arac } from './trafik.ts';

export const EKIPLER = {
  yunus: { ad: 'Yunus ekibi', arac: 'yunus', renk: 0x16202e, kisi: 2, iste: 'Merkez, Yunus 01. Bulunduğum konuma destek ekibi talep ediyorum.', cevap: 'Yunus 01, anlaşıldı. En yakın ekip yönlendirildi.' },
  polis: { ad: 'Ekip otosu', arac: 'polis', renk: 0xf1f3f6, kisi: 2, iste: 'Merkez, Yunus 01. Bulunduğum noktaya bir ekip otosu gönderebilir misiniz?', cevap: 'Anlaşıldı Yunus 01, ekip otosu yola çıktı.' },
  trafik: { ad: 'Trafik ekibi', arac: 'trafik', renk: 0xf1f3f6, kisi: 2, iste: 'Merkez, Yunus 01. Trafik ekibi talep ediyorum.', cevap: 'Anlaşıldı, trafik ekibi yönlendirildi.' },
  ambulans: { ad: 'Ambulans', arac: 'ambulans', renk: 0xf4f4f4, kisi: 2, iste: 'Merkez, bir ambulans yönlendirebilir misiniz?', cevap: 'Anlaşıldı, sağlık ekibi yola çıktı.' },
  ozel: { ad: 'Özel Harekât', arac: 'zirhli', renk: 0x1c2430, kisi: 4, iste: 'Merkez, Yunus 01. Silahlı şahıs ve içeride siviller var, Özel Harekât desteği istiyorum.', cevap: 'Yunus 01, gerekçe alındı. Özel Harekât yönlendiriliyor.' },
  cekici: { ad: 'Çekici', arac: 'cekici', renk: 0xe8a317, kisi: 1, iste: 'Merkez, Yunus 01. Konumuma bir çekici rica ediyorum.', cevap: 'Anlaşıldı Yunus 01, çekici yönlendirildi.' },
} as const;
export type EkipTuru = keyof typeof EKIPLER;
export const KOMUTLAR = {
  gel: 'Benimle gel', bekle: 'Burada bekle', don: 'Aracına dön', vatandas: 'Vatandaşla konuş', kimlik: 'Kimlik kontrolü yap',
  ambulans: 'Ambulans çağır', trafik: 'Trafiği düzenle', rapor: 'Olay raporu hazırla', yolkes: 'Yolu kapat', bitir: 'Görevi sonlandır',
} as const;
export type Komut = keyof typeof KOMUTLAR | 'olay' | 'bindir';
export interface Personel {
  x: number; z: number; a: number; v: number; hedef: Nokta;
  yan: 1 | -1; asama: 'arabada' | 'iniyor' | 'ayakta' | 'biniyor' | 'bindi'; at: number;
  komut: Komut; komutT: number; ust?: string; boy: number; sonGorulen: Nokta | null; ara: number; takildi: number; bak?: Nokta;
}
export interface Ekip { id: number; tur: EkipTuru; arac: Arac; durum: 'yolda' | 'olayda' | 'donuyor' | 'ayriliyor'; hedef: Nokta; kalan: number; eta: number; t: number; kisiler: Personel[]; gorevVardi: boolean; sahis?: import('./asayis.ts').Sahis; bindirT?: number; }
export const otolu = (tur: EkipTuru) => tur === 'polis' || tur === 'trafik';

export class Destek {
  liste: Ekip[] = []; sayac = 1; private sim: Benzetim;
  constructor(sim: Benzetim) { this.sim = sim; }
  /** Olayın yeri: kaçan kişi, hedef araç ya da oyuncu. */
  olayYeri(): Nokta {
    const s = this.sim, g = s.gorev;
    if (s.kacak) return [s.kacak.x, s.kacak.z];
    if (g?.olay && !g.olay.devir) return [...g.olay.yer] as Nokta;
    if (g?.hedef && g.durum === 'durdu') return [g.hedef.x, g.hedef.z];
    const b = s.yayaModu ? s.yaya : s.motor;
    return [b.x, b.z];
  }
  cagir(tur: EkipTuru, yer?: Nokta): Ekip | null {
    const s = this.sim, y = s.yol, tr = s.trafik, E = EKIPLER[tur];
    if (this.liste.some((e) => e.tur === tur && e.durum !== 'ayriliyor')) { s.anons('Merkez', `${E.ad} zaten yolda.`); return null; }
    const hedef = yer ?? this.olayYeri(), q = y.enYakin(hedef[0], hedef[1]);
    if (!q) return null;
    const sonlar = q.e.tek ? [q.e.i * 2] : s.rast() < 0.5 ? [q.e.i * 2, q.e.i * 2 + 1] : [q.e.i * 2 + 1, q.e.i * 2];
    for (const son of sonlar) {
      for (const aday of this.baslangiclar(son, hedef)) {
        const a = tr.bosArac(E.arac, E.renk);
        tr.yerlestir(a, aday.yol[0], 0.2, 0);
        if (tr.araclar.some((b) => uzak(a.x, a.z, b.x, b.z) < 9)) continue;
        a.mod = 'ambulans'; a.hizAzami = 14; a.rota = aday.yol.slice(1); a.ozel = { destek: tur, acil: true }; tr.araclar.push(a);
        const ekip: Ekip = { id: this.sayac++, tur, arac: a, durum: 'yolda', hedef: [q.x, q.z], kalan: aday.boy, eta: Math.round(aday.boy / 9 + 3), t: 0, kisiler: [], gorevVardi: !!s.gorev };
        if (otolu(tur)) for (const yan of [1, -1] as const) ekip.kisiler.push(this.yeniKisi(a, yan, 'arabada'));
        this.liste.push(ekip);
        if (otolu(tur)) setTimeout(() => s.anons(E.ad, replik('yolda')), 0);
        return ekip;
      }
    }
    s.anons('Merkez', 'Yunus 01, şu an uygun ekip yok.');
    return null;
  }
  private yeniKisi(a: Arac, yan: 1 | -1, asama: Personel['asama']): Personel {
    return { x: a.x, z: a.z, a: a.a, v: 0, hedef: [a.x, a.z], yan, asama, at: 0, komut: 'olay', komutT: 0, boy: 0.97 + this.sim.rast() * 0.06, sonGorulen: null, ara: 0, takildi: 0 };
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
    for (const e of this.liste) if (e.durum === 'yolda' || e.durum === 'olayda') { n++; if (e.durum === 'olayda') this.gonder(e); else this.ayril(e); }
    return n;
  }
  temizle() { for (const e of this.liste) this.sim.trafik.sil(e.arac); this.liste = []; }
  /** Ekibi araçlarına yollar. */
  gonder(e: Ekip) {
    if (e.durum !== 'olayda') return;
    e.durum = 'donuyor'; e.t = 0;
    for (const k of e.kisiler) { if (k.komut !== 'bindir') k.komut = 'don'; k.ust = undefined; }
    if (otolu(e.tur)) this.sim.anons(EKIPLER[e.tur].ad, replik('donuyor'));
  }
  /** Oyuncunun yanındaki (komut verilebilecek) ekip polisi. */
  yakinPolis(): { e: Ekip; k: Personel } | null {
    const s = this.sim; if (!s.yayaModu) return null;
    let en: { e: Ekip; k: Personel } | null = null, d = 2.8;
    for (const e of this.liste) if (e.durum === 'olayda' && otolu(e.tur)) for (const k of e.kisiler) { const u = uzak(k.x, k.z, s.yaya.x, s.yaya.z); if (k.asama === 'ayakta' && u < d) { d = u; en = { e, k }; } }
    return en;
  }
  /** Komut: polis önce oyuncuya döner, onaylar, sonra işe koyulur. */
  komut(e: Ekip, k: Personel, c: keyof typeof KOMUTLAR) {
    const s = this.sim, ad = EKIPLER[e.tur].ad;
    s.mesaj('Yunus 01', KOMUTLAR[c] + '.'); s.sonMesaj = ''; s.anons(ad, replik(c));
    k.komut = c; k.komutT = 0; k.ust = 'Nod'; k.sonGorulen = null;
    if (c === 'bitir') { this.gonder(e); }
    if (c === 'ambulans') { s.destek.cagir('ambulans'); }
  }
  private ayril(e: Ekip) { e.durum = 'ayriliyor'; e.t = 0; if (!otolu(e.tur)) e.kisiler = []; e.arac.mod = 'normal'; e.arac.rota = []; e.arac.sikisma = 0; e.arac.yanHedef = 0; e.arac.ozel.acil = false; }
  private vardi(e: Ekip) {
    const a = e.arac, s = this.sim;
    e.durum = 'olayda'; e.t = 0; e.kalan = 0; e.eta = 0; a.mod = 'bos'; a.v = 0;
    s.sonMesaj = ''; s.anons(EKIPLER[e.tur].ad, replik('geldik'));
    const o = this.olayYeri();
    if (otolu(e.tur)) { for (const [i, k] of e.kisiler.entries()) { k.at = i ? -1.05 : -0.5; k.hedef = this.olayNoktasi(a, i, o); } return; }
    for (let i = 0; i < EKIPLER[e.tur].kisi; i++) {
      const yan = i ? -1 : 1, [kx, kz] = motorNokta(a, yan * (a.en / 2 + 0.45), 0);
      const k = this.yeniKisi(a, yan as 1 | -1, 'ayakta'); k.x = kx; k.z = kz; k.hedef = this.olayNoktasi(a, i, o);
      e.kisiler.push(k);
    }
  }
  private olayNoktasi(a: Arac, i: number, o: Nokta): Nokta {
    const u = uzak(a.x, a.z, o[0], o[1]) || 1, geri = 2 + i * 1.1, yanal = i ? -0.9 : 0.9;
    const ux = (a.x - o[0]) / u, uz = (a.z - o[1]) / u;
    const h: Nokta = [o[0] + ux * geri - uz * yanal, o[1] + uz * geri + ux * yanal];
    return this.sim.yol.gorur(a.x, a.z, h[0], h[1]) ? h : [a.x + ux * -3, a.z + uz * -3];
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
        // yaklaşırken yavaşlar ve sağa yanaşır
        if (d < 35) { a.hizAzami = 6; a.yanHedef = s.trafik.kenarPayi(a, 1) * 0.85; }
        const bitti = !a.rota.length && a.cum[a.cum.length - 1] - a.s < 4;
        if (d < 9 || bitti || (d < 40 && a.sikisma > 5) || (d < 60 && e.t > 120)) this.vardi(e);
        else if (e.t > 200) { s.anons('Merkez', `${EKIPLER[e.tur].ad} trafikte kaldı, görev iptal edildi.`); this.ayril(e); }
        else if (a.sikisma > 14 && uzak(a.x, a.z, s.motor.x, s.motor.z) > 80) { a.sikisma = 0; a.verT = 6; }
      } else if (e.durum === 'olayda' || e.durum === 'donuyor') {
        for (const [j, k] of e.kisiler.entries()) this.kisiAdim(e, k, j, dt);
        if (e.durum === 'olayda') {
          const bekletilen = e.kisiler.some((k) => k.komut === 'gel' || k.komut === 'bekle' || k.komut === 'trafik' || k.komut === 'yolkes' || k.komut === 'bindir');
          const isBitti = e.gorevVardi ? !s.gorev && e.t > 14 : e.t > 45;
          if (!bekletilen && !s.asayis.ekipGerekli(e) && (isBitti || e.t > 180)) this.gonder(e);
        } else if (e.kisiler.every((k) => k.asama === (otolu(e.tur) ? 'bindi' : 'ayakta') && (otolu(e.tur) || uzak(k.x, k.z, a.x, a.z) < a.en / 2 + 0.8)) || e.t > 60) {
          for (const k of e.kisiler) if (otolu(e.tur)) k.asama = 'bindi';
          this.ayril(e);
        }
      } else if (e.t > 8 && uzak(a.x, a.z, s.motor.x, s.motor.z) > 110) { s.trafik.sil(a); this.liste.splice(i, 1); }
      else if (e.t > 60) { s.trafik.sil(a); this.liste.splice(i, 1); }
    }
  }
  private yuru(k: Personel, h: Nokta, hiz: number, dt: number, kutular: any[]) {
    const d = uzak(k.x, k.z, h[0], h[1]);
    if (d < 0.14) { k.v = 0; return true; }
    let yon = Math.atan2(h[0] - k.x, h[1] - k.z);
    if (k.takildi > 0.4) yon += k.yan * 1.3; // engelin etrafından dolan
    const ad = Math.min(d, hiz * dt);
    let [nx, nz] = disariIt(this.sim.yol, kutular, k.x + Math.sin(yon) * ad, k.z + Math.cos(yon) * ad);
    const ilerleme = uzak(nx, nz, k.x, k.z);
    k.takildi = ilerleme < ad * 0.45 ? k.takildi + dt : Math.max(0, k.takildi - dt * 0.6);
    if (k.takildi > 2.5) k.takildi = 0;
    if (ilerleme > 1e-4) k.a += aciFark(Math.atan2(nx - k.x, nz - k.z), k.a) * Math.min(1, dt * 9);
    k.x = nx; k.z = nz;
    k.v += (hiz - k.v) * Math.min(1, dt * 5);
    return false;
  }
  private don(k: Personel, p: Nokta, dt: number) { k.a += aciFark(Math.atan2(p[0] - k.x, p[1] - k.z), k.a) * Math.min(1, dt * 5); }
  private kisiAdim(e: Ekip, k: Personel, j: number, dt: number) {
    const s = this.sim, a = e.arac, ad = EKIPLER[e.tur].ad;
    k.komutT += dt;
    if (k.asama === 'iniyor' || k.asama === 'arabada' && e.durum === 'olayda') {
      if (k.asama === 'arabada') {
        k.at += dt;
        // kapının önü doluysa bekler
        const [x, z] = motorNokta(a, k.yan * CIKIS.x, CIKIS.z), dolu = s.trafik.araclar.some((b) => b !== a && uzak(b.x, b.z, x, z) < b.boy / 2 + 0.3) || !s.yol.gorur(a.x, a.z, x, z);
        if (k.at >= 0) { if (dolu && k.at < 5) return; k.asama = 'iniyor'; k.at = 0; s.olay('kapi', [a.x, a.z]); }
        return;
      }
      const once = k.at; k.at += dt;
      if (once < 2.45 && k.at >= 2.45) s.olay('kapiKapat', [a.x, a.z]);
      if (k.at >= INME_SURE) { k.asama = 'ayakta'; [k.x, k.z] = motorNokta(a, k.yan * CIKIS.x, CIKIS.z); k.a = a.a; k.komutT = 0; if (j === 0) s.anons(ad, replik('selam')); }
      return;
    }
    if (k.asama === 'biniyor') {
      const once = k.at; k.at -= dt;
      if (once > 2.45 && k.at <= 2.45) s.olay('kapi', [a.x, a.z]);
      if (once > 0.65 && k.at <= 0.65) s.olay('kapiKapat', [a.x, a.z]);
      if (k.at <= 0) { k.asama = 'bindi'; k.at = 0; }
      return;
    }
    if (k.asama === 'bindi' || k.asama === 'arabada') return;
    // ---- ayakta ----
    const kutular = s.kutular(), ben = s.yayaModu ? s.yaya : s.motor, kc = s.kacak, o = this.olayYeri();
    for (const x of e.kisiler) if (x !== k && x.asama === 'ayakta') { const d = uzak(x.x, x.z, k.x, k.z); if (d < 0.7 && d > 0.01) { k.x += (k.x - x.x) / d * (0.7 - d) * 0.5; k.z += (k.z - x.z) / d * (0.7 - d) * 0.5; } }
    if (k.ust === 'Nod' && k.komutT > 1.3) k.ust = undefined;
    if (k.komutT < 0.9 && k.komut !== 'olay' && k.komut !== 'don' && k.komut !== 'bindir') { k.v = 0; this.don(k, [ben.x, ben.z], dt); return; }
    const kos = 4.1 * (0.93 + (k.boy - 0.97));
    // kaçan şüpheli: görürse kovalar, görmezse son gördüğü yere gider ve arar
    if (kc && (k.komut === 'olay' || k.komut === 'gel') && e.durum === 'olayda' && (kc.durum === 'kac' || kc.durum === 'sendele' || kc.durum === 'tepki')) {
      const d = uzak(k.x, k.z, kc.x, kc.z), goruyor = d < 45 && s.yol.gorur(k.x, k.z, kc.x, kc.z);
      if (goruyor) {
        if (!k.sonGorulen && j === 0) { s.sonMesaj = ''; s.anons(ad, replik('kaciyor')); }
        k.sonGorulen = [kc.x, kc.z]; k.ara = 0; k.ust = undefined;
        if (d > 2.2) this.yuru(k, [kc.x, kc.z], kos, dt, kutular); else { k.v = 0; this.don(k, [kc.x, kc.z], dt); }
        if (d < 12 && j === 1 && s.rast() < dt * 0.25) { s.sonMesaj = ''; s.anons(ad, replik('dur')); s.olay('dur'); }
        return;
      }
      if (k.sonGorulen) {
        if (this.yuru(k, k.sonGorulen, kos * 0.75, dt, kutular) || k.takildi > 2) {
          if (!k.ara) { s.sonMesaj = ''; s.anons(ad, replik('kayip')); }
          k.ara += dt; k.a += Math.sin(k.ara * 1.7) * dt * 1.8; k.ust = 'LookAround';
          if (k.ara > 6) { k.sonGorulen = null; k.ust = undefined; }
        }
        return;
      }
    }
    if (kc && kc.durum === 'teslim' && k.komut === 'olay') {
      // teslim olan şahsın yanında bekler
      const h: Nokta = [kc.x + Math.sin(kc.a + (j ? 1.9 : -1.9)) * 1.5, kc.z + Math.cos(kc.a + (j ? 1.9 : -1.9)) * 1.5];
      if (this.yuru(k, h, uzak(k.x, k.z, h[0], h[1]) > 5 ? kos : 1.5, dt, kutular)) { this.don(k, [kc.x, kc.z], dt); if (j === 0 && k.ust !== 'Talk' && k.komutT > 1) { k.ust = 'Talk'; s.sonMesaj = ''; s.anons(ad, replik('sakin')); } if (j === 1) k.ust = 'HandsBelt'; }
      return;
    }
    switch (k.komut) {
      case 'gel': { const h = motorNokta({ x: ben.x, z: ben.z, a: s.yayaModu ? s.yaya.a : s.motor.a }, j ? -1.1 : 1.1, -1.4), d = uzak(k.x, k.z, h[0], h[1]); k.ust = undefined; if (d > 0.6 ? this.yuru(k, h, d > 7 ? kos : d > 2.5 ? 2.6 : 1.4, dt, kutular) : true) { k.v = 0; this.don(k, o, dt); } return; }
      case 'bekle': k.v = 0; if (k.komutT > 1.4) k.ust = 'HandsBehind'; this.don(k, [ben.x, ben.z], dt); return;
      case 'rapor': k.v = 0; k.ust = k.komutT > 6 ? 'Tablet' : 'Notes'; if (k.komutT > 12) { k.komut = 'olay'; k.ust = undefined; s.sonMesaj = ''; s.anons(ad, 'Tutanak hazır, sisteme girdim.'); } return;
      case 'ambulans': { k.v = 0; k.ust = k.komutT < 3.5 ? 'CollectInformation' : undefined; if (k.komutT > 4) k.komut = 'olay'; return; }
      case 'trafik': case 'yolkes': {
        const q = s.yol.enYakin(k.bak?.[0] ?? a.x, k.bak?.[1] ?? a.z)!; if (!k.bak) k.bak = [q.x, q.z];
        const h: Nokta = [q.x + Math.cos(q.aci) * (j ? -1.4 : 1.4), q.z - Math.sin(q.aci) * (j ? -1.4 : 1.4)];
        if (this.yuru(k, h, 1.8, dt, kutular)) { const karsi: Nokta = [k.x - Math.sin(q.aci) * (j ? -5 : 5), k.z - Math.cos(q.aci) * (j ? -5 : 5)]; this.don(k, karsi, dt); k.ust = k.komut === 'yolkes' ? 'CallBackup' : (k.komutT % 7 < 3.5 ? 'Halt' : 'Point'); if (k.ust === 'CallBackup' && k.komutT % 5 > 2.4) k.ust = 'Halt'; }
        return;
      }
      case 'vatandas': case 'kimlik': {
        let y: any = kc && k.komut === 'kimlik' ? kc : null, d = 22;
        if (!y) for (const x of s.yayalar.liste) { const u = uzak(k.x, k.z, x.x, x.z); if (u < d) { d = u; y = x; } }
        if (!y) { k.komut = 'olay'; s.anons(ad, 'Yakında konuşacak kimse yok.'); return; }
        if (uzak(k.x, k.z, y.x, y.z) > 1.5) { this.yuru(k, [y.x, y.z], 1.6, dt, kutular); y.bekle = 4; k.ara = 0; return; }
        k.v = 0; this.don(k, [y.x, y.z], dt); y.bekle = 3; y.a = Math.atan2(k.x - y.x, k.z - y.z);
        k.ust = k.komut === 'kimlik' ? 'CollectInformation' : 'Talk'; k.ara += dt;
        if (k.ara > 3.5 && k.ara - dt <= 3.5) { s.sonMesaj = ''; s.anons(k.komut === 'kimlik' ? 'Merkez' : 'Vatandaş', k.komut === 'kimlik' ? 'Sorgu temiz, herhangi bir kayıt yok.' : replik('vatandasCevap')); }
        if (k.ara > 6) { k.komut = 'olay'; k.ust = undefined; k.ara = 0; }
        return;
      }
      case 'bindir': {
        const k2 = e.sahis;
        if (!k2) { k.komut = 'olay'; return; }
        const kapi = motorNokta(a, -1.55, -0.55);
        if (!e.bindirT) {
          const sd = uzak(k.x, k.z, k2.x, k2.z);
          if (uzak(k2.x, k2.z, kapi[0], kapi[1]) > 1.2 && sd > 1.6) { this.yuru(k, [k2.x, k2.z], 1.7, dt, kutular); return; }
          if (!this.yuru(k, kapi, 1.3, dt, kutular.filter((q) => uzak(q.x, q.z, a.x, a.z) > 0.5)) && !(uzak(k.x, k.z, kapi[0], kapi[1]) < 0.7 && k.takildi > 0.6)) return;
          if (uzak(k2.x, k2.z, kapi[0], kapi[1]) > 2) return;
          e.bindirT = 0.001; s.olay('kapi', [a.x, a.z]); k2.durum = 'biniyor';
          [k2.x, k2.z] = motorNokta(a, -1.35, -0.55);
        }
        k.v = 0; this.don(k, [a.x, a.z], dt); e.bindirT += dt;
        k2.a = a.a + Math.PI / 2; k2.arac = a;
        const u = sinirla((e.bindirT - 0.9) / 1.2, 0, 1); [k2.x, k2.z] = motorNokta(a, -1.35 + u * 0.93, -0.55);
        if (e.bindirT > 2.6) { e.bindirT = 0; e.sahis = undefined; k2.durum = 'arabada'; k.komut = 'olay'; s.olay('kapiKapat', [a.x, a.z]); if (s.asayis.kisi === k2) s.asayis.kisi = null; s.asayis.sayac.puan += 20; s.sonMesaj = ''; s.anons(ad, 'Şahıs araçta, merkeze götürüyoruz.'); this.gonder(e); }
        return;
      }
      case 'don': {
        const [x, z] = motorNokta(a, k.yan * (otolu(e.tur) ? CIKIS.x : a.en / 2 + 0.45), otolu(e.tur) ? CIKIS.z : 0);
        k.ust = undefined;
        if (this.yuru(k, [x, z], 1.6, dt, kutular.filter((q) => uzak(q.x, q.z, a.x, a.z) > 0.5)) || (uzak(k.x, k.z, x, z) < 0.5 && k.takildi > 0.6)) {
          k.v = 0;
          if (!otolu(e.tur)) return;
          // kapıya döner, sonra biner
          k.a += aciFark(a.a, k.a) * Math.min(1, dt * 8);
          if (Math.abs(aciFark(a.a, k.a)) < 0.06 && (j === 0 || e.kisiler[0].asama !== 'ayakta')) { k.asama = 'biniyor'; k.at = INME_SURE; k.x = x; k.z = z; }
        }
        return;
      }
      default: {
        if (e.durum === 'donuyor') { k.komut = 'don'; return; }
        if (this.yuru(k, k.hedef, uzak(k.x, k.z, k.hedef[0], k.hedef[1]) > 6 ? 2.6 : 1.45, dt, kutular) || k.takildi > 2) {
          k.v = 0;
          // beklerken: ara sıra birbirine dönüp konuşur, oyuncu yaklaşınca ona bakar
          const es = e.kisiler[1 - j], faz = (e.t + j * 3.3) % 14;
          if (uzak(k.x, k.z, ben.x, ben.z) < 3.5) { this.don(k, [ben.x, ben.z], dt); k.ust = undefined; }
          else if (es && faz < 3.6) { this.don(k, [es.x, es.z], dt); k.ust = 'Talk'; }
          else if (es && es.ust === 'Talk') { this.don(k, [es.x, es.z], dt); k.ust = faz % 3 < 1.4 ? 'Nod' : undefined; }
          else { this.don(k, o, dt); k.ust = undefined; }
        } else k.ust = undefined;
      }
    }
  }
}
