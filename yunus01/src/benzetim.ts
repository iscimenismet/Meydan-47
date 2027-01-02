// Oyunun çizimsiz çekirdeği: motor, trafik, yayalar ve görev akışı.
import { AYAR } from './ayar.ts';
import { Yol, type Nokta, uzak, sinirla, aciFark } from './yol.ts';
import { type Motor, type Girdi, type Kutu, yeniMotor, motorAdim, daireKutu } from './surus.ts';
import { Trafik, type Arac } from './trafik.ts';
import { Yayalar } from './yaya.ts';
import { puanla } from './puan.ts';
import { yeniYaya, yayaAdim, inisYani, yaklas, motorNokta, INIS_SURE, type YayaBen, type Gecis } from './hareket.ts';
import { Asayis, type Sahis } from './asayis.ts';
import { Destek } from './destek.ts';
import { siradakiGorev, olayKur, olayAdim, olayEylem, olayYap, parkKur, PARK_IHLAL, type Olay, type ParkKaydi, type ParkIhlal } from './olaylar.ts';

export function tohumlu(t: number) { let s = (t % 2147483646) + 1; return () => (s = (s * 16807) % 2147483647) / 2147483647; }
export type Eylem = null | 'kontrol' | 'dur' | 'teslim' | 'yakala' | 'olay';
export interface Gorev {
  t: any; durum: 'cagri' | 'ara' | 'takip' | 'durdu' | 'yaya' | 'eskort';
  hedef: Arac | null; digerleri: Arac[];
  son: { x: number; z: number; aci: number; v: number; t: number };
  gorunur: boolean; kapali: number; arama: boolean; gosterge: number; ipucu: string; sure: number; yol: number; azami: number; kayipSayi: number;
  yayaTemas: number; aracTemas: number; duvarTemas: number; kaldirim: number; yanlis: number;
  dogrulandi: boolean; kontrolT: number; kontrolArac: Arac | null; kontrolEdilen: Set<number>; yakalaT: number; takipT: number;
  iz: Nokta[]; gozlem: Nokta[][]; varis?: Nokta; rota?: Nokta[]; uyari: number; sonDonus: any; olay?: Olay;
}
export interface Kacak { x: number; z: number; a: number; v: number; e: number; yon: number; s: number; taraf: number; t: number; teslim: boolean;
  /** tepki: polisi fark edip bakar; kac: koşar; konus: durup konuşur; sendele; teslim: elleri havada */
  durum: 'tepki' | 'kac' | 'konus' | 'sendele' | 'teslim'; kisilik: 'panik' | 'yorulan' | 'konuskan'; durumT: number; bak: number; konustu: number; kimlik: boolean; sahis?: Sahis; }

export class Benzetim {
  yol: Yol; trafik: Trafik; yayalar: Yayalar; rast: () => number;
  motor: Motor; yayaModu = false; yaya: YayaBen = yeniYaya(); kacak: Kacak | null = null;
  gecis: Gecis | null = null; destek = new Destek(this); asayis = new Asayis(this);
  olay: (ne: string, ek?: any) => void = () => {};
  siren = false; cakar = false;
  gorev: Gorev | null = null; gorevler: any[];
  trafikSayi = AYAR.trafik.orta; yayaSayi = AYAR.yaya.orta;
  cagriBekle = AYAR.cagriGecikmesi; cagriAraligi = 45; sira = 0;
  /** oyuncunun seçtiği görev; yoksa rastgele */
  secili: number | null = null; sonGorevler: string[] = [];
  parklar: ParkKaydi[] = []; parkSayac = 0; bankaZorla?: 'asilsiz' | 'kacan' | 'soygun';
  mesaj: (kim: string, metin: string) => void = () => {};
  sonucOlay: (s: any) => void = () => {};
  ses: (ne: string) => void = () => {};
  sonMesaj = ''; temasBekle = 0; kornaT = 0; t = 0;

  constructor(veri: any, gorevler: any[], tohum = 47) {
    this.rast = tohumlu(tohum); this.gorevler = gorevler;
    this.yol = new Yol(veri);
    this.trafik = new Trafik(this.yol, this.rast);
    this.yayalar = new Yayalar(this.yol, this.rast);
    const b = this.baslangic();
    this.motor = yeniMotor(b.x, b.z, b.a);
    this.trafik.oyuncu = { x: b.x, z: b.z, a: b.a, v: 0, ex: 1e9 }; this.trafik.bakis = b.a;
    this.trafik.doldur(this.trafikSayi, true);
    for (let i = 0; i < 6; i++) this.yayalar.uret(b.x, b.z, this.yayaSayi, 10);
  }
  /** Atatürk Parkı yanında, ana caddede, ileriye bakan başlangıç. */
  baslangic() {
    const y = this.yol, park: Nokta = [-155, -80];
    let en: any = null, p = 1e9;
    for (const k of y.kenar) {
      if (k.sinif > 3 || k.boy < 45) continue;
      const hat = y.seritHatti(k.i * 2, y.seritSayisi(k.i * 2) - 1), q = hat[0], n = hat[1], d = uzak(q[0], q[1], park[0], park[1]);
      if (d < p) { p = d; const a = Math.atan2(n[0] - q[0], n[1] - q[1]); const kenara = k.gen / 2 - 0.45 - y.seritYeri(k.i * 2, y.seritSayisi(k.i * 2) - 1); en = { x: q[0] + Math.sin(a) * 6 - Math.cos(a) * kenara, z: q[1] + Math.cos(a) * 6 + Math.sin(a) * kenara, a, l: k.i * 2 }; }
    }
    return en;
  }
  anons(kim: string, metin: string) {
    if (metin === this.sonMesaj) return;
    this.sonMesaj = metin; this.ses('telsiz'); this.mesaj(kim, metin);
  }

