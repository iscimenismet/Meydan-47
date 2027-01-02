// Araç takibinden farklı akan olaylar: çanta hırsızlığı, banka alarmı, hatalı park.
// Ayrıca rastgele çağrı seçimi. Çizimden bağımsızdır; testler ekransız oynatır.
import yerlesim from '../data/v3-yerlesim.json' with { type: 'json' };
import { AYAR } from './ayar.ts';
import { uzak, type Nokta } from './yol.ts';
import type { Benzetim, Gorev } from './benzetim.ts';
import type { Arac } from './trafik.ts';

export const BANKA = yerlesim.banka;
export const PARK_IHLAL = { gecit: 'Yaya geçidine park', durak: 'Durak alanına park', kaldirim: 'Kaldırıma park', cift: 'Çift sıra park' } as const;
export type ParkIhlal = keyof typeof PARK_IHLAL;

export interface OlayKisi { id: number; x: number; z: number; a: number; v: number; model: string; canta?: number; e?: number; s?: number; yon?: number; taraf?: number; hedef?: Nokta; eller?: boolean; kontrol?: boolean; }
export interface ParkKaydi { arac: Arac; ihlal: ParkIhlal; episode: number; yazildi: boolean; tabela: [number, number]; bolge: { x: number; z: number; a: number; en: number; boy: number }; }
export interface Olay {
  tur: 'hirsizlik' | 'banka' | 'park';
  yer: Nokta; metin: string; asama: string; t: number; kisiler: OlayKisi[];
  alt?: 'asilsiz' | 'kacan' | 'soygun';
  canta?: { x: number; z: number; durum: 'elde' | 'yerde' | 'alindi'; renk: number };
  park?: ParkKaydi;
  /** sonuç ekranında ayrı ayrı gösterilen hedefler */
  ek: [string, boolean][];
  kacakModel?: string;
  /** olay araç takibine dönüştü: artık ortak takip kuralları işler */
  devir?: boolean;
}

/** Rastgele çağrı: ilk çağrı alıştırmadır; sonra ağırlıklı seçim, son ikisi tekrarlanmaz. */
export function siradakiGorev(s: Benzetim): number {
  const g = s.gorevler;
  if (!s.sonGorevler.length) return 0;
  const m = s.motor, uygun = g.map((t: any, i: number) => ({ t, i })).filter(({ t }) => t.tur !== 'banka' || uzak(m.x, m.z, BANKA.x, BANKA.z) > 60);
  const taze = uygun.filter(({ t }) => !s.sonGorevler.slice(-2).includes(t.id));
  const havuz = taze.length ? taze : uygun;
  let r = s.rast() * havuz.reduce((n, x) => n + (x.t.agirlik || 10), 0);
  return (havuz.find((x) => (r -= x.t.agirlik || 10) < 0) || havuz[havuz.length - 1]).i;
}

/** Yoldan 'l' bağlantısında kaldırım üstü bir nokta. */
function kaldirimNoktasi(s: Benzetim, l: number, oran: number) {
  const k = s.yol.kenarOf(l), boy = k.boy * oran;
  const p = s.yayalar.nokta(k.i, boy, 1);
  return { e: k.i, s: boy, taraf: 1, x: p[0], z: p[1], a: p[2] };
}

/** Yasak yere bırakılmış, plakalı ve duran bir araç. */
export function parkKur(s: Benzetim, l: number, oran: number, ihlal: ParkIhlal): ParkKaydi {
  const tr = s.trafik, renkler = [0xd9d9dc, 0x2f5da8, 0xb8312f, 0x2b2f36, 0x3d6b4f];
  const no = ++s.parkSayac, harf = 'ABCDEFGHKLMNPRSTUVYZ';
  const plaka = `01 ${harf[Math.floor(s.rast() * harf.length)]}${harf[Math.floor(s.rast() * harf.length)]} ${100 + Math.floor(s.rast() * 900)}`;
  const a = s.aracKoy(l, oran, 'otomobil', renkler[Math.floor(s.rast() * renkler.length)], { plaka, parkIhlali: true });
  a.mod = 'bos'; a.v = 0; a.ozel.bos = true;
  const pay = tr.kenarPayi(a, 1);
  a.yan = a.yanHedef = ihlal === 'cift' ? pay * 0.4 : ihlal === 'kaldirim' ? pay + 1.25 : pay;
  tr.konumla(a); a.a = tr.konum(a, a.s)[2]; a.ozel.merkez = [a.x, a.z];
  const sag = [-Math.cos(a.a), Math.sin(a.a)], ileri = [Math.sin(a.a), Math.cos(a.a)];
  const kayit: ParkKaydi = {
    arac: a, ihlal, episode: no, yazildi: false,
    tabela: [a.x + sag[0] * 1.8 + ileri[0] * 2.9, a.z + sag[1] * 1.8 + ileri[1] * 2.9],
    bolge: { x: a.x, z: a.z, a: a.a, en: 2.4, boy: 5.6 },
  };
  s.parklar.push(kayit);
  return kayit;
}

