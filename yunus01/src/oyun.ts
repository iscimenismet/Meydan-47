// Tarayıcı katmanı: sahne, giriş, kamera, arayüz ve ana döngü.
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import './stil.css';
import veri from '../data/bolge.json';
import gorevler from '../data/gorevler.json';
import { AYAR } from './ayar.ts';
import { Benzetim } from './benzetim.ts';
import { Dunya } from './dunya.ts';
import { aracModel, polisMotoru, insan, MAT, type AracModel, type Insan } from './model.ts';
import { haritaTuvali, miniCiz, isaretCiz, type Isaretler } from './harita.ts';
import { Ses } from './ses.ts';
import { yukle, yaz } from './kayit.ts';
import { uzak, sinirla, aciFark, type Nokta } from './yol.ts';
import { yukleVarlik } from './varlik.ts';
import { zaman } from './kaplama.ts';
import { Son } from './son.ts';

const $ = <T extends HTMLElement = HTMLElement>(id: string) => document.getElementById(id) as T;
const kayit = yukle(), A = kayit.ayar;
const ui = $('ui');

function hata(m: string) { ui.innerHTML = `<div class="ortu"><div class="ic"><h2>Oyun başlatılamadı</h2><p>${m}</p></div></div>`; }
let cizer: THREE.WebGLRenderer;
try { cizer = new THREE.WebGLRenderer({ canvas: $<HTMLCanvasElement>('sahne'), antialias: true, powerPreference: 'high-performance' }); }
catch { hata('Bu cihazda ya da tarayıcıda 3B grafik (WebGL) açılamadı. Safari’yi güncelleyip sayfayı yeniden açın.'); throw new Error('webgl'); }

ui.innerHTML = `
<div id="hud">
 <div id="harita-kutu"><canvas id="mini" width="256" height="256"></canvas><div id="sokak"></div></div>
 <div id="ust-sag"><button id="korna-hizli"><b>📯</b>KORNA</button><button id="siren"><b>♪</b>SİREN</button><button id="cakar"><b>✦</b>ÇAKAR</button><button id="telsiz"><b>☰</b>TELSİZ</button></div>
 <div id="gorev" class="gizli"></div>
 <div id="cagri" class="kart gizli"></div>
 <div id="gosterge"><span id="vites">N</span><b id="hiz">0</b> km/sa<div id="devir"><i></i></div><small id="durum"></small></div>
 <div id="direksiyon"><div id="kol"><i></i></div></div>
 <div id="ikili" class="gizli"><button data-y="-1">◀</button><button data-y="1">▶</button></div>
 <div id="pedal"><button id="fren">FREN</button><button id="gaz">GAZ</button></div>
 <button id="eylem" class="gizli"></button>
 <div id="hata-ayik" class="gizli"></div>
</div>
<div id="altyazi"></div>
<div id="katman"></div>`;

$('katman').innerHTML = '<div class="ortu"><div class="ic"><h2>YUNUS 01</h2><p style="text-align:center">Adana sokakları yükleniyor…</p></div></div>';
await new Promise((c) => setTimeout(c, 30));
let varlik: Awaited<ReturnType<typeof yukleVarlik>>;
try { varlik = await yukleVarlik(); } catch (e) { hata('Grafik dosyaları açılamadı. Sayfayı yenileyin. (' + (e as Error).message + ')'); throw e; }
const sim = new Benzetim(veri, gorevler as any[], (Date.now() % 100000) + 1);
const dunya = new Dunya(sim.yol, varlik);
dunya.lambaKur(sim.yol, sim.trafik.isikKume);
const sahne = dunya.sahne;
const kamera = new THREE.PerspectiveCamera(62, 1, 0.25, 520);
const polis = polisMotoru(varlik.motor); sahne.add(polis.kok);
const son = new Son();
const ses = new Ses();
const harita = haritaTuvali(sim.yol);
dunya.akis(sim.motor.x, sim.motor.z, true);

// park etmiş araçlar tek geometride birleşir
{
  const bolum = new Map<string, THREE.BufferGeometry[]>();
  for (const a of sim.trafik.park) {
    const m = aracModel(a.tur, a.renk, a.en, a.boy, a.ozel, false, true); m.kok.position.set(a.x, 0, a.z); m.kok.rotation.y = a.a; m.kok.updateMatrixWorld(true);
    const k = Math.floor(a.x / 200) + ',' + Math.floor(a.z / 200); if (!bolum.has(k)) bolum.set(k, []);
    m.kok.traverse((o: any) => { if (o.isMesh && o.material === MAT) { const g = o.geometry.clone().applyMatrix4(o.matrixWorld); bolum.get(k)!.push(g); } });
  }
  for (const l of bolum.values()) { const g = mergeGeometries(l); if (g) { g.computeBoundingSphere(); const m = new THREE.Mesh(g, MAT); m.matrixAutoUpdate = false; sahne.add(m); } l.forEach((x) => x.dispose()); }
}

// ---------------- durum ----------------
type Mod = 'menu' | 'oyun' | 'durak' | 'harita' | 'sonuc';
let donduruldu = false, mod: Mod = 'menu', vardiyaModu = false, vardiyaSonuc: any[] = [], sonGorev = 0, gpsHedef: Nokta | null = null, gps: Nokta[] | undefined, gpsT = 0, kaskKam = false;
const giris = { gaz: 0, fren: 0, yon: 0, sert: false, kos: false, yakala: false, arka: false, ix: 0, iz: 0, kam: 0 };
const tus = new Set<string>();
let dokGaz = false, dokFren = false, dokYon = 0, ikiliYon = 0, yayaX = 0, yayaY = 0, yayaKam = 0, dokYakala = false, dokKos = false;
function girisSifirla() { tus.clear(); dokGaz = dokFren = dokYakala = dokKos = giris.arka = false; dokYon = ikiliYon = yayaX = yayaY = 0; parmak.clear(); $('gaz').classList.remove('basili'); $('fren').classList.remove('basili'); kolCiz(0, 0); }

// ---------------- telsiz ----------------
sim.mesaj = (kim, metin) => {
  const d = document.createElement('div'); d.innerHTML = `<b>📻 ${kim}:</b> ${metin}`;
  const a = $('altyazi'); a.appendChild(d); while (a.children.length > 2) a.firstChild!.remove();
  setTimeout(() => d.remove(), 3500 + metin.length * 45);
};
sim.ses = (n) => ses.cal(n);
sim.sonucOlay = (s) => {
  if (s.basari) { kayit.rekor[s.id] = Math.max(kayit.rekor[s.id] || 0, s.puan.toplam); kayit.yakalama += s.id === 'ambulans' ? 0 : 1; }
  if (vardiyaModu) vardiyaSonuc.push(s);
  yaz(kayit); sonucEkrani(s);
};

