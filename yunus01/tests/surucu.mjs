// Gerçek fizikle süren bot: hedefin bıraktığı izi takip eder; ışınlanma yok.
import { Benzetim } from '../src/benzetim.ts';
import { uzak, aciFark, sinirla } from '../src/yol.ts';
import { veri, gorevler } from './oto.mjs';
export function surucu(id, tohum) {
  const b = new Benzetim(veri, gorevler, tohum); let s = null; b.sonucOlay = (x) => (s = x);
  b.cagriAc(gorevler.findIndex((g) => g.id === id)); b.kabul();
  const m = b.motor, dt = 1 / 60; let iz = [], t = 0, yol = null, izde = false, rt = 0, geri = 0, dur = 0;
  for (; t < 420 && !s && b.gorev; t += dt) {
    const g = b.gorev, h = g.hedef, gir = { gaz: 0, fren: 0, yon: 0, sert: false };
    const d = uzak(m.x, m.z, h.x, h.z);
    if (!iz.length || uzak(h.x, h.z, iz.at(-1)[0], iz.at(-1)[1]) > 3) iz.push([h.x, h.z]);
    // saf takip: yoğunlaştırılmış yol üzerinde ileriye bak
    const sik = (p) => p.flatMap((q, i) => { if (!i) return [q]; const o = p[i - 1], n = Math.ceil(uzak(o[0], o[1], q[0], q[1]) / 2) || 1; return Array.from({ length: n }, (_, j) => [o[0] + (q[0] - o[0]) * (j + 1) / n, o[1] + (q[1] - o[1]) * (j + 1) / n]); });
    const yakin = d < 55 && g.gorunur;
    if ((rt -= dt) <= 0 || !yol || !yol.length || yakin !== izde) {
      rt = yakin ? 0.3 : 4; izde = yakin;
      if (yakin) yol = sik([[m.x, m.z], ...iz.slice(-Math.ceil(d / 3))]);
      else { const q = b.yol.enYakin(m.x, m.z), l = q.e.i * 2 + (!q.e.tek && Math.cos(q.aci - m.a) < 0 ? 1 : 0); const r = b.yol.rota(l, b.yol.enYakinDugum(h.x, h.z)); yol = r ? sik(r.flatMap((i) => b.yol.seritHatti(i, b.yol.seritSayisi(i) - 1))) : [[h.x, h.z]]; iz = [[h.x, h.z]]; }
    }
    let en = 0; for (let i = 1; i < Math.min(yol.length, 40); i++) if (uzak(yol[i][0], yol[i][1], m.x, m.z) < uzak(yol[en][0], yol[en][1], m.x, m.z)) en = i;
    if (en) yol = yol.slice(en);
    let j = 0, top = 0; while (j < yol.length - 1 && top < 4 + m.v * 0.55) { top += uzak(yol[j][0], yol[j][1], yol[j + 1][0], yol[j + 1][1]); j++; }
    const [hx, hz] = yol[j];
    let k2 = j, t2 = 0; while (k2 < yol.length - 1 && t2 < 8 + m.v * 1.2) { t2 += uzak(yol[k2][0], yol[k2][1], yol[k2 + 1][0], yol[k2 + 1][1]); k2++; }
    const viraj = k2 > j ? Math.abs(aciFark(Math.atan2(yol[k2][0] - yol[j][0], yol[k2][1] - yol[j][1]), m.a)) : 0;
    const fark = aciFark(Math.atan2(hx - m.x, hz - m.z), m.a);
    gir.yon = sinirla(-fark * 2.2, -1, 1);
    let hedefV = g.durum === 'durdu' ? (d < 5 ? 0 : Math.min(8, d / 2)) : sinirla((d - 13) * 0.8 + h.v, 0, 20);
    if (g.durum === 'ara' && d < 16) hedefV = h.v;
    if (Math.abs(fark) > 0.35 || viraj > 0.6) hedefV = Math.min(hedefV, 6);
    // öndeki engel
    for (const a of b.trafik.araclar) { const dx = a.x - m.x, dz = a.z - m.z, i = dx * Math.sin(m.a) + dz * Math.cos(m.a), y = -dx * Math.cos(m.a) + dz * Math.sin(m.a); if (i > 0 && i < 5 + m.v && Math.abs(y) < a.en / 2 + 0.6) { gir.yon = sinirla(gir.yon + (y > 0 ? -0.7 : 0.7), -1, 1); hedefV = Math.min(hedefV, Math.max(2, a.v + (i - a.boy / 2 - 3) * 0.7)); } }
    if (m.v < hedefV - 0.5) gir.gaz = 1; else if (m.v > hedefV + 1) gir.fren = 1;
    if (Math.abs(m.v) < 0.4 && hedefV > 2) dur += dt; else dur = 0;
    if (dur > 2.5) { geri = 1.4; dur = 0; }
    if (geri > 0) { geri -= dt; gir.gaz = 0; gir.fren = 1; gir.yon = -gir.yon; }
    if (b.kacak) { // yaya: in, izle, yakala
      if (!b.yayaModu) { if (Math.abs(m.v) > 0.4) b.adim(dt, { gaz: 0, fren: 1, yon: 0, sert: true }); else b.inBin(); if (!b.yayaModu) continue; }
      const k = b.kacak, y = b.yaya; b.adim(dt, { ...gir, ix: 0, iz: 1, kam: Math.atan2(k.x - y.x, k.z - y.z), kos: true, yakala: true }); continue;
    }
    if (!b.siren) b.sirenAc(true);
    const e = b.eylem().tur; if (e) b.yap();
    b.adim(dt, gir);
  }
  return { s, t, b };
}
if (process.argv[1].endsWith('surucu.mjs')) for (const id of ['sarikask', 'stop', 'yaya', 'gece']) { const o = []; for (const tohum of [1, 2, 3, 4, 5, 6]) { const r = surucu(id, tohum); o.push(r.s ? (r.s.basari ? `✔${r.s.puan.toplam}/${r.t | 0}s` : `✖${r.s.neden.slice(0, 14)}`) : `…${r.b.gorev?.durum} ${r.b.gorev?.gosterge.toFixed(1)} d=${uzak(r.b.motor.x, r.b.motor.z, r.b.gorev.hedef.x, r.b.gorev.hedef.z) | 0}`); } console.log(id.padEnd(9), o.join('  ')); }