  // ---------------- görevler ----------------
  cagriAc(i: number) {
    if (this.gorev) return false;
    const t = this.gorevler[i];
    const g: Gorev = {
      t, durum: 'cagri', hedef: null, digerleri: [], son: { x: 0, z: 0, aci: 0, v: 0, t: 0 }, gorunur: false, kapali: 0, arama: false, gosterge: 0, ipucu: '', sure: 0, yol: 0, azami: 0, kayipSayi: 0,
      yayaTemas: 0, aracTemas: 0, duvarTemas: 0, kaldirim: 0, yanlis: 0, dogrulandi: false, kontrolT: 0, kontrolArac: null, kontrolEdilen: new Set(), yakalaT: 0, takipT: 0, iz: [], gozlem: [], uyari: 0, sonDonus: null,
    };
    const [l, oran] = this.noktaSec(t);
    const n = this.yol.noktalar(l), m = n[Math.floor(n.length / 2)];
    g.son = { x: m[0], z: m[1], aci: this.yol.bagAci(l), v: 0, t: 0 };
    (g as any).basL = l; (g as any).oran = oran;
    this.gorev = g; this.sonGorevler = [...this.sonGorevler, t.id].slice(-4);
    this.anons('Merkez', t.cagri); this.ses('cagri');
    return true;
  }
  /** Görev için geçerli bir başlangıç bağlantısı: oyuncudan uzak, görev bölgesinde, önünde yan sokak dönüşü olan. */
  noktaSec(t: any): [number, number] {
    const y = this.yol, m = this.motor;
    const uygun = y.kenar.filter((k) => {
      if (k.boy < 30 || k.sinif > 3 || (t.sokak && y.adlar[k.ad] !== t.sokak)) return false;
      const p = k.pts[0];
      return uzak(p[0], p[1], t.nokta[0], t.nokta[1]) < t.yaricap;
    });
    const liste = uygun.length ? uygun : y.kenar.filter((k) => k.boy > 30 && k.sinif <= 3);
    let yedek: [number, number] = [liste[0].i * 2, 0.4];
    for (let d = 0; d < 80; d++) {
      const k = liste[Math.floor(this.rast() * liste.length)], l = k.i * 2 + (!k.tek && this.rast() < 0.5 ? 1 : 0);
      const orta = k.pts[Math.floor(k.pts.length / 2)], od = uzak(orta[0], orta[1], m.x, m.z);
      if (od < 90 || od > (d < 40 ? 320 : 900)) continue;
      yedek = [l, 0.4];
      if (this.yanSokakRotasi(l)) return [l, 0.4];
    }
    return yedek;
  }
  /** l'den 60-320 m içinde bir ara sokağa belirgin dönüş yapan bağlantı dizisi. */
  yanSokakRotasi(l: number): number[] | null {
    const y = this.yol, kuyruk: { l: number; yol: number[]; boy: number }[] = [{ l, yol: [], boy: 0 }];
    for (let i = 0; i < kuyruk.length && i < 60; i++) {
      const q = kuyruk[i];
      for (const m of y.devam(q.l)) {
        if (m >> 1 === q.l >> 1) continue;
        const k = y.kenarOf(m), don = Math.abs(aciFark(y.bagAci(m), y.bagAci(q.l, true)));
        const yol = [...q.yol, m];
        if (k.sinif === 4 && don > 0.9 && don < 2.2 && q.boy > 40 && k.boy > 25 && y.devam(m).some((x) => x >> 1 !== m >> 1)) return yol;
        if (q.boy + k.boy < 320 && don < 0.6 && yol.length < 7) kuyruk.push({ l: m, yol, boy: q.boy + k.boy });
      }
    }
    return null;
  }
  aracKoy(l: number, oran: number, tur: string, renk: number, ozel: any): Arac {
    const tr = this.trafik, a = tr.bosArac(tur, renk);
    a.ozel = { ...ozel }; tr.yerlestir(a, l, oran, 0);
    for (const b of [...tr.araclar]) if (uzak(a.x, a.z, b.x, b.z) < (a.boy + b.boy) / 2 + 3 && b.mod === 'normal') tr.sil(b);
    a.mod = 'bekleyen'; a.ozel.merkez = [a.x, a.z]; a.sonrakiDurak = 1e9;
    tr.araclar.push(a);
    return a;
  }
  kabul() {
    const g = this.gorev; if (!g || g.durum !== 'cagri') return;
    const t = g.t, l = (g as any).basL;
    this.anons('Ekip', 'Yunus 01, anlaşıldı.');
    if (t.tur === 'eskort') return this.eskortKur(g);
    if (t.tur === 'hirsizlik' || t.tur === 'banka' || t.tur === 'park') return olayKur(this, g);
    g.durum = 'ara';
    g.hedef = this.aracKoy(l, (g as any).oran, t.arac, t.renk, t.ozel);
    g.hedef.ozel.hedef = true;
    const y = this.yol;
    for (let i = 0; i < t.digerSayi; i++) {
      // benzer araçlar: aynı tür ve renk, ayırt edici ayrıntı farklı
      const c = [...y.ag.cevre(g.son.x, g.son.z, 130)].map((v) => v[0]).filter((k) => k.boy > 30 && k.i !== l >> 1 && k.sinif < 5);
      if (!c.length) break;
      const k = c[Math.floor(this.rast() * c.length)];
      g.digerleri.push(this.aracKoy(k.i * 2, 0.5, t.arac, t.renk, t.digerOzel[i % t.digerOzel.length]));
    }
  }
  eskortKur(g: Gorev) {
    const y = this.yol, m = this.motor, tr = this.trafik;
    const bas = y.enYakin(m.x - Math.sin(m.a) * 45, m.z - Math.cos(m.a) * 45, (k) => k.sinif < 4) || y.enYakin(m.x, m.z)!;
    const l = bas.e.i * 2 + (!bas.e.tek && Math.cos(bas.aci - m.a) < 0 ? 1 : 0);
    let yol: number[] | null = null;
    for (let d = 0; d < 60 && !yol; d++) {
      const n = Math.floor(this.rast() * y.dugum.length), p = y.dugum[n], u = uzak(p[0], p[1], m.x, m.z);
      if (u < 550 || u > 900 || !y.komsu[n].some((k) => k.sinif <= 2)) continue;
      const r = y.rota(l, n); if (!r) continue;
      const isik = new Set(r.map((q) => this.trafik.isikKume.get(y.son(q))).filter(Boolean));
      if (isik.size >= 2 || d > 30) yol = r;
    }
    if (!yol) { this.gorev = null; this.anons('Merkez', 'Güzergâh bulunamadı, çağrı iptal.'); return; }
    const a = tr.bosArac('ambulans');
    const oran = l === bas.e.i * 2 ? bas.s / bas.e.boy : 1 - bas.s / bas.e.boy;
    tr.yerlestir(a, l, sinirla(oran, 0.05, 0.9), 0);
    for (const b of [...tr.araclar]) if (uzak(a.x, a.z, b.x, b.z) < 9) tr.sil(b);
    a.mod = 'ambulans'; a.hizAzami = 14; a.rota = yol.slice(1); tr.araclar.push(a);
    g.hedef = a; g.durum = 'eskort';
    g.rota = yol.flatMap((q) => y.noktalar(q));
    g.varis = y.dugum[y.son(yol[yol.length - 1])];
  }
  aktar() {
    if (this.gorev?.durum !== 'cagri') return;
    this.gorev = null; this.bekle(); this.secili = null; this.ses('iptal');
    this.anons('Merkez', 'Anlaşıldı Yunus 01, çağrı başka ekibe aktarıldı.');
  }
  /** İki çağrı arası: varsayılan ayarda 35–95 saniye. */
  bekle() { this.cagriBekle = this.cagriAraligi * (0.78 + this.rast() * 1.33); }
  iptal() { this.temizle(); this.destek.temizle(); this.asayis.temizle(); this.gecis = null; this.gorev = null; this.secili = null; this.bekle(); }
  temizle() {
    const g = this.gorev; if (!g) return;
    for (const a of [g.hedef, ...g.digerleri]) if (a) this.trafik.sil(a);
    if (g.olay?.park) this.parkSil(g.olay.park);
    this.kacak = null;
  }
  bitir(basari: boolean, neden: string) {
    const g = this.gorev; if (!g) return;
    const ases = !!(g.t as any).asayis, kc = this.kacak, hedefArac = g.hedef;
    const puan = puanla({ basari, yayaTemas: g.yayaTemas, aracTemas: g.aracTemas, duvarTemas: g.duvarTemas, kaldirim: g.kaldirim, yanlis: g.yanlis, sure: g.sure, par: g.t.par });
    const ek = g.olay ? (g.olay.tur === 'hirsizlik' && basari ? [['Şüpheli yakalandı', true], ['Çanta kurtarıldı', true]] : g.olay.ek) : [];
    if (g.olay?.park && !g.olay.park.yazildi) this.parkSil(g.olay.park);
    const s = { id: g.t.id, ad: g.t.ad, basari, neden, puan, ek, sure: g.sure, yol: g.yol, azami: g.azami, kayip: g.kayipSayi, temas: g.yayaTemas + g.aracTemas + g.duvarTemas, iz: g.iz, gozlem: g.gozlem };
    // araçlar sahnede kalır, trafiğe karışır ya da kenarda bekler
    for (const a of g.digerleri) { a.mod = 'normal'; a.ozel.hedef = false; }
    if (g.hedef && ases && basari) { /* araç işlem için kenarda kalır */ } else if (g.hedef) { if (basari && g.t.tur !== 'eskort') { g.hedef.mod = 'bos'; this.birakilanlar.push({ a: g.hedef, t: 25 }); } else { g.hedef.mod = 'normal'; g.hedef.ozel.hedef = false; g.hedef.yanHedef = 0; g.hedef.rota = []; } }
    this.kacak = null; this.gorev = null; this.bekle(); if (!ases) { this.sira++; this.secili = null; }
    if (basari && kc) this.asayis.sahisYakalandi(kc, neden.includes('yakala'));
    else if (basari && ases && hedefArac) this.asayis.takipBitti(hedefArac);
    this.anons('Merkez', basari ? 'Eline sağlık Yunus 01. Devriyeye devam.' : neden);
    this.sonucOlay({ ...s, asayis: ases });
  }
  birakilanlar: { a: Arac; t: number }[] = [];
  parkSil(p: ParkKaydi) { this.trafik.sil(p.arac); this.parklar = this.parklar.filter((q) => q !== p); }
  /** Devriyede de görülebilen hatalı parklar: uzaklaşılanlar kalkar, yakında yenisi belirir. */
  private parkAdim() {
    const b = this.yayaModu ? this.yaya : this.motor;
    for (const p of [...this.parklar]) if (p !== this.gorev?.olay?.park && uzak(p.arac.x, p.arac.z, b.x, b.z) > (p.yazildi ? 80 : 320)) this.parkSil(p);
    if (this.parklar.length >= 2 || this.t < 20 || this.rast() > 0.25) return;
    const liste = [...new Set([...this.yol.ag.cevre(b.x, b.z, 160)].map((v) => v[0]))].filter((k) => k.sinif >= 2 && k.sinif <= 4 && k.boy > 35);
    if (!liste.length) return;
    const k = liste[Math.floor(this.rast() * liste.length)], p = k.pts[Math.floor(k.pts.length / 2)];
    if (uzak(p[0], p[1], b.x, b.z) < 60 || this.parklar.some((q) => uzak(q.arac.x, q.arac.z, p[0], p[1]) < 50)) return;
    const turler = Object.keys(PARK_IHLAL) as ParkIhlal[];
    parkKur(this, k.i * 2, 0.5, turler[Math.floor(this.rast() * turler.length)]);
  }