// ---------------- dokunma ----------------
const parmak = new Map<number, { ne: string; x: number; y: number }>();
function kolCiz(v: number, y: number) { const i = $('kol').firstElementChild as HTMLElement; i.style.transform = `translate(${v * 46 * A.olcek}px, ${y}px)`; }
function bas(el: HTMLElement, ac: () => void, kapat: () => void) {
  el.addEventListener('pointerdown', (e) => { e.preventDefault(); try { el.setPointerCapture(e.pointerId); } catch { /* yok */ } el.classList.add('basili'); ac(); });
  for (const ad of ['pointerup', 'pointercancel', 'lostpointercapture']) el.addEventListener(ad, () => { el.classList.remove('basili'); kapat(); });
}
bas($('gaz'), () => (dokGaz = true), () => (dokGaz = false));
bas($('fren'), () => (dokFren = true), () => (dokFren = false));
for (const b of $('ikili').querySelectorAll('button')) bas(b, () => (ikiliYon = +b.dataset.y!), () => (ikiliYon = 0));
{
  const d = $('direksiyon');
  d.addEventListener('pointerdown', (e) => { e.preventDefault(); try { d.setPointerCapture(e.pointerId); } catch { /* yok */ } parmak.set(e.pointerId, { ne: 'yon', x: e.clientX, y: e.clientY }); });
  d.addEventListener('pointermove', (e) => {
    const p = parmak.get(e.pointerId); if (!p || p.ne !== 'yon') return;
    const dx = sinirla((e.clientX - p.x) / (62 * A.olcek) * A.hassasiyet, -1, 1), dy = sinirla((e.clientY - p.y) / 55, -1, 1);
    if (sim.yayaModu) { yayaX = dx; yayaY = -dy; kolCiz(dx, dy * 30); }
    else { dokYon = Math.sign(dx) * Math.pow(Math.abs(dx), 1.35); kolCiz(dx, 0); }
  });
  for (const ad of ['pointerup', 'pointercancel', 'lostpointercapture']) d.addEventListener(ad, (e: any) => { if (!parmak.delete(e.pointerId)) return; dokYon = yayaX = yayaY = 0; kolCiz(0, 0); });
  // yaya modunda boş alanı sürükleyerek kamera
  const c = $('sahne');
  c.addEventListener('pointerdown', (e) => { if (sim.yayaModu) { c.setPointerCapture(e.pointerId); parmak.set(e.pointerId, { ne: 'kam', x: e.clientX, y: e.clientY }); } });
  c.addEventListener('pointermove', (e) => { const p = parmak.get(e.pointerId); if (p?.ne === 'kam') { yayaKam -= (e.clientX - p.x) * 0.008; p.x = e.clientX; } if (document.pointerLockElement === c) yayaKam -= e.movementX * 0.003; });
  for (const ad of ['pointerup', 'pointercancel']) c.addEventListener(ad, (e: any) => parmak.delete(e.pointerId));
  c.addEventListener('click', () => { if (sim.yayaModu && matchMedia('(pointer:fine)').matches) c.requestPointerLock?.(); });
}
bas($('eylem'), () => {
  if (eylemTuru === 'bin') { sim.inBin(); girisSifirla(); }
  else if (eylemTuru === 'in') { sim.inBin(); yayaKam = sim.motor.a; girisSifirla(); }
  else if (sim.yayaModu) dokYakala = dokKos = true; // basılı tut: koş, yetişince yakala
  else sim.yap();
}, () => { dokYakala = false; dokKos = false; });
// click yalnız ilk parmakta üretilir: gaz basılıyken de çalışsın diye pointerdown
const tik = (id: string, f: () => void) => { $(id).addEventListener('pointerdown', (e) => { e.preventDefault(); f(); }); };
tik('siren', () => sim.sirenAc());
tik('cakar', () => { sim.cakar = !sim.cakar; if (!sim.cakar) sim.siren = false; });
$('telsiz').addEventListener('click', () => duraklat());
tik('korna-hizli', () => sim.korna());
$('mini').addEventListener('click', () => tamHarita());

addEventListener('keydown', (e) => {
  if (e.repeat) return;
  tus.add(e.code); ses.ac();
  if (mod === 'oyun') {
    if (e.code === 'KeyQ') { sim.cakar = !sim.cakar; if (!sim.cakar) sim.siren = false; }
    else if (e.code === 'KeyE') sim.sirenAc();
    else if (e.code === 'KeyH') sim.korna();
    else if (e.code === 'KeyR') sim.yap();
    else if (e.code === 'KeyF') { if (sim.inBin()) { yayaKam = sim.motor.a; girisSifirla(); } }
    else if (e.code === 'KeyC') kaskKam = !kaskKam;
    else if (e.code === 'KeyM') tamHarita();
    else if (e.code === 'Escape') duraklat();
    else if (e.code === 'Enter') sim.kabul();
    else if (e.code === 'KeyX') sim.aktar();
  } else if ((mod === 'harita' && (e.code === 'KeyM' || e.code === 'Escape')) || (mod === 'durak' && e.code === 'Escape')) devam();
  if (e.code.startsWith('Arrow') || e.code === 'Space') e.preventDefault();
});
addEventListener('keyup', (e) => tus.delete(e.code));
addEventListener('blur', girisSifirla);
addEventListener('resize', boyut);
addEventListener('orientationchange', () => { girisSifirla(); setTimeout(boyut, 250); });
document.addEventListener('visibilitychange', () => { girisSifirla(); if (document.hidden) { ses.sus(); if (mod === 'oyun') duraklat(); } else if (mod !== 'durak') ses.devam(); });
addEventListener('pointerdown', () => ses.ac(), { capture: true });
for (const ad of ['gesturestart', 'dblclick', 'contextmenu']) document.addEventListener(ad, (e) => e.preventDefault());

