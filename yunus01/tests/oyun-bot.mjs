// Tarayıcıda dokunarak oynar (iPhone boyutu). Önce: npm run build
import { chromium } from 'playwright';
const SP = process.env.CIKTI || 'dist';
const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const ctx = await b.newContext({ viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true });
const s = await ctx.newPage();
const hatalar = [];
s.on('pageerror', (e) => hatalar.push(e.message)); s.on('console', (m) => m.type() === 'error' && hatalar.push(m.text()));
const sonuc = (ad, ok, ek = '') => console.log(ok ? 'GEÇTİ' : 'KALDI', ad, ek);
const ac = async () => { await s.goto('file://' + new URL('../dist/yunus01.html', import.meta.url).pathname); await s.waitForFunction(() => window.__oyun, null, { timeout: 90000 }); };
await ac();
await s.getByText('Vardiyaya başla').tap(); await s.waitForTimeout(800);
// üç parmak: gaz + direksiyon + siren
const cdp = await ctx.newCDPSession(s);
const orta = async (sel) => { const r = await s.locator(sel).boundingBox(); return { x: r.x + r.width / 2, y: r.y + r.height / 2 }; };
const gaz = await orta('#gaz'), kol = await orta('#kol'), sir = await orta('#siren');
const p = (id, q) => ({ x: q.x, y: q.y, id });
await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [p(1, gaz)] });
await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [p(1, gaz), p(2, kol)] });
await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [p(1, gaz), p(2, { x: kol.x + 14, y: kol.y })] });
await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [p(1, gaz), p(2, { x: kol.x + 14, y: kol.y }), p(3, sir)] });
await s.waitForTimeout(1500);
const u = await s.evaluate(() => { const m = window.__oyun.sim.motor; return { v: m.v, dire: m.dire, siren: window.__oyun.sim.siren }; });
sonuc('üç parmak: gaz + dönüş + siren', u.v > 1 && u.dire > 0.05 && u.siren, JSON.stringify(u));
await cdp.send('Input.dispatchTouchEvent', { type: 'touchCancel', touchPoints: [] });
await s.waitForTimeout(1200);
const v1 = await s.evaluate(() => window.__oyun.sim.motor.v); await s.waitForTimeout(1500);
const u2 = await s.evaluate(() => ({ v: window.__oyun.sim.motor.v, dire: window.__oyun.sim.motor.dire }));
sonuc('dokunuş iptalinde gaz/direksiyon takılmıyor', u2.v <= v1 && Math.abs(u2.dire) < 0.05, `${v1.toFixed(1)} → ${u2.v.toFixed(1)}`);

// yaya görevi: ihbar, kontrol, dur, in, yakala
const bekle = (f, ms = 60000) => s.waitForFunction(f, null, { timeout: ms, polling: 100 });
await s.evaluate(() => { const o = window.__oyun; o.basla(false, 2); o.sim.cagriBekle = 0; });
await s.locator('#kabul').tap({ timeout: 30000 });
const yaklas = (geri) => s.evaluate((geri) => { const { sim } = window.__oyun, g = sim.gorev, h = g.hedef; Object.assign(sim.motor, { x: h.x - Math.sin(h.a) * geri, z: h.z - Math.cos(h.a) * geri, a: h.a, v: 0 }); }, geri);
await yaklas(9);
await s.getByRole('button', { name: 'Kontrol et' }).tap();
await bekle(() => window.__oyun.sim.gorev?.dogrulandi);
await yaklas(12);
await s.getByRole('button', { name: /Dur/ }).tap();
sonuc('kontrol ve “Dur” anonsu düğmeden', await s.evaluate(() => window.__oyun.sim.gorev.durum !== 'ara'));
for (let i = 0; i < 200 && !(await s.evaluate(() => !!window.__oyun.sim.kacak)); i++) { await yaklas(13); await s.waitForTimeout(500); }
sonuc('şüpheli inip yaya kaçtı', await s.evaluate(() => !!window.__oyun.sim.kacak));
await s.evaluate(() => (window.__oyun.sim.motor.v = 0));
await s.waitForTimeout(500);
await s.getByRole('button', { name: 'Motordan in' }).tap(); await bekle(() => window.__oyun.sim.yayaModu && !window.__oyun.sim.gecis);
await s.screenshot({ path: `${SP}/yaya.png` });
const yanina = () => s.evaluate(() => { const { sim } = window.__oyun, k = sim.kacak; if (k) Object.assign(sim.yaya, { x: k.x - Math.sin(k.a) * 1.2, z: k.z - Math.cos(k.a) * 1.2, a: k.a }); });
await yanina(); await s.waitForTimeout(400);
const eb = await orta('#eylem');
await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [p(1, eb)] });
for (let i = 0; i < 80 && (await s.evaluate(() => !!window.__oyun.sim.gorev)); i++) { await yanina(); await s.waitForTimeout(250); }
await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
await s.waitForTimeout(500);
const baslik = await s.locator('#katman h2').first().textContent().catch(() => '');
sonuc('basılı tutarak yakalama ve sonuç ekranı', /tamamlandı/.test(baslik || ''), baslik);
await s.screenshot({ path: `${SP}/sonuc.png` });
await s.getByText('Devriyeye dön').tap();
await s.evaluate(() => { const { sim } = window.__oyun; Object.assign(sim.yaya, { x: sim.motor.x + 1, z: sim.motor.z }); });
await s.waitForTimeout(600);
await s.getByRole('button', { name: 'Motora bin' }).tap(); await bekle(() => !window.__oyun.sim.yayaModu && !window.__oyun.sim.gecis);
sonuc('motora dönüp binme', await s.evaluate(() => !window.__oyun.sim.yayaModu));

// gece görevi görüntüsü
await s.evaluate(() => { const o = window.__oyun; o.basla(false, 4); o.sim.cagriBekle = 0; });
await s.locator('#kabul').tap({ timeout: 30000 });
await yaklas(8); await s.waitForTimeout(2500);
await s.screenshot({ path: `${SP}/gece.png` });
const olc = await s.evaluate(() => { const i = window.__oyun.cizer.info; return { cizim: i.render.calls, ucgen: i.render.triangles, geo: i.memory.geometries, doku: i.memory.textures }; });
console.log('ölçüm', JSON.stringify(olc));

// sekme arka plana
await s.evaluate(() => { Object.defineProperty(document, 'hidden', { value: true, configurable: true }); document.dispatchEvent(new Event('visibilitychange')); });
const t1 = await s.evaluate(() => window.__oyun.sim.t); await s.waitForTimeout(1000);
sonuc('sekme arka planda oyun duruyor', (await s.evaluate(() => window.__oyun.sim.t)) === t1 && (await s.evaluate(() => window.__oyun.mod)) === 'durak');

await ac();
const not = await s.locator('#katman').textContent();
sonuc('kayıt sayfa yenilenince korunuyor', /güvenli yakalama: 1/.test(not));
sonuc('konsol hatası yok', !hatalar.length, hatalar.slice(0, 4).join(' | '));
await b.close();
