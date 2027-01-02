// Yeni olaylar ekransız: hırsızlık, banka (3 durum), hatalı park, rastgele sıra, tutanak kuralı.
import { Benzetim } from '../src/benzetim.ts';
import { uzak } from '../src/yol.ts';
import { siradakiGorev, bankaKapisi, BANKA } from '../src/olaylar.ts';
import { issue, eksik } from '../src/ceza.ts';
import { veri, gorevler, bos } from './oto.mjs';

let kalan = 0;
const bak = (ad, ok, ek = '') => { console.log(ok ? 'GEÇTİ' : 'KALDI', ad, ek); if (!ok) kalan++; };
const dt = 1 / 30;
function kur(id, tohum, ayar) {
  const b = new Benzetim(veri, gorevler, tohum), k = { sonuc: null, mesaj: [] };
  ayar?.(b);
  b.sonucOlay = (s) => (k.sonuc = s); b.mesaj = (a, m) => k.mesaj.push(a + ': ' + m);
  b.cagriAc(gorevler.findIndex((g) => g.id === id)); b.kabul();
  return [b, k];
}
const motora = (b, x, z) => { b.motor.x = x; b.motor.z = z; b.motor.v = 0; };
const yur = (b, sn, g = bos) => { for (let t = 0; t < sn; t += dt) b.adim(dt, g); };
function yakala(b, k, sinir = 60) {
  b.inBin();
  for (let t = 0; t < sinir && !k.sonuc && b.kacak; t += dt) { const q = b.kacak; b.yaya.x = q.x - Math.sin(q.a) * 1.3; b.yaya.z = q.z - Math.cos(q.a) * 1.3; b.yaya.a = q.a; b.adim(dt, { ...bos, yakala: true }); }
}

