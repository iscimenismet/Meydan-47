// Yakın plan görüntüler (gözle denetim için). CIKTI=klasör node tests/yakin.mjs
import { chromium } from 'playwright';
const SP = process.env.CIKTI || 'dist';
const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const s = await b.newPage({ viewport: { width: 500, height: 500 } });
const hata = []; s.on('pageerror', (e) => hata.push(e.message));
await s.goto('file://' + new URL('../dist/yunus01.html', import.meta.url).pathname);
await s.waitForFunction(() => window.__oyun, null, { timeout: 90000 });
const bekle = (f, a) => s.waitForFunction(f, a, { timeout: 120000, polling: 50 });
await s.getByText('Vardiyaya başla').click();
await s.evaluate(() => {
  const o = window.__oyun, k = o.kamera, asil = k.updateMatrixWorld.bind(k);
  // kam: [yana(+sol), yükseklik, ileri, bakılan yükseklik, merkez]
  window.__kam = null;
  k.updateMatrixWorld = (f) => { const c = window.__kam; if (c) { const [yan, y, ileri, by, ne] = c, sim = o.sim, p = ne === 'destek' && sim.destek.liste[0] ? sim.destek.liste[0].arac : sim.yayaModu ? sim.yaya : sim.motor, a = p.a, x = p.x + Math.cos(a) * yan + Math.sin(a) * ileri, z = p.z - Math.sin(a) * yan + Math.cos(a) * ileri; k.position.set(x, y, z); k.fov = 40; k.updateProjectionMatrix(); k.lookAt(p.x, by, p.z); } asil(f); };
  document.getElementById('ui').style.display = 'none';
});
const kare = async (ad, kam) => { await s.evaluate((k) => (window.__kam = k), kam); await s.waitForTimeout(700); await s.screenshot({ path: `${SP}/y-${ad}.png` }); };
await kare('motorda', [2.6, 1.5, 1.2, 0.9]);
await s.evaluate(() => window.__oyun.sim.inisBaslat());
await bekle(() => window.__oyun.sim.yayaModu && !window.__oyun.sim.gecis);
await kare('park', [2.8, 1.5, 1.8, 0.8]);
await s.evaluate(() => { const { sim } = window.__oyun, m = sim.motor; sim.yaya.x = m.x + Math.cos(m.a) * 3.5; sim.yaya.z = m.z - Math.sin(m.a) * 3.5; });
await s.waitForTimeout(600);
await kare('kemer', [-1.1, 1.15, 1.0, 1.0]);
await s.evaluate(() => window.__oyun.polisler.surucu.telsizKonus(60, 1));
await bekle(() => window.__oyun.polisler.surucu.tel?.asama === 'konus' && window.__oyun.polisler.surucu.tel.t > 0.5);
await kare('telsiz-on', [-0.5, 1.6, 1.5, 1.4]);
await kare('telsiz-yan', [-1.6, 1.55, 0.4, 1.4]);
await s.evaluate(() => window.__oyun.polisler.surucu.telsizIptal());
for (const tur of ['polis', 'yunus', 'cekici']) {
  await s.evaluate((t) => { const { sim } = window.__oyun; sim.destek.temizle(); sim.sonMesaj = ''; sim.destek.cagir(t); }, tur);
  await s.waitForTimeout(600);
  await kare('arac-' + tur, [4.5, 2.6, 5.5, 0.9, 'destek']);
}
console.log(hata.length ? hata : 'tamam');
await b.close();
