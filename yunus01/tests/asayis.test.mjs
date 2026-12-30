import test from 'node:test';
import assert from 'node:assert/strict';
import { Benzetim } from '../src/benzetim.ts';
import { uzak } from '../src/yol.ts';
import { veri, gorevler } from './oto.mjs';

const G = { gaz: 0, fren: 0, yon: 0, sert: false };
function kur(tohum) {
  const s = new Benzetim(veri, gorevler, tohum); const kayit = [];
  s.mesaj = (k, m) => kayit.push(k + ': ' + m); s.cagriBekle = 1e9;
  return { s, kayit, sur: (sn, f) => { for (let i = 0; i < sn * 20; i++) { s.cagriBekle = 1e9; s.adim(0.05, G); if (f && f()) return true; } return false; } };
}
const yaklas = (s, x, z) => { s.yayaModu = true; s.yaya.x = x + 1; s.yaya.z = z + 1; };

test('ekip otosu gelir, iki polis farklı anda iner, komut alır, geri biner ve ayrılır', () => {
  let basarili = 0;
  for (let t = 1; t <= 12; t++) {
    const { s, sur } = kur(t); s.inBin();
    const e = s.destek.cagir('polis'); if (!e) continue;
    if (!sur(220, () => e.durum === 'olayda')) continue;
    assert.equal(e.kisiler.length, 2);
    let ilk = null; const inis = [];
    sur(12, () => { e.kisiler.forEach((k, i) => { if (k.asama === 'ayakta' && inis[i] === undefined) inis[i] = s.t; }); return inis[0] && inis[1]; });
    assert.ok(inis[0] && inis[1], 'ikisi de indi'); assert.ok(Math.abs(inis[0] - inis[1]) > 0.3, 'aynı anda değil');
    const k = e.kisiler[0]; yaklas(s, k.x, k.z);
    s.destek.komut(e, k, 'rapor'); sur(3); assert.equal(k.komut, 'rapor');
    s.destek.komut(e, k, 'bitir');
    if (sur(90, () => e.durum === 'ayriliyor')) { assert.ok(e.kisiler.every((k) => k.asama === 'bindi')); basarili++; }
  }
  assert.ok(basarili >= 10, 'başarılı: ' + basarili);
});

test('yaya durdur, GBT, kelepçe, ekip otosuna bindir', () => {
  let basarili = 0;
  for (let t = 1; t <= 10; t++) {
    const { s, sur, kayit } = kur(t * 7); s.inBin(); sur(1);
    const y = s.yayalar.liste[0]; if (!y) continue; yaklas(s, y.x, y.z); s.asayis.rast = () => 0.99;
    assert.ok(s.asayis.secenekler().liste.some((o) => o.id === 'durdur'));
    s.asayis.yap('durdur'); const k = s.asayis.kisi; assert.ok(k);
    s.asayis.yap('gbt'); sur(3); assert.ok(kayit.some((m) => m.startsWith('Merkez: ' + k.kimlik.ad)));
    s.asayis.yap('kelepce'); assert.equal(k.durum, 'kelepceli');
    s.asayis.yap('bindir');
    if (sur(260, () => k.durum === 'arabada')) { const e = s.destek.liste.find((e) => e.arac === k.arac); assert.ok(sur(100, () => !e || e.durum === 'ayriliyor')); basarili++; }
    else console.log('binmedi', k.durum, s.destek.liste.map((e) => [e.durum, e.kisiler.map((p) => [p.asama, p.komut, uzak(p.x, p.z, k.x, k.z).toFixed(1)])]).join());
  }
  assert.ok(basarili >= 8, 'başarılı: ' + basarili);
});

test('araç durdur, belge, fotoğraf, ceza, devam', () => {
  let n = 0;
  for (let t = 1; t <= 20 && n < 5; t++) {
    const { s, sur } = kur(t * 3); sur(20);
    const m = s.motor; const a = s.trafik.araclar.find((a) => a.mod === 'normal' && a.v > 2 && a.en > 1); if (!a) continue;
    m.x = a.x + 6; m.z = a.z + 6; s.inBin(); yaklas(s, a.x, a.z); const tut = () => { s.yaya.x = a.x + 3; s.yaya.z = a.z + 3; };
    s.asayis.rast = () => 0.99; s.asayis.aracDurdur(a); assert.equal(a.mod, 'duracak'); sur(12, () => (tut(), false)); assert.ok(a.v < 0.3, 'durdu');
    yaklas(s, a.x, a.z);
    const l = s.asayis.secenekler().liste.map((o) => o.id); assert.ok(l.includes('belge') && l.includes('ceza'), l.join());
    s.asayis.yap('belge'); s.asayis.fotografCek(); const r = s.asayis.cezaYaz(['kemer']); assert.ok(r && r.tutar === 993);
    s.asayis.yap('devam'); assert.equal(a.mod, 'normal'); assert.equal(s.asayis.islem, null); n++;
  }
  assert.ok(n >= 3);
});

test('kaçan araç takibe dönüşür, yol kesilebilir ve takip biter', () => {
  const { s, sur } = kur(5); sur(20);
  const a = s.trafik.araclar.find((a) => a.mod === 'normal' && a.v > 2); s.asayis.kacanArac(a);
  assert.equal(s.gorev.durum, 'takip'); assert.equal(a.mod, 'kacan');
  s.asayis.yap('blok'); assert.ok(s.asayis.blok);
  sur(60); assert.ok(!s.gorev || s.gorev.durum !== 'cagri');
  if (s.gorev) { s.gorev.durum = 'durdu'; s.bitir(true, 'x'); assert.equal(s.asayis.islem.arac, a); }
});

test('çevirme araçları sırayla durdurur', () => {
  let toplam = 0;
  for (let t = 1; t <= 4; t++) {
    const { s, sur } = kur(t * 11); s.asayis.rast = () => 0.99; s.asayis.cevirmeKur(); assert.ok(s.asayis.cevirme);
    s.trafikSayi = 40;
    sur(120, () => { if (s.asayis.islem && s.asayis.islem.arac.v < 0.3) { toplam++; s.asayis.yap('devam'); } return toplam >= 8; });
  }
  assert.ok(toplam >= 4, 'durdurulan: ' + toplam);
});

test('teslim olmayan yaya kaçar, yakalanınca kelepçeli kalır', () => {
  const { s, sur } = kur(9); s.inBin(); sur(1);
  const y = s.yayalar.liste[0]; yaklas(s, y.x, y.z); s.asayis.durdur(); const k = s.asayis.kisi; s.asayis.kacir(k);
  assert.equal(s.gorev.t.id, 'asayis'); assert.ok(s.kacak);
  sur(3); s.yaya.x = s.kacak.x + 0.5; s.yaya.z = s.kacak.z;
  for (let i = 0; i < 60 && s.kacak; i++) { s.yaya.x = s.kacak.x + 0.4; s.yaya.z = s.kacak.z; s.adim(0.05, { ...G, yakala: true }); }
  assert.equal(s.kacak, null); assert.equal(s.asayis.kisi.durum, 'kelepceli'); assert.equal(s.gorev, null);
});