  // ---------------- eylemler ----------------
  gorusVar(x: number, z: number, a: number) {
    const m = this.yayaModu ? this.yaya : this.motor, d = uzak(m.x, m.z, x, z), G = AYAR.gorus;
    if (d > G.mesafe) return false;
    if (d > G.yakin && Math.abs(aciFark(Math.atan2(x - m.x, z - m.z), m.a)) > G.aci) return false;
    const s = Math.sin(a) * 0.8, c = Math.cos(a) * 0.8;
    return this.yol.gorur(m.x, m.z, x, z) || this.yol.gorur(m.x, m.z, x + s, z + c) || this.yol.gorur(m.x, m.z, x - s, z - c);
  }
  adaylar(): Arac[] { const g = this.gorev; return g && g.durum === 'ara' && g.hedef ? [g.hedef, ...g.digerleri] : []; }
  eylem(): { tur: Eylem; arac?: Arac; etiket?: string } {
    const g = this.gorev, m = this.motor;
    if (!g || g.durum === 'cagri') return { tur: null };
    if (g.olay && !g.olay.devir && !this.kacak) return olayEylem(this);
    if (this.kacak) return this.yayaModu && uzak(this.yaya.x, this.yaya.z, this.kacak.x, this.kacak.z) < AYAR.yaya_mod.yakala && this.yol.gorur(this.yaya.x, this.yaya.z, this.kacak.x, this.kacak.z) ? { tur: 'yakala' } : { tur: null };
    if (this.yayaModu) return { tur: null };
    if (g.durum === 'ara' && !g.kontrolArac) {
      let en: Arac | undefined, d = 24;
      for (const a of this.adaylar()) { const u = uzak(a.x, a.z, m.x, m.z); if (u < d && !g.kontrolEdilen.has(a.id) && this.gorusVar(a.x, a.z, a.a)) { d = u; en = a; } }
      if (en) return { tur: 'kontrol', arac: en };
      if (g.dogrulandi && g.gorunur && uzak(g.hedef!.x, g.hedef!.z, m.x, m.z) < 40) return { tur: 'dur' };
    }
    if (g.durum === 'durdu' && g.hedef!.v < 0.3 && uzak(g.hedef!.x, g.hedef!.z, m.x, m.z) < 6 && Math.abs(m.v) < 0.6) return { tur: 'teslim' };
    return { tur: null };
  }
  yap() {
    const e = this.eylem(), g = this.gorev; if (!g || !e.tur) return;
    if (e.tur === 'olay') return olayYap(this);
    if (e.tur === 'kontrol') { g.kontrolArac = e.arac!; g.kontrolT = 1.4; this.anons('Ekip', 'Bakıyorum…'); }
    else if (e.tur === 'dur') this.durAnonsu();
    else if (e.tur === 'teslim') this.bitir(true, 'Şüpheli güvenli şekilde teslim alındı.');
  }
  durAnonsu() {
    const g = this.gorev!, h = g.hedef!;
    g.durum = 'takip'; this.ses('anons'); this.mesaj('Yunus 01', 'Polis! Sağa çek, dur!');
    if (this.rast() < g.t.uyma) { h.mod = 'duracak'; h.bekle = 0; g.durum = 'durdu'; this.anons('Ekip', 'Uyarıya uyuyor, sağa çekiyor.'); return; }
    h.mod = 'kacan'; h.hizAzami = AYAR.supheli[g.t.hiz as 'normal']; h.ozel.panik = 0.5 + this.rast(); h.ver = 0; h.yanHedef = 0; h.durakT = 0;
    const r = this.yanSokakRotasi(this.trafik.simdiki(h).l);
    // planlanmış ilk dönüş (kavşak eğrisi henüz eklenmemişse)
    if (r && h.parcalar[h.parcalar.length - 1].l === this.trafik.simdiki(h).l) h.rota = r;
    this.anons('Ekip', 'Durmuyor, kaçıyor! Takipteyiz.');
  }
  korna() {
    this.ses('korna'); this.kornaT = 1;
    const m = this.motor;
    for (const a of this.trafik.araclar) {
      const dx = a.x - m.x, dz = a.z - m.z, i = dx * Math.sin(m.a) + dz * Math.cos(m.a);
      if (i > 0 && i < 18 && Math.abs(-dx * Math.cos(m.a) + dz * Math.sin(m.a)) < 3 && a.mod === 'normal' && a.v < 0.5) a.sikisma = Math.max(a.sikisma, 5);
    }
  }
  sirenAc(v = !this.siren) { this.siren = v; if (v) this.cakar = true; }
  /** Anında in/bin (testler ve güvenli konuma dönüş için). */
  inBin() {
    const m = this.motor;
    if (!this.yayaModu) {
      if (Math.abs(m.v) > 0.5) return false;
      this.yayayaGec(inisYani(m, this.yol, this.kutular()) ?? 1); return true;
    }
    if (uzak(this.yaya.x, this.yaya.z, m.x, m.z) > 2.6) return false;
    this.yayaModu = false; this.gecis = null; return true;
  }
  private yayayaGec(yan: 1 | -1) {
    const m = this.motor, [x, z] = motorNokta(m, yan * 0.78, -0.2), guc = this.yaya.guc;
    this.yayaModu = true; this.yaya = yeniYaya(x, z, m.a); this.yaya.guc = guc; m.v = 0;
  }
  /** Animasyonlu iniş/biniş başlatır. */
  inisBaslat(): boolean {
    const m = this.motor;
    if (this.gecis) return false;
    if (!this.yayaModu) {
      if (Math.abs(m.v) > 0.5) { this.mesaj('Sistem', 'İnmek için motoru tamamen durdur.'); return false; }
      const yan = inisYani(m, this.yol, this.kutular());
      if (!yan) { this.mesaj('Sistem', 'İki yanda da inecek boşluk yok; biraz ileri al.'); return false; }
      m.v = 0; this.gecis = { tur: 'in', t: 0, yan }; this.olay('inis'); return true;
    }
    if (uzak(this.yaya.x, this.yaya.z, m.x, m.z) > 3) return false;
    const y = this.yaya, sol = (y.x - m.x) * Math.cos(m.a) - (y.z - m.z) * Math.sin(m.a) >= 0 ? 1 : -1;
    this.gecis = { tur: 'yaklas', t: 0, yan: sol }; return true;
  }
  private gecisAdim(dt: number) {
    const g = this.gecis!, m = this.motor;
    g.t += dt; m.v = 0;
    if (g.tur === 'in' && g.t >= INIS_SURE) { this.gecis = null; this.yayayaGec(g.yan); this.olay('indi'); }
    else if (g.tur === 'bin' && g.t >= INIS_SURE) { this.gecis = null; this.yayaModu = false; this.olay('bindi'); }
    else if (g.tur === 'yaklas') {
      if (yaklas(this.yaya, m, g.yan, dt)) { this.gecis = { tur: 'bin', t: 0, yan: g.yan }; this.olay('binis'); }
      else if (g.t > 5) this.gecis = null;
    }
  }