function boyut() {
  const w = innerWidth, h = innerHeight, oran = A.kalite === 'dusuk' ? 1 : A.kalite === 'orta' ? 1.5 : 2;
  cizer.setPixelRatio(Math.min(devicePixelRatio || 1, oran)); cizer.setSize(w, h, false);
  const d = cizer.getDrawingBufferSize(new THREE.Vector2()); son.boyut(d.x, d.y, A.kalite === 'yuksek' ? 4 : 2); // telefon GPU belleği için
  kamera.aspect = w / h; kamera.updateProjectionMatrix();
}
function ayarUygula() {
  document.documentElement.style.setProperty('--o', String(A.olcek));
  document.body.classList.toggle('solak', A.solak);
  cizer.shadowMap.enabled = A.kalite !== 'dusuk';
  cizer.toneMapping = A.kalite === 'dusuk' ? THREE.ACESFilmicToneMapping : THREE.NoToneMapping;
  const g = A.kalite === 'yuksek' ? 2048 : 1536;
  if (dunya.gunes.shadow.mapSize.x !== g) { dunya.gunes.shadow.mapSize.set(g, g); dunya.gunes.shadow.map?.dispose(); dunya.gunes.shadow.map = null; }
  sahne.traverse((o: any) => { if (o.material) o.material.needsUpdate = true; });
  sim.trafikSayi = (AYAR.trafik as any)[A.kalite]; sim.yayaSayi = (AYAR.yaya as any)[A.kalite];
  sim.cagriAraligi = A.siklik;
  Object.assign(ses.duzey, { motor: A.motor, siren: A.siren, telsiz: A.telsiz, ortam: A.ortam }); ses.ayar();
  $('hata-ayik').classList.toggle('gizli', !A.ayik);
  boyut(); yaz(kayit);
}

// ---------------- ekranlar ----------------
function katman(html: string, id = '') { const k = $('katman'); k.innerHTML = html ? `<div class="ortu" id="${id}"><div class="ic">${html}</div></div>` : ''; return k; }
function dugmeler(liste: [string, () => void, string?][]) {
  const k = $('katman').querySelector('.ic')!;
  for (const [ad, f, sinif] of liste) { const b = document.createElement('button'); b.textContent = ad; if (sinif) b.className = sinif; b.onclick = f; k.appendChild(b); }
}
const ATIF = `<div class="atif">Harita: © OpenStreetMap contributors (ODbL) · <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noopener">openstreetmap.org/copyright</a></div>`;
const goster = (v: boolean) => { $('hud').classList.toggle('gizli', !v); };

