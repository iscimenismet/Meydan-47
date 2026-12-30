// Ekransız otopilot: görevleri benzetim üzerinde oynar.
import { readFileSync } from 'node:fs';
import { Benzetim } from '../src/benzetim.ts';
import { uzak, aciFark, sinirla } from '../src/yol.ts';
export const veri = JSON.parse(readFileSync(new URL('../data/bolge.json', import.meta.url)));
export const gorevler = JSON.parse(readFileSync(new URL('../data/gorevler.json', import.meta.url)));
export const bos = { gaz: 0, fren: 0, yon: 0, sert: false };
/** Motoru hedefin gerisine taşır (fizik yerine konumlandırma; görev mantığını sınar). */
export function oyna(id, tohum = 47, sinir = 400) {
  const b = new Benzetim(veri, gorevler, tohum), i = gorevler.findIndex((g) => g.id === id);
  const kayit = { mesaj: [], sonuc: null };
  b.mesaj = (k, m) => kayit.mesaj.push(k + ': ' + m); b.sonucOlay = (s) => (kayit.sonuc = s);
  b.cagriAc(i); b.kabul();
  const dt = 1 / 30;
  let donus = 0;
  for (let t = 0; t < sinir && !kayit.sonuc; t += dt) {
    const g = b.gorev; if (!g) break;
    const h = g.hedef, m = b.motor;
    if (g.durum === 'eskort') {
      const [x, z, a] = b.trafik.konum(h, h.s + 16); m.x = x; m.z = z; m.a = a; m.v = 0; b.sirenAc(true);
      b.adim(dt, bos);
    } else if (b.kacak) {
      if (!b.yayaModu) { m.v = 0; b.inBin(); }
      const k = b.kacak; b.yaya.x = k.x - Math.sin(k.a) * 1.4; b.yaya.z = k.z - Math.cos(k.a) * 1.4; b.yaya.a = k.a;
      b.adim(dt, { ...bos, yakala: true });
    } else {
      const geri = g.durum === 'durdu' ? 3.5 : 13;
      const s = h.s - geri;
      const [x, z, a] = s > h.cum[0] ? b.trafik.konum(h, s) : [h.x - Math.sin(h.a) * geri, h.z - Math.cos(h.a) * geri, h.a];
      m.x = x; m.z = z; m.a = a; m.v = 0;
      const e = b.eylem().tur; if (e) b.yap();
      b.adim(dt, bos);
    }
    donus += dt;
  }
  return { b, ...kayit, t: donus };
}
