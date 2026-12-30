// Ekip otosunda oturma, inme ve binme. Koordinatlar aracın kendi uzayındadır (x sol, y yukarı, z ileri);
// sol koltuk için yazılır, sağ koltuk ve sağ kapı aynalanarak elde edilir.
import { DURUS, poz, karis, ayna, kopya, type Poz, type V } from './iskelet.ts';
import { kare, yumusak } from './pozlar.ts';
import { uyarla } from './uyarla.ts';

export const INME_SURE = 2.8;
export const TABAN = 0.44; // araç döşemesi
export const KOLTUK = { x: 0.42, on: 0.28, arka: -0.5 };
/** Araçtan inince durulan yer (sol taraf). */
export const CIKIS = { x: 1.5, z: 0.3 };

/** Kendi ekseninde (+z'ye bakan) yazılmış bir pozu döndürüp taşır. */
export function tasi(p: Poz, x: number, z: number, yon: number): Poz {
  const o = kopya(p), c = Math.cos(yon), s = Math.sin(yon);
  const don = (v: V): V => [v[0] * c + v[2] * s, v[1], -v[0] * s + v[2] * c];
  const tas = (v: V): V => { const w = don(v); return [w[0] + x, w[1], w[2] + z]; };
  o.kalca = tas(p.kalca); o.kalcaR = [p.kalcaR[0], p.kalcaR[1] + yon, p.kalcaR[2]];
  o.elL = tas(p.elL); o.elR = tas(p.elR); o.ayL = tas(p.ayL); o.ayR = tas(p.ayR);
  o.dirsekL = don(p.dirsekL); o.dirsekR = don(p.dirsekR); o.dizL = don(p.dizL); o.dizR = don(p.dizR);
  o.elLR = [p.elLR[0], p.elLR[1] + yon, p.elLR[2]]; o.elRR = [p.elRR[0], p.elRR[1] + yon, p.elRR[2]];
  o.ayLR = [p.ayLR[0], p.ayLR[1] + yon, p.ayLR[2]]; o.ayRR = [p.ayRR[0], p.ayRR[1] + yon, p.ayRR[2]];
  return o;
}
const K = KOLTUK.x;
// ---- koltukta (merkez: koltuk; +z'ye bakar) ----
const otur = poz({
  kalca: [0, 0.82, 0], kalcaR: [-0.08, 0, 0], govde: [0.02, 0, 0],
  ayL: [0.13, TABAN + 0.11, 0.52], ayR: [-0.13, TABAN + 0.11, 0.52], dizL: [0.15, 1, 0.4], dizR: [-0.15, 1, 0.4], ayLR: [-0.15, 0, 0], ayRR: [-0.15, 0, 0],
  elL: [0.18, 0.9, 0.3], elR: [-0.18, 0.9, 0.3], dirsekL: [1, -0.6, -0.4], dirsekR: [-1, -0.6, -0.4], elLR: [0.4, 0, 0], elRR: [0.4, 0, 0], parmakL: -0.3, parmakR: -0.3,
});
export interface AracDurum { dire: number; fren: number; t: number; bak: number; duran: number; }
/** Sürücü: eller direksiyonda, direksiyonla döner; dururken kucağa iner. */
export function surucuKoltuk(d: AracDurum): Poz {
  const a = d.dire * 0.8, r = 0.17;
  const tekerlek = (yan: number): V => [yan * Math.cos(a) * r, 1.1 + yan * Math.sin(a) * r, 0.4];
  const p = tasi(poz({
    govde: [0.02 + d.fren * 0.14 + 0.008 * Math.sin(d.t * 2.1), 0, -d.dire * 0.08], bas: [d.fren * 0.05, d.bak, 0],
    elL: karis(poz({ elL: tekerlek(1) }, otur), otur, d.duran).elL, elR: karis(poz({ elR: tekerlek(-1) }, otur), otur, d.duran).elR,
    parmakL: 0, parmakR: 0, elLR: [0.1, 0, a], elRR: [0.1, 0, a], elLW: 0.7, elRW: 0.7,
  }, otur), K, KOLTUK.on, 0);
  return p;
}
/** Sağ koltuk ya da arka koltuk yolcusu. */
export function yolcuKoltuk(d: AracDurum, x: number, z: number, kelepceli = false): Poz {
  const p = poz({ govde: [0.01 + d.fren * 0.12 + 0.008 * Math.sin(d.t * 1.7 + 2), 0, -d.dire * 0.1], bas: [d.fren * 0.04, d.bak, 0] }, otur);
  if (kelepceli) { p.elL = [0.06, 0.88, -0.14]; p.elR = [-0.06, 0.87, -0.14]; p.govde = [0.2 + d.fren * 0.1, 0, -d.dire * 0.1]; p.bas = [0.3, d.bak * 0.4, 0]; }
  return tasi(p, x, z, 0);
}
// ---- inme: sol kapıdan ----
const YON = Math.PI / 2; // kapıya dönük
const donuk = poz({ // koltukta yana dönmüş, ayaklar dışarıda
  kalca: [0, 0.82, 0], govde: [0.22, 0, 0], bas: [0.2, 0, 0],
  ayL: [0.12, 0.11, 0.56], ayR: [-0.12, 0.11, 0.54], dizL: [0.15, 1, 0.8], dizR: [-0.15, 1, 0.8],
  elL: [0.3, 1.0, 0.25], elR: [-0.2, 0.86, 0.1], dirsekL: [1, -0.4, -0.3], dirsekR: [-1, -0.4, -0.3],
});
export function inme(t: number): Poz {
  const z = KOLTUK.on, oturur = tasi(otur, K, z, 0);
  const egil = tasi(poz({ govde: [0.16, 0, 0], bas: [0.1, 0.7, 0] }, otur), K, z, 0);
  const kemer = tasi(poz({ elL: [0.2, 0.92, 0.05], elR: [0.12, 0.93, 0.06], bas: [0.3, 0.6, 0], govde: [0.1, 0.1, 0] }, otur), K, z, 0);
  const kol = tasi(poz({ elL: [0.36, 0.98, 0.3], elLR: [0, 0.6, 0], elLW: 0.8, bas: [0.1, 0.9, 0], govde: [0.05, 0.25, 0], parmakL: 0 }, otur), K, z, 0);
  const birAyak = tasi(poz({ kalca: [0, 0.83, 0], govde: [0.28, 0, 0], bas: [0.3, 0, 0], ayL: [0.1, 0.11, 0.56], ayR: [-0.3, TABAN + 0.11, 0.22], dizL: [0.2, 1, 0.8], dizR: [-0.3, 1, 0.3], elL: [0.36, 1.05, 0.28], elR: [-0.2, 0.86, 0.1], dirsekL: [1, -0.4, -0.3] }), K + 0.14, z + 0.03, YON * 0.75);
  const iki = tasi(donuk, K + 0.3, z + 0.03, YON);
  const kalkar = tasi(poz({ kalca: [0, 0.82, 0.3], govde: [0.5, 0, 0], bas: [-0.1, 0, 0], ayL: [0.13, 0.11, 0.52], ayR: [-0.13, 0.11, 0.42], dizL: [0.12, 0.3, 1], dizR: [-0.12, 0.3, 1], elL: [0.33, 0.95, 0.4], elR: [-0.3, 0.9, 0.25] }), K + 0.34, z + 0.03, YON);
  const ayakta = tasi(uyarla(DURUS), CIKIS.x, CIKIS.z, YON);
  // kapıyı kapatma: araca döner, sağ eliyle iter
  const kapat = tasi(poz({ elR: [-0.2, 1.12, 0.5], dirsekR: [-1, -0.6, 0], bas: [0.1, 0, 0], govde: [0.1, 0.1, 0] }, uyarla(DURUS)), CIKIS.x + 0.02, CIKIS.z - 0.05, -YON);
  const kemerDuzelt = tasi(poz({ elL: [0.18, 1.03, 0.13], elR: [-0.18, 1.03, 0.13], dirsekL: [1, 0.3, -0.2], dirsekR: [-1, 0.3, -0.2], bas: [0.25, 0, 0] }, uyarla(DURUS)), CIKIS.x, CIKIS.z, 0);
  const son = tasi(uyarla(DURUS), CIKIS.x, CIKIS.z, 0);
  return kare([[0, oturur], [0.18, egil], [0.4, kemer], [0.68, kol], [0.9, kol], [1.3, birAyak], [1.6, iki], [1.92, kalkar], [2.18, ayakta], [2.42, kapat], [2.6, kemerDuzelt], [2.8, son]], t);
}
/** Kapı açıklığı (0..1) inme zamanına göre; binme için zaman ters verilir. */
export const kapiAcik = (t: number) => yumusak((t - 0.62) / 0.4) - yumusak((t - 2.2) / 0.3);
export const inmeSag = (t: number) => ayna(inme(t));