  // ---------------- yaya etkileşimleri ----------------
  /** Yanındaki konuşulabilecek kişi: şüpheli ya da sivil. */
  yakinKisi(): { kacak?: Kacak; yaya?: any } | null {
    const b = this.yayaModu ? this.yaya : this.motor, k = this.kacak;
    if (k) return uzak(b.x, b.z, k.x, k.z) < 14 && this.yol.gorur(b.x, b.z, k.x, k.z) ? { kacak: k } : null;
    if (!this.yayaModu) return null;
    let en: any = null, d = 2.6;
    for (const y of this.yayalar.liste) { const u = uzak(b.x, b.z, y.x, y.z); if (u < d) { d = u; en = y; } }
    return en ? { yaya: en } : null;
  }
  ihtar() {
    const g = this.gorev, k = this.kacak;
    this.ses('anons'); this.olay('ihtar'); this.mesaj('Yunus 01', 'Polis! Olduğun yerde kal!');
    if (k) {
      const b = this.yayaModu ? this.yaya : this.motor, d = uzak(b.x, b.z, k.x, k.z);
      if (d > 25 || k.durum === 'teslim') return;
      const ikna = k.kisilik === 'konuskan' ? 0.85 : k.kisilik === 'yorulan' ? (k.t > 8 ? 0.8 : 0.2) : d < 6 ? 0.45 : 0.1;
      if (this.rast() < ikna) this.teslimOl(); else { this.sonMesaj = ''; this.anons('Şüpheli', ['Yakalayamazsın!', 'Ben bir şey yapmadım!', 'Bırakın beni!'][Math.floor(this.rast() * 3)]); k.durum = 'kac'; k.durumT = 0; }
      return;
    }
    if (g && this.eylem().tur === 'dur') return this.durAnonsu();
    const q = this.yakinKisi(); if (q?.yaya) q.yaya.bekle = 6;
  }
  konus() {
    const q = this.yakinKisi(); if (!q) return;
    this.olay('konus', q);
    if (q.kacak) {
      const k = q.kacak; k.konustu++;
      this.sonMesaj = ''; this.mesaj('Yunus 01', k.durum === 'teslim' ? 'Sakin ol, sana bir şey olmayacak.' : 'Kaçmana gerek yok, konuşalım.');
      if (k.durum !== 'teslim' && (k.kisilik === 'konuskan' || k.konustu >= 3)) { k.durum = 'konus'; k.durumT = 0; this.anons('Şüpheli', 'Tamam abi, tamam… Dinliyorum.'); }
      else if (k.durum === 'teslim') this.anons('Şüpheli', 'Tamam, kimliğim cebimde.');
      return;
    }
    const y = q.yaya!; y.bekle = 6; const b = this.yaya; y.a = Math.atan2(b.x - y.x, b.z - y.z);
    this.mesaj('Yunus 01', 'İyi günler, her şey yolunda mı?');
    this.sonMesaj = ''; this.anons('Vatandaş', ['Yolunda memur bey, kolay gelsin.', 'Az önce biri koşarak geçti, dikkatimi çekti.', 'Sağ olun, bir sorun yok.', 'Parkın orada trafik yoğun, haberiniz olsun.'][y.id % 4]);
  }
  kimlik() {
    const q = this.yakinKisi(); if (!q) return;
    this.olay('kimlik', q);
    if (q.yaya) { q.yaya.bekle = 8; this.mesaj('Yunus 01', 'Kimliğinizi görebilir miyim?'); this.sonMesaj = ''; this.anons('Merkez', 'Sorgu temiz. Kaydı bulunmuyor.'); return; }
    const k = q.kacak!, b = this.yayaModu ? this.yaya : this.motor;
    if (uzak(b.x, b.z, k.x, k.z) > 3.2 || (k.durum !== 'teslim' && k.durum !== 'konus')) { this.mesaj('Yunus 01', 'Kimlik için önce durması ve yanında olman gerek.'); return; }
    k.kimlik = true; this.mesaj('Yunus 01', 'Kimliğini ver bakalım.');
    this.sonMesaj = '';
    if (k.kisilik === 'konuskan') { this.anons('Merkez', 'Aranması yok; ehliyet eksiği var. İdari işlem yeterli.'); this.bitir(true, 'Kimlik doğrulandı; şiddete başvurmadan uyarı ve tutanakla çözüldü.'); }
    else this.anons('Merkez', 'Hakkında arama kaydı var. Güvenli şekilde teslim al.');
  }
  teslimOl() {
    const k = this.kacak; if (!k || k.durum === 'teslim') return;
    k.durum = 'teslim'; k.durumT = 0; k.v = 0; k.teslim = true;
    this.sonMesaj = ''; this.anons('Şüpheli', 'Tamam, teslim oluyorum! Ellerim havada.'); this.olay('teslim');
  }

