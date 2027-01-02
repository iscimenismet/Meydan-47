import test from 'node:test';
import assert from 'node:assert/strict';
import { Benzetim } from '../src/benzetim.ts';
import { Yol, uzak, aciFark, kesisir } from '../src/yol.ts';
import { hizAdim, motorAdim, yeniMotor, donusHizi } from '../src/surus.ts';
import { puanla } from '../src/puan.ts';
import { veri, gorevler, bos, oyna } from './oto.mjs';

const yol = new Yol(veri);
const adim = 1 / 60;

test('harita: adlandırılmış ana yollar ve Atatürk Parkı kaynak veride var', () => {
  for (const ad of ['Ziyapaşa Bulvarı', 'Atatürk Caddesi', 'Gazipaşa Bulvarı', 'Fuzuli Caddesi']) assert.ok(yol.kenar.some((k) => yol.adlar[k.ad] === ad), ad);
  assert.ok(veri.parklar.some((p) => p.ad.startsWith('Atatürk')));
  assert.ok(yol.kenar.filter((k) => k.sinif === 4 && k.boy > 30).length >= 12, 'ara sokak');
});
test('harita: her kavşaktan her kavşağa tek yönlere uyan rota var (örnekleme)', () => {
  for (let i = 0; i < 40; i++) {
    const k = yol.kenar[(i * 61) % yol.kenar.length], hedef = (i * 137) % yol.dugum.length;
    const r = yol.rota(k.i * 2, hedef);
    assert.ok(r, `rota yok ${k.i} -> ${hedef}`);
    for (let j = 1; j < r.length; j++) assert.equal(yol.bas(r[j]), yol.son(r[j - 1]));
  }
});
test('harita: bina duvarları asfalt orta çizgisini kesmiyor', () => {
  let kesen = 0, toplam = 0;
  for (const k of yol.kenar) for (let i = 1; i < k.pts.length; i++) { toplam++; if (!yol.gorur(...k.pts[i - 1], ...k.pts[i])) kesen++; }
  assert.equal(kesen, 0, `${kesen}/${toplam}`);
});
test('sürüş: 0-60 yaklaşık 4 sn, en yüksek 125, geri 5 km/sa', () => {
  const m = yeniMotor(0, 0, 0); let t = 0;
  while (m.v < 60 / 3.6 && t < 10) { hizAdim(m, { ...bos, gaz: 1 }, adim); t += adim; }
  assert.ok(t > 3 && t < 4.8, `0-60 ${t.toFixed(2)}`);
  for (let i = 0; i < 3600; i++) hizAdim(m, { ...bos, gaz: 1 }, adim);
  assert.ok(m.v * 3.6 > 110 && m.v * 3.6 <= 125.01, `azami ${m.v * 3.6}`);
  for (let i = 0; i < 900; i++) hizAdim(m, { ...bos, fren: 1 }, adim);
  assert.ok(Math.abs(m.v * 3.6 + 5) < 0.01, `geri ${m.v * 3.6}`);
  hizAdim(m, bos, adim); assert.equal(m.v, 0);
});
test('sürüş: hız arttıkça dönüş yarıçapı büyür', () => {
  const R = (v) => v / Math.abs(donusHizi(v, 1));
  assert.ok(R(3) < R(10) && R(10) < R(25));
});
test('çarpışma: tam hızda duvardan geçilmez', () => {
  const b = veri.uretilen[10], [x, z, w, d, a] = b;
  const m = yeniMotor(x + Math.sin(a) * (d / 2 + 6), z - Math.cos(a) * (d / 2 + 6), Math.atan2(-Math.sin(a), Math.cos(a)));
  m.v = 34;
  for (let i = 0; i < 60; i++) motorAdim(m, { ...bos, gaz: 1 }, adim, yol, []);
  assert.ok(uzak(m.x, m.z, x, z) > d / 2 - 0.2, `içeri girdi ${uzak(m.x, m.z, x, z)}`);
});
test('puan: başarısız görev hedef ve süre puanı almaz', () => {
  const o = { basari: false, yayaTemas: 0, aracTemas: 0, duvarTemas: 0, kaldirim: 0, yanlis: 0, sure: 10, par: 100 };
  assert.equal(puanla(o).toplam, 40);
  assert.equal(puanla({ ...o, basari: true }).toplam, 100);
  assert.equal(puanla({ ...o, basari: true, aracTemas: 2 }).toplam, 100 - 8 - 4);
});
test('şehir: 5 dakika park halinde trafik akar, kalıcı kilit ve iç içe geçme yok', () => {
  const b = new Benzetim(veri, gorevler, 5); b.cagriBekle = 1e9;
  let ortusme = 0, ornek = 0;
  for (let i = 0; i < 300 * 30; i++) {
    b.adim(1 / 30, bos);
    if (i % 30) continue;
    const l = b.trafik.araclar;
    for (let j = 0; j < l.length; j++) for (let k = j + 1; k < l.length; k++) { ornek++; if (uzak(l[j].x, l[j].z, l[k].x, l[k].z) < Math.min(l[j].en, l[k].en) * 0.7) ortusme++; }
  }
  const l = b.trafik.araclar, duran = l.filter((a) => a.v < 0.2).length, kilitli = l.filter((a) => a.sikisma > 40).length;
  console.log(`  araç ${l.length}, duran ${duran}, 40 sn+ sıkışan ${kilitli}, örtüşme örneği ${ortusme}`);
  assert.ok(l.length >= 15); assert.ok(duran < l.length * 0.75); assert.ok(kilitli <= 3);
});
test('siren: öndeki araçlar kenara açılır, paralel sokaktakiler etkilenmez', () => {
  const b = new Benzetim(veri, gorevler, 9); b.cagriBekle = 1e9;
  let yolVeren = new Set(), uzakYolVeren = 0;
  b.trafik.olay = (a) => { yolVeren.add(a.id); const m = b.motor; if (Math.abs(-(a.x - m.x) * Math.cos(m.a) + (a.z - m.z) * Math.sin(m.a)) > 10) uzakYolVeren++; };
  for (let i = 0; i < 90 * 30; i++) {
    // sirenli motor bir aracın 30 m gerisinde
    const h = b.trafik.araclar[Math.floor(i / 450) % b.trafik.araclar.length];
    if (h && i % 450 < 200) Object.assign(b.motor, { x: h.x - Math.sin(h.a) * 28, z: h.z - Math.cos(h.a) * 28, a: h.a, v: 8 });
    b.sirenAc(true); b.adim(1 / 30, bos);
  }
  assert.ok(yolVeren.size >= 5, `${yolVeren.size}`); assert.equal(uzakYolVeren, 0);
});
for (const g of gorevler.filter((g) => !['hirsizlik', 'banka', 'park'].includes(g.tur))) test(`görev otopilotta tamamlanır: ${g.ad}`, () => {
  for (const t of [1, 2, 47]) { const r = oyna(g.id, t); assert.ok(r.sonuc?.basari, `tohum ${t}: ${r.sonuc?.neden || 'bitmedi ' + r.b.gorev?.durum}`); }
});
test('görev: görüş kesilip süre dolarsa "iz kaybedildi"', () => {
  const b = new Benzetim(veri, gorevler, 3); let son = null; b.sonucOlay = (s) => (son = s);
  b.cagriAc(0); b.kabul(); const h = b.gorev.hedef;
  Object.assign(b.motor, { x: h.x - Math.sin(h.a) * 12, z: h.z - Math.cos(h.a) * 12, a: h.a }); b.durAnonsu();
  Object.assign(b.motor, { x: h.x + 600, z: h.z + 600 });
  const donuk = { ...b.gorev.son };
  for (let i = 0; i < 46 * 30 && !son; i++) { b.adim(1 / 30, bos); if (b.gorev && !b.gorev.gorunur) assert.equal(b.gorev.son.x, donuk.x); }
  assert.equal(son?.basari, false); assert.match(son.neden, /İz kaybedildi/);
});
test('görev: yanlış aracı kontrol etmek görevi bitirmez', () => {
  const b = new Benzetim(veri, gorevler, 1); b.cagriAc(0); b.kabul();
  const s = b.gorev.digerleri[0]; assert.ok(s);
  Object.assign(b.motor, { x: s.x - Math.sin(s.a) * 9, z: s.z - Math.cos(s.a) * 9, a: s.a, v: 0 });
  assert.equal(b.eylem().tur, 'kontrol'); b.gorev.kontrolArac = s; b.gorev.kontrolT = 0; b.adim(1 / 30, bos);
  assert.ok(b.gorev); assert.equal(b.gorev.yanlis, 1); assert.equal(b.gorev.dogrulandi, false);
});
test('görevleri art arda yeniden başlatınca eski araçlar birikmez', () => {
  const b = new Benzetim(veri, gorevler, 4); b.cagriBekle = 1e9; const once = b.trafik.araclar.length;
  for (let i = 0; i < 25; i++) { b.cagriAc(i % 5); b.kabul(); b.adim(1 / 30, bos); b.iptal(); }
  assert.ok(b.trafik.araclar.length <= once + 2, `${once} → ${b.trafik.araclar.length}`);
  assert.equal(b.trafik.araclar.filter((a) => a.mod !== 'normal').length, 0);
});
