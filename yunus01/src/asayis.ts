// Asayiş işlemleri: yaya durdurma ve GBT, üst araması, kelepçe ve ekip otosuna bindirme,
// araç durdurma, belge, fotoğraf, ceza, çekici, çevirme, yol kapatma ve kaçanların takibi.
import { uzak, aciFark, sinirla, type Nokta } from './yol.ts';
import { tohumlu } from './benzetim.ts';
import { disariIt, motorNokta } from './hareket.ts';
import { KOMUTLAR, type Ekip } from './destek.ts';
import { replik } from './replik.ts';
import { konusma, cezaEkle } from './sicil.ts';
import type { Benzetim, Gorev, Kacak } from './benzetim.ts';
import type { Arac } from './trafik.ts';

export const IHLALLER = {
  hiz: { ad: 'Hız ihlali', tutar: 2167 }, isik: { ad: 'Kırmızı ışıkta geçme', tutar: 2167 }, telefon: { ad: 'Seyirde cep telefonu', tutar: 2167 },
  kemer: { ad: 'Emniyet kemeri takmama', tutar: 993 }, kask: { ad: 'Kasksız sürüş', tutar: 993 }, muayene: { ad: 'Muayenesiz araç', tutar: 2167 },
  sigorta: { ad: 'Zorunlu sigorta yok', tutar: 993 }, ehliyet: { ad: 'Ehliyetsiz sürüş', tutar: 18000 }, alkol: { ad: 'Alkollü sürüş', tutar: 11000 },
} as const; // tutarlar oyun içi temsilîdir
export type Ihlal = keyof typeof IHLALLER;
export interface Kimlik { ad: string; yas: number; no: string; arama: string | null; /** yaya model tipi 1–6 */ tip?: number; }
export interface Sahis {
  id: number; x: number; z: number; a: number; v: number; kimlik: Kimlik; gomlek: number; pantolon: number; sac: number; ten: number;
  durum: 'duruyor' | 'kelepceli' | 'yuruyor' | 'biniyor' | 'arabada' | 'gidiyor';
  gbt: boolean; arandi: boolean; bulgu: string | null; kacti: boolean; t: number; ust?: string; bindirIste?: boolean; arac?: Arac; koltuk?: number;
}
export interface AracIslemi { arac: Arac; surucu: Kimlik; belge: boolean; gbt: boolean; alkol: number; alkolBakildi: boolean; foto: boolean; ceza: boolean; ihlaller: Ihlal[]; gozlem: string; plaka: string; kacti: boolean; }
export interface Secenek { id: string; ad: string; }

const ERKEK = ['Mehmet', 'Mustafa', 'Ali', 'Hasan', 'Emre', 'Burak', 'Kemal', 'Okan'], KADIN = ['Ayşe', 'Fatma', 'Zeynep', 'Elif', 'Merve', 'Selin', 'Derya', 'Sevgi'];
// model görünümü ile ad uyuşsun: 3 ve 5 numaralı yaya modelleri kadın
const KADIN_TIPLER = [3, 5];
const SOYAD = ['Yıldız', 'Kaya', 'Demir', 'Şahin', 'Çelik', 'Aydın', 'Arslan', 'Doğan', 'Kılıç', 'Aslan', 'Polat', 'Koç'];
const ARAMA = ['hakkında yakalama kararı var', 'ifadesi alınmak üzere aranıyor', 'kesinleşmiş para cezasından aranıyor'];
const GOZLEM: Partial<Record<Ihlal, string>> = { hiz: 'hız sınırının çok üstünde gidiyordu', isik: 'kırmızı ışıkta geçti', telefon: 'direksiyonda telefonla oynuyordu', kemer: 'emniyet kemeri takılı değil', kask: 'kasksız' };
const iki = (a: Arac) => a.en < 1;