function anaMenu() {
  mod = 'menu'; goster(false); sim.iptal(); sim.siren = sim.cakar = false; $('altyazi').innerHTML = '';
  if (sim.yayaModu) sim.yayaModu = false;
  katman(`<h1>YUNUS 01</h1><div>ADANA SOKAKLARI</div>`, 'menu');
  dugmeler([['Vardiyaya başla', () => basla(true), 'ana'], ['Serbest devriye', () => basla(false)], ['Görevler', gorevListesi], ['Ayarlar', () => ayarlar(anaMenu)]]);
  $('katman').querySelector('.ic')!.insertAdjacentHTML('beforeend', `<div class="atif">Toplam güvenli yakalama: ${kayit.yakalama} · Tamamlanan vardiya: ${kayit.vardiya}</div>${ATIF}`);
  if (!donduruldu) {
    $('katman').querySelector('.ic')!.insertAdjacentHTML('afterbegin', `<div id="dondur">📱 Yatay tutmak daha rahat <button id="dondur-kapat">✕</button></div>`);
    $('dondur-kapat').onclick = () => { donduruldu = true; $('dondur').remove(); };
  }
}
function basla(vardiya: boolean, gorev?: number) {
  ses.ac(); vardiyaModu = vardiya; vardiyaSonuc = []; sim.sira = 0; sim.cagriBekle = AYAR.cagriGecikmesi;
  if (gorev !== undefined) { sim.iptal(); sim.sira = gorev; sim.cagriBekle = 1.5; }
  devam();
}
function devam() { mod = 'oyun'; goster(true); katman(''); $('katman').innerHTML = ''; girisSifirla(); ses.devam(); }
function gorevListesi() {
  katman('<h2>Görevler</h2>');
  dugmeler([...sim.gorevler.map((g: any, i: number) => [`${g.ad}${kayit.rekor[g.id] ? ' — en iyi ' + kayit.rekor[g.id] : ''}`, () => { sonGorev = i; basla(false, i); }] as [string, () => void]), ['Geri', mod === 'durak' ? duraklatEkran : anaMenu]]);
}
function duraklat() { if (mod !== 'oyun') return; mod = 'durak'; girisSifirla(); ses.sus(); duraklatEkran(); }
function duraklatEkran() {
  mod = 'durak';
  katman('<h2>Telsiz menüsü</h2>');
  const l: [string, () => void, string?][] = [['Devam et', devam, 'ana'], ['Korna çal', () => { devam(); sim.korna(); }], ['“Sağa yanaşın” anonsu', () => { devam(); sim.korna(); sim.mesaj('Yunus 01', 'Sağa yanaşın, yol verin!'); sim.ses('anons'); }],
    ['Tam harita', () => { devam(); tamHarita(); }], [kaskKam ? 'Takip kamerası' : 'Kask kamerası', () => { kaskKam = !kaskKam; devam(); }]];
  if (!sim.gorev) l.push(['İhbar iste', () => { devam(); sim.cagriBekle = 0; }], ['Görev seç', gorevListesi]);
  else l.push(['Görevi yeniden dene', () => { const i = sim.gorevler.indexOf(sim.gorev!.t); sim.iptal(); basla(vardiyaModu, i); }], ['Görevi bırak', () => { sim.iptal(); devam(); }]);
  if (!sim.yayaModu && Math.abs(sim.motor.v) < 0.5) l.push(['Motordan in', () => { devam(); sim.inBin(); yayaKam = sim.motor.a; }]);
  l.push(['Güvenli konuma dön', () => { guvenliKonum(); devam(); }], ['Kontroller', kontroller], ['Ayarlar', () => ayarlar(duraklatEkran)], ['Ana menü', anaMenu]);
  dugmeler(l);
}
function guvenliKonum() {
  const m = sim.motor, y = sim.yol.enYakin(m.x, m.z)!; if (sim.yayaModu) sim.yayaModu = false;
  const s = Math.cos(y.aci - m.a) >= 0 || y.e.tek ? 0 : Math.PI, a = y.aci + s, o = y.e.gen / 4;
  m.x = y.x - Math.cos(a) * o; m.z = y.z + Math.sin(a) * o; m.a = a; m.v = 0; m.toparlan = 0;
  if (sim.gorev) sim.gorev.gosterge = 0;
}
function kontroller() {
  katman(`<h2>Kontroller</h2><p><b>Telefon:</b> Sol altta parmağını sağa-sola kaydır. Sağda GAZ ve FREN. Durunca FREN’i basılı tutarsan motor geri gider. Mavi düğme o an yapılabilecek işi gösterir.</p>
  <p><b>Bilgisayar:</b> W/S gaz-fren, A/D yön, Boşluk sert fren, Q çakar, E siren, H korna, R eylem, F in/bin, C kamera, B arkaya bak, M harita, Esc menü, Enter kabul, X aktar.</p>
  <p><b>Durdurma:</b> Aracı “Kontrol et” ile doğrula, “Dur” anonsu ver, 7–27 m arkasında görüşü koru. Yeşil çubuk dolunca teslim olur; yanında dur ve teslim al.</p>`);
  dugmeler([['Geri', duraklatEkran]]);
}
function ayarlar(geri: () => void) {
  const kaydir = (k: string, ad: string, min: number, max: number, adim: number) => `<label>${ad}<input type="range" data-k="${k}" min="${min}" max="${max}" step="${adim}" value="${(A as any)[k]}"></label>`;
  const kutu = (k: string, ad: string) => `<label>${ad}<input type="checkbox" data-k="${k}" ${(A as any)[k] ? 'checked' : ''}></label>`;
  katman(`<h2>Ayarlar</h2>
  <label>Görüntü kalitesi<select data-k="kalite">${[['dusuk', 'Düşük'], ['orta', 'Orta'], ['yuksek', 'Yüksek']].map(([v, a]) => `<option value="${v}" ${A.kalite === v ? 'selected' : ''}>${a}</option>`).join('')}</select></label>
  ${kaydir('hassasiyet', 'Direksiyon hassasiyeti', 0.5, 1.8, 0.1)}${kaydir('olcek', 'Düğme boyutu', 0.85, 1.25, 0.05)}${kutu('solak', 'Solak düzeni')}${kutu('ikili', 'İki düğmeli direksiyon')}${kutu('otoGaz', 'Otomatik gaz yardımı')}${kutu('sarsinti', 'Kamera sarsıntısı')}${kutu('bulanik', 'Hız bulanıklığı')}${kutu('otoKalite', 'Kaliteyi otomatik ayarla')}
  ${kaydir('parlaklik', 'Çakar parlaklığı', 0.2, 1, 0.1)}${kaydir('motor', 'Motor sesi', 0, 1, 0.1)}${kaydir('siren', 'Siren sesi', 0, 1, 0.1)}${kaydir('telsiz', 'Telsiz sesi', 0, 1, 0.1)}${kaydir('ortam', 'Ortam sesi', 0, 1, 0.1)}${kaydir('siklik', 'Çağrı arası (sn)', 15, 180, 15)}${kutu('ayik', 'Hata ayıklama bilgisi')}
  <p class="atif">Dokular ve gökyüzü: Poly Haven (CC0). Harita verisi ${(veri as any).bilgi.tarih.slice(0, 10)} tarihli OpenStreetMap kesitidir. Bina oturumlarının bir bölümü, işletme adları, plakalar ve araçlar kurgusaldır.</p>${ATIF}`);
  for (const e of $('katman').querySelectorAll<HTMLInputElement>('[data-k]')) e.oninput = () => { const k = e.dataset.k!; (A as any)[k] = e.type === 'checkbox' ? e.checked : e.tagName === 'SELECT' ? e.value : +e.value; ayarUygula(); };
  dugmeler([['Geri', geri, 'ana']]);
}
function sonucEkrani(s: any) {
  mod = 'sonuc'; goster(false); girisSifirla(); $('altyazi').innerHTML = ''; ses.guncelle(0, 0, false, 0, false);
  const p = s.puan, sn = (v: number) => `${Math.floor(v / 60)}:${String(Math.floor(v % 60)).padStart(2, '0')}`;
  katman(`<h2>${s.basari ? '✔ Görev tamamlandı' : '✖ Görev başarısız'}</h2><p style="text-align:center">${s.ad} — ${s.neden}</p><h2>${p.toplam} / 100</h2>
  <p>Görev ${p.hedef}/50 · Sivil güvenliği ${p.sivil}/25 · Temiz sürüş ${p.temiz}/15 · Süre ${p.sure}/10</p>
  ${p.nedenler.length ? `<ul>${p.nedenler.map((n: string) => `<li>${n}</li>`).join('')}</ul>` : '<p>Kesinti yok.</p>'}
  <p>Takip süresi ${sn(s.sure)} · Yol ${(s.yol / 1000).toFixed(2)} km · En yüksek ${Math.round(s.azami * 3.6)} km/sa · Görüş kaybı ${s.kayip} · Temas ${s.temas}</p>
  <canvas id="iz" width="420" height="240" style="width:100%;border-radius:10px"></canvas><p class="atif">Mavi: senin izin · Kırmızı: hedefi gördüğün anlar</p>`);
  izCiz(s);
  const bitti = vardiyaModu && vardiyaSonuc.length >= 3;
  const i = sim.gorevler.findIndex((g: any) => g.id === s.id);
  dugmeler([[bitti ? 'Vardiya özeti' : 'Devriyeye dön', bitti ? vardiyaOzeti : devam, 'ana'], ['Yeniden dene', () => { sim.iptal(); if (vardiyaModu) vardiyaSonuc.pop(); basla(vardiyaModu, i); }], ['Ana menü', anaMenu]]);
}
function izCiz(s: any) {
  const c = $<HTMLCanvasElement>('iz'), x = c.getContext('2d')!, hepsi: Nokta[] = [...s.iz, ...s.gozlem.flat()];
  if (!hepsi.length) return;
  const xs = hepsi.map((p) => p[0]), zs = hepsi.map((p) => p[1]), x0 = Math.min(...xs), x1 = Math.max(...xs), z0 = Math.min(...zs), z1 = Math.max(...zs);
  const k = Math.min(c.width / (harita.olcek * (x1 - x0 + 160)), c.height / (harita.olcek * (z1 - z0 + 160)), 2);
  x.translate(c.width / 2, c.height / 2); x.scale(k, k); x.translate(-harita.px((x0 + x1) / 2), -harita.pz((z0 + z1) / 2)); x.drawImage(harita.c, 0, 0);
  const son = s.iz[s.iz.length - 1] || [sim.motor.x, sim.motor.z];
  isaretCiz(x, harita, { ben: { x: son[0], z: son[1], a: sim.motor.a }, iz: s.iz, gozlem: s.gozlem }, 1 / k);
}
function vardiyaOzeti() {
  kayit.vardiya++; yaz(kayit);
  const top = vardiyaSonuc.reduce((t, s) => t + s.puan.toplam, 0);
  katman(`<h2>Vardiya özeti</h2><ul>${vardiyaSonuc.map((s) => `<li>${s.basari ? '✔' : '✖'} ${s.ad}: ${s.puan.toplam}</li>`).join('')}</ul><h2>Ortalama ${Math.round(top / vardiyaSonuc.length)}</h2>`);
  vardiyaModu = false;
  dugmeler([['Serbest devriyeye geç', devam, 'ana'], ['Ana menü', anaMenu]]);
}
function tamHarita() {
  if (mod !== 'oyun') return; mod = 'harita'; girisSifirla();
  const k = $('katman');
  k.innerHTML = `<div id="tam"><canvas></canvas><div class="ust"><span>Bir noktaya dokun: yol ağı üzerinden rota çizilir.</span><button id="yak">+</button><button id="uz">−</button><button id="kapat">Kapat ✕</button></div><div class="alt">© OpenStreetMap contributors · ODbL · openstreetmap.org/copyright</div></div>`;
  const c = k.querySelector('canvas')!, x = c.getContext('2d')!;
  let olc = 1.1, mx = harita.px(sim.motor.x), mz = harita.pz(sim.motor.z), bx = 0, bz = 0, kaydi = false, basili = false;
  const ciz = () => {
    c.width = c.clientWidth; c.height = c.clientHeight;
    x.fillStyle = '#101834'; x.fillRect(0, 0, c.width, c.height);
    x.translate(c.width / 2, c.height / 2); x.scale(olc, olc); x.translate(-mx, -mz); x.drawImage(harita.c, 0, 0);
    x.fillStyle = '#fff'; x.font = `bold ${12 / olc}px system-ui`; x.textAlign = 'center';
    for (const p of (veri as any).parklar) if (p.ad.startsWith('Atatürk')) x.fillText('Atatürk Parkı', harita.px(p.p[0]), harita.pz(p.p[1]));
    isaretCiz(x, harita, isaretler(), 1 / olc);
  };
  c.onpointerdown = (e) => { basili = true; kaydi = false; bx = e.clientX; bz = e.clientY; };
  c.onpointermove = (e) => { if (!basili) return; const dx = e.clientX - bx, dz = e.clientY - bz; if (!kaydi && Math.hypot(dx, dz) < 8) return; kaydi = true; mx -= dx / olc; mz -= dz / olc; bx = e.clientX; bz = e.clientY; ciz(); };
  c.onpointerup = (e) => {
    basili = false; if (kaydi) return;
    const r = c.getBoundingClientRect(), [wx, wz] = harita.dunya(mx + (e.clientX - r.left - r.width / 2) / olc, mz + (e.clientY - r.top - r.height / 2) / olc);
    gpsHedef = [wx, wz]; gpsHesapla(); ciz();
  };
  $('yak').onclick = () => { olc = Math.min(3, olc * 1.4); ciz(); };
  $('uz').onclick = () => { olc = Math.max(0.3, olc / 1.4); ciz(); };
  $('kapat').onclick = devam;
  ciz();
}
function gpsHesapla() {
  if (!gpsHedef) return;
  const y = sim.yol, m = sim.motor;
  if (uzak(m.x, m.z, gpsHedef[0], gpsHedef[1]) < 25) { gpsHedef = null; gps = undefined; return; }
  const q = y.enYakin(m.x, m.z)!, l = q.e.i * 2 + (!q.e.tek && Math.cos(q.aci - m.a) < 0 ? 1 : 0);
  const r = y.rota(l, y.enYakinDugum(gpsHedef[0], gpsHedef[1]));
  gps = r ? [[m.x, m.z] as Nokta, ...r.slice(1).flatMap((i) => y.noktalar(i))] : undefined;
}

