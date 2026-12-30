// Yaya fiziği, iniş-biniş, destek araçları ve şüpheli davranışı.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Benzetim } from '../src/benzetim.ts';
import { INIS_SURE } from '../src/hareket.ts';
import { uzak } from '../src/yol.ts';
import { veri, gorevler } from './oto.mjs';

const DUR = { gaz: 0, fren: 0, yon: 0, sert: false };
const yeni = (t = 3) => new Benzetim(veri, gorevler, t);
const ilerle = (b, sn, g = DUR, her) => { for (let t = 0; t < sn; t += 1 / 60) { b.adim(1 / 60, { ...g }); her?.(); } };

test('hareket halindeyken motordan inilmez', () => {
  const b = yeni(); b.motor.v = 5;
  assert.equal(b.inisBaslat(), false); assert.equal(b.yayaModu, false);
});
test('iniş 2.5 sn sürer, biniş motora yürüyerek olur; ışınlanma yok', () => {
  const b = yeni(); assert.equal(b.inisBaslat(), true);
  ilerle(b, INIS_SURE - 0.1); assert.equal(b.yayaModu, false);
  ilerle(b, 0.2); assert.equal(b.yayaModu, true); assert.equal(b.gecis, null);
  ilerle(b, 1.2, { ...DUR, ix: 0, iz: 1, kam: b.motor.a + Math.PI });
  assert.ok(uzak(b.yaya.x, b.yaya.z, b.motor.x, b.motor.z) < 3);
  assert.equal(b.inisBaslat(), true); assert.equal(b.gecis.tur, 'yaklas');
  let onceki = [b.yaya.x, b.yaya.z], enBuyuk = 0;
  ilerle(b, 8, DUR, () => { if (!b.yayaModu) return; enBuyuk = Math.max(enBuyuk, uzak(...onceki, b.yaya.x, b.yaya.z)); onceki = [b.yaya.x, b.yaya.z]; });
  assert.equal(b.yayaModu, false); assert.ok(enBuyuk < 0.06, String(enBuyuk));
});
test('tam hızdan bir anda durulmaz ve koşu yorar', () => {
  const b = yeni(); b.inBin();
  const kos = { ...DUR, ix: 0, iz: 1, kam: b.motor.a, kos: true };
  ilerle(b, 1.5, kos); const v = b.yaya.v;
  ilerle(b, 0.2); assert.ok(v < 1 || b.yaya.v > 1, `${v} → ${b.yaya.v}`);
  const g0 = b.yaya.guc; let yon = b.motor.a;
  for (let i = 0; i < 60 * 30; i++) { if (i % 90 === 0) yon += Math.PI / 2; b.adim(1 / 60, { ...kos, kam: yon }); }
  assert.ok(b.yaya.guc < g0);
});
test('her ekip türü uzaktan yol ağıyla gelir ve olay yerine park eder', () => {
  const b = yeni(11);
  for (const [i, tur] of ['yunus', 'polis', 'trafik', 'ambulans', 'cekici', 'polis', 'ambulans', 'trafik'].entries()) {
    b.destek.temizle(); b.sonMesaj = '';
    const k = b.yol.kenar[(i * 311 + 17) % b.yol.kenar.length];
    Object.assign(b.motor, { x: k.pts[0][0], z: k.pts[0][1], v: 0 });
    const e = b.destek.cagir(tur); assert.ok(e, `${tur} çıkmadı`);
    assert.ok(uzak(e.arac.x, e.arac.z, b.motor.x, b.motor.z) > 40, `${tur} yakında doğdu`);
    for (let t = 0; t < 150 && e.durum === 'yolda'; t += 1 / 30) b.adim(1 / 30, DUR);
    assert.equal(e.durum, 'olayda', tur);
    assert.ok(uzak(e.arac.x, e.arac.z, ...e.hedef) < 60, `${tur} uzakta durdu`);
    assert.ok(e.kisiler.length > 0);
  }
});
test('iptal edilen ekip ayrılır', () => {
  const b = yeni(); assert.ok(b.destek.cagir('polis'));
  assert.equal(b.destek.iptal(), 1); assert.equal(b.destek.liste[0].durum, 'ayriliyor');
});