export class Asayis {
  sahislar: Sahis[] = []; islem: AracIslemi | null = null; kisi: Sahis | null = null;
  cevirme: { x: number; z: number; a: number; t: number; say: number; koniler: Nokta[] } | null = null;
  blok: { ekip: number; x: number; z: number; a: number } | null = null;
  sayac = { durdurma: 0, ceza: 0, tutar: 0, gozalti: 0, puan: 0 };
  ihlalci: Arac | null = null;
  private rast = tohumlu(1907); private bekleyen: { t: number; f: () => void }[] = []; private ihlalT = 8; private no = 1;
  private hazir = new WeakMap<Arac, { k: Kimlik; ih: Ihlal[]; alkol: number; plaka: string }>();
  private sim: Benzetim;
  constructor(sim: Benzetim) { this.sim = sim; }
  private sec<T>(l: readonly T[]) { return l[Math.floor(this.rast() * l.length)]; }
  private sonra(t: number, f: () => void) { this.bekleyen.push({ t, f }); }
  private soyle(kim: string, metin: string) { this.sim.sonMesaj = ''; this.sim.anons(kim, metin); }
  private kimlikUret(tip = 1 + (this.no * 5 + this.sayac.durdurma) % 6): Kimlik {
    return { tip, ad: `${this.sec(KADIN_TIPLER.includes(tip) ? KADIN : ERKEK)} ${this.sec(SOYAD)}`, yas: 19 + Math.floor(this.rast() * 45), no: '•••••••' + String(1000 + Math.floor(this.rast() * 8999)), arama: this.rast() < 0.16 ? this.sec(ARAMA) : null };
  }
  yeniSahis(x: number, z: number, a: number, renk?: number, tip?: number): Sahis {
    const s: Sahis = { id: this.no++, x, z, a, v: 0, kimlik: this.kimlikUret(tip), gomlek: renk ?? this.sec([0x8c2f2f, 0x3f6b4f, 0x6b6e75, 0xb58a3c, 0x2c2d33, 0x7a4f7d, 0xd5d2c8]), pantolon: this.sec([0x23252b, 0x3a4a63, 0x5b4c3a, 0x1b1c20]), sac: this.sec([0x15100c, 0x2a1b10, 0x4a3420, 0x77706a]), ten: this.sec([0xc99470, 0xb57c58, 0xdcb08c, 0x9a6a4a]), durum: 'duruyor', gbt: false, arandi: false, bulgu: null, kacti: false, t: 0 };
    this.sahislar.push(s); return s;
  }
  private bosta() { const g = this.sim.gorev; return !g || g.durum === 'cagri'; }
  private ben() { const s = this.sim; return s.yayaModu ? s.yaya : s.motor; }

  // ---------------- seçenekler ----------------
  /** Anons ya da korna menzilindeki, önde aynı yöne giden araç. */
  onundeki(): Arac | null {
    const s = this.sim, m = s.motor;
    if (s.yayaModu) return null;
    let en: Arac | null = null, d = 24;
    for (const a of s.trafik.araclar) {
      if (a.mod !== 'normal' || a.ozel.destek || a.tur === 'ambulans') continue;
      const dx = a.x - m.x, dz = a.z - m.z, ileri = dx * Math.sin(m.a) + dz * Math.cos(m.a), u = Math.hypot(dx, dz);
      if (ileri > 1 && u < d && Math.abs(-dx * Math.cos(m.a) + dz * Math.sin(m.a)) < 4.5 && Math.cos(a.a - m.a) > 0.5) { d = u; en = a; }
    }
    return en;
  }
  private yakinYaya() {
    const b = this.ben(); let en: any = null, d = 2.6;
    for (const y of this.sim.yayalar.liste) { const u = uzak(b.x, b.z, y.x, y.z); if (u < d) { d = u; en = y; } }
    return en;
  }
  /** O anda yapılabilecek işlemler; baslik bağlamı anlatır. */
  secenekler(): { baslik: string; liste: Secenek[] } {
    const s = this.sim, b = this.ben(), l: Secenek[] = [], e = (id: string, ad: string) => l.push({ id, ad });
    if (s.gecis) return { baslik: '', liste: l };
    const k = this.kisi;
    if (k && k.durum !== 'gidiyor' && k.durum !== 'arabada' && k.durum !== 'biniyor' && s.yayaModu && uzak(b.x, b.z, k.x, k.z) < 5) {
      e('gbt', k.gbt ? 'GBT ekranı' : 'GBT sorgula');
      e('sorgu', 'Soru sor');
      if (!k.arandi) e('ustara', 'Üst araması');
      if (k.durum === 'duruyor') { e('kelepce', 'Kelepçele'); e('birak', 'Serbest bırak'); }
      else { e('bindir', 'Ekip otosuna bindir'); e(k.durum === 'yuruyor' ? 'kal' : 'yurut', k.durum === 'yuruyor' ? 'Burada dursun' : 'Yanında yürüt'); e('coz', 'Kelepçeyi çöz, bırak'); }
      return { baslik: `${k.kimlik.ad}${k.durum !== 'duruyor' ? ' · gözaltında' : ''}`, liste: l };
    }
    const i = this.islem;
    if (i) {
      const yakin = s.yayaModu && uzak(b.x, b.z, i.arac.x, i.arac.z) < i.arac.boy / 2 + 2.6, durdu = i.arac.v < 0.3;
      if (yakin && durdu) {
        if (!i.belge) e('belge', 'Belgeleri iste');
        e('gbt', i.gbt ? 'GBT ekranı' : 'GBT sorgula');
        e('sorgu', 'Sürücüyle konuş');
        if (!i.alkolBakildi) e('alkol', 'Alkol ölç');
        e('foto', i.foto ? 'Fotoğraf ✓' : 'Fotoğraf çek');
        if (!i.ceza) e('ceza', 'Ceza yaz');
        e('indir', 'Araçtan indir'); e('cekici', 'Çekici iste');
      }
      e('devam', 'Yoluna devam etsin');
      return { baslik: `${i.plaka} · ${!durdu ? 'kenara çekiyor' : yakin ? i.gozlem : 'in ve yanına git'}`, liste: l };
    }
    if (s.kacak) { if (s.yakinKisi()) { e('ihtar', 'Dur ihtarı'); e('konus', 'Konuş'); e('kimlik', 'Kimlik'); e('teslimde', 'Teslim ol de'); } if (this.destekVar()) e('blok', 'Destek: yolu kes'); return { baslik: 'Kaçan şahıs', liste: l }; }
    const p = s.destek.yakinPolis();
    if (p) { for (const [id, ad] of Object.entries(KOMUTLAR)) e('komut:' + id, ad); return { baslik: 'Ekip arkadaşına komut ver', liste: l }; }
    if (s.gorev && s.gorev.durum !== 'cagri') { if (s.gorev.durum === 'takip') { e('blok', 'Destek: yolu kes'); e('anons', 'Anons: dur!'); } return { baslik: 'Takip', liste: l }; }
    if (s.yayaModu) {
      if (this.yakinYaya()) { e('durdur', 'Kimlik için durdur'); e('konus', 'Konuş'); return { baslik: 'Vatandaş', liste: l }; }
    } else {
      const a = this.onundeki();
      if (a) e('arac', 'Anonsla durdur');
    }
    if (Math.abs(s.motor.v) < 1) e(this.cevirme ? 'cevirmeBitir' : 'cevirme', this.cevirme ? 'Çevirmeyi kaldır' : 'Çevirme kur');
    return { baslik: this.cevirme ? `Çevirme · ${this.cevirme.say} araç` : '', liste: l };
  }
  private destekVar() { return this.sim.destek.liste.every((e) => e.tur !== 'polis' || e.durum === 'ayriliyor') || this.sim.destek.liste.some((e) => e.tur === 'polis' && e.durum === 'olayda'); }

