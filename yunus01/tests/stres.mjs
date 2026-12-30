// Rastgele oyuncu: her şeye her an basar. Hata, NaN, duvardan geçme ve takılı kalan ekip arar.
import { Benzetim, tohumlu } from '../src/benzetim.ts';
import { uzak } from '../src/yol.ts';
import { veri, gorevler } from './oto.mjs';
const N = +(process.argv[2] || 40), say = { hata: 0, nan: 0, duvar: 0, takili: 0, adim: 0, islem: 0 }, ornek = [];
const not = (t, m) => { say[t]++; if (ornek.length < 12) ornek.push(t + ': ' + m); };
for (let tohum = 1; tohum <= N; tohum++) {
  const s = new Benzetim(veri, gorevler, tohum), r = tohumlu(tohum * 77); const onceki = new Map(), ekipSure = new Map();
  let girdi = { gaz: 0, fren: 0, yon: 0, sert: false };
  try {
    for (let i = 0; i < 20 * 420; i++) {
      if (i % 30 === 0) {
        girdi = { gaz: r() < 0.6 ? 1 : 0, fren: r() < 0.2 ? 1 : 0, yon: r() * 2 - 1, sert: false, ix: r() * 2 - 1, iz: r(), kos: r() < 0.5, yakala: r() < 0.6, zipla: r() < 0.1, kam: r() * 6 };
        const x = r();
        const l = s.asayis.secenekler().liste;
        if (l.length && x < 0.55) { s.asayis.yap(l[Math.floor(r() * l.length)].id); say.islem++; }
        else if (x < 0.62) s.destek.cagir(['polis', 'trafik', 'yunus', 'ambulans', 'cekici'][Math.floor(r() * 5)]);
        else if (x < 0.7) { if (s.yayaModu && r() < 0.7) { s.yaya.x = s.motor.x + 1; s.yaya.z = s.motor.z; } s.inBin(); }
        else if (x < 0.74) s.kabul();
        else if (x < 0.76) s.asayis.fotografCek();
        else if (x < 0.78) s.asayis.cezaYaz(['kemer', 'hiz']);
        else if (x < 0.8) s.destek.iptal();
        // ara sıra ilgilendiği kişinin ya da aracın yanına gider
        else if (x < 0.95 && s.yayaModu) { const h = s.asayis.kisi || s.kacak || s.asayis.islem?.arac || s.destek.liste[0]?.kisiler[0] || s.yayalar.liste[0]; if (h) { s.yaya.x = h.x + 1.3; s.yaya.z = h.z + 1.3; } }
      }
      s.adim(0.05, girdi); say.adim++;
      const kisiler = [...(s.kacak ? [['kacak', s.kacak]] : []), ...s.asayis.sahislar.filter((k) => k.durum === 'yuruyor' || k.durum === 'gidiyor').map((k) => ['s' + k.id, k]), ...s.destek.liste.flatMap((e) => e.kisiler.map((k, j) => ['e' + e.id + j, k]).filter(([, k]) => k.asama === 'ayakta')), ...(s.yayaModu && i % 30 ? [['ben', s.yaya]] : [])];
      const gorulen = new Set();
      for (const [ad, k] of kisiler) {
        gorulen.add(ad);
        if (!Number.isFinite(k.x + k.z + k.a)) not('nan', ad + ' t' + tohum);
        const o = onceki.get(ad);
        if (o && uzak(o[0], o[1], k.x, k.z) < 1 && !s.yol.gorur(o[0], o[1], k.x, k.z)) not('duvar', `${ad} tohum ${tohum} t ${(i / 20).toFixed(0)}`);
        onceki.set(ad, [k.x, k.z]);
      }
      for (const ad of onceki.keys()) if (!gorulen.has(ad)) onceki.delete(ad);
      if (i % 100 === 0) for (const e of s.destek.liste) { const k = e.id + e.durum; if (!ekipSure.has(k)) ekipSure.set(k, i); else if ((e.durum === 'donuyor' && i - ekipSure.get(k) > 20 * 75) || (e.durum === 'yolda' && i - ekipSure.get(k) > 20 * 210)) { not('takili', `${e.tur} ${e.durum} tohum ${tohum}`); ekipSure.set(k, i); } }
    }
  } catch (e) { not('hata', `tohum ${tohum}: ${e.stack.split('\n').slice(0, 3).join(' | ')}`); }
}
console.log(JSON.stringify(say)); console.log(ornek.join('\n'));
