// Talimattaki altı gerçek oyun görüntüsü. CIKTI=klasör node tests/alti-goruntu.mjs
import { chromium } from 'playwright';
const SP = process.env.CIKTI || 'dist';
const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const s = await b.newPage({ viewport: { width: 844, height: 390 }, deviceScaleFactor: 2 });
const hata = []; s.on('pageerror', (e) => hata.push(e.message));
await s.addInitScript(() => localStorage.clear());
await s.goto('file://' + new URL('../dist/yunus01.html', import.meta.url).pathname);
await s.waitForFunction(() => window.__oyun, null, { timeout: 120000 });
await s.getByText('Serbest devriye').click(); await s.waitForTimeout(1000);
await s.evaluate(() => { const o = window.__oyun; o.sim.cagriBekle = 1e9; });
const cek = async (ad, ms = 2500) => { await s.waitForTimeout(ms); await s.screenshot({ path: `${SP}/${ad}.png` }); };
/** Motoru adı verilen sınıftaki bir yolun üstüne koyar. */
const atla = !!process.env.SON_IKI;
const yola = (sinif, ileri = 0.2) => s.evaluate(([sinif, ileri]) => {
  const { sim } = window.__oyun, y = sim.yol, m = sim.motor;
  const k = y.kenar.filter((k) => (sinif === 'ara' ? k.sinif === 4 : k.sinif <= 2) && k.boy > 60).sort((a, b) => Math.hypot(a.pts[0][0] + 150, a.pts[0][1] + 80) - Math.hypot(b.pts[0][0] + 150, b.pts[0][1] + 80))[sinif === 'ara' ? 2 : 0];
  const a = k.pts[0], q = k.pts[1], L = Math.hypot(q[0] - a[0], q[1] - a[1]);
  m.a = Math.atan2(q[0] - a[0], q[1] - a[1]); m.x = a[0] + ((q[0] - a[0]) / L) * k.boy * ileri - Math.cos(m.a) * k.gen / 4; m.z = a[1] + ((q[1] - a[1]) / L) * k.boy * ileri + Math.sin(m.a) * k.gen / 4; m.v = 0;
}, [sinif, ileri]);
if (!atla) {
await yola('cadde'); await s.keyboard.down('KeyW'); await cek('1-bulvar-gunduz', 2500); await s.keyboard.up('KeyW');
await yola('ara'); await s.keyboard.down('KeyW'); await s.waitForTimeout(1200); await s.keyboard.down('KeyD'); await cek('2-ara-sokak-donus', 700); await s.keyboard.up('KeyD'); await s.keyboard.up('KeyW');
await yola('cadde'); await s.keyboard.press('KeyC'); await s.keyboard.down('KeyW'); await cek('3-kask-kamerasi', 2000); await s.keyboard.up('KeyW'); await s.keyboard.press('KeyC');
// gece: gece görevi kabul edilir, siren açık
await s.evaluate(() => { const { sim } = window.__oyun; sim.iptal(); sim.secili = sim.gorevler.findIndex((g) => g.id === 'gece'); sim.cagriBekle = 0; });
await s.waitForFunction(() => window.__oyun.sim.gorev, null, { timeout: 60000 });
await s.evaluate(() => window.__oyun.sim.kabul()); await yola('cadde'); await s.keyboard.press('KeyE'); await s.keyboard.down('KeyW'); await cek('4-gece-siren', 2500); await s.keyboard.up('KeyW');
}
// destek ekibinin araçtan inişi: soygunda Özel Harekât
await s.evaluate(() => {
  const o = window.__oyun, { sim } = o; sim.sirenAc(false); sim.cakar = false; sim.iptal(); sim.bankaZorla = 'soygun'; sim.secili = sim.gorevler.findIndex((g) => g.id === 'banka'); sim.cagriBekle = 0;
});
await s.waitForFunction(() => window.__oyun.sim.gorev, null, { timeout: 60000 });
await s.evaluate(() => {
  const { sim } = window.__oyun; sim.kabul(); const y = sim.gorev.olay.yer, q = sim.yol.enYakin(y[0], y[1]);
  sim.motor.x = y[0] - Math.sin(q.aci) * 12; sim.motor.z = y[1] - Math.cos(q.aci) * 12; sim.motor.a = q.aci; sim.motor.v = 0; sim.yap(); sim.inBin(); sim.destek.cagir('ozel');
});
// yazılım çizimi yavaş olduğundan ekibin yolu benzetimde ileri sarılır
await s.evaluate(() => { const { sim } = window.__oyun, g = { gaz: 0, fren: 0, yon: 0, sert: false }; for (let i = 0; i < 9000; i++) { sim.adim(1 / 30, g); if (sim.destek.liste.some((e) => e.tur === 'ozel' && e.durum === 'olayda' && e.t > 2)) break; } });
await s.evaluate(() => {
  const o = window.__oyun, e = o.sim.destek.liste.find((e) => e.tur === 'ozel'), a = e.arac, k = o.kamera, asil = k.updateMatrixWorld.bind(k), bk = o.sim.gorev?.olay.yer ?? [a.x, a.z];
  const dx = bk[0] - a.x, dz = bk[1] - a.z;
  window.__kam = true;
  k.updateMatrixWorld = (f) => { if (window.__kam) { k.position.set(a.x - Math.sin(a.a) * 9 + Math.cos(a.a) * 7, 3.6, a.z - Math.cos(a.a) * 9 - Math.sin(a.a) * 7); k.fov = 48; k.updateProjectionMatrix(); k.lookAt(a.x, 1, a.z); } asil(f); };
});
await cek('5-destek-inisi', 1500);
await s.evaluate(() => (window.__kam = false));
// hatalı park fotoğrafı
await s.evaluate(() => { const { sim } = window.__oyun; sim.iptal(); sim.destek.temizle(); sim.inBin(); sim.yayaModu = false; sim.secili = sim.gorevler.findIndex((g) => g.id === 'park'); sim.cagriBekle = 0; });
await s.waitForFunction(() => window.__oyun.sim.gorev, null, { timeout: 60000 });
await s.evaluate(() => { const { sim } = window.__oyun; sim.kabul(); const a = sim.gorev.olay.park.arac; sim.motor.x = a.x - Math.sin(a.a) * 7.5 + Math.cos(a.a) * 1.2; sim.motor.z = a.z - Math.cos(a.a) * 7.5 - Math.sin(a.a) * 1.2; sim.motor.a = a.a; sim.motor.v = 0; });
await s.waitForTimeout(1500); await s.locator('#telefon-ac').click(); await s.locator('#t-kamera').click(); await s.waitForTimeout(500);
await s.evaluate(() => { const o = window.__oyun, p = o.sim.gorev.olay.park, a = p.arac; o.telefon.bakNokta((a.x + p.tabela[0]) / 2, (a.z + p.tabela[1]) / 2, 1.1); });
await cek('6-hatali-park-foto', 1500);
console.log('hata', hata);
await b.close();