  // ---------------- işlemler ----------------
  yap(id: string) {
    const s = this.sim, k = this.kisi, i = this.islem;
    if (id.startsWith('komut:')) { const p = s.destek.yakinPolis(); if (p) s.destek.komut(p.e, p.k, id.slice(6) as keyof typeof KOMUTLAR); return; }
    switch (id) {
      case 'ihtar': return s.ihtar();
      case 'konus': return s.konus();
      case 'kimlik': return s.kimlik();
      case 'teslimde': s.mesaj('Yunus 01', 'Teslim ol, zorluk çıkarma!'); return s.ihtar();
      case 'anons': s.ses('anons'); s.olay('ihtar'); return s.mesaj('Yunus 01', 'Polis! Sağa çek ve dur!');
      case 'durdur': return this.durdur();
      case 'arac': return this.aracDurdur(this.onundeki());
      case 'cevirme': return this.cevirmeKur();
      case 'cevirmeBitir': this.cevirme = null; return this.soyle('Yunus 01', 'Çevirme kaldırıldı.');
      case 'blok': return this.yolKes();
    }
    if (id === 'sorgu' && (k || i)) return s.olay('sorguEkran');
    if (k) {
      if (id === 'gbt' && k.gbt) return s.olay('gbtEkran');
      if (id === 'gbt') { k.gbt = true; s.olay('kimlik', { yaya: k }); s.mesaj('Yunus 01', `Merkez, ${k.kimlik.no} numaralı şahsın GBT sorgusu.`); s.olay('gbtYeni'); return this.sonra(2.2, () => this.soyle('Merkez', k.kimlik.arama ? `Dikkat: ${k.kimlik.ad}, ${k.kimlik.yas} yaşında, ${k.kimlik.arama}.` : `${k.kimlik.ad}, ${k.kimlik.yas} yaşında. Kaydı temiz.`)); }
      if (id === 'ustara') { k.arandi = true; k.ust = 'HandsUp'; s.olay('ara'); s.mesaj('Yunus 01', 'Ellerini aç, üst araması yapacağım.'); return this.sonra(2.6, () => { k.ust = undefined; k.bulgu = konusma(k.kimlik).itiraf ?? (this.rast() < (k.kacti ? 0.55 : 0.12) ? this.sec(['Kesici alet', 'Şüpheli madde', 'Başkasına ait telefon']) : null); this.soyle('Ekip', k.bulgu ? `Üzerinden çıkan: ${k.bulgu.toLowerCase()}.` : 'Üzeri temiz.'); }); }
      if (id === 'kelepce') { k.durum = 'kelepceli'; s.olay('kelepce'); this.sayac.gozalti++; const hakli = !!(k.kacti || k.bulgu || (k.gbt && k.kimlik.arama)); this.sayac.puan += hakli ? 40 : -30; s.mesaj('Yunus 01', 'Ellerini arkaya ver, gözaltındasın.'); return this.soyle('Merkez', hakli ? 'Gözaltı kayda girdi. Ekip otosuyla merkeze getirin.' : 'Dikkat Yunus 01: gözaltı gerekçesi görünmüyor. Kayda dayanak gir.'); }
      if (id === 'coz' || id === 'birak') { k.durum = 'gidiyor'; k.t = 0; k.ust = undefined; this.kisi = null; return s.mesaj('Yunus 01', 'Gidebilirsin, iyi günler.'); }
      if (id === 'yurut') { k.durum = 'yuruyor'; return s.mesaj('Yunus 01', 'Yürü, yanımda kal.'); }
      if (id === 'kal') { k.durum = 'kelepceli'; return s.mesaj('Yunus 01', 'Burada bekle.'); }
      if (id === 'bindir') return this.bindir(k);
    }
    if (i) {
      const d = i.surucu;
      if (id === 'belge') { i.belge = true; s.olay('konus'); s.mesaj('Yunus 01', 'Ehliyet ve ruhsat lütfen.'); return this.sonra(1.8, () => this.soyle('Sürücü', `${d.ad}. Ehliyet ${i.ihlaller.includes('ehliyet') ? 'YOK' : 'geçerli'}, muayene ${i.ihlaller.includes('muayene') ? 'GEÇMİŞ' : 'geçerli'}, sigorta ${i.ihlaller.includes('sigorta') ? 'YOK' : 'var'}.`)); }
      if (id === 'gbt' && i.gbt) return s.olay('gbtEkran');
      if (id === 'gbt') { i.gbt = true; s.olay('kimlik'); s.mesaj('Yunus 01', `Merkez, ${i.plaka} plaka ve sürücü sorgusu.`); s.olay('gbtYeni'); return this.sonra(2.2, () => this.soyle('Merkez', d.arama ? `Dikkat: ${d.ad} ${d.arama}. Araçtan indirin.` : `${i.plaka} ve ${d.ad} temiz.`)); }
      if (id === 'alkol') { i.alkolBakildi = true; s.olay('kimlik'); s.mesaj('Yunus 01', 'Alkolmetreye üfleyin.'); return this.sonra(2, () => this.soyle('Ekip', `Alkolmetre: ${i.alkol.toFixed(2)} promil${i.alkol > 0.5 ? ' — sınırın üstünde!' : '.'}`)); }
      if (id === 'indir') {
        const a = i.arac, k2 = this.yeniSahis(a.x + Math.cos(a.a) * (a.en / 2 + 0.6), a.z - Math.sin(a.a) * (a.en / 2 + 0.6), a.a);
        k2.kimlik = d; k2.gbt = i.gbt; k2.kacti = i.kacti; k2.arac = a; this.kisi = k2; a.ozel.bos = true; a.mod = 'bos'; this.islem = null; s.birakilanlar.push({ a, t: 60 });
        return s.mesaj('Yunus 01', 'Araçtan inin lütfen.');
      }
      if (id === 'cekici') { if (s.destek.cagir('cekici')) { this.sayac.puan += i.ihlaller.includes('ehliyet') || i.ihlaller.includes('alkol') || i.kacti ? 15 : -10; i.arac.mod = 'bos'; i.arac.ozel.bos = true; s.birakilanlar.push({ a: i.arac, t: 45 }); this.islem = null; s.mesaj('Yunus 01', 'Araç trafikten men, çekici geliyor.'); } return; }
      if (id === 'devam') { const a = i.arac; if (a.mod !== 'bos' || s.trafik.araclar.includes(a)) { a.mod = 'normal'; a.ozel.bos = false; a.ozel.ihlal = undefined; a.yanHedef = 0; a.bekle = 0; } if ((i.kacti || d.arama || i.alkol > 0.5) && i.belge) this.sayac.puan -= 20; this.islem = null; return this.soyle('Yunus 01', 'Buyurun, yolunuza devam edin.'); }
    }
  }
  fotografCek() { const i = this.islem; if (!i) return; i.foto = true; this.sim.olay('foto'); this.sim.ses('foto'); this.sim.mesaj('Sistem', `${i.plaka} fotoğraflandı.`); }
  /** Seçilen maddelerle tutanak keser. */
  cezaYaz(secilen: Ihlal[]) {
    const i = this.islem; if (!i || i.ceza || !secilen.length) return null;
    i.ceza = true;
    for (const x of secilen) cezaEkle(i.surucu, IHLALLER[x].ad, IHLALLER[x].tutar);
    const dogru = secilen.filter((x) => i.ihlaller.includes(x)), yanlis = secilen.length - dogru.length, kacan = i.ihlaller.length - dogru.length;
    const tutar = secilen.reduce((t, x) => t + IHLALLER[x].tutar, 0), puan = dogru.length * 20 - yanlis * 25 - kacan * 5 + (i.foto ? 10 : 0);
    this.sayac.ceza++; this.sayac.tutar += tutar; this.sayac.puan += puan;
    this.sim.olay('yaz'); this.soyle('Merkez', `${i.plaka} için ${tutar.toLocaleString('tr-TR')} ₺ ceza işlendi.${yanlis ? ' Dayanaksız madde var, itiraza açık!' : ''}`);
    this.sonra(2, () => this.soyle('Sürücü', replik('surucuItiraz')));
    return { dogru: dogru.length, yanlis, kacan, tutar, puan };
  }

