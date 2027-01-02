// Sorgu ekranının kurgusal kayıtları ve durdurulan kişiyle konuşma. Aynı kimlik her sorguda aynı sonucu verir.
import { tohumlu } from './benzetim.ts';
import type { Kimlik } from './asayis.ts';

export interface Ceza { tarih: string; tur: string; tutar: number; odendi: boolean; }
export interface Sicil {
  dogumYeri: string; dogum: number; meslek: string; adres: string;
  mizac: 'sakin' | 'gergin' | 'sinirli' | 'yardimsever';
  kayitlar: { tarih: string; konu: string; sonuc: string }[];
  cezalar: Ceza[];
  ehliyet: { sinif: string; puan: number; yil: number };
  arac: { model: string; yil: number; renk: string };
}
const IL = ['Adana', 'Mersin', 'Osmaniye', 'Hatay', 'Gaziantep', 'Ankara', 'Konya', 'Şanlıurfa'];
const ILCE = ['Seyhan', 'Yüreğir', 'Çukurova', 'Sarıçam'];
const MAHALLE = ['Reşatbey', 'Cemalpaşa', 'Kurtuluş', 'Güzelyalı', 'Yeşilyurt', 'Toros'];
const MESLEK = ['Esnaf', 'Öğrenci', 'İşçi', 'Şoför', 'Muhasebeci', 'Öğretmen', 'Kurye', 'Serbest meslek', 'Emekli', 'Çalışmıyor'];
const SUC = ['Hırsızlık', 'Kasten yaralama', 'Mala zarar verme', 'Dolandırıcılık', 'Tehdit', 'Trafik güvenliğini tehlikeye sokma'];
const SONUC = ['Takipsizlik', 'Beraat', 'Adli para cezası', 'Hükmün açıklanması geri bırakıldı', 'Cezası infaz edildi'];
const CEZA: [string, number][] = [['Hız ihlali', 2167], ['Kırmızı ışıkta geçme', 2167], ['Emniyet kemeri', 993], ['Seyirde cep telefonu', 2167], ['Hatalı park', 993], ['Muayenesiz araç', 2167], ['Alkollü sürüş', 11000]];
const MODEL = ['Renault Clio tipi hatchback', 'Fiat Egea tipi sedan', 'Toyota tipi sedan', 'Volkswagen tipi hatchback', 'Hafif ticari', '125 cc motosiklet'];
const RENK = ['beyaz', 'siyah', 'gri', 'kırmızı', 'lacivert'];

const karma = (s: string) => { let h = 2166136261; for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619); return h >>> 0; };
const onbellek = new WeakMap<Kimlik, Sicil>();

export function sicil(k: Kimlik): Sicil {
  let s = onbellek.get(k); if (s) return s;
  const r = tohumlu(karma(k.ad + k.no + k.yas)), sec = <T>(l: readonly T[]) => l[Math.floor(r() * l.length)];
  const tarih = () => `${String(1 + Math.floor(r() * 28)).padStart(2, '0')}.${String(1 + Math.floor(r() * 12)).padStart(2, '0')}.${2020 + Math.floor(r() * 7)}`;
  const kayitlar: Sicil['kayitlar'] = [];
  for (let i = r() < 0.28 || k.arama ? 1 + Math.floor(r() * 2) : 0; i > 0; i--) kayitlar.push({ tarih: tarih(), konu: sec(SUC), sonuc: sec(SONUC) });
  const cezalar: Ceza[] = [];
  for (let i = Math.floor(r() * r() * 5); i > 0; i--) { const [tur, tutar] = sec(CEZA); cezalar.push({ tarih: tarih(), tur, tutar, odendi: r() < 0.7 }); }
  if (k.arama?.includes('para cezası')) cezalar.push({ tarih: tarih(), tur: 'Alkollü sürüş', tutar: 11000, odendi: false });
  const sira = (t: string) => t.split('.').reverse().join('');
  cezalar.sort((a, b) => sira(b.tarih).localeCompare(sira(a.tarih))); kayitlar.sort((a, b) => sira(b.tarih).localeCompare(sira(a.tarih)));
  s = {
    dogumYeri: sec(IL), dogum: 2027 - k.yas, meslek: sec(MESLEK), adres: `${sec(MAHALLE)} Mah. ${sec(ILCE)}/Adana`,
    mizac: sec(['sakin', 'sakin', 'gergin', 'sinirli', 'yardimsever'] as const), kayitlar, cezalar,
    ehliyet: { sinif: sec(['B', 'B', 'B', 'A2, B', 'B, C']), puan: Math.min(95, cezalar.length * 10 + Math.floor(r() * 3) * 10), yil: Math.min(k.yas - 18, Math.floor(r() * 20)) },
    arac: { model: sec(MODEL), yil: 2008 + Math.floor(r() * 18), renk: sec(RENK) },
  };
  onbellek.set(k, s); return s;
}
/** Kesilen tutanak kişinin geçmişine işlenir. */
export function cezaEkle(k: Kimlik, tur: string, tutar: number) { sicil(k).cezalar.unshift({ tarih: 'bugün', tur, tutar, odendi: false }); }

