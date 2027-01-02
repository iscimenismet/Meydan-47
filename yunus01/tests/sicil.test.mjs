import test from 'node:test';
import assert from 'node:assert/strict';
import { sicil, sor, konusma, kacmayaHazir, cezaEkle } from '../src/sicil.ts';

const kisi = (arama = null, no = '•••••••1234') => ({ ad: 'Deneme Kişi', yas: 34, no, arama });

test('aynı kimlik aynı kaydı verir, tutanak geçmişe işlenir', () => {
  assert.deepEqual(sicil(kisi()), sicil(kisi()));
  const k = kisi(), once = sicil(k).cezalar.length;
  cezaEkle(k, 'Hız ihlali', 2167);
  assert.equal(sicil(k).cezalar.length, once + 1);
  assert.equal(sicil(k).cezalar[0].tarih, 'bugün');
});
test('aranan kişide kayıt görünür; ödenmemiş para cezası araması cezayla uyuşur', () => {
  const k = kisi('kesinleşmiş para cezasından aranıyor');
  assert.ok(sicil(k).kayitlar.length >= 1);
  assert.ok(sicil(k).cezalar.some((c) => !c.odendi));
});
test('sert davranış gerginliği artırır, sakinleştirmek azaltır; yalnız aranan kaçar', () => {
  const t = kisi(); const g0 = konusma(t).gerginlik;
  sor(t, 'sert'); assert.ok(konusma(t).gerginlik > g0);
  for (let i = 0; i < 5; i++) sor(t, 'sert');
  assert.equal(kacmayaHazir(t), false);
  const a = kisi('hakkında yakalama kararı var', '•••••••9999');
  for (let i = 0; i < 5; i++) sor(a, 'sert');
  assert.equal(kacmayaHazir(a), true);
  sor(a, 'sakin'); sor(a, 'sakin'); sor(a, 'sakin');
  assert.equal(kacmayaHazir(a), false);
});
test('her soru cevaplanır, tekrar sorulunca sinirlenir', () => {
  const k = kisi(null, '•••••••5555');
  for (const q of ['selam', 'nereden', 'is', 'ustunde', 'sabika']) assert.ok(sor(k, q).length > 3);
  const g = konusma(k).gerginlik; sor(k, 'is'); assert.ok(konusma(k).gerginlik > g);
});