  // ---- yaya durdurma ----
  durdur() {
    const s = this.sim, y = this.yakinYaya(); if (!y) return;
    s.yayalar.liste.splice(s.yayalar.liste.indexOf(y), 1);
    const k = this.yeniSahis(y.x, y.z, y.a, undefined, 1 + (y.renk % 6)); this.kisi = k; // durdurulan kişi aynı görünümde kalır this.sayac.durdurma++;
    s.olay('ihtar'); s.mesaj('Yunus 01', 'Polis. İyi günler, kimlik kontrolü yapacağım.');
    const b = this.ben(); k.a = Math.atan2(b.x - k.x, b.z - k.z);
    if (this.rast() < (k.kimlik.arama ? 0.55 : 0.04)) this.sonra(1.1, () => this.kacir(k));
  }
  /** Duran şahıs kaçar: yaya takibi başlar. */
  kacir(k: Sahis) {
    const s = this.sim, i = this.sahislar.indexOf(k); if (i < 0 || k.durum !== 'duruyor' || !this.bosta()) return;
    const q = s.yol.enYakin(k.x, k.z); if (!q) return;
    this.sahislar.splice(i, 1); this.kisi = null;
    const taraf = (-(k.x - q.x) * Math.cos(q.aci) + (k.z - q.z) * Math.sin(q.aci)) >= 0 ? 1 : -1, b = this.ben();
    const yon = uzak(...s.yol.dugum[q.e.b], b.x, b.z) > uzak(...s.yol.dugum[q.e.a], b.x, b.z) ? 1 : -1;
    s.kacak = { x: k.x, z: k.z, a: k.a, v: 0, e: q.e.i, yon, s: q.s, taraf, t: 0, teslim: false, durum: 'tepki', kisilik: this.rast() < 0.5 ? 'panik' : 'yorulan', durumT: 0, bak: 0, konustu: 0, kimlik: false, sahis: k };
    s.gorev = this.gorevKur('yaya', 'Kaçan şahıs', null, k.x, k.z, k.a);
    s.ses('uyari'); this.soyle('Ekip', replik('kaciyor'));
  }
  private gorevKur(durum: Gorev['durum'], ad: string, hedef: Arac | null, x: number, z: number, a: number): Gorev {
    const t = { id: 'asayis', asayis: true, ad, tur: durum === 'yaya' ? 'yaya' : 'takip', cagri: '', teyit: '', uyma: 0, hiz: 'orta', par: 150, enAz: 0, ozel: {}, digerSayi: 0, digerOzel: [] };
    return { t, durum, hedef, digerleri: [], son: { x, z, aci: a, v: 0, t: this.sim.t }, gorunur: true, kapali: 0, arama: false, gosterge: 0, ipucu: '', sure: 0, yol: 0, azami: 0, kayipSayi: 0, yayaTemas: 0, aracTemas: 0, duvarTemas: 0, kaldirim: 0, yanlis: 0, dogrulandi: true, kontrolT: 0, kontrolArac: null, kontrolEdilen: new Set(), yakalaT: 0, takipT: 0, iz: [], gozlem: [], uyari: 0, sonDonus: null };
  }
  /** Yaya takipte yakalanan ya da teslim olan şahıs gözaltında sahnede kalır. */
  sahisYakalandi(c: Kacak, kelepceli: boolean) {
    const k = c.sahis ?? this.yeniSahis(c.x, c.z, c.a, 0xe8c23a);
    if (!this.sahislar.includes(k)) this.sahislar.push(k);
    k.x = c.x; k.z = c.z; k.a = c.a; k.kacti = true; k.durum = kelepceli ? 'kelepceli' : 'duruyor'; this.kisi = k;
    if (kelepceli) { this.sayac.gozalti++; this.sayac.puan += 40; this.sim.olay('kelepce'); }
  }
  private bindir(k: Sahis) {
    const s = this.sim, e = s.destek.liste.find((e) => e.tur === 'polis' && (e.durum === 'olayda' || e.durum === 'donuyor'));
    if (!e) { k.bindirIste = true; if (!s.destek.liste.some((x) => x.tur === 'polis' && x.durum === 'yolda')) s.destek.cagir('polis', [k.x, k.z]); return this.soyle('Merkez', 'Ekip otosu yönlendirildi, gelince şahsı devralacak.'); }
    k.bindirIste = false; e.durum = 'olayda';
    const p = e.kisiler[1] || e.kisiler[0]; p.komut = 'bindir'; p.komutT = 0; e.sahis = k; if (p.asama !== 'ayakta') { p.asama = 'arabada'; p.at = 0; }
    k.durum = 'yuruyor'; this.soyle(EKIP_AD, replik('bindir'));
  }