  kutular(): Kutu[] {
    const m = this.yayaModu ? this.yaya : this.motor, c: Kutu[] = [];
    for (const a of this.trafik.araclar) if (Math.abs(a.x - m.x) < 14 && Math.abs(a.z - m.z) < 14) c.push(a);
    for (const a of this.trafik.parkIz.cevre(m.x, m.z, 8)) c.push(a);
    return c;
  }

  adim(dt: number, g: Girdi & { ix?: number; iz?: number; kam?: number; kos?: boolean; yakala?: boolean; zipla?: boolean }) {
    this.t += dt;
    const m = this.motor, tr = this.trafik;
    if (this.gecis) { this.gecisAdim(dt); g = { gaz: 0, fren: 0, yon: 0, sert: false, yakala: g.yakala }; }
    const oncekiX = m.x, oncekiZ = m.z;
    this.temasBekle -= dt;
    if (!this.yayaModu) {
      const temas = this.gecis ? null : motorAdim(m, g, dt, this.yol, this.kutular());
      if (temas && temas.siddet > 1.2 && this.temasBekle <= 0) {
        this.temasBekle = 1.2; this.ses(temas.siddet > 7 ? 'kaza' : 'carpma');
        const gr = this.gorev;
        if (gr && gr.durum !== 'cagri') { if (temas.kutu) gr.aracTemas++; else gr.duvarTemas++; }
      }
    } else {
      m.v = 0;
      if (!this.gecis) { const o = yayaAdim(this.yaya, g, dt, this.yol, this.kutular()); if (o) this.olay(o); }
    }
    const ben = this.yayaModu ? this.yaya : m;
    tr.oyuncu = { x: m.x, z: m.z, a: m.a, v: m.v, ex: 1e9 }; tr.siren = this.siren;
    tr.bakis = ben.a;
    tr.adim(dt);
    this.yayalar.adim(dt, tr);
    if (Math.floor(this.t / 0.7) !== Math.floor((this.t - dt) / 0.7)) { tr.doldur(this.trafikSayi); this.yayalar.uret(ben.x, ben.z, this.yayaSayi, 55); }
    // yaya teması
    for (const y of this.yayalar.liste) {
      if (this.yayaModu || Math.abs(m.v) < 1 || uzak(y.x, y.z, m.x + Math.sin(m.a) * 0.6, m.z + Math.cos(m.a) * 0.6) > 0.75) continue;
      const hiz = Math.abs(m.v); m.v *= 0.2; y.kacis = 0.8; this.ses('carpma');
      if (this.gorev && this.gorev.durum !== 'cagri' && this.temasBekle <= 0) { this.gorev.yayaTemas++; this.temasBekle = 1.5; if (hiz > 7) this.bitir(false, 'Sivil yaralanması: görev sonlandırıldı.'); }
    }
    for (let i = this.birakilanlar.length - 1; i >= 0; i--) {
      const b = this.birakilanlar[i]; b.t -= dt;
      if (b.t <= 0 && uzak(b.a.x, b.a.z, ben.x, ben.z) > 90) { tr.sil(b.a); this.birakilanlar.splice(i, 1); }
    }
    this.destek.adim(dt);
    if (Math.floor(this.t / 3) !== Math.floor((this.t - dt) / 3)) this.parkAdim();
    this.asayis.adim(dt);
    this.gorevAdim(dt, g, uzak(oncekiX, oncekiZ, m.x, m.z));
  }

