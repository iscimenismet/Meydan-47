// 15 adımlık tam senaryo (tarayıcıda, dokunmatik düğmelerle). Önce: npm run build. CIKTI=klasör görüntüler için.
import { chromium } from 'playwright';
const SP = process.env.CIKTI || 'dist';
const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const ctx = await b.newContext({ viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true });
const s = await ctx.newPage();
const hatalar = [];
s.on('pageerror', (e) => hatalar.push(e.message + '\n' + e.stack)); s.on('console', (m) => m.type() === 'error' && hatalar.push(m.text()));
const sonuc = (ad, ok, ek = '') => console.log(ok ? 'GEÇTİ' : 'KALDI', ad, ek);
await s.goto('file://' + new URL('../dist/yunus01.html', import.meta.url).pathname);
await s.waitForFunction(() => window.__oyun, null, { timeout: 90000 });
const bekle = (f, a, ms = 90000) => s.waitForFunction(f, a, { timeout: ms, polling: 100 }).then(() => true, () => false);
const kare = (ad) => s.screenshot({ path: `${SP}/${ad}.png` });
const cdp = await ctx.newCDPSession(s);
const orta = async (sel) => { const r = await s.locator(sel).boundingBox(); return { x: r.x + r.width / 2, y: r.y + r.height / 2, id: 1 }; };
const basTut = async (sel) => cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [await orta(sel)] });
const birak = () => cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
const dokun = (sel) => s.locator(sel).tap({ timeout: 30000 });
const oyun = (f, a) => s.evaluate(f, a);

await s.getByText('Vardiyaya başla').tap(); await s.waitForTimeout(500);
await oyun(() => { const o = window.__oyun; o.basla(false, 2); o.sim.cagriBekle = 0; });
await dokun('#kabul');
// 1 devriye
await basTut('#gaz'); const surdu = await bekle(() => window.__oyun.sim.motor.v > 6); await kare('01-devriye'); await birak();
sonuc('1 motorla devriye', surdu);
// 2 olayı gör (olay yerinin yakınına getirilir: tüm yolu sürmek sürüş botunun işi)
const yaklas = (geri) => oyun((geri) => { const { sim } = window.__oyun, g = sim.gorev, h = g.hedef; Object.assign(sim.motor, { x: h.x - Math.sin(h.a) * geri, z: h.z - Math.cos(h.a) * geri, a: h.a, v: 0 }); }, geri);
await yaklas(9); await s.getByRole('button', { name: 'Kontrol et' }).tap(); await bekle(() => window.__oyun.sim.gorev?.dogrulandi);
await yaklas(12); await s.getByRole('button', { name: /Dur/ }).tap();
for (let i = 0; i < 200 && !(await oyun(() => !!window.__oyun.sim.kacak)); i++) { await yaklas(13); await s.waitForTimeout(400); }
sonuc('2 olay görüldü, şüpheli yaya', await oyun(() => !!window.__oyun.sim.kacak));
// şüpheliyi sahnede tutmak için (testte) konuşur durumda beklet
await oyun(() => { window.__tut = true; setInterval(() => { const { sim } = window.__oyun, k = sim.kacak; if (!window.__tut || !k || k.durum === 'teslim') return; k.durum = 'konus'; k.durumT = 0; const m = sim.yayaModu ? sim.yaya : sim.motor; if (Math.hypot(k.x - m.x, k.z - m.z) > 10 && sim.gorev) { k.x = m.x + Math.sin(m.a) * 8; k.z = m.z + Math.cos(m.a) * 8; } }, 100); });
const beklet = async () => {};
// 3-4 fren ve ayak
await basTut('#gaz'); await bekle(() => window.__oyun.sim.motor.v > 5); await birak(); await basTut('#fren'); await bekle(() => Math.abs(window.__oyun.sim.motor.v) < 0.3); await birak();
await s.waitForTimeout(1200); await kare('04-ayak-yerde');
sonuc('3-4 fren yapıp durdu, ayak yerde', await oyun(() => window.__oyun.polisler.surucu.kok.visible && Math.abs(window.__oyun.sim.motor.v) < 0.35));
// 5 sehpa ve iniş; kare kare sıçrama ölçümü
await oyun(() => {
  const o = window.__oyun, k = o.polisler.surucu.kok; window.__iz = { enBuyuk: 0, onceki: null, t: 0 };
  const olc = () => { const kalca = k.getObjectByName('kalca'), p = kalca.position.clone(); k.updateMatrixWorld(true); kalca.getWorldPosition(p); const z = o.sim.t, w = window.__iz; if (w.onceki && z > w.t) { const d = p.distanceTo(w.onceki) / Math.max(1, (z - w.t) * 60); const g = o.sim.gecis; if (d > w.enBuyuk) { w.enBuyuk = d; w.nerede = JSON.stringify({ gec: g && [g.tur, +g.t.toFixed(2)], yaya: o.sim.yayaModu, dt: +(z - w.t).toFixed(3), fark: [p.x - w.onceki.x, p.y - w.onceki.y, p.z - w.onceki.z].map((v) => +v.toFixed(2)) }); } } w.onceki = p; w.t = z; requestAnimationFrame(olc); }; olc();
});
await dokun('#inbin');
for (const [t, ad] of [[0.6, '05-sehpa'], [1.3, '05-bacak'], [2.1, '05-inis']]) { await bekle((t) => !window.__oyun.sim.gecis || window.__oyun.sim.gecis.t >= t, t); await kare(ad); }
const indi = await bekle(() => window.__oyun.sim.yayaModu && !window.__oyun.sim.gecis); await s.waitForTimeout(800); await kare('05-yaya'); await beklet();
sonuc('5 sehpa açılıp motordan inildi', indi);
// 6-8 telsiz, destek, geri takma
await dokun('#destek'); await kare('06-destek-menu'); await s.getByRole('button', { name: 'Ekip otosu çağır' }).tap();
const eldeMi = await bekle(() => window.__oyun.polisler.surucu.telsizElde); await bekle(() => window.__oyun.polisler.surucu.tel?.asama === 'konus'); await s.waitForTimeout(400); await beklet(); await kare('07-telsiz');
sonuc('6 telsiz kemerden alındı', eldeMi);
const geldiCevap = await bekle(() => window.__oyun.sim.destek.liste.length > 0);
const d0 = await oyun(() => { const { sim } = window.__oyun, e = sim.destek.liste[0]; return e && { uzak: Math.round(Math.hypot(e.arac.x - sim.yaya.x, e.arac.z - sim.yaya.z)), eta: e.eta }; });
sonuc('7 destek çağrıldı, uzaktan yola çıktı', geldiCevap && d0.uzak > 60, JSON.stringify(d0));
const takti = await bekle(() => !window.__oyun.polisler.surucu.tel && !window.__oyun.polisler.surucu.telsizElde);
const sayi = await oyun(() => { let n = 0; window.__oyun.polisler.surucu.kok.traverse((o) => o.name === 'telsiz' && n++); return n; });
sonuc('8 telsiz kemere döndü, tek kopya', takti && sayi === 1, `adet=${sayi}`);
// 9 hareket eden kişinin peşinden koş
await oyun(() => { const { sim } = window.__oyun, k = sim.kacak; // kaçışa 12 m önde başlasın
  for (let i = 0; i < 16; i++) { const a = sim.yaya.a + i * 0.39, x = sim.yaya.x + Math.sin(a) * 12, z = sim.yaya.z + Math.cos(a) * 12; if (sim.yol.gorur(sim.yaya.x, sim.yaya.z, x, z)) { k.x = x; k.z = z; break; } } });