// ---------------- çizim eşlemesi ----------------
const modeller = new Map<number, AracModel>();
const yayaModel = new Map<number, Insan & { faz: number }>();
const yayaKendi = insan(0, true); sahne.add(yayaKendi.kok);
const yayaEkip = insan(1, true); sahne.add(yayaEkip.kok);
const kacakModel = insan(6); sahne.add(kacakModel.kok);

const ok = new THREE.Mesh(new THREE.ConeGeometry(0.35, 0.7, 4).rotateX(Math.PI), new THREE.MeshBasicMaterial({ color: 0xff2a3a, depthTest: false })); ok.renderOrder = 9; sahne.add(ok);
let fazBen = 0, fazKacak = 0;

function esle(dt: number) {
  const t = sim.t, m = sim.motor, ben = sim.yayaModu ? sim.yaya : m, gr = sim.gorev;
  const gorulen = new Set<number>();
  for (const a of sim.trafik.araclar) {
    gorulen.add(a.id);
    const binicisiz = !!a.ozel.bos, anahtar = a.id;
    let md = modeller.get(anahtar);
    if (!md) { md = aracModel(a.tur, a.renk, a.en, a.boy, a.ozel); sahne.add(md.kok); modeller.set(anahtar, md); }
    if (md.surucu) md.surucu.visible = !binicisiz; // bırakılan scooter sahipsiz görünür
    md.kok.visible = uzak(a.x, a.z, ben.x, ben.z) < 280;
    if (!md.kok.visible) continue;
    md.kok.position.set(a.x, 0, a.z); md.kok.rotation.y = a.a;
    md.guncelle({ fren: a.fren, sinyal: a.sinyal, gece: dunya.geceMi, t: t + a.id });
  }
  for (const [id, md] of modeller) if (!gorulen.has(id)) { sahne.remove(md.kok); modeller.delete(id); }

  const yg = new Set<number>();
  for (const y of sim.yayalar.liste) {
    yg.add(y.id);
    let md = yayaModel.get(y.id);
    if (!md) { md = Object.assign(insan(y.renk), { faz: y.id }); sahne.add(md.kok); yayaModel.set(y.id, md); }
    const d = uzak(y.x, y.z, ben.x, ben.z); md.kok.visible = d < 130;
    if (!md.kok.visible) continue;
    const yuruyor = y.bekle <= 0 && !(y.gecis && !y.yolda);
    md.faz += dt * (y.kacis > 0 ? 12 : y.v * 4.5); md.kok.position.set(y.x, 0, y.z); md.kok.rotation.y = y.a; md.yuru(md.faz, yuruyor ? (y.kacis > 0 ? 3.5 : y.v) : 0);
  }
  for (const [id, md] of yayaModel) if (!yg.has(id)) { sahne.remove(md.kok); yayaModel.delete(id); }

  // oyuncu
  polis.kok.position.set(m.x, m.kaldirim && !sim.yayaModu ? 0.04 + Math.sin(t * 40) * 0.01 * Math.min(1, Math.abs(m.v)) : 0, m.z); polis.kok.rotation.y = m.a;
  const hedef = sim.kacak || (gr?.gorunur ? gr.hedef : null);
  polis.guncelle({ v: m.v, yatis: m.yatis, yunuslama: m.yunuslama, dire: m.dire, fren: giris.fren > 0 || giris.sert, cakar: sim.cakar, t, bakis: hedef ? aciFark(Math.atan2(hedef.x - m.x, hedef.z - m.z), m.a) : 0, yayaModu: sim.yayaModu, gece: dunya.geceMi, parlaklik: A.parlaklik, dt, kask: kaskKam && !sim.yayaModu && mod !== 'menu' });
  yayaKendi.kok.visible = yayaEkip.kok.visible = sim.yayaModu;
  if (sim.yayaModu) {
    const y = sim.yaya; fazBen += dt * y.v * 3.2; yayaKendi.kok.position.set(y.x, 0, y.z); yayaKendi.kok.rotation.y = y.a; yayaKendi.yuru(fazBen, y.v);
    const ex = m.x - Math.cos(m.a) * -1.0, ez = m.z + Math.sin(m.a) * -1.0;
    yayaEkip.kok.position.set(ex, 0, ez); yayaEkip.kok.rotation.y = gr?.hedef ? Math.atan2(gr.hedef.x - ex, gr.hedef.z - ez) : m.a; yayaEkip.yuru(0, 0);
  }
  const k = sim.kacak;
  kacakModel.kok.visible = !!k;
  if (k) { fazKacak += dt * Math.max(k.v, 0) * 3.2; kacakModel.kok.position.set(k.x, 0, k.z); kacakModel.kok.rotation.y = k.a; kacakModel.yuru(fazKacak, k.v); }
  // takip işareti: yalnız doğrulanmış ve görünen hedef
  const h = sim.kacak || gr?.hedef;
  ok.visible = !!(h && gr && gr.gorunur && (gr.dogrulandi || gr.durum === 'eskort'));
  if (ok.visible) { ok.position.set(h!.x, 2.9 + Math.sin(t * 4) * 0.15, h!.z); ok.scale.setScalar(Math.max(1, uzak(h!.x, h!.z, ben.x, ben.z) / 30)); }
  ok.rotation.y = t * 2;
}