  gorevAdim(dt: number, girdi: any, yolFark: number) {
    const g = this.gorev, m = this.motor;
    if (!g) {
      if ((this.cagriBekle -= dt) <= 0) this.cagriAc(this.secili ?? siradakiGorev(this));
      return;
    }
    if (g.durum === 'cagri') return;
    g.sure += dt; g.yol += yolFark; g.azami = Math.max(g.azami, m.v);
    if (m.kaldirim && !this.yayaModu && Math.abs(m.v) > 2) g.kaldirim += dt;
    if (!g.iz.length || uzak(m.x, m.z, g.iz[g.iz.length - 1][0], g.iz[g.iz.length - 1][1]) > 6) g.iz.push([m.x, m.z]);
    const ben = this.yayaModu ? this.yaya : m;
    if (g.olay && !g.olay.devir) return olayAdim(this, g, dt, girdi);

    if (g.durum === 'eskort') {
      const a = g.hedef!, d = uzak(a.x, a.z, ben.x, ben.z);
      a.hizAzami = d > 120 ? 5 : 14;
      g.uyari -= dt;
      if (d > 120 && g.uyari <= 0) { this.sonMesaj = ''; this.anons('Merkez', 'Yunus 01, ambulans geride kaldı.'); g.uyari = 12; }
      g.son = { x: a.x, z: a.z, aci: a.a, v: a.v, t: this.t }; g.gorunur = true;
      if (!a.rota.length && a.cum[a.cum.length - 1] - a.s < 14) this.bitir(true, 'Ambulans hastaneye ulaştı.');
      else if (g.sure > 420) this.bitir(false, 'Ambulans zamanında ulaşamadı.');
      return;
    }

    const h = g.hedef!, kx = this.kacak ? this.kacak.x : h.x, kz = this.kacak ? this.kacak.z : h.z, ka = this.kacak ? this.kacak.a : h.a;
    const gor = this.gorusVar(kx, kz, ka);
    if (g.kontrolArac) {
      g.kontrolT -= dt;
      const a = g.kontrolArac;
      if (!this.gorusVar(a.x, a.z, a.a) || uzak(a.x, a.z, m.x, m.z) > 35) { g.kontrolArac = null; this.anons('Ekip', 'Göremedim, tekrar yaklaş.'); }
      else if (g.kontrolT <= 0) {
        g.kontrolArac = null; g.kontrolEdilen.add(a.id);
        if (a === h) { g.dogrulandi = true; this.ses('onay'); this.anons('Ekip', g.t.teyit); }
        else { g.yanlis++; a.mod = 'normal'; this.anons('Ekip', 'Bu değil, sivil. Devam edebilir. Aramayı sürdür.'); }
      }
    }
    // ---- görüş / kayıp ----
    const basladi = g.durum !== 'ara';
    if (gor) {
      if (g.arama) { this.anons('Ekip', 'Hedefi tekrar gördüm!'); g.gozlem.push([]); }
      g.arama = false; g.kapali = 0;
      g.son = { x: kx, z: kz, aci: ka, v: this.kacak ? this.kacak.v : h.v, t: this.t };
      if (basladi) {
        if (!g.gozlem.length) g.gozlem.push([]);
        const s = g.gozlem[g.gozlem.length - 1];
        if (!s.length || uzak(kx, kz, s[s.length - 1][0], s[s.length - 1][1]) > 6) s.push([kx, kz]);
        this.donusBildir(g);
      }
    } else if (basladi && g.durum !== 'durdu') {
      g.kapali += dt;
      if (g.kapali >= AYAR.gorus.uyari && g.kapali - dt < AYAR.gorus.uyari) this.anons('Ekip', 'Görüş kesildi!');
      if (g.kapali >= AYAR.gorus.arama && !g.arama) { g.arama = true; g.kayipSayi++; this.anons('Merkez', `Son görülme noktası haritada. Yön ${yonAdi(g.son.aci)}.`); }
      if (g.kapali >= AYAR.gorus.kayip) return this.bitir(false, 'İz kaybedildi.');
    }
    g.gorunur = gor;

    if (g.durum === 'takip') {
      const d = uzak(h.x, h.z, m.x, m.z), D = AYAR.durdurma;
      const arkada = (h.x - m.x) * Math.sin(h.a) + (h.z - m.z) * Math.cos(h.a) > 0 && Math.abs(aciFark(h.a, m.a)) < 0.9;
      const onde = (m.x - h.x) * Math.sin(h.a) + (m.z - h.z) * Math.cos(h.a) > 0 && d < 30 && h.v < 7;
      if (this.kacak) { /* yaya */ }
      else if (gor && this.temasBekle <= 0 && ((d >= D.enAz && d <= D.enCok && arkada) || (onde && d > 5))) { g.gosterge = Math.min(g.t.enAz && g.takipT < g.t.enAz ? 0.9 : 1, g.gosterge + dt / D.sure * (onde ? 1.5 : 1)); g.ipucu = onde ? 'Önünü tutuyorsun' : 'Mesafeyi koru'; }
      else if (!gor) { g.ipucu = 'Görüşü yeniden kur'; if (g.kapali > AYAR.gorus.arama) g.gosterge = Math.max(0, g.gosterge - D.azalma * dt); }
      else g.ipucu = d > D.enCok ? 'Biraz yaklaş' : d < D.enAz ? 'Çok yakınsın, mesafeyi aç' : 'Arkasına geç';
      g.takipT += dt;
      // yaya kaçışı
      if (g.t.tur === 'yaya' && h.mod === 'kacan' && (g.gosterge >= 0.4 || g.sure > 75)) { h.mod = 'duracak'; h.bekle = 1.5; this.anons('Ekip', 'Yavaşlıyor, inecek gibi!'); }
      if (g.t.tur === 'yaya' && h.mod === 'duracak' && h.v < 0.3) this.kacakBaslat(h);
      if (g.t.tur !== 'yaya' && g.gosterge >= 1 && h.mod === 'kacan') { h.mod = 'teslim'; h.bekle = 0; g.durum = 'durdu'; this.anons('Ekip', 'Teslim oluyor, sağa yanaşıyor.'); }
      else if (h.mod === 'kacan' && h.sikisma > 6) {
        if (d < 30) { if (g.t.tur === 'yaya') this.kacakBaslat(h); else { h.mod = 'teslim'; g.durum = 'durdu'; this.anons('Ekip', 'Sıkıştı, teslim oluyor.'); } }
        else if (h.sikisma > 9) { const k = this.yol.kenarOf(this.trafik.simdiki(h).l); this.trafik.yerlestir(h, this.trafik.simdiki(h).l ^ (k.tek ? 0 : 1), 0.5, 0); h.sikisma = 0; }
      }
    }
    if (g.durum === 'durdu') g.ipucu = h.v > 0.3 ? 'Sürücü duruyor, takipte kal' : 'Yanına gel ve dur, teslim al';
    if (this.kacak) this.kacakAdim(dt, girdi);
  }
  donusBildir(g: Gorev) {
    const h = g.hedef!; if (this.kacak || h.mod !== 'kacan') return;
    const p = this.trafik.simdiki(h);
    if (p.hat || p === g.sonDonus || h.a === undefined) return;
    g.sonDonus = p;
    const fark = aciFark(this.trafik.konum(h, p.s1 + 1)[2], this.trafik.konum(h, p.s0 - 1)[2]);
    if (Math.abs(fark) > 0.8) { const ad = this.yol.adlar[this.yol.kenarOf(p.l).ad]; this.sonMesaj = ''; this.anons('Ekip', `${fark < 0 ? 'Sağa' : 'Sola'} döndü${ad ? ', ' + ad : ''}!`); }
  }
  kacakBaslat(h: Arac) {
    const g = this.gorev!, y = this.yol.enYakin(h.x, h.z)!;
    h.mod = 'bos'; h.v = 0; h.ozel.bos = true;
    const taraf = (-(h.x - y.x) * Math.cos(y.aci) + (h.z - y.z) * Math.sin(y.aci)) >= 0 ? 1 : -1;
    const m = this.motor, yon = uzak(...this.yol.dugum[y.e.b], m.x, m.z) > uzak(...this.yol.dugum[y.e.a], m.x, m.z) ? 1 : -1;
    const p = this.yayalar.nokta(y.e.i, y.s, taraf);
    const r = this.rast(), kisilik = r < 0.4 ? 'panik' : r < 0.75 ? 'yorulan' : 'konuskan';
    this.kacak = { x: p[0], z: p[1], a: h.a, v: 0, e: y.e.i, yon, s: y.s, taraf, t: 0, teslim: false, durum: 'tepki', kisilik, durumT: 0, bak: 0, konustu: 0, kimlik: false };
    g.durum = 'yaya'; g.gosterge = 0; g.ipucu = 'Motoru park et, in ve yakala';
    this.sonMesaj = ''; this.anons('Ekip', 'İndi, yaya kaçıyor! Motoru bırak, ben aracı tutuyorum.');
  }
  kacakAdim(dt: number, girdi: any): void {
    const k = this.kacak!, g = this.gorev!, ben = this.yayaModu ? this.yaya : this.motor;
    k.t += dt; k.durumT += dt;
    const e = this.yol.kenar[k.e];
    const benD = uzak(k.x, k.z, ben.x, ben.z);
    // koşarken zaman zaman arkasına bakar
    k.bak = k.durum === 'kac' && (k.t + (k.kisilik === 'panik' ? 0 : 1.3)) % 3.4 < 0.7 ? 1 : 0;
    // destek ekibi yakınsa pes eder
    if (k.durum !== 'teslim' && this.destek.liste.some((x) => x.durum === 'olayda' && x.kisiler.some((p) => uzak(p.x, p.z, k.x, k.z) < 9))) this.teslimOl();
    const yorgun = k.t > 14 ? 2.6 : AYAR.yaya_mod.kacak;
    const eylem = this.eylem();
    if (eylem.tur === 'yakala' && girdi.yakala) { g.yakalaT += dt; k.v = 0; if (g.yakalaT >= 1) return this.bitir(true, 'Şüpheli yaya takipte yakalandı.'); return; }
    g.yakalaT = 0;
    if (k.durum === 'teslim') { k.v = 0; k.a += aciFark(Math.atan2(ben.x - k.x, ben.z - k.z), k.a) * Math.min(1, dt * 4); return; }
    if (k.durum === 'konus') {
      k.v = 0; k.a += aciFark(Math.atan2(ben.x - k.x, ben.z - k.z), k.a) * Math.min(1, dt * 4);
      if (benD > 12 || k.durumT > 25) { k.durum = 'kac'; k.durumT = 0; this.sonMesaj = ''; this.anons('Ekip', 'Yine kaçıyor!'); }
      return;
    }
    if (k.durum === 'tepki') { k.v = 0; k.a += aciFark(Math.atan2(ben.x - k.x, ben.z - k.z), k.a) * Math.min(1, dt * 7); if (k.durumT > 0.7) { k.durum = 'kac'; k.durumT = 0; } return; }
    if (k.durum === 'sendele') { k.v = 0.7; k.x += Math.sin(k.a) * k.v * dt * 0.5; k.z += Math.cos(k.a) * k.v * dt * 0.5; if (k.durumT > 0.95) { k.durum = 'kac'; k.durumT = 0; } return; }
    if (k.kisilik === 'panik' && k.durumT > 4 && this.rast() < dt * 0.05) { k.durum = 'sendele'; k.durumT = 0; return; }
    if (k.kisilik === 'yorulan' && k.t > 30 && benD < 12) { this.teslimOl(); return; }
    k.v = yorgun * (k.kisilik === 'panik' ? 1.06 : 1);
    // yayaların ve araçların çevresinden dolanır
    for (const y of this.yayalar.liste) { const u = uzak(y.x, y.z, k.x, k.z); if (u < 0.8 && u > 0.01) { k.x += (k.x - y.x) / u * (0.8 - u); k.z += (k.z - y.z) / u * (0.8 - u); y.kacis = 0.4; } }
    k.s += k.v * dt * k.yon;
    if (k.s <= 1 || k.s >= e.boy - 1) {
      const dg = k.yon > 0 ? e.b : e.a, c = this.yol.komsu[dg].filter((q) => q.i !== e.i && q.sinif > 0);
      if (!c.length) { k.yon *= -1; k.s = sinirla(k.s, 1.1, e.boy - 1.1); }
      else {
        let q = c[0], p = -1e9;
        for (const x of c) { const uc = this.yol.dugum[x.a === dg ? x.b : x.a]; const s = uzak(uc[0], uc[1], ben.x, ben.z) + this.rast() * 25; if (s > p) { p = s; q = x; } }
        k.e = q.i; k.yon = q.a === dg ? 1 : -1; k.s = k.yon > 0 ? Math.min(4, q.boy / 2) : Math.max(q.boy - 4, q.boy / 2);
      }
    }
    const [hx, hz, ha] = this.yayalar.nokta(k.e, k.s, k.taraf), d = uzak(k.x, k.z, hx, hz), ad = Math.min(d, k.v * dt * 1.3);
    if (d > 0.4) { k.a = Math.atan2(hx - k.x, hz - k.z); k.x += Math.sin(k.a) * ad; k.z += Math.cos(k.a) * ad; }
    else { k.x = hx; k.z = hz; k.a = k.yon > 0 ? ha : ha + Math.PI; }
  }
}

export const yonAdi = (a: number) => ['güney', 'güneydoğu', 'doğu', 'kuzeydoğu', 'kuzey', 'kuzeybatı', 'batı', 'güneybatı'][(Math.round(a / (Math.PI / 4)) % 8 + 8) % 8];