export function olayKur(s: Benzetim, g: Gorev) {
  const t = g.t, l = (g as any).basL as number;
  const o: Olay = { tur: t.tur, yer: [g.son.x, g.son.z], metin: '', asama: 'git', t: 0, kisiler: [], ek: [] };
  g.olay = o; g.durum = 'ara';
  if (o.tur === 'hirsizlik') {
    // tarif: aynı giysili iki kişi, ayırt edici olan çantanın rengi
    const model = 'Pedestrian' + (1 + Math.floor(s.rast() * 6));
    for (const [i, renk] of [0xc62828, 0x1e1f22].entries()) {
      const p = kaldirimNoktasi(s, l, 0.25 + i * 0.5);
      o.kisiler.push({ id: i, x: p.x, z: p.z, a: p.a, v: 0.9, model, canta: renk, e: p.e, s: p.s, yon: i ? -1 : 1, taraf: p.taraf });
    }
    if (s.rast() < 0.5) o.kisiler.reverse();
    o.yer = [(o.kisiler[0].x + o.kisiler[1].x) / 2, (o.kisiler[0].z + o.kisiler[1].z) / 2];
    o.metin = 'Tanık: KIRMIZI çantalı kişi. Yaklaşıp kontrol et.';
  } else if (o.tur === 'banka') {
    const r = s.rast();
    o.alt = s.bankaZorla ?? (r < 0.3 ? 'asilsiz' : r < 0.65 ? 'kacan' : 'soygun');
    o.yer = [BANKA.kapi[0], BANKA.kapi[1]];
    g.son = { ...g.son, x: BANKA.x, z: BANKA.z };
    o.metin = 'Bankanın önüne git, dur ve durumu teyit et.';
  } else {
    const turler = Object.keys(PARK_IHLAL) as ParkIhlal[];
    o.park = parkKur(s, l, 0.5, turler[Math.floor(s.rast() * turler.length)]);
    o.yer = [o.park.arac.x, o.park.arac.z];
    g.son = { ...g.son, x: o.park.arac.x, z: o.park.arac.z };
    o.metin = `${o.park.arac.ozel.plaka} · Dur, telefonla plaka ve tabela görünecek şekilde fotoğrafla, cezayı yaz.`;
  }
}

const kapi = (): Nokta => {
  const dx = BANKA.kapi[0] - BANKA.x, dz = BANKA.kapi[1] - BANKA.z, L = Math.hypot(dx, dz) || 1;
  return [BANKA.x + (dx / L) * 3.6, BANKA.z + (dz / L) * 3.6];
};
export const bankaKapisi = kapi;

export function olayEylem(s: Benzetim): { tur: 'olay' | null; etiket?: string; kisi?: OlayKisi } {
  const g = s.gorev!, o = g.olay!, b = s.yayaModu ? s.yaya : s.motor, dur = s.yayaModu || Math.abs(s.motor.v) < 1.5;
  if (o.tur === 'hirsizlik' && o.asama === 'git') {
    const k = o.kisiler.find((k) => !k.kontrol && uzak(b.x, b.z, k.x, k.z) < (s.yayaModu ? 3.5 : 7));
    if (k) return { tur: 'olay', etiket: '🎒 Çantayı kontrol et', kisi: k };
  }
  if (o.tur === 'banka') {
    if (o.asama === 'git' && dur && uzak(b.x, b.z, o.yer[0], o.yer[1]) < 30) return { tur: 'olay', etiket: '📻 Durumu teyit et' };
    if (o.asama === 'asilsiz') return { tur: 'olay', etiket: '📻 “Yanlış alarm” bildir' };
  }
  return { tur: null };
}