  // ---- araç durdurma ----
  private aracBilgi(a: Arac) {
    let h = this.hazir.get(a);
    if (!h) {
      const ih: Ihlal[] = [];
      if (a.ozel.ihlal) ih.push(a.ozel.ihlal);
      for (const [x, p] of [['muayene', 0.12], ['sigorta', 0.1], ['ehliyet', 0.05], [iki(a) ? 'kask' : 'kemer', 0.14]] as [Ihlal, number][]) if (this.rast() < p && !ih.includes(x)) ih.push(x);
      const alkol = this.rast() < 0.08 ? 0.6 + this.rast() * 0.9 : 0; if (alkol) ih.push('alkol');
      const harf = () => 'ABCDEFGHKLMNPRSTUVYZ'[Math.floor(this.rast() * 20)];
      h = { k: this.kimlikUret(), ih, alkol, plaka: `01 ${harf()}${harf()} ${100 + Math.floor(this.rast() * 899)}` };
      this.hazir.set(a, h);
    }
    return h;
  }
  private islemAc(a: Arac, kacti: boolean, neden: string) {
    const h = this.aracBilgi(a);
    const g = h.ih.map((x) => GOZLEM[x]).find(Boolean);
    this.islem = { arac: a, surucu: h.k, belge: false, gbt: false, alkol: h.alkol, alkolBakildi: false, foto: false, ceza: false, ihlaller: [...h.ih], gozlem: kacti ? 'ihtara uymayıp kaçtı' : g ?? neden, plaka: h.plaka, kacti };
    this.kisi = null;
  }
  aracDurdur(a: Arac | null, neden = 'rutin kontrol') {
    const s = this.sim; if (!a || !this.bosta()) return;
    this.sayac.durdurma++; s.ses('anons'); s.olay('ihtar');
    s.mesaj('Yunus 01', iki(a) ? 'Motosiklet! Sağa çek, motoru durdur!' : `${a.tur === 'taksi' ? 'Taksi' : 'Sürücü'}! Sağa çek, motoru durdur!`);
    const h = this.aracBilgi(a);
    const kacar = this.rast() < (h.k.arama || h.alkol || h.ih.includes('ehliyet') ? 0.5 : iki(a) ? 0.16 : 0.07);
    if (!kacar) { a.mod = 'duracak'; a.bekle = 0; this.islemAc(a, false, neden); return this.soyle('Ekip', 'Uyarıya uyuyor, sağa çekiyor.'); }
    this.kacanArac(a);
  }
  /** Durdurulan araç kaçarsa mevcut takip sistemi devreye girer. */
  kacanArac(a: Arac) {
    const s = this.sim;
    if (this.islem?.arac === a) this.islem = null;
    s.gorev = this.gorevKur('takip', 'Kaçan ' + (iki(a) ? 'motosiklet' : 'araç'), a, a.x, a.z, a.a);
    a.mod = 'kacan'; a.hizAzami = iki(a) ? 17 : 15; a.ozel.panik = 0.8; a.ozel.hedef = true; a.ver = 0; a.yanHedef = 0; a.durakT = 0;
    s.ses('uyari'); this.soyle('Ekip', 'Durmuyor, kaçıyor! Takipteyiz. “Destek: yolu kes” ile önünü kapattırabilirsin.');
  }
  takipBitti(a: Arac) { a.mod = 'duracak'; a.bekle = 1; a.ozel.hedef = false; this.islemAc(a, true, ''); }