// ---------------- konuşma ----------------
export const SORULAR = {
  selam: 'İyi günler, kolay gelsin. Rutin kontrol.',
  nereden: 'Nereden gelip nereye gidiyorsun?',
  is: 'Ne iş yapıyorsun?',
  ustunde: 'Üzerinde ya da aracında yasak bir şey var mı?',
  sabika: 'Daha önce bir sorun yaşadın mı bizimle?',
  sakin: 'Sakin ol, sorun yoksa birazdan gideceksin.',
  sert: 'Lafı dolandırma! Doğru cevap ver.',
} as const;
export type Soru = keyof typeof SORULAR;
export interface Konusma { gerginlik: number; sorulan: Soru[]; satirlar: [string, string][]; ipuclari: string[]; itiraf: string | null; }
const konusmalar = new WeakMap<Kimlik, Konusma>();
export function konusma(k: Kimlik): Konusma {
  let d = konusmalar.get(k);
  if (!d) konusmalar.set(k, (d = { gerginlik: { sakin: 20, yardimsever: 10, gergin: 50, sinirli: 45 }[sicil(k).mizac] + (k.arama ? 25 : 0), sorulan: [], satirlar: [], ipuclari: [], itiraf: null }));
  return d;
}
export const tavir = (g: number) => (g >= 75 ? 'Çok gergin, kaçabilir' : g >= 50 ? 'Gergin' : g >= 25 ? 'Tedirgin' : 'Rahat');

export function sor(k: Kimlik, q: Soru): string {
  const d = konusma(k), s = sicil(k), m = s.mizac, suclu = !!k.arama;
  const tekrar = d.sorulan.includes(q); d.sorulan.push(q);
  const degis = (n: number) => (d.gerginlik = Math.max(0, Math.min(100, d.gerginlik + n)));
  const ipucu = (t: string) => { if (!d.ipuclari.includes(t)) d.ipuclari.push(t); };
  let c: string;
  if (tekrar && q !== 'sakin' && q !== 'sert') { c = m === 'sinirli' ? 'Az önce söyledim ya!' : 'Söylediğim gibi memur bey.'; degis(8); }
  else if (q === 'selam') { c = { sakin: 'İyi günler memur bey, buyurun.', yardimsever: 'Size de kolay gelsin, ne lazımsa söyleyin.', gergin: 'İ-iyi günler… Bir şey mi oldu?', sinirli: 'Yine mi kontrol? Acelem var.' }[m]; degis(-6); }
  else if (q === 'nereden') {
    if (suclu) { c = 'Şeyden… arkadaştan geliyorum. Eve, yani… işe gidiyorum.'; ipucu('Anlattığı yol kendi içinde tutmuyor.'); degis(10); }
    else c = { sakin: `${s.adres.split(' ')[0]} tarafından geliyorum, eve geçiyorum.`, yardimsever: 'Çarşıdan geliyorum, annemin ilacını aldım.', gergin: 'İşten çıktım, vallahi eve gidiyorum.', sinirli: 'Bir yerden geliyorum bir yere gidiyorum işte.' }[m];
  } else if (q === 'is') { c = suclu && m !== 'yardimsever' ? 'Ne iş olsa yapıyorum.' : `${s.meslek === 'Çalışmıyor' ? 'Şu an çalışmıyorum.' : s.meslek + '.'}`; }
  else if (q === 'ustunde') {
    if (suclu && d.gerginlik < 45) { d.itiraf = 'Kesici alet'; c = 'Doğrusu… cebimde bir çakı var, haber vereyim.'; ipucu('Üzerinde kesici alet olduğunu söyledi.'); }
    else if (suclu) { c = 'Yok! Niye arayacaksınız ki?'; ipucu('Aramadan söz edilince geri çekildi.'); degis(15); }
    else { c = m === 'sinirli' ? 'Yok bir şey, isterseniz bakın.' : 'Yok memur bey.'; degis(m === 'gergin' ? 5 : 0); }
  } else if (q === 'sabika') {
    const ilk = s.kayitlar[0];
    if (!ilk) c = 'Yok, hiç işim olmadı.';
    else if (m === 'yardimsever' || (m === 'sakin' && d.gerginlik < 50)) c = `Bir dosyam oldu, ${ilk.konu.toLocaleLowerCase('tr-TR')}. Kapandı.`;
    else { c = 'Yok öyle bir şey.'; ipucu('Kayıtla çelişen cevap verdi.'); degis(10); }
  } else if (q === 'sakin') { c = d.gerginlik > 60 ? 'Tamam… tamam, bekliyorum.' : 'Peki memur bey.'; degis(tekrar ? -6 : -18); }
  else { c = m === 'sinirli' || suclu ? 'Bana bağıramazsın!' : 'Doğruyu söylüyorum zaten…'; degis(22); }
  d.satirlar.push([SORULAR[q], c]);
  return c;
}
/** Bu gerginlikte ve aranıyorsa kaçmaya kalkar. */
export const kacmayaHazir = (k: Kimlik) => !!k.arama && konusma(k).gerginlik >= 85;