export function olayYap(s: Benzetim) {
  const e = olayEylem(s), g = s.gorev; if (!g?.olay || !e.tur) return;
  const o = g.olay;
  if (o.tur === 'hirsizlik') {
    const k = e.kisi!; k.kontrol = true; s.olay('konus', { yaya: k });
    if (k.canta !== 0xc62828) { g.yanlis++; s.sonMesaj = ''; s.anons('Vatandaş', 'Bu çanta benim memur bey, fişi de yanımda.'); return; }
    // tarife uyan: yaya kaçışı başlar, çanta elinde
    o.kisiler.splice(o.kisiler.indexOf(k), 1); o.kacakModel = k.model;
    const b = s.yayaModu ? s.yaya : s.motor;
    s.kacak = { x: k.x, z: k.z, a: k.a, v: 0, e: k.e!, yon: uzak(k.x, k.z, b.x, b.z) > 0 ? k.yon! : 1, s: k.s!, taraf: k.taraf!, t: 0, teslim: false, durum: 'tepki', kisilik: s.rast() < 0.5 ? 'panik' : 'yorulan', durumT: 0, bak: 0, konustu: 0, kimlik: false };
    o.asama = 'kovala'; o.canta = { x: k.x, z: k.z, durum: 'elde', renk: 0xc62828 }; g.durum = 'yaya'; g.dogrulandi = true;
    o.metin = 'Şüpheli kaçıyor: motoru bırak, yakala. Çanta ayrıca puanlanır.';
    s.sonMesaj = ''; s.anons('Ekip', 'Tarife uyan bu! Kaçıyor!');
    return;
  }
  if (o.asama === 'asilsiz') return s.bitir(true, 'Alarmın yanlışlıkla çaldığı doğrulandı.');
  s.anons('Yunus 01', 'Merkez, banka önündeyim, durumu kontrol ediyorum.');
  if (o.alt === 'asilsiz') { o.asama = 'asilsiz'; s.sonMesaj = ''; s.anons('Vatandaş', 'Memur bey, alarm bakım sırasında yanlışlıkla çaldı.'); o.metin = 'Merkeze yanlış alarm bildir.'; }
  else if (o.alt === 'kacan') {
    const q = s.yol.enYakin(BANKA.kapi[0], BANKA.kapi[1])!;
    const h = s.aracKoy(q.e.i * 2, Math.max(0.1, Math.min(0.9, q.s / q.e.boy)), 'otomobil', 0x22252b, { plaka: '01 KBN 42', hedef: true });
    g.hedef = h; g.dogrulandi = true; o.devir = true; o.asama = 'takip';
    s.sonMesaj = ''; s.anons('Vatandaş', 'Siyah araba! Az önce o bindi, kaçıyor!');
    s.durAnonsu();
  } else {
    o.asama = 'kordon'; o.t = 0;
    s.sonMesaj = ''; s.anons('Merkez', 'İçeride silahlı şahıs ve siviller var. Kapıya yaklaşma, Özel Harekât iste.');
    o.metin = 'Kordon: kapıdan uzak dur, DESTEK › Özel Harekât.';
  }
}

