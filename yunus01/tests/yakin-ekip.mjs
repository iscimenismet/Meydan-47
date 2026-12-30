// Ekip otosu, araçtaki ve inen polisler, gözaltı ve durdurulan araç için yakın çekimler. Önce: npm run build
import { chromium } from 'playwright';
const SP = process.env.CIKTI || 'dist';
const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const s = await b.newPage({ viewport: { width: 900, height: 600 } });
const hata = []; s.on('pageerror', (e) => hata.push(e.message)); s.on('console', (m) => m.type() === 'error' && hata.push(m.text()));
await s.goto('file://' + new URL('../dist/yunus01.html', import.meta.url).pathname); await s.waitForFunction(() => window.__oyun, null, { timeout: 90000 });
await s.getByText('Vardiyaya başla').click(); await s.waitForTimeout(800);
const oyun = (f, a) => s.evaluate(f, a);
/** Aracın ya da kişinin çevresinden ayrı kamerayla kare alır. */
const cek = async (ad, ne, aci, uzaklik = 5.5, yuk = 1.9) => {
  const url = await oyun(({ ne, aci, uzaklik, yuk }) => {
    const o = window.__oyun, { sim } = o, h = ne === 'oto' ? sim.destek.liste.find((e) => e.tur === 'polis').arac : ne === 'sahis' ? sim.asayis.sahislar[0] : sim.asayis.islem.arac;
    const k = new o.kamera.constructor(44, 1.5, 0.1, 500), a = h.a + aci;
    k.position.set(h.x + Math.sin(a) * uzaklik, yuk, h.z + Math.cos(a) * uzaklik); k.lookAt(h.x, 0.95, h.z);
    o.cizer.render(o.dunya.sahne, k); return o.cizer.domElement.toDataURL('image/png');
  }, { ne, aci, uzaklik, yuk });
  (await import('node:fs')).writeFileSync(`${SP}/${ad}.png`, Buffer.from(url.split(',')[1], 'base64'));
};
await oyun(() => { const { sim } = window.__oyun; sim.cagriBekle = 1e9; sim.inBin(); sim.destek.cagir('polis'); });
const hizli = (f) => oyun((f) => { const { sim } = window.__oyun, ko = new Function('sim', 'return ' + f); for (let i = 0; i < 20000 && !ko(sim); i++) { sim.cagriBekle = 1e9; sim.adim(0.05, { gaz: 0, fren: 0, yon: 0, sert: false }); } return !!ko(sim); }, f);
await hizli('sim.destek.liste[0].arac.v > 6'); await s.waitForTimeout(500);
await cek('e1-yolda', 'oto', 0.5, 5.5, 2);
await cek('e1-ic', 'oto', 0.12, 3.4, 1.7);
await hizli("sim.destek.liste[0].durum === 'olayda'");
await oyun(() => { const { sim } = window.__oyun, a = sim.destek.liste[0].arac; sim.yaya.x = a.x + Math.sin(a.a) * 6; sim.yaya.z = a.z + Math.cos(a.a) * 6; });
await hizli('sim.destek.liste[0].kisiler[0].at > 1.35'); await s.waitForTimeout(300);
await cek('e2-inis', 'oto', 1.15, 5, 1.8);
await hizli("sim.destek.liste[0].kisiler.every((k) => k.asama === 'ayakta' && k.v < 0.1)"); await s.waitForTimeout(900);
await cek('e3-ayakta', 'oto', 0.7, 7.5, 2.3);
await oyun(() => { const { sim } = window.__oyun, a = sim.destek.liste[0].arac, k = sim.asayis.yeniSahis(a.x + Math.sin(a.a) * 4, a.z + Math.cos(a.a) * 4, a.a); sim.asayis.kisi = k; sim.yaya.x = k.x + 1; sim.yaya.z = k.z + 1; sim.asayis.yap('kelepce'); });
await s.waitForTimeout(900);
await cek('e4-kelepce', 'sahis', 2.6, 3, 1.6);
await oyun(() => window.__oyun.sim.asayis.yap('bindir'));
await hizli("sim.destek.liste[0].bindirT > 1.2"); await s.waitForTimeout(300);
await cek('e5-bindirme', 'oto', -1.6, 4.6, 1.8);
await hizli("sim.asayis.sahislar[0]?.durum === 'arabada'"); await s.waitForTimeout(300);
await cek('e6-arabada', 'oto', -0.75, 4, 1.6);
// durdurulan araç, fotoğraf ve tutanak
await oyun(() => { const { sim } = window.__oyun; sim.destek.temizle(); sim.asayis.temizle(); sim.inBin(); if (sim.yayaModu) sim.yayaModu = false; const a = sim.trafik.araclar.find((a) => a.mod === 'normal' && a.en > 1 && a.v > 2); Object.assign(sim.motor, { x: a.x - Math.sin(a.a) * 9, z: a.z - Math.cos(a.a) * 9, a: a.a, v: 0 }); sim.asayis.rast = () => 0.99; sim.asayis.aracDurdur(a); });
await hizli('sim.asayis.islem.arac.v < 0.05');
await oyun(() => { const { sim } = window.__oyun, a = sim.asayis.islem.arac; sim.yayaModu = true; sim.yaya.x = a.x + Math.cos(a.a) * 1.8; sim.yaya.z = a.z - Math.sin(a.a) * 1.8; sim.yaya.a = a.a - Math.PI / 2; });
await s.waitForTimeout(900);
await s.screenshot({ path: `${SP}/a1-durdurma.png` });
await s.locator('#islem [data-id="foto"]').click(); await s.waitForTimeout(500);
await s.locator('#islem [data-id="ceza"]').click(); await s.waitForTimeout(400);
await s.screenshot({ path: `${SP}/a2-tutanak.png` });
await s.locator('#vazgec').click();
await s.setViewportSize({ width: 390, height: 844 }); await s.waitForTimeout(900);
await s.screenshot({ path: `${SP}/a3-dikey.png` });
await oyun(() => { const { sim } = window.__oyun; sim.asayis.yap('devam'); sim.yayaModu = false; });
await s.waitForTimeout(500); await s.locator('#kumanda-ac').click(); await s.waitForTimeout(500);
await s.screenshot({ path: `${SP}/a4-kumanda.png` });
console.log('konsol hatası:', hata.length ? hata.slice(0, 3) : 'yok');
await b.close();