// ---------------- kamera ----------------
let kamA = sim.motor.a, sarsinti = 0, kamIvme = 0, onceV = 0, kamYatis = 0;
const kamP = new THREE.Vector3(), kamB = new THREE.Vector3();
function kameraAdim(dt: number) {
  const m = sim.motor, dik = innerHeight > innerWidth, hiz = Math.abs(m.v);
  let fov = (dik ? 74 : 56) + Math.min(22, hiz * 0.68);
  if (mod === 'menu') {
    const a = m.a + Math.PI * 0.74 + Math.sin(performance.now() / 6500) * 0.35;
    fov = dik ? 58 : 44;
    kamera.position.set(m.x + Math.sin(a) * 3.7, 1.35, m.z + Math.cos(a) * 3.7); kamera.lookAt(m.x - (dik ? 0 : Math.cos(a) * 1.15), dik ? 0.5 : 0.8, m.z + (dik ? 0 : Math.sin(a) * 1.15));
  } else {
    const p = sim.yayaModu ? sim.yaya : m;
    const hedefA = sim.yayaModu ? yayaKam : m.a - m.dire * 0.16 + (giris.arka ? Math.PI : 0);
    kamA += aciFark(hedefA, kamA) * Math.min(1, dt * (giris.arka ? 20 : sim.yayaModu ? 12 : 6.5));
    // hızlanınca kamera geride kalır, frende yaklaşır
    const ivme = dt > 0 ? (m.v - onceV) / dt : 0; onceV = m.v;
    kamIvme += (sinirla(ivme * 0.075, -0.55, 0.5) - kamIvme) * Math.min(1, dt * 3.5);
    kamYatis += (m.yatis - kamYatis) * Math.min(1, dt * 6);
    const s = Math.sin(kamA), c = Math.cos(kamA);
    if (kaskKam && !sim.yayaModu) {
      const ba = m.a + (giris.arka ? Math.PI : 0), yan = Math.sin(-kamYatis) * 1.45;
      kamera.position.set(m.x - Math.sin(m.a) * 0.2 - Math.cos(m.a) * yan, 1.58 * Math.cos(kamYatis) - m.yunuslama * 0.6, m.z - Math.cos(m.a) * 0.2 + Math.sin(m.a) * yan);
      kamera.lookAt(m.x + Math.sin(ba) * 12, 0.9 - m.yunuslama * 6, m.z + Math.cos(ba) * 12); kamera.rotateZ(kamYatis * 0.85); fov += 6;
    } else {
      let geri = sim.yayaModu ? 3.2 : (dik ? 4.0 : 3.35) + kamIvme + hiz * 0.012;
      const tam = geri;
      // duvara yaklaşınca kamera öne gelir
      while (geri > 1.2 && !sim.yol.gorur(p.x, p.z, p.x - s * (geri + 0.4), p.z - c * (geri + 0.4))) geri -= 0.3;
      const omuz = sim.yayaModu ? 0.6 : 0;
      kamP.set(p.x - s * geri - c * omuz, (sim.yayaModu ? 2.1 : 1.92) + (tam - geri) * (sim.yayaModu ? 0 : 0.35), p.z - c * geri + s * omuz);
      kamera.position.copy(kamP);
      kamB.set(p.x + s * 4.5 - c * omuz, sim.yayaModu ? 1.4 : 1.12, p.z + c * 4.5 + s * omuz);
      kamera.lookAt(kamB);
      if (!sim.yayaModu) kamera.rotateZ(kamYatis * 0.34);
    }
    if (A.sarsinti) {
      const t = sim.t;
      sarsinti = Math.max(sarsinti * Math.exp(-dt * 6), m.toparlan > 0 ? 0.14 : m.kaldirim && !sim.yayaModu ? Math.min(0.03, hiz / 450) : Math.max(0, hiz - 12) / 2600);
      kamera.position.x += Math.sin(t * 53) * Math.sin(t * 29) * sarsinti; kamera.position.y += Math.sin(t * 61 + 1) * sarsinti;
    }
  }
  if (Math.abs(kamera.fov - fov) > 0.05) { kamera.fov += (fov - kamera.fov) * Math.min(1, dt * 3); kamera.updateProjectionMatrix(); }
}

