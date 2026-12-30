// Haritayı 10 dakikalık benzetim süresince dolaşır; GPU nesnesi ve bellek birikimine bakar.
import { chromium } from 'playwright';
const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--enable-precise-memory-info'] });
const s = await b.newPage({ viewport: { width: 844, height: 390 } });
await s.goto('file://' + new URL('../dist/yunus01.html', import.meta.url).pathname);
await s.waitForFunction(() => window.__oyun, null, { timeout: 90000 });
await s.getByText('Serbest devriye').click();
for (let i = 0; i < 40; i++) {
  const r = await s.evaluate((i) => {
    const o = window.__oyun, { sim } = o, k = sim.yol.kenar[(i * 211) % sim.yol.kenar.length];
    Object.assign(sim.motor, { x: k.pts[0][0], z: k.pts[0][1] }); sim.cagriBekle = 1e9;
    for (let j = 0; j < 450; j++) sim.adim(1 / 30, { gaz: 0, fren: 0, yon: 0, sert: false });
    const m = o.cizer.info;
    return { arac: sim.trafik.araclar.length, yaya: sim.yayalar.liste.length, geo: m.memory.geometries, ucgen: m.render.triangles, cizim: m.render.calls, MB: performance.memory.usedJSHeapSize / 1e6 | 0 };
  }, i);
  await s.waitForTimeout(700);
  if (i % 8 === 0 || i === 39) console.log(i, JSON.stringify(r));
}
await b.close();