  // ---- çevirme ve yol kapatma ----
  cevirmeKur() {
    const s = this.sim, m = this.ben(), q = s.yol.enYakin(m.x, m.z);
    if (!q || q.d > q.e.gen / 2 + 2) return s.mesaj('Sistem', 'Çevirme için yolun üstünde ya da kenarında dur.');
    const tek = q.e.tek, yon = Math.cos(q.aci - m.a) >= 0 || tek ? q.aci : q.aci + Math.PI;
    const sx = -Math.cos(yon), sz = Math.sin(yon), ux = Math.sin(yon), uz = Math.cos(yon), yari = q.e.gen / 2;
    const koniler: Nokta[] = [];
    for (let j = 0; j < 6; j++) koniler.push([q.x + ux * (j * 1.6 - 9) + sx * (tek ? yari - 0.5 - j * 0.28 : 0.1), q.z + uz * (j * 1.6 - 9) + sz * (tek ? yari - 0.5 - j * 0.28 : 0.1)]);
    this.cevirme = { x: q.x, z: q.z, a: yon, t: 4, say: 0, koniler };
    s.mesaj('Yunus 01', 'Merkez, bulunduğum noktada uygulama başlatıyorum.');
    this.sonra(1.6, () => { this.soyle('Merkez', 'Anlaşıldı Yunus 01. Destek ekibi yönlendiriliyor.'); if (!s.destek.liste.some((e) => e.tur === 'polis' && e.durum !== 'ayriliyor')) s.destek.cagir('polis'); });
  }
  private cevirmeAdim(dt: number) {
    const c = this.cevirme!, s = this.sim;
    if (uzak(this.ben().x, this.ben().z, c.x, c.z) > 90) { this.cevirme = null; return this.soyle('Merkez', 'Uygulama noktasından ayrıldın, çevirme kapatıldı.'); }
    // destek ekibi noktadaysa şeridi keserek yardım eder
    for (const e of s.destek.liste) if (e.tur === 'polis' && e.durum === 'olayda') for (const p of e.kisiler) if (p.asama === 'ayakta' && p.komut === 'olay' && e.t > 4) { p.komut = 'trafik'; p.komutT = 2; p.bak = [c.x, c.z]; }
    if (this.islem || this.kisi || !this.bosta() || (c.t -= dt) > 0) return;
    for (const a of s.trafik.araclar) {
      if (a.mod !== 'normal' || a.ozel.destek || a.tur === 'ambulans' || a.tur === 'otobus' || a.ozel.bakildi) continue;
      const u = uzak(a.x, a.z, c.x, c.z), yaklasiyor = (c.x - a.x) * Math.sin(a.a) + (c.z - a.z) * Math.cos(a.a) > 0;
      if (!yaklasiyor || u < 14 || u > 34 || !s.yol.gorur(c.x, c.z, a.x, a.z)) continue;
      c.t = 5; c.say++; a.ozel.bakildi = true;
      const h = this.aracBilgi(a);
      if (this.rast() < (h.k.arama || h.alkol || h.ih.includes('ehliyet') ? 0.6 : 0.05)) { this.cevirme = null; this.soyle('Ekip', 'Çevirmeden kaçıyor!'); return this.kacanArac(a); }
      a.mod = 'duracak'; a.bekle = 0; this.sayac.durdurma++; this.islemAc(a, false, 'uygulama noktasında durduruldu'); s.olay('dur');
      this.sim.mesaj('Yunus 01', 'Sağa yanaşın, kontrol.');
      return;
    }
  }
  private yolKes() {
    const s = this.sim, g = s.gorev, a = g?.hedef && !s.kacak ? g.hedef : null;
    let x: number, z: number, yon: number;
    if (a) { // kaçanın planlanan güzergâhında ileri bir nokta
      for (let i = 0; i < 40 && a.cum[a.cum.length - 1] - a.s < 240; i++) if (!(s.trafik as any).uzat(a)) break;
      [x, z, yon] = s.trafik.konum(a, Math.min(a.cum[a.cum.length - 1] - 4, a.s + 190));
    } else if (s.kacak) { x = s.kacak.x + Math.sin(s.kacak.a) * 40; z = s.kacak.z + Math.cos(s.kacak.a) * 40; yon = s.kacak.a; }
    else return;
    s.mesaj('Yunus 01', 'Merkez, şahsın önünü kestirin!');
    const e = s.destek.cagir('polis', [x, z]) ?? s.destek.liste.find((e) => e.tur === 'polis' && e.durum !== 'ayriliyor');
    if (!e) return;
    e.hedef = [x, z]; this.blok = { ekip: e.id, x, z, a: yon };
    this.soyle('Merkez', 'Ekip otosu ileride yolu kesecek.');
  }