// ---------------- lastik izi ----------------
const IZ = 500;
const izGeo = new THREE.BufferGeometry(); izGeo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(IZ * 18), 3));
const izler = new THREE.Mesh(izGeo, new THREE.MeshBasicMaterial({ color: 0x08080a, transparent: true, opacity: 0.55, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, side: THREE.DoubleSide }));
izler.frustumCulled = false; sahne.add(izler);
let izNo = 0, izOnce: [number, number] | null = null;
function lastikIzi() {
  const m = sim.motor;
  if (!m.kayma || sim.yayaModu || Math.abs(m.v) < 3) { izOnce = null; return; }
  const x = m.x - Math.sin(m.a) * 0.76, z = m.z - Math.cos(m.a) * 0.76;
  if (!izOnce) { izOnce = [x, z]; return; }
  const [ox, oz] = izOnce; if (uzak(x, z, ox, oz) < 0.35) return;
  const nx = Math.cos(m.a) * 0.07, nz = -Math.sin(m.a) * 0.07, p = izGeo.getAttribute('position') as THREE.BufferAttribute, k = (izNo++ % IZ) * 6, y = 0.042;
  [[ox - nx, oz - nz], [ox + nx, oz + nz], [x + nx, z + nz], [ox - nx, oz - nz], [x + nx, z + nz], [x - nx, z - nz]].forEach((q, i) => p.setXYZ(k + i, q[0], y, q[1]));
  p.needsUpdate = true; izOnce = [x, z];
}

// ---------------- HUD ----------------
let hudT = 0, eylemTuru = '', sonHtml = '', fps = 60;
function yaziKoy(el: HTMLElement, html: string) { if ((el as any)._h !== html) { (el as any)._h = html; el.innerHTML = html; } }
function isaretler(): Isaretler {
  const m = sim.motor, p = sim.yayaModu ? sim.yaya : m, g = sim.gorev;
  const s: Isaretler = { ben: { x: p.x, z: p.z, a: sim.yayaModu ? yayaKam : m.a }, motor: sim.yayaModu ? [m.x, m.z] : undefined, rota: gps };
  if (!g) return s;
  if (g.durum === 'cagri') s.cagri = [g.son.x, g.son.z];
  else if (g.durum === 'eskort') { s.guzergah = g.rota; s.cagri = g.varis; s.ambulans = [g.hedef!.x, g.hedef!.z]; }
  else if (g.durum === 'ara' && !g.dogrulandi) s.bolge = { x: g.son.x, z: g.son.z, r: 70, aci: g.son.aci };
  else if (g.arama) s.bolge = { x: g.son.x + Math.sin(g.son.aci) * Math.min(90, g.son.v * g.kapali * 0.4), z: g.son.z + Math.cos(g.son.aci) * Math.min(90, g.son.v * g.kapali * 0.4), r: 35 + g.kapali * 4, aci: g.son.aci };
  else s.hedef = [g.son.x, g.son.z];
  return s;
}
function hud(dt: number) {
  if ((hudT -= dt) > 0) return; hudT = 0.1;
  const m = sim.motor, g = sim.gorev, p = sim.yayaModu ? sim.yaya : m;
  $('hiz').textContent = String(Math.round(Math.abs(sim.yayaModu ? sim.yaya.v : m.v) * 3.6));
  $('vites').textContent = sim.yayaModu ? '–' : m.v < -0.1 ? 'R' : Math.abs(m.v) < 0.3 ? 'N' : String(m.vites);
  ($('devir').firstElementChild as HTMLElement).style.width = `${sim.yayaModu ? 0 : Math.round(m.devir * 100)}%`;
  $('durum').textContent = (sim.siren ? '♪ SİREN AÇIK' : sim.cakar ? '✦ ÇAKAR' : sim.yayaModu ? '🚶 YAYA' : m.v < -0.1 ? '⟲ GERİ' : '') + (g?.arama ? ' · 🔍 ARAMA' : g && g.durum === 'takip' ? ' · ◎ TAKİP' : '');
  $('siren').classList.toggle('acik', sim.siren); $('cakar').classList.toggle('acik', sim.cakar);
  miniCiz($<HTMLCanvasElement>('mini'), harita, isaretler());
  const y = sim.yol.enYakin(p.x, p.z), al = (veri as any).alan;
  const sinirda = p.x < al[0] + 100 || p.x > al[2] - 100 || p.z < al[1] + 100 || p.z > al[3] - 100;
  $('sokak').textContent = sinirda ? '⚠ Bölge sınırı: geri dön' : (y && sim.yol.adlar[y.e.ad]) || 'Ara sokak';
  // görev kartı ve çağrı
  const c = $('cagri'), k = $('gorev');
  c.classList.toggle('gizli', g?.durum !== 'cagri');
  if (g?.durum === 'cagri') {
    if ((c as any)._t !== g) {
      (c as any)._t = g;
      const sk = sim.yol.adlar[sim.yol.enYakin(g.son.x, g.son.z)!.e.ad] || 'ara sokak';
      c.innerHTML = `<h3>🚨 ${g.t.olay}</h3><div>${sk} · <span id="mesafe"></span></div><div>${g.t.ipucu.join(' · ')}</div><div class="sira"><button class="ana" id="kabul">Kabul et</button><button id="aktar">Başka ekibe</button></div>`;
      $('kabul').onclick = () => sim.kabul(); $('aktar').onclick = () => sim.aktar();
    }
    $('mesafe').textContent = `${Math.round(uzak(g.son.x, g.son.z, m.x, m.z) / 10) * 10} m`;
  }
  k.classList.toggle('gizli', !g || g.durum === 'cagri');
  if (g && g.durum !== 'cagri') {
    const h = sim.kacak || g.hedef!, d = Math.round(uzak(h.x, h.z, p.x, p.z));
    let html = `<h4>${g.t.ad}</h4>`;
    if (g.durum === 'eskort') { const v = g.varis!; html += `Ambulans ${d} m ${d > 120 ? '⚠ geride' : ''}<br>Hastaneye ${Math.round(uzak(v[0], v[1], h.x, h.z))} m`; }
    else if (!g.dogrulandi && g.durum === 'ara') html += `${g.t.ipucu.join('<br>')}<br><i>Benzer araçlara yaklaşıp “Kontrol et”.</i>`;
    else {
      html += g.gorunur ? `👁 Hedef ${d} m` : g.arama ? `🔍 İz aranıyor (${Math.max(0, Math.round(AYAR.gorus.kayip - g.kapali))} sn)` : '… görüş yok';
      if (g.durum === 'ara') html += '<br>Doğrulandı: “Dur” anonsu ver';
      else html += `<div class="cubuk"><i style="width:${Math.round((sim.kacak ? g.yakalaT : g.gosterge) * 100)}%"></i></div>${g.ipucu}`;
    }
    yaziKoy(k, html);
  }
  // bağlamsal eylem düğmesi
  const e = sim.eylem().tur;
  eylemTuru = e || (sim.yayaModu ? (uzak(sim.yaya.x, sim.yaya.z, m.x, m.z) < 2.6 && !sim.kacak ? 'bin' : 'kos') : Math.abs(m.v) < 0.5 && sim.kacak ? 'in' : '');
  if (sim.yayaModu && !e && uzak(sim.yaya.x, sim.yaya.z, m.x, m.z) < 2.6 && !sim.kacak) eylemTuru = 'bin';
  const b = $('eylem');
  b.classList.toggle('gizli', !eylemTuru);
  const html = { kontrol: 'Kontrol et', dur: '📢 “Dur” anonsu', teslim: 'Teslim al', yakala: `Yakala (basılı tut)<i style="width:${(g?.yakalaT || 0) * 100}%"></i>`, bin: 'Motora bin', in: 'Motordan in', kos: 'Koş / yakala (basılı tut)' }[eylemTuru] || '';
  if (html !== sonHtml) { sonHtml = html; b.innerHTML = html; }
  $('pedal').classList.toggle('gizli', sim.yayaModu);
  $('ikili').classList.toggle('gizli', !A.ikili || sim.yayaModu); $('direksiyon').classList.toggle('gizli', A.ikili && !sim.yayaModu);
  if (gpsHedef && (gpsT -= 0.1) <= 0) { gpsT = 2; gpsHesapla(); }
  if (A.ayik) {
    const h = g?.hedef;
    $('hata-ayik').textContent = `FPS ${fps.toFixed(0)}\naraç ${sim.trafik.araclar.length} yaya ${sim.yayalar.liste.length}\nçizim ${cizer.info.render.calls} üçgen ${(cizer.info.render.triangles / 1000).toFixed(0)}k\ngörev ${g?.durum || '-'} görünür ${g?.gorunur ?? '-'}\nhedef ${h ? h.mod + ' ' + (h.v * 3.6).toFixed(0) + ' km/sa şerit ' + h.serit : '-'}`;
  }
}