export function olayAdim(s: Benzetim, g: Gorev, dt: number, girdi: any) {
  const o = g.olay!, b = s.yayaModu ? s.yaya : s.motor;
  o.t += dt;
  // yürüyen kişiler
  for (const k of o.kisiler) {
    if (k.hedef) {
      const d = uzak(k.x, k.z, k.hedef[0], k.hedef[1]);
      if (d > 0.3) { k.v = 1.6; k.a = Math.atan2(k.hedef[0] - k.x, k.hedef[1] - k.z); k.x += Math.sin(k.a) * Math.min(d, k.v * dt); k.z += Math.cos(k.a) * Math.min(d, k.v * dt); }
      else k.v = 0;
    } else if (k.e !== undefined) {
      const e = s.yol.kenar[k.e];
      if (uzak(b.x, b.z, k.x, k.z) < 6) { k.v = 0; continue; }
      k.v = 0.9; k.s! += k.v * dt * k.yon!;
      if (k.s! < 2 || k.s! > e.boy - 2) { k.yon! *= -1; k.s = Math.max(2, Math.min(e.boy - 2, k.s!)); }
      const p = s.yayalar.nokta(k.e, k.s!, k.taraf!); k.x = p[0]; k.z = p[1]; k.a = k.yon! > 0 ? p[2] : p[2] + Math.PI;
    }
  }
  if (o.tur === 'hirsizlik') {
    const c = o.canta, k = s.kacak;
    if (k && c) {
      if (c.durum === 'elde') {
        c.x = k.x; c.z = k.z;
        if (k.durum === 'kac' && k.t > 6) { c.durum = 'yerde'; o.t = 0; s.sonMesaj = ''; s.anons('Ekip', 'Çantayı attı! Sen peşinden git, ben alıyorum.'); }
      } else if (c.durum === 'yerde' && o.t > 7) { c.durum = 'alindi'; s.sonMesaj = ''; s.anons('Ekip', 'Çanta bende, sahibine teslim edilecek.'); }
    }
    if (k) {
      const gor = s.gorusVar(k.x, k.z, k.a);
      if (gor) { g.kapali = 0; g.arama = false; g.son = { x: k.x, z: k.z, aci: k.a, v: k.v, t: s.t }; }
      else { g.kapali += dt; if (g.kapali >= AYAR.gorus.arama && !g.arama) { g.arama = true; g.kayipSayi++; s.anons('Merkez', 'Son görülme noktası haritada.'); } if (g.kapali >= AYAR.gorus.kayip) return s.bitir(false, 'İz kaybedildi.'); }
      g.gorunur = gor;
      s.kacakAdim(dt, girdi);
    } else g.son = { ...g.son, x: o.yer[0], z: o.yer[1] };
    return;
  }
  if (o.tur === 'park') {
    const p = o.park!;
    if (p.yazildi) { o.ek = [['Geçerli fotoğraf ve tutanak', true]]; return s.bitir(true, 'Hatalı park tutanağı kesildi.'); }
    if (g.sure > g.t.par * 2.5) return s.bitir(false, 'Sürücü araca dönüp ayrıldı.');
    return;
  }
  // banka: silahlı soygun
  if (o.alt !== 'soygun' || o.asama === 'git') { if (g.sure > 300) s.bitir(false, 'Olay yerine geç kalındı.'); return; }
  const kp = kapi(), d = uzak(b.x, b.z, kp[0], kp[1]);
  const ozel = s.destek.liste.find((e) => e.tur === 'ozel');
  if (o.asama === 'kordon') {
    if (s.yayaModu && d < 4) return s.bitir(false, 'Tedbirsiz yaklaşım: siviller tehlikeye girdi.');
    if (d < 8 && o.t > 6) { o.t = 0; g.yanlis++; s.sonMesaj = ''; s.anons('Merkez', 'Yunus 01, geri çekil, ekibi bekle.'); }
    if (ozel?.durum === 'olayda') { o.asama = 'tahliye'; o.t = 0; s.sonMesaj = ''; s.anons('Özel Harekât', 'Mevzi aldık. Sivilleri çıkarıyoruz.'); o.metin = 'Özel Harekât olay yerinde. Sivilleri güvende tut.'; }
    else if (!ozel && g.sure > 240) return s.bitir(false, 'Destek istenmedi, şüpheli kaçtı.');
    return;
  }
  const yana: Nokta = [kp[0] - (BANKA.kapi[1] - BANKA.z) * 0.6, kp[1] + (BANKA.kapi[0] - BANKA.x) * 0.6];
  if (o.asama === 'tahliye') {
    const sira = Math.floor((o.t - 2) / 1.8);
    if (sira >= 0 && sira < 3 && o.kisiler.length === sira) o.kisiler.push({ id: 10 + sira, x: kp[0], z: kp[1], a: 0, v: 0, model: 'Pedestrian' + (2 + sira), hedef: [yana[0] + sira * 0.9, yana[1] + sira * 0.4] });
    if (o.t > 12) { o.asama = 'teslim'; o.t = 0; o.kisiler.push({ id: 20, x: kp[0], z: kp[1], a: 0, v: 0, model: 'Suspect', eller: true, hedef: [kp[0] + (BANKA.kapi[0] - kp[0]) * 0.3, kp[1] + (BANKA.kapi[1] - kp[1]) * 0.3] }); s.sonMesaj = ''; s.anons('Şüpheli', 'Tamam, çıkıyorum! Silah içeride, ellerim havada!'); }
    return;
  }
  if (o.asama === 'teslim' && o.t > 7) {
    o.ek = [['Siviller güvenle çıkarıldı', true], ['Silah kullanmadan çözüldü', true]];
    s.bitir(true, 'Şüpheli Özel Harekât tarafından teslim alındı.');
  }
}
/** Özel Harekât yalnız doğrulanmış silahlı olayda yönlendirilir. */
export const ozelGerekli = (s: Benzetim) => { const o = s.gorev?.olay; return !!o && o.alt === 'soygun' && (o.asama === 'kordon' || o.asama === 'tahliye'); };