  // ---------------- adım ----------------
  ekipGerekli(e: Ekip) { return e.tur === 'polis' && (!!this.cevirme || !!e.sahis || !!this.kisi && this.kisi.durum !== 'duruyor'); }
  adim(dt: number) {
    const s = this.sim, b = this.ben();
    for (let i = this.bekleyen.length - 1; i >= 0; i--) if ((this.bekleyen[i].t -= dt) <= 0) this.bekleyen.splice(i, 1)[0].f();
    if (this.cevirme) this.cevirmeAdim(dt);
    if (this.cevirme || this.islem || this.kisi) s.cagriBekle = Math.max(s.cagriBekle, 20);
    // yol kesen ekip vardığında şerit kapanır
    const bl = this.blok, be = bl && s.destek.liste.find((e) => e.id === bl.ekip);
    s.trafik.engeller = bl && be && be.durum === 'olayda' ? [{ x: bl.x, z: bl.z, r: 3.6 }, { x: be.arac.x, z: be.arac.z, r: 2.4 }] : [];
    if (bl && (!be || be.durum === 'donuyor' || be.durum === 'ayriliyor' || !s.gorev)) this.blok = null;
    // durdurulan araç çok uzakta kaldıysa işlem düşer
    const i = this.islem;
    if (i && uzak(i.arac.x, i.arac.z, b.x, b.z) > 80) { i.arac.mod = 'normal'; i.arac.ozel.ihlal = undefined; this.islem = null; this.soyle('Merkez', 'Durdurulan araçtan uzaklaştın, işlem iptal.'); }
    if (i && !s.trafik.araclar.includes(i.arac)) this.islem = null;
    // gözlenebilir ihlaller
    if (this.ihlalci && (!this.ihlalci.ozel.ihlal || uzak(this.ihlalci.x, this.ihlalci.z, b.x, b.z) > 90 || !s.trafik.araclar.includes(this.ihlalci))) { this.ihlalci.ozel.ihlal = undefined; this.ihlalci = null; }
    if (!s.gorev && !this.islem && !this.kisi && !this.cevirme && !this.ihlalci && (this.ihlalT -= dt) <= 0) {
      this.ihlalT = 25 + this.rast() * 30;
      const a = s.trafik.araclar.find((a) => a.mod === 'normal' && !a.ozel.destek && a.tur !== 'ambulans' && a.tur !== 'otobus' && a.v > 2 && uzak(a.x, a.z, b.x, b.z) < 45 && s.yol.gorur(b.x, b.z, a.x, a.z));
      if (a) { const x = this.sec(['hiz', 'isik', 'telefon'] as const); a.ozel.ihlal = x; if (x === 'hiz') a.sofor = 1.5; this.ihlalci = a; this.soyle('Gözlem', `${this.aracBilgi(a).plaka} plakalı araç ${GOZLEM[x]}. Arkasına geçip anonsla durdur.`); }
    }
    // şahıslar
    for (let j = this.sahislar.length - 1; j >= 0; j--) {
      const k = this.sahislar[j]; k.t += dt;
      if (k.durum === 'arabada') { if (!s.destek.liste.some((e) => e.arac === k.arac)) this.sahislar.splice(j, 1); else { k.x = k.arac!.x; k.z = k.arac!.z; k.a = k.arac!.a; } continue; }
      if (k.durum === 'biniyor') continue;
      if (k.bindirIste && s.destek.liste.some((e) => e.tur === 'polis' && e.durum === 'olayda' && e.kisiler.every((p) => p.asama === 'ayakta'))) this.bindir(k);
      if (k.durum === 'yuruyor') {
        const e = s.destek.liste.find((e) => e.sahis === k), p = e && (e.kisiler[1] || e.kisiler[0]);
        const lider = p && p.asama === 'ayakta' ? p : s.yayaModu ? s.yaya : s.motor;
        let h: Nokta = [lider.x - Math.sin(lider.a) * 0.8, lider.z - Math.cos(lider.a) * 0.8];
        if (e && p && p.komut === 'bindir') { const kapi = motorNokta(e.arac, -1.55, -0.55); if (uzak(p.x, p.z, kapi[0], kapi[1]) < 1.6) h = kapi; }
        this.yurut(k, h, 1.7, dt);
      } else if (k.durum === 'gidiyor') {
        this.yurut(k, [k.x + Math.sin(k.a), k.z + Math.cos(k.a)], 1.3, dt); if (k.t < 0.1) k.a += Math.PI;
        if (k.t > 14 || uzak(k.x, k.z, b.x, b.z) > 60) this.sahislar.splice(j, 1);
      } else {
        k.v = 0; k.a += aciFark(Math.atan2(b.x - k.x, b.z - k.z), k.a) * Math.min(1, dt * 3);
        if (uzak(k.x, k.z, b.x, b.z) > 70) { this.sahislar.splice(j, 1); if (this.kisi === k) this.kisi = null; this.soyle('Merkez', k.durum === 'kelepceli' ? 'Gözetimsiz bıraktığın şahsı başka ekip devraldı.' : 'Şahıs ayrıldı.'); if (k.durum === 'kelepceli') this.sayac.puan -= 30; }
      }
    }
  }
  private yurut(k: Sahis, h: Nokta, hiz: number, dt: number) {
    const d = uzak(k.x, k.z, h[0], h[1]);
    if (d < 0.25) { k.v = 0; return; }
    const yon = Math.atan2(h[0] - k.x, h[1] - k.z), v = d > 4 ? hiz * 1.8 : hiz, ad = Math.min(d, v * dt);
    k.a += aciFark(yon, k.a) * sinirla(dt * 8, 0, 1);
    [k.x, k.z] = disariIt(this.sim.yol, this.sim.kutular(), k.x + Math.sin(yon) * ad, k.z + Math.cos(yon) * ad);
    k.v = v;
  }
  temizle() { this.sahislar = []; this.islem = null; this.kisi = null; this.cevirme = null; this.blok = null; this.ihlalci = null; this.bekleyen = []; this.sim.trafik.engeller = []; }
}
const EKIP_AD = 'Ekip otosu';