await oyun(() => { window.__tut = false; const k = window.__oyun.sim.kacak; k.durum = 'kac'; k.durumT = 0; k.kisilik = 'panik'; });
await oyun(() => { window.__hiz = 0; const olc = () => { window.__hiz = Math.max(window.__hiz, window.__oyun.sim.yaya.v); requestAnimationFrame(olc); }; olc(); });
await basTut('#eylem'); const kostu = await bekle(() => window.__oyun.sim.yaya.v > 3.5); await s.waitForTimeout(700); await kare('09-kosu'); await birak();
sonuc('9 NPC peşinden koştu', kostu, await oyun(() => `en yüksek hız ${window.__hiz.toFixed(1)} · ${document.querySelector('#katman h2')?.textContent || ''}`));
await oyun(() => (window.__tut = true));
// 10 vatandaş tepkisi
await dokun('#siren'); await oyun(() => { const { sim } = window.__oyun; sim.yayalar.liste.slice(0, 8).forEach((y, i) => { y.x = sim.yaya.x + 4 + i; y.z = sim.yaya.z + 3; }); });
const tepki = await bekle(() => window.__oyun.sim.yayalar.liste.filter((y) => y.tepki && y.tepki !== 'aldirma').length >= 2);
sonuc('10 vatandaşlar farklı tepki verdi', tepki, await oyun(() => [...new Set(window.__oyun.sim.yayalar.liste.map((y) => y.tepki).filter(Boolean))].join(',')));
// 11 destek gelir
await beklet();
let vardi = false;
for (let i = 0; i < 700 && !vardi; i++) { await beklet(); await s.waitForTimeout(400); vardi = await oyun(() => window.__oyun.sim.destek.liste.some((e) => e.durum === 'olayda')); }
await s.waitForTimeout(1500);
await oyun(() => { const { sim } = window.__oyun, p = sim.destek.liste[0]?.kisiler[0]; if (p) sim.yaya.a = Math.atan2(p.x - sim.yaya.x, p.z - sim.yaya.z); });
await kare('11a-kapi');
const indiler = await bekle(() => window.__oyun.sim.destek.liste[0]?.kisiler.every((k) => k.asama === 'ayakta'));
await s.waitForTimeout(700); await kare('11-destek');
sonuc('11 destek geldi, iki polis kapıdan indi', vardi && indiler);
// 12 etkileşimi tamamla
const yanina = () => oyun(() => { const { sim } = window.__oyun, k = sim.kacak; if (k) { Object.assign(sim.yaya, { x: k.x - Math.sin(k.a) * 1.2, z: k.z - Math.cos(k.a) * 1.2, a: k.a, vx: 0, vz: 0 }); if (window.__iz) window.__iz.onceki = null; } });
await yanina(); await oyun(() => { window.__tut = false; window.__oyun.sim.teslimOl(); }); await s.waitForTimeout(900); await kare('12-teslim');
await basTut('#eylem');
for (let i = 0; i < 100 && (await oyun(() => !!window.__oyun.sim.gorev)); i++) { await yanina(); await s.waitForTimeout(250); }
await birak(); await s.waitForTimeout(500);
const baslik = await s.locator('#katman h2').first().textContent().catch(() => '');
sonuc('12 etkileşim tamamlandı', /tamamlandı/.test(baslik || ''), baslik);
await s.getByText('Devriyeye dön').tap();
// gözaltı: GBT ve ekip otosuna bindirme
await oyun(() => { const { sim } = window.__oyun, k = sim.asayis.kisi; if (k) Object.assign(sim.yaya, { x: k.x - Math.sin(k.a) * 0 + 1.3, z: k.z + 1.3, vx: 0, vz: 0 }); window.__iz.onceki = null; });
await s.waitForTimeout(900); await kare('12b-gozalti');
sonuc('gözaltı paneli açık', await s.locator('#islem [data-id="bindir"]').isVisible());
await dokun('#islem [data-id="gbt"]'); await s.waitForTimeout(1500); sonuc('GBT ekranı açıldı', await s.locator('#gbt-ekran .durum').isVisible()); await kare('12b-gbt'); await dokun('#gbt-kapat'); await s.waitForTimeout(600);
await dokun('#islem [data-id="bindir"]');
const bindirildi = await bekle(() => window.__oyun.sim.asayis.sahislar.some((k) => k.durum === 'biniyor' || k.durum === 'arabada'), undefined, 90000);
await s.waitForTimeout(500); await kare('12c-bindirme');
const icerde = await bekle(() => window.__oyun.sim.asayis.sahislar.some((k) => k.durum === 'arabada'), undefined, 400000);
sonuc('gözaltındaki ekip otosuna bindirildi', bindirildi && icerde);
const ayrildi = await bekle(() => window.__oyun.sim.destek.liste.every((e) => e.durum === 'ayriliyor'), undefined, 400000);
await kare('12d-ayrilis');
sonuc('polisler bindi, ekip otosu ayrıldı', ayrildi);
// 13 motora yürü (sanal çubukla)
await oyun(() => { const { sim } = window.__oyun, m = sim.motor; Object.assign(sim.yaya, { x: m.x + Math.cos(m.a) * 1.6 - Math.sin(m.a) * 1.8, z: m.z - Math.sin(m.a) * 1.6 - Math.cos(m.a) * 1.8, a: m.a, vx: 0, vz: 0 }); window.__iz.onceki = null; });
await s.waitForTimeout(500);
const kol = await orta('#kol'), x0 = await oyun(() => window.__oyun.sim.yaya.z + window.__oyun.sim.yaya.x);
await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [kol] });
await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x: kol.x, y: kol.y - 30, id: 1 }] });
const yurudu = await bekle((x0) => Math.abs(window.__oyun.sim.yaya.z + window.__oyun.sim.yaya.x - x0) > 0.5, x0);
await kare('13-yuruyus'); await birak();
sonuc('13 motora doğru yürüdü', yurudu);
await oyun(() => { const { sim } = window.__oyun, m = sim.motor; Object.assign(sim.yaya, { x: m.x + Math.cos(m.a) * 1.6 - Math.sin(m.a) * 0.8, z: m.z - Math.sin(m.a) * 1.6 - Math.cos(m.a) * 0.8, vx: 0, vz: 0 }); window.__iz.onceki = null; });
// 14 bin
await s.waitForTimeout(400); await dokun('#inbin');
for (const [t, ad] of [[1.0, '14-biniyor'], [1.9, '14-oturuyor']]) { await bekle((t) => !window.__oyun.sim.gecis || (window.__oyun.sim.gecis.tur === 'bin' && window.__oyun.sim.gecis.t >= t), t); await kare(ad); }
const bindi = await bekle(() => !window.__oyun.sim.yayaModu && !window.__oyun.sim.gecis);
sonuc('14 motora binildi', bindi);
// 15 devriyeye devam
await basTut('#gaz'); const gitti = await bekle(() => window.__oyun.sim.motor.v > 6); await kare('15-devam'); await birak();
sonuc('15 motor çalıştı, devriye sürüyor', gitti);
const sicrama = await oyun(() => window.__iz.enBuyuk);
sonuc('ışınlanma yok (kalça, kare başına en büyük yer değiştirme < 0.25 m)', sicrama < 0.25, sicrama.toFixed(3) + ' ' + (await oyun(() => window.__iz.nerede)));
sonuc('konsol hatası yok', !hatalar.length, hatalar.slice(0, 3).join(' | '));
await b.close();