for (const tohum of [3, 11, 47, 91]) {
  const [b, k] = kur('hirsizlik', tohum), o = b.gorev.olay;
  const yanlis = o.kisiler.find((x) => x.canta !== 0xc62828), dogru = o.kisiler.find((x) => x.canta === 0xc62828);
  motora(b, yanlis.x + 2, yanlis.z); b.yap();
  const y1 = b.gorev.yanlis;
  motora(b, dogru.x + 2, dogru.z); if (b.eylem().tur === 'olay' && b.eylem().kisi !== dogru) b.yap(); b.yap();
  const kacti = !!b.kacak;
  b.adim(dt, bos); const q = b.kacak; if (q) { q.durum = 'kac'; q.t = 7; motora(b, q.x + 3, q.z); yur(b, 0.2); }
  const atti = b.gorev?.olay.canta.durum;
  yakala(b, k);
  bak(`hırsızlık ${tohum}: yanlış kişi ayırt edilir, doğru kişi kaçar, çanta düşer, yakalanır`, y1 === 1 && kacti && atti === 'yerde' && k.sonuc?.basari && k.sonuc.ek.length === 2, `yanlış ${y1} kaçtı ${kacti} çanta ${atti} ${k.sonuc?.neden}`);
}
{
  const [b, k] = kur('banka', 5, (b) => (b.bankaZorla = 'asilsiz'));
  motora(b, ...BANKA.kapi); b.yap(); b.yap();
  bak('banka: yanlış alarm teyit edilip kapanır', k.sonuc?.basari === true, k.sonuc?.neden);
}
for (const tohum of [5, 23]) {
  const [b, k] = kur('banka', tohum, (b) => (b.bankaZorla = 'kacan'));
  motora(b, ...BANKA.kapi); b.yap();
  const h = b.gorev.hedef;
  for (let t = 0; t < 120 && !k.sonuc; t += dt) {
    const g = b.gorev, geri = g.durum === 'durdu' ? 3.5 : 13, s = h.s - geri;
    const [x, z, a] = s > h.cum[0] ? b.trafik.konum(h, s) : [h.x - Math.sin(h.a) * geri, h.z - Math.cos(h.a) * geri, h.a];
    b.motor.x = x; b.motor.z = z; b.motor.a = a; b.motor.v = 0;
    b.adim(dt, bos); if (b.eylem().tur === 'teslim') b.yap();
  }
  bak(`banka ${tohum}: kaçan araç takiple durdurulur`, k.sonuc?.basari === true, k.sonuc?.neden ?? `${b.gorev?.durum} ${h.mod} gosterge ${b.gorev?.gosterge.toFixed(2)} ipucu ${b.gorev?.ipucu} v ${h.v.toFixed(1)} d ${uzak(h.x, h.z, b.motor.x, b.motor.z).toFixed(1)} kayip ${b.gorev?.kapali.toFixed(1)}`);
}
{
  const [b, k] = kur('banka', 7, (b) => (b.bankaZorla = 'soygun'));
  motora(b, ...BANKA.kapi); b.yap();
  bak('banka: soygunda kordon', b.gorev.olay.asama === 'kordon');
  b.destek.cagir('ozel');
  let enCok = 0;
  for (let t = 0; t < 200 && !k.sonuc; t += dt) { b.adim(dt, bos); enCok = Math.max(enCok, b.gorev?.olay.kisiler.filter((x) => x.model !== 'Suspect').length ?? 0); }
  bak('banka: özel harekât gelir, 3 sivil çıkar, şüpheli teslim olur', k.sonuc?.basari === true && enCok === 3 && k.sonuc.ek.length === 2, `${k.sonuc?.neden} sivil ${enCok} süre ${k.sonuc?.sure.toFixed(0)}`);
}
{
  const [b, k] = kur('banka', 7, (b) => (b.bankaZorla = 'soygun'));
  motora(b, ...BANKA.kapi); b.yap(); b.inBin(); const p = bankaKapisi(); b.yaya.x = p[0]; b.yaya.z = p[1]; b.adim(dt, bos);
  bak('banka: kapıya tedbirsiz yaklaşınca görev başarısız', k.sonuc?.basari === false, k.sonuc?.neden);
}
{
  const [b, k] = kur('park', 9), p = b.gorev.olay.park;
  yur(b, 5);
  const yer = [p.arac.x, p.arac.z]; yur(b, 20);
  bak('park: ihlalli araç yerinde durur', uzak(p.arac.x, p.arac.z, ...yer) < 0.01 && b.trafik.araclar.includes(p.arac), p.ihlal);
  p.yazildi = true; yur(b, 0.2);
  bak('park: tutanak kesilince görev biter', k.sonuc?.basari === true, k.sonuc?.neden);
}
{
  const b = new Benzetim(veri, gorevler, 12), sira = [];
  for (let i = 0; i < 400; i++) { const n = siradakiGorev(b), id = gorevler[n].id; sira.push(id); b.sonGorevler = [...b.sonGorevler, id].slice(-4); }
  const tekrar = sira.filter((x, i) => x === sira[i - 1] || x === sira[i - 2]).length;
  bak('rastgele sıra: ilk çağrı alıştırma, son ikisi tekrarlanmaz, hepsi çıkar', sira[0] === 'sarikask' && !tekrar && new Set(sira).size === gorevler.length, `tekrar ${tekrar}, tür ${new Set(sira).size}`);
  const sureler = []; for (let i = 0; i < 500; i++) { b.bekle(); sureler.push(b.cagriBekle); }
  bak('çağrı arası 35–95 sn', Math.min(...sureler) >= 35 && Math.max(...sureler) <= 95, `${Math.min(...sureler).toFixed(0)}–${Math.max(...sureler).toFixed(0)}`);
}
{
  const kayit = new Map(), e = { photo: 'x', plate: '01 AB 123', zone: 'gecit', violation: 'gecit', plateVisible: true, signVisible: true, stationary: true, episode: 1, confirmed: true };
  const red = ['photo', 'plate', 'plateVisible', 'signVisible', 'stationary', 'confirmed'].every((k) => !issue({ ...e, [k]: k === 'photo' || k === 'plate' ? '' : false }, kayit));
  const yanlisTur = !issue({ ...e, violation: 'durak' }, kayit), ilk = issue(e, kayit), ikinci = !issue(e, kayit), yeni = issue({ ...e, episode: 2 }, kayit);
  bak('tutanak: eksik delil reddedilir, aynı park iki kez yazılmaz', red && yanlisTur && ilk && ikinci && yeni && !!eksik(e, kayit));
}
process.exit(kalan ? 1 : 0);