// ---------------- döngü ----------------
function girisOku() {
  const k = (...a: string[]) => a.some((c) => tus.has(c));
  giris.fren = dokFren || k('KeyS', 'ArrowDown') ? 1 : 0;
  giris.gaz = dokGaz || k('KeyW', 'ArrowUp') ? 1 : A.otoGaz && sim.motor.v < 8 && !giris.fren && Math.abs(sim.motor.v) > 0.5 ? 0.45 : 0;
  giris.sert = k('Space');
  const tk = (k('KeyD', 'ArrowRight') ? 1 : 0) - (k('KeyA', 'ArrowLeft') ? 1 : 0);
  giris.yon = sinirla(tk || ikiliYon || dokYon, -1, 1);
  giris.ix = tk || yayaX; giris.iz = (k('KeyW', 'ArrowUp') ? 1 : 0) - (k('KeyS', 'ArrowDown') ? 1 : 0) || yayaY;
  giris.kos = dokKos || k('ShiftLeft', 'ShiftRight');
  giris.yakala = dokYakala || k('KeyR');
  giris.arka = k('KeyB');
  giris.kam = yayaKam;
}
let once = performance.now(), birikim = 0, akisT = 0, lambaT = 0, yavasT = 0;
// kare hızı uzun süre düşük kalırsa kalite bir kademe iner
function kaliteBak(dt: number) {
  if (!A.otoKalite) return;
  yavasT = fps < 24 ? yavasT + dt : Math.max(0, yavasT - dt * 2);
  if (yavasT > 6 && A.kalite !== 'dusuk') { yavasT = -10; A.kalite = A.kalite === 'yuksek' ? 'orta' : 'dusuk'; ayarUygula(); sim.mesaj('Sistem', `Akıcılık için görüntü kalitesi “${A.kalite === 'orta' ? 'Orta' : 'Düşük'}” yapıldı.`); }
}
function dongu(simdi: number) {
  requestAnimationFrame(dongu);
  let dt = (simdi - once) / 1000; once = simdi;
  if (dt > 0.25) dt = 0.25;
  if (dt > 0) fps += (1 / dt - fps) * 0.05;
  const calisiyor = mod === 'oyun' || mod === 'menu';
  if (calisiyor) {
    girisOku();
    birikim += dt;
    let n = 0;
    while (birikim >= AYAR.adim && n++ < 8) {
      birikim -= AYAR.adim;
      if (mod === 'oyun') sim.adim(AYAR.adim, giris);
      else { // menüde şehir yaşar, görev ilerlemez
        sim.trafik.oyuncu = { x: sim.motor.x, z: sim.motor.z, a: sim.motor.a, v: 0, ex: 1e9 }; sim.trafik.bakis = sim.motor.a; sim.trafik.siren = false;
        sim.t += AYAR.adim; sim.trafik.adim(AYAR.adim); sim.yayalar.adim(AYAR.adim, sim.trafik);
        if (Math.floor(sim.t) !== Math.floor(sim.t - AYAR.adim)) { sim.trafik.doldur(sim.trafikSayi); sim.yayalar.uret(sim.motor.x, sim.motor.z, sim.yayaSayi, 25); }
      }
      if ((mod as Mod) === 'sonuc') break;
    }
    if (n >= 8) birikim = 0;
    const p = sim.yayaModu ? sim.yaya : sim.motor;
    dunya.gece(!!(sim.gorev?.t.gece && sim.gorev.durum !== 'cagri'));
    if ((akisT -= dt) <= 0) { akisT = 0.15; dunya.akis(p.x, p.z); }
    if ((lambaT -= dt) <= 0) { lambaT = 0.25; dunya.lambaGuncelle((d, a) => sim.trafik.lamba(d, a)); }
    esle(dt); kameraAdim(dt); dunya.golgeTakip(p.x, p.z);
    if (mod === 'oyun') { hud(dt); ses.guncelle(sim.motor.v, sim.motor.gazY, sim.siren, sim.t, true, sim.motor.devir, sim.motor.kayma); }
    else ses.guncelle(0, 0, false, sim.t, mod === 'menu');
    zaman.value = sim.t; cizer.info.reset();
    if (mod === 'oyun') { lastikIzi(); kaliteBak(dt); }
    if (A.kalite === 'dusuk') cizer.render(sahne, kamera);
    else son.ciz(cizer, sahne, kamera, mod === 'oyun' && A.bulanik && !sim.yayaModu ? sinirla((Math.abs(sim.motor.v) - 10) / 24, 0, 1) * 0.085 : 0, dunya.geceMi);
  }
}
cizer.shadowMap.type = THREE.PCFShadowMap;
cizer.info.autoReset = false;
$('katman').innerHTML = '';
ayarUygula(); anaMenu(); boyut();
requestAnimationFrame(dongu);
(window as any).__oyun = { sim, dunya, cizer, get mod() { return mod; }, basla };
