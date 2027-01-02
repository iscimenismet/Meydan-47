// Tarayıcı katmanı: sahne, giriş, kamera, arayüz ve ana döngü.
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import './stil.css';
import veri from '../data/bolge.json';
import gorevler from '../data/gorevler.json';
import { AYAR } from './ayar.ts';
import { Benzetim } from './benzetim.ts';
import { Dunya } from './dunya.ts';
import { aracModel, polisMotoru, insan, canta, parkIsareti, type AracModel, type Insan } from './model.ts';
import { Polisler, destekAraci } from './ekip.ts';
import { Canli } from './canli.ts';
import { EKIPLER, type EkipTuru } from './destek.ts';
import { IHLALLER, type Ihlal } from './asayis.ts';
import { haritaTuvali, miniCiz, isaretCiz, type Isaretler } from './harita.ts';
import { Ses } from './ses.ts';
import { Telefon } from './telefon.ts';
import { Silah } from './silah.ts';
import { gbtEkrani, konusmaEkrani, type Eylem as EkranEylem } from './sorgu-ekrani.ts';
import { kacmayaHazir, konusma as konusmaDurumu } from './sicil.ts';
import { ozelGerekli } from './olaylar.ts';
import { yukle, yaz } from './kayit.ts';
import { uzak, sinirla, aciFark, type Nokta } from './yol.ts';
import { daireKutu } from './surus.ts';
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
 <div id="ust-sag"><button id="korna-hizli"><b>📯</b>KORNA</button><button id="siren"><b>♪</b>SİREN</button><button id="cakar"><b>✦</b>ÇAKAR</button><button id="telsiz"><b>📻</b>TELSİZ</button><button id="destek"><b>✚</b>DESTEK</button><button id="kumanda-ac"><b>🎛</b>KUMANDA</button><button id="telefon-ac"><b>📱</b>TELEFON</button><button id="menu-ac"><b>☰</b>MENÜ</button></div>
 <div id="destek-liste" class="kart gizli"></div>
 <div id="destek-durum"></div>
 <div id="islem" class="gizli"><h5></h5><div></div></div>
 <div id="kumanda" class="gizli">
  <div class="k-ust"><span class="k-marka">YUNUS SİREN · ÇAKAR KUMANDASI</span><button data-k="diger" data-v="kapat" aria-label="Kumandayı kapat">✕</button></div>
  <div class="k-ledler" id="k-ledler"><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i></div>
  <div class="k-ekran" id="k-ekran"></div>
  <div class="k-sira"><em>ÇAKAR</em><button data-k="cakar" data-v="-1">KAPALI</button><button data-k="cakar" data-v="0">TAM</button><button data-k="cakar" data-v="1">ŞİMŞEK</button><button data-k="cakar" data-v="2">ARKA</button></div>
  <div class="k-sira"><em>SİREN</em><button data-k="siren" data-v="">DUR</button><button data-k="siren" data-v="wail">WAIL</button><button data-k="siren" data-v="yelp">YELP</button><button data-k="siren" data-v="hilo">Hİ-LO</button></div>
  <div class="k-sira basmali"><em>ELLE</em><button data-k="anlik" data-v="viu">VİU</button><button data-k="anlik" data-v="dat">DAT</button><button data-k="anlik" data-v="manuel">MANUEL</button><button data-k="diger" data-v="anons">📢 ANONS</button></div></div>
 <div id="yaya-dugme" class="gizli"><button id="kos">KOŞ</button><button id="silah-ac" class="gizli">EKİPMAN</button><button id="zipla">ZIPLA</button></div>
 <button id="inbin" class="gizli"></button>
 <div id="gorev" class="gizli"></div>
 <div id="cagri" class="kart gizli"></div>
 <div id="gosterge"><span id="vites">N</span><b id="hiz">0</b> km/sa<div id="devir"><i></i></div><small id="durum"></small></div>
 <div id="direksiyon"><div id="kol"><i></i></div></div>
 <div id="ikili" class="gizli"><button data-y="-1">◀</button><button data-y="1">▶</button></div>
 <div id="pedal"><button id="fren">FREN</button><button id="siren-gaz" class="gizli" aria-label="Sireni kapat">♪</button><button id="gaz">GAZ</button></div>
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
const canli = new Canli(sim.yol, sahne, veri);
const kamera = new THREE.PerspectiveCamera(62, 1, 0.25, 520);
const polis = polisMotoru(); sahne.add(polis.kok);
const polisler = new Polisler(sim, sahne, polis);
const motorKopya = () => polisMotoru().kok;
const son = new Son();
const ses = new Ses();
const harita = haritaTuvali(sim.yol);
dunya.akis(sim.motor.x, sim.motor.z, true);

// park etmiş araçlar bölge ve malzeme başına tek geometride birleşir
{
  const bolum = new Map<string, { mat: THREE.Material; g: THREE.BufferGeometry[] }>();
  for (const a of sim.trafik.park) {
    const m = aracModel(a.tur, a.renk, a.en, a.boy, a.ozel, false, true); m.kok.position.set(a.x, 0, a.z); m.kok.rotation.y = a.a; m.kok.updateMatrixWorld(true);
    const yer = Math.floor(a.x / 200) + ',' + Math.floor(a.z / 200);
    m.kok.traverse((o: any) => {
      if (!o.isMesh || !o.geometry.getAttribute('color')) return;
      const k = yer + o.material.uuid; let b = bolum.get(k); if (!b) bolum.set(k, (b = { mat: o.material, g: [] }));
      const g = o.geometry.clone(); for (const ad of Object.keys(g.attributes)) if (!['position', 'normal', 'color'].includes(ad)) g.deleteAttribute(ad);
      b.g.push(g.index ? g.applyMatrix4(o.matrixWorld) : g.applyMatrix4(o.matrixWorld));
    });
  }
  for (const b of bolum.values()) { const g = mergeGeometries(b.g); if (g) { g.computeBoundingSphere(); const m = new THREE.Mesh(g, b.mat); m.matrixAutoUpdate = false; m.receiveShadow = true; sahne.add(m); } b.g.forEach((x) => x.dispose()); }
}

// ---------------- durum ----------------
type Mod = 'menu' | 'oyun' | 'durak' | 'harita' | 'sonuc' | 'form' | 'kamera' | 'nisan';
let donduruldu = false, mod: Mod = 'menu', vardiyaModu = false, vardiyaSonuc: any[] = [], sonGorev = 0, gpsHedef: Nokta | null = null, gps: Nokta[] | undefined, gpsT = 0, kaskKam = false;
const giris = { gaz: 0, fren: 0, yon: 0, sert: false, kos: false, yakala: false, arka: false, ix: 0, iz: 0, kam: 0 };
const tus = new Set<string>();
let dokGaz = false, dokFren = false, dokYon = 0, ikiliYon = 0, yayaX = 0, yayaY = 0, yayaKam = 0, dokYakala = false, dokKos = false, dokEylemKos = false, ziplaIste = false, kamPitch = 0, yorunge = 0, yorungeT = 0;
function girisSifirla() { tus.clear(); dokGaz = dokFren = dokYakala = dokKos = dokEylemKos = ziplaIste = giris.arka = false; dokYon = ikiliYon = yayaX = yayaY = 0; parmak.clear(); $('gaz').classList.remove('basili'); $('fren').classList.remove('basili'); kolCiz(0, 0); }

// ---------------- telsiz ----------------
sim.mesaj = (kim, metin) => {
  const ekip = Object.values(EKIPLER).find((e) => e.ad === kim);
  if (ekip) { polisler?.ekipKonus((e) => EKIPLER[e.tur].ad === kim); ses.konus(metin, 'polis'); }
  else if (kim === 'Sürücü' || kim === 'Vatandaş' || kim === 'Şüpheli') ses.konus(metin, 'sivil');
  else if (kim === 'Merkez') ses.konus(metin, 'merkez');
  const d = document.createElement('div'); d.innerHTML = `<b>📻 ${kim}:</b> ${metin}`;
  const a = $('altyazi'); a.appendChild(d); while (a.children.length > 2) a.firstChild!.remove();
  setTimeout(() => d.remove(), 3500 + metin.length * 45);
};
sim.ses = (n) => ses.cal(n);
sim.sonucOlay = (s) => {
  if ((s as any).asayis) { if (!s.basari) sim.mesaj('Sistem', 'Kaçan izini kaybettirdi.'); return; }
  if (s.basari) { kayit.rekor[s.id] = Math.max(kayit.rekor[s.id] || 0, s.puan.toplam); kayit.yakalama += s.id === 'ambulans' ? 0 : 1; }
  if (vardiyaModu) vardiyaSonuc.push(s);
  yaz(kayit); sonucEkrani(s);
};

// ---------------- dokunma ----------------
let sonVites = 1, sonFren = false;
const parmak = new Map<number, { ne: string; x: number; y: number }>();
function kolCiz(v: number, y: number) { const i = $('kol').firstElementChild as HTMLElement; i.style.transform = `translate(${v * 46 * A.olcek}px, ${y}px)`; }
function bas(el: HTMLElement, ac: () => void, kapat: () => void) {
  el.addEventListener('pointerdown', (e) => { e.preventDefault(); try { el.setPointerCapture(e.pointerId); } catch { /* yok */ } el.classList.add('basili'); ac(); });
  for (const ad of ['pointerup', 'pointercancel', 'lostpointercapture']) el.addEventListener(ad, () => { el.classList.remove('basili'); kapat(); });
}
bas($('gaz'), () => (dokGaz = true), () => (dokGaz = false));
// Gazdaki parmağı yukarı kaydırmak sireni açar/kapatır; gaz ve direksiyon etkilenmez.
{
  const g = $('gaz');
  let p: { id: number; x: number; y: number; hazir: boolean; t: number } | null = null;
  g.addEventListener('pointerdown', (e) => { p = { id: e.pointerId, x: e.clientX, y: e.clientY, hazir: true, t: 0 }; });
  g.addEventListener('pointermove', (e) => {
    if (!p || e.pointerId !== p.id || !A.kaydirSiren) return;
    if (p.hazir && p.y - e.clientY > A.kaydirEsik && Math.abs(e.clientX - p.x) < 36) { sirenDegistir(); p.hazir = false; p.t = performance.now(); }
    // ikinci kaydırma: parmak başladığı yere dönmeli ve 400 ms geçmeli
    else if (!p.hazir && Math.abs(p.y - e.clientY) < 10 && performance.now() - p.t > 400) p.hazir = true;
  });
  for (const ad of ['pointerup', 'pointercancel', 'lostpointercapture']) g.addEventListener(ad, (e: any) => { if (p?.id === e.pointerId) p = null; });
}
/** Oyuncunun siren anahtarı. Takipte elle kapatılırsa otomatik siren aynı olayda yeniden açmaz. */
function sirenDegistir() {
  sim.sirenAc(); polisler.dugme = 1; ses.cal('anahtar'); navigator.vibrate?.(15);
  if (!sim.siren && sim.gorev) (sim.gorev as any).sirenKapali = true;
}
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
  c.addEventListener('pointerdown', (e) => { try { c.setPointerCapture(e.pointerId); } catch { /* yok */ } parmak.set(e.pointerId, { ne: 'kam', x: e.clientX, y: e.clientY }); });
  const cevir = (dx: number, dy: number) => { if (sim.yayaModu) yayaKam -= dx; else { yorunge -= dx; yorungeT = 2.5; } kamPitch = sinirla(kamPitch + dy, -0.25, 0.75); };
  c.addEventListener('pointermove', (e) => { const p = parmak.get(e.pointerId); if (p?.ne === 'kam') { cevir((e.clientX - p.x) * 0.008, (e.clientY - p.y) * 0.004); p.x = e.clientX; p.y = e.clientY; } if (document.pointerLockElement === c) cevir(e.movementX * 0.003, e.movementY * 0.002); });
  for (const ad of ['pointerup', 'pointercancel']) c.addEventListener(ad, (e: any) => parmak.delete(e.pointerId));
  c.addEventListener('click', () => { if (sim.yayaModu && matchMedia('(pointer:fine)').matches) c.requestPointerLock?.(); });
}
bas($('eylem'), () => {
  if (sim.yayaModu) dokYakala = dokEylemKos = true; // basılı tut: koş, yetişince yakala
  else sim.yap();
}, () => { dokYakala = false; dokEylemKos = false; });
bas($('kos'), () => (dokKos = true), () => (dokKos = false));
$('zipla').addEventListener('pointerdown', (e) => { e.preventDefault(); ziplaIste = true; });
$('inbin').addEventListener('pointerdown', (e) => { e.preventDefault(); inBinIste(); });
function inBinIste() { if (sim.inisBaslat()) { if (!sim.yayaModu) yayaKam = sim.motor.a; yorunge = kamPitch = 0; girisSifirla(); } }
// ---------------- işlem paneli, ceza tutanağı, kumanda ----------------
function islemYap(id: string) {
  if ($('destek-liste')) $('destek-liste').classList.add('gizli');
  if (id === 'foto') return fotoCek();
  if (id === 'ceza') return cezaFormu();
  sim.asayis.yap(id);
  hudT = 0;
}
$('islem').addEventListener('pointerdown', (e) => { const b = (e.target as HTMLElement).closest('button'); if (b) { e.preventDefault(); ses.ac(); islemYap(b.dataset.id!); } });
let sonFoto = '';
/** Durdurulan aracın fotoğrafı: araca çevrili ayrı bir kamerayla çekilir. */
function fotoCek() {
  const i = sim.asayis.islem; if (!i) return;
  const a = i.arac, b = sim.yayaModu ? sim.yaya : sim.motor, yon = Math.atan2(b.x - a.x, b.z - a.z);
  const k = new THREE.PerspectiveCamera(42, innerWidth / innerHeight, 0.2, 200);
  const arka = a.a + Math.PI + 0.45, u = a.boy / 2 + 4.4;
  k.position.set(a.x + Math.sin(arka) * u, 1.5, a.z + Math.cos(arka) * u); k.lookAt(a.x, 0.75, a.z);
  if (!sim.yol.gorur(a.x, a.z, k.position.x, k.position.z)) { k.position.set(a.x + Math.sin(yon) * u, 1.6, a.z + Math.cos(yon) * u); k.lookAt(a.x, 0.75, a.z); }
  cizer.render(sahne, k);
  const kaynak = cizer.domElement, t = document.createElement('canvas'); t.width = 320; t.height = 200;
  const c = t.getContext('2d')!, oran = Math.max(320 / kaynak.width, 200 / kaynak.height);
  c.drawImage(kaynak, (320 - kaynak.width * oran) / 2, (200 - kaynak.height * oran) / 2, kaynak.width * oran, kaynak.height * oran);
  c.fillStyle = '#000a'; c.fillRect(0, 178, 320, 22); c.fillStyle = '#fff'; c.font = '600 12px sans-serif';
  c.fillText(`${i.plaka} · ${$('sokak').textContent} · ${new Date().toLocaleTimeString('tr-TR')}`, 8, 193);
  sonFoto = t.toDataURL('image/jpeg', 0.82);
  sim.asayis.fotografCek();
  const f = document.createElement('img'); f.id = 'foto-onizleme'; f.src = sonFoto; ui.appendChild(f); setTimeout(() => f.remove(), 2600);
}
/** Sorgulanan kişinin yüzü sahneden çekilir (araçtaki sürücünün görünür modeli yok). */
function vesikalik(): string {
  const k = sim.asayis.kisi; if (!k) return '';
  const kam = new THREE.PerspectiveCamera(30, 1, 0.1, 30), on = 1.15;
  kam.position.set(k.x + Math.sin(k.a) * on, 1.62, k.z + Math.cos(k.a) * on); kam.lookAt(k.x, 1.55, k.z);
  const gizli = [polisler.surucu.kok, polisler.yolcu.kok], onceki = gizli.map((g) => g.visible); gizli.forEach((g) => (g.visible = false));
  const en = cizer.domElement.width, boy = cizer.domElement.height, kenar = Math.min(en, boy);
  kam.aspect = en / boy; kam.updateProjectionMatrix(); cizer.render(sahne, kam);
  const t = document.createElement('canvas'); t.width = t.height = 160;
  t.getContext('2d')!.drawImage(cizer.domElement, (en - kenar) / 2, (boy - kenar) / 2, kenar, kenar, 0, 0, 160, 160);
  gizli.forEach((g, i) => (g.visible = onceki[i]));
  return t.toDataURL('image/jpeg', 0.85);
}
const ekranKapat = () => { $('katman').innerHTML = ''; mod = 'oyun'; hudT = 0; };
function gbtAc(bekle: boolean) {
  const k = sim.asayis.kisi, i = sim.asayis.islem, kimlik = k?.kimlik ?? i?.surucu; if (!kimlik) return;
  const foto = vesikalik(); mod = 'form'; girisSifirla();
  const eylemler: EkranEylem[] = [];
  if (k) { if (k.durum === 'duruyor') eylemler.push({ id: 'kelepce', ad: 'Kelepçele', ana: !!kimlik.arama }, { id: 'birak', ad: 'Serbest bırak' }); eylemler.push({ id: 'sorgu', ad: 'Soru sor' }); }
  else if (i) { if (!i.ceza) eylemler.push({ id: 'ceza', ad: 'Ceza yaz' }); eylemler.push({ id: 'indir', ad: 'Araçtan indir', ana: !!kimlik.arama }, { id: 'sorgu', ad: 'Konuş' }); }
  gbtEkrani($('katman'), { kimlik, arac: k ? undefined : i!, foto, bekle, eylemler, sec: (id) => { ekranKapat(); if (id) islemYap(id); } });
}
function konusmaAc() {
  const k = sim.asayis.kisi, i = sim.asayis.islem, kimlik = k?.kimlik ?? i?.surucu; if (!kimlik) return;
  const foto = vesikalik(); mod = 'form'; girisSifirla();
  konusmaEkrani($('katman'), {
    kimlik, foto, unvan: `${k ? '' : i!.plaka + ' sürücüsü · '}${kimlik.ad}`,
    cevaplandi: (c) => ses.konus(c, 'sivil'),
    kapat: () => {
      ekranKapat();
      if (!kacmayaHazir(kimlik)) return;
      konusmaDurumu(kimlik).gerginlik = 60;
      if (k && k.durum === 'duruyor') sim.asayis.kacir(k); else if (i && i.arac.v < 0.5) sim.asayis.kacanArac(i.arac);
    },
  });
}
function cezaFormu() {
  const i = sim.asayis.islem; if (!i) return;
  const onceki = mod; mod = 'form'; girisSifirla();
  $('katman').innerHTML = `<div class="ortu" id="ceza"><div class="ic"><h2>Ceza tutanağı</h2><p>${i.plaka} · ${i.belge ? i.surucu.ad : 'sürücü (belge alınmadı)'}<br><i>Gözlem: ${i.gozlem}</i></p>
    ${i.foto && sonFoto ? `<img src="${sonFoto}" alt="araç fotoğrafı">` : '<p>⚠ Fotoğraf çekilmedi.</p>'}
    ${Object.entries(IHLALLER).map(([id, x]) => `<label><span>${x.ad} · ${x.tutar.toLocaleString('tr-TR')} ₺</span><input type="checkbox" value="${id}"></label>`).join('')}
    <button class="ana" id="kes">Tutanağı kes</button><button id="vazgec">Vazgeç</button></div></div>`;
  const kapat = () => { $('katman').innerHTML = ''; mod = onceki; };
  $('vazgec').onclick = kapat;
  $('kes').onclick = () => {
    const secili = [...document.querySelectorAll<HTMLInputElement>('#ceza input:checked')].map((x) => x.value as Ihlal);
    if (!secili.length) return;
    kapat(); const r = sim.asayis.cezaYaz(secili);
    if (r) sim.mesaj('Sistem', `Tutanak: ${r.dogru} doğru, ${r.yanlis} dayanaksız, ${r.kacan} kaçan madde · puan ${r.puan >= 0 ? '+' : ''}${r.puan}`);
  };
}
const CAKAR_AD = ['TAM', 'ŞİMŞEK', 'ARKA'], TON_AD = { wail: 'WAIL', yelp: 'YELP', hilo: 'Hİ-LO' };
let datBasili = false;
function kumandaCiz() {
  const k = $('kumanda'), sec = (ad: string, v: string) => { for (const b of k.querySelectorAll<HTMLElement>(`[data-k="${ad}"]`)) b.classList.toggle('acik', b.dataset.v === v); };
  sec('cakar', sim.cakar ? String(polisler.cakarModu) : '-1'); sec('siren', sim.siren ? ses.tip : '');
  $('k-ledler').className = 'k-ledler' + (sim.cakar ? ` yan m${polisler.cakarModu}` : '');
  $('k-ekran').textContent = `ÇAKAR ${sim.cakar ? CAKAR_AD[polisler.cakarModu] : 'KAPALI'}  ·  SİREN ${sim.siren ? TON_AD[ses.tip] : 'KAPALI'}`;
}
/** Üstteki iki tuş o anki modu yazar. */
function ustTuslar() {
  const c = sim.cakar ? CAKAR_AD[polisler.cakarModu] : 'ÇAKAR', t = sim.siren ? TON_AD[ses.tip] : 'SİREN';
  yaziKoy($('cakar'), `<b>✦</b>${c}`); yaziKoy($('siren'), `<b>♪</b>${t}`);
}
/** Basılı tutulan kumanda tuşları. */
function anlik(ne: string, acik: boolean) {
  ses.ac(); polisler.dugme = 1;
  if (ne === 'viu') { if (acik) { ses.viu(); sim.kornaT = 1; } return; }
  if (ne === 'dat') { datBasili = acik; ses.dat(acik); if (acik) sim.kornaT = 1; return; }
  ses.manuel(acik); if (acik) sim.kornaT = 1;
}
for (const b of $('kumanda').querySelectorAll<HTMLElement>('[data-k="anlik"]')) bas(b, () => anlik(b.dataset.v!, true), () => { if (b.dataset.v !== 'viu') anlik(b.dataset.v!, false); });
function sirenTonu(v: string) { if (v) { ses.tip = v as typeof ses.tip; sim.sirenAc(true); } else { sim.sirenAc(false); if (sim.gorev) (sim.gorev as any).sirenKapali = true; } }
$('kumanda').addEventListener('pointerdown', (e) => {
  const b = (e.target as HTMLElement).closest('button'); if (!b || b.dataset.k === 'anlik') return;
  e.preventDefault(); ses.ac(); polisler.dugme = 1; ses.cal('anahtar'); navigator.vibrate?.(10);
  const k = b.dataset.k, v = b.dataset.v!;
  if (k === 'cakar') { sim.cakar = v !== '-1'; if (sim.cakar) polisler.cakarModu = +v; else sim.siren = false; }
  else if (k === 'siren') sirenTonu(v);
  else if (v === 'anons') { const s = sim.asayis.secenekler().liste; const x = s.find((o) => o.id === 'arac' || o.id === 'anons'); if (x) sim.asayis.yap(x.id); else { sim.ses('anons'); const m = 'Dikkat, polis! Sağa yanaşın.'; sim.mesaj('Yunus 01', m); ses.konus(m, 'polis'); sim.korna(); } }
  else $('kumanda').classList.add('gizli');
  kumandaCiz();
});
// ---------------- telsiz ve destek ----------------
const sureTahmin = (m: string) => Math.min(6.5, 0.9 + m.length * 0.055);
/** Telsizi çıkarır, konuşur, merkezin cevabını dinler, takar. Motor hızlıyken kask mikrofonu kullanılır. */
function telsizleKonus(soru: string, cevap: string, sonra?: () => void) {
  const merkez = () => { sim.sonMesaj = ''; sim.anons('Merkez', cevap); ses.konus(cevap, 'merkez'); sonra?.(); };
  const soyle = () => { sim.mesaj('Yunus 01', soru); ses.konus(soru, 'polis'); };
  if (!sim.yayaModu && Math.abs(sim.motor.v) > 3) { sim.ses('telsiz'); soyle(); setTimeout(merkez, sureTahmin(soru) * 1000); return true; }
  const ok = polisler.surucu.telsizKonus(sureTahmin(soru), sureTahmin(cevap), merkez, () => sim.ses('telsiz'));
  if (ok) { setTimeout(() => { sim.ses('telsiz'); soyle(); }, 1100); }
  return ok;
}
let sonEkip: EkipTuru = 'polis';
/** Sürerken tek dokunuş: olay varsa son uygun ekibi çağırır, yoksa durum bildirir. */
function tekTelsiz() {
  const sk = $('sokak').textContent || 'ara sokak', tur: EkipTuru = ozelGerekli(sim) ? 'ozel' : sonEkip, E = EKIPLER[tur];
  if (!sim.yayaModu && Math.abs(sim.motor.v) > 3 && (sim.gorev || sim.kacak) && !sim.destek.liste.some((e) => e.tur === tur && e.durum !== 'ayriliyor')) return telsizleKonus(E.iste, E.cevap, () => sim.destek.cagir(tur));
  return telsizleKonus(`Merkez, Yunus 01. ${sk} mevkiindeyim.`, 'Yunus 01, anlaşıldı. Devam edin.');
}
function destekMenusu(ac = $('destek-liste').classList.contains('gizli')) {
  const k = $('destek-liste'); k.classList.toggle('gizli', !ac); if (!ac) return;
  const bas_ = () => { k.innerHTML = '<div class="d-ust"><b>Destek çağır</b><button id="destek-kapat" aria-label="Kapat">✕</button></div>'; k.querySelector('#destek-kapat')!.addEventListener('pointerdown', (e) => { e.preventDefault(); destekMenusu(false); }); };
  bas_();
  const ekle = (ad: string, f: () => void) => { const b = document.createElement('button'); b.textContent = ad; b.addEventListener('pointerdown', (e) => { e.preventDefault(); destekMenusu(false); f(); }); k.appendChild(b); };
  for (const [tur, E] of Object.entries(EKIPLER)) if (tur !== 'ozel') ekle(`${E.ad} çağır`, () => telsizleKonus(E.iste, E.cevap, () => { sonEkip = tur as EkipTuru; sim.destek.cagir(sonEkip); }));
  // Özel Harekât kısa bir gerekçe ister; doğrulanmamış gerekçeyle yönlendirilmez
  ekle('Özel Harekât iste…', () => {
    destekMenusu(true); bas_();
    for (const neden of ['Silahlı şahıs ve içeride sivil', 'Barikat kurmuş silahlı şahıs']) ekle(neden, () => ozelGerekli(sim) ? telsizleKonus(EKIPLER.ozel.iste, EKIPLER.ozel.cevap, () => sim.destek.cagir('ozel')) : telsizleKonus(`Merkez, Yunus 01. Özel Harekât istiyorum: ${neden}.`, 'Yunus 01, gerekçe doğrulanmadı. Önce olay yerinde durumu teyit edin.'));
    ekle('Vazgeç', () => {});
  });
  ekle('Merkeze bilgi ver', () => { const sk = $('sokak').textContent || 'ara sokak'; telsizleKonus(`Merkez, Yunus 01. ${sk} üzerindeyim, ${sim.kacak ? 'şüpheliyi yaya takip ediyorum' : sim.gorev ? 'ihbarla ilgileniyorum' : 'devriye normal'}.`, 'Yunus 01, bilgi alındı.'); });
  ekle('Destek talebini iptal et', () => telsizleKonus('Merkez, Yunus 01. Destek talebini iptal edin.', 'Anlaşıldı, talep iptal ediliyor.', () => sim.destek.iptal()));
}
sim.olay = (ne) => {
  if (ne === 'gbtYeni' || ne === 'gbtEkran') return gbtAc(ne === 'gbtYeni');
  if (ne === 'sorguEkran') return konusmaAc();
  if (ne === 'kapi' || ne === 'kapiKapat' || ne === 'kelepce') { ses.cal(ne); if (ne === 'kelepce') polisler.surucu.jestYap('Handcuff'); return; }
  if (ne === 'ara') return polisler.surucu.jestYap('Handcuff');
  if (ne === 'foto') return polisler.surucu.jestYap('Photo');
  if (ne === 'yaz') return polisler.surucu.jestYap('CollectInformation');
  if (ne === 'dur') return polisler.surucu.jestYap('Halt');
  if (ne === 'inis') { setTimeout(() => ses.cal('sehpa'), 650); setTimeout(() => ses.cal('dur-motor'), 200); ses.cal('kumas'); }
  else if (ne === 'binis') { setTimeout(() => ses.cal('sehpa'), 1900); setTimeout(() => ses.cal('mars'), 2250); ses.cal('kumas'); }
  else if (ne === 'sendele' || ne === 'atla' || ne === 'in') ses.cal('kumas');
  else if (ne === 'ihtar') { polisler.surucu.jestYap('Halt'); }
  else if (ne === 'konus') polisler.surucu.jestYap('Interact');
  else if (ne === 'kimlik') polisler.surucu.jestYap('CollectInformation');
};
// click yalnız ilk parmakta üretilir: gaz basılıyken de çalışsın diye pointerdown
const tik = (id: string, f: () => void) => { $(id).addEventListener('pointerdown', (e) => { e.preventDefault(); f(); }); };
tik('siren', sirenDegistir);
tik('siren-gaz', () => { if (sim.siren) sirenDegistir(); });
tik('cakar', () => { ses.cal('anahtar'); sim.cakar = !sim.cakar; if (!sim.cakar) sim.siren = false; polisler.dugme = 1; });
tik('telsiz', () => { tekTelsiz(); });
tik('destek', () => destekMenusu());
// boşluğa dokunmak destek menüsünü kapatır
$('sahne').addEventListener('pointerdown', () => destekMenusu(false));
tik('telefon-ac', () => telefonAc());
tik('silah-ac', () => silahAc());
tik('kumanda-ac', () => { $('kumanda').classList.toggle('gizli'); kumandaCiz(); });
$('menu-ac').addEventListener('click', () => duraklat());
tik('korna-hizli', () => sim.korna());
$('mini').addEventListener('click', () => tamHarita());

addEventListener('keyup', (e) => { if (e.code === 'KeyK') anlik('manuel', false); });
addEventListener('keydown', (e) => {
  if (e.repeat) return;
  tus.add(e.code); ses.ac();
  if (mod === 'oyun') {
    if (e.code === 'KeyQ') { sim.cakar = !sim.cakar; if (!sim.cakar) sim.siren = false; polisler.dugme = 1; ses.cal('anahtar'); }
    else if (e.code === 'KeyE') sirenDegistir();
    else if (e.code === 'KeyH') sim.korna();
    else if (e.code === 'KeyJ') anlik('viu', true);
    else if (e.code === 'KeyK') anlik('manuel', true);
    else if (e.code === 'Digit1' || e.code === 'Digit2' || e.code === 'Digit3') sirenTonu(['wail', 'yelp', 'hilo'][+e.code.slice(5) - 1]);
    else if (e.code === 'Digit0') sirenTonu('');
    else if (e.code === 'KeyV') sim.ihtar();
    else if (e.code === 'KeyR') { if (sim.eylem().tur && sim.eylem().tur !== 'yakala') sim.yap(); else if (sim.yakinKisi()) sim.kacak?.durum === 'teslim' ? sim.kimlik() : sim.konus(); }
    else if (e.code === 'KeyT') $('telsiz').dispatchEvent(new Event('pointerdown'));
    else if (e.code === 'KeyG') destekMenusu();
    else if (e.code === 'KeyF') inBinIste();
    else if (e.code === 'KeyP') telefonAc();
    else if (e.code === 'KeyZ' && sim.yayaModu) silahAc();
    else if (e.code === 'Space') { if (sim.yayaModu) ziplaIste = true; }
    else if (e.code === 'KeyC') { kaskKam = !kaskKam; yorunge = kamPitch = 0; }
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
  ses.konusma = A.konusma;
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
  sim.gecis = null; polisler.surucu.telsizIptal(); $('destek-liste').classList.add('gizli');
  katman(`<h1>YUNUS 01</h1><div>ADANA SOKAKLARI</div>`, 'menu');
  dugmeler([['Vardiyaya başla', () => basla(true), 'ana'], ['Serbest devriye', () => basla(false)], ['Görevler', gorevListesi], ['Ayarlar', () => ayarlar(anaMenu)]]);
  $('katman').querySelector('.ic')!.insertAdjacentHTML('beforeend', `<div class="atif">Toplam güvenli yakalama: ${kayit.yakalama} · Tamamlanan vardiya: ${kayit.vardiya}</div>${ATIF}`);
  if (!donduruldu) {
    $('katman').querySelector('.ic')!.insertAdjacentHTML('afterbegin', `<div id="dondur">📱 Yatay tutmak daha rahat <button id="dondur-kapat">✕</button></div>`);
    $('dondur-kapat').onclick = () => { donduruldu = true; $('dondur').remove(); };
  }
}
function basla(vardiya: boolean, gorev?: number) {
  polisler.surucu.telsizIptal(); $('destek-liste').classList.add('gizli');
  ses.ac(); vardiyaModu = vardiya; vardiyaSonuc = []; sim.sira = 0; sim.sonGorevler = []; sim.secili = null; sim.cagriBekle = AYAR.cagriGecikmesi;
  if (gorev !== undefined) { sim.iptal(); sim.secili = gorev; sim.cagriBekle = 1.5; }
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
  katman('<h2>Menü</h2>');
  const l: [string, () => void, string?][] = [['Devam et', devam, 'ana'], ['Korna çal', () => { devam(); sim.korna(); }], ['“Sağa yanaşın” anonsu', () => { devam(); sim.korna(); sim.mesaj('Yunus 01', 'Sağa yanaşın, yol verin!'); sim.ses('anons'); }],
    ['Tam harita', () => { devam(); tamHarita(); }], [kaskKam ? 'Takip kamerası' : 'Kask kamerası', () => { kaskKam = !kaskKam; devam(); }]];
  if (!sim.gorev) l.push(['İhbar iste', () => { devam(); sim.cagriBekle = 0; }], ['Görev seç', gorevListesi]);
  else l.push(['Görevi yeniden dene', () => { const i = sim.gorevler.indexOf(sim.gorev!.t); sim.iptal(); basla(vardiyaModu, i); }], ['Görevi bırak', () => { sim.iptal(); devam(); }]);
  l.push(['Güvenli konuma dön', () => { guvenliKonum(); devam(); }], ['Kontroller', kontroller], ['Ayarlar', () => ayarlar(duraklatEkran)], ['Ana menü', anaMenu]);
  dugmeler(l);
}
function guvenliKonum() {
  const m = sim.motor, y = sim.yol.enYakin(m.x, m.z)!; if (sim.yayaModu) sim.yayaModu = false; sim.gecis = null;
  const s = Math.cos(y.aci - m.a) >= 0 || y.e.tek ? 0 : Math.PI, a = y.aci + s, o = y.e.gen / 4;
  m.x = y.x - Math.cos(a) * o; m.z = y.z + Math.sin(a) * o; m.a = a; m.v = 0; m.toparlan = 0;
  if (sim.gorev) sim.gorev.gosterge = 0;
}
function kontroller() {
  katman(`<h2>Kontroller</h2><p><b>Telefon:</b> Sol altta parmağını sağa-sola kaydır. Sağda GAZ ve FREN. Durunca FREN’i basılı tutarsan motor geri gider. Mavi düğme o an yapılabilecek işi gösterir. Gazdaki parmağını yukarı kaydırırsan siren açılır/kapanır; açıkken gazın yanındaki küçük düğme de kapatır.</p>
  <p><b>Yaya:</b> Sol altta sanal çubuk, sağda KOŞ ve ZIPLA. Ekranın boş yerini sürükleyerek kamerayı çevir.</p>
  <p><b>Bilgisayar:</b> WASD hareket, Shift koşma, Boşluk atlama (motorda sert fren), F bin/in, R etkileşim, T telsiz, G destek, C kamera, H korna, E siren, Q çakar, V dur ihtarı, J viu, K manuel siren (basılı), 1/2/3 siren tonu, 0 siren kapat, B arkaya bak, M harita, Esc menü, Enter kabul, X aktar, P telefon, Z ekipman (yayayken). Ayarlarda “Hareketi azalt” kamera yatışını, sarsıntıyı ve hız bulanıklığını kapatır.</p>
  <p><b>Durdurma:</b> Aracı “Kontrol et” ile doğrula, “Dur” anonsu ver, 7–27 m arkasında görüşü koru. Yeşil çubuk dolunca teslim olur; yanında dur ve teslim al.</p>`);
  dugmeler([['Geri', duraklatEkran]]);
}
function ayarlar(geri: () => void) {
  const kaydir = (k: string, ad: string, min: number, max: number, adim: number) => `<label>${ad}<input type="range" data-k="${k}" min="${min}" max="${max}" step="${adim}" value="${(A as any)[k]}"></label>`;
  const kutu = (k: string, ad: string) => `<label>${ad}<input type="checkbox" data-k="${k}" ${(A as any)[k] ? 'checked' : ''}></label>`;
  katman(`<h2>Ayarlar</h2>
  <label>Görüntü kalitesi<select data-k="kalite">${[['dusuk', 'Düşük'], ['orta', 'Orta'], ['yuksek', 'Yüksek']].map(([v, a]) => `<option value="${v}" ${A.kalite === v ? 'selected' : ''}>${a}</option>`).join('')}</select></label>
  ${kaydir('hassasiyet', 'Direksiyon hassasiyeti', 0.5, 1.8, 0.1)}${kaydir('olcek', 'Düğme boyutu', 0.85, 1.25, 0.05)}${kutu('solak', 'Solak düzeni')}${kutu('ikili', 'İki düğmeli direksiyon')}${kutu('otoGaz', 'Otomatik gaz yardımı')}${kutu('kaydirSiren', 'Gazda yukarı kaydırınca siren')}${kaydir('kaydirEsik', 'Kaydırma mesafesi', 24, 70, 2)}${kutu('otoSiren', 'Takip başlayınca siren açılsın')}${kutu('konusma', 'Sesli telsiz konuşması')}${kutu('azHareket', 'Hareketi azalt')}${kutu('sarsinti', 'Kamera sarsıntısı')}${kutu('bulanik', 'Hız bulanıklığı')}${kutu('otoKalite', 'Kaliteyi otomatik ayarla')}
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
  ${s.ek?.length ? `<p>${s.ek.map(([ad, ok]: [string, boolean]) => `${ok ? '✔' : '✖'} ${ad}`).join(' · ')}</p>` : ''}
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

const ok = new THREE.Mesh(new THREE.ConeGeometry(0.35, 0.7, 4).rotateX(Math.PI), new THREE.MeshBasicMaterial({ color: 0xff2a3a, depthTest: false })); ok.renderOrder = 9; sahne.add(ok);
let adimNefes = 0;
polisler.surucu.adimSesi = (g) => { const p = sim.yaya, q = sim.yol.enYakin(p.x, p.z); const parkta = (veri as any).parklar.some((k: any) => icinde(p.x, p.z, k.p)); ses.adim(parkta && (!q || q.d > q.e.gen / 2) ? 'cim' : q && q.d < q.e.gen / 2 ? 'asfalt' : 'beton', g); };
function icinde(x: number, z: number, p: any) { const n = Array.isArray(p[0]) ? p : []; let ic = false; for (let i = 0, j = n.length - 1; i < n.length; j = i++) if ((n[i][1] > z) !== (n[j][1] > z) && x < (n[j][0] - n[i][0]) * (z - n[i][1]) / (n[j][1] - n[i][1]) + n[i][0]) ic = !ic; return ic; }

function esle(dt: number) {
  const t = sim.t, m = sim.motor, ben = sim.yayaModu ? sim.yaya : m, gr = sim.gorev;
  const gorulen = new Set<number>();
  for (const a of sim.trafik.araclar) {
    gorulen.add(a.id);
    const binicisiz = !!a.ozel.bos, anahtar = a.id;
    let md = modeller.get(anahtar);
    if (!md) { md = a.tur === 'polis' || a.tur === 'trafik' ? polisler.aracOlustur(a.id, a.tur) : destekAraci(a.tur, motorKopya) || aracModel(a.tur, a.renk, a.en, a.boy, a.ozel); sahne.add(md.kok); modeller.set(anahtar, md); }
    if (md.surucu) md.surucu.visible = !binicisiz; // bırakılan scooter sahipsiz görünür
    md.kok.visible = uzak(a.x, a.z, ben.x, ben.z) < 280;
    if (!md.kok.visible) continue;
    md.kok.position.set(a.x, 0, a.z); md.kok.rotation.y = a.a;
    md.guncelle({ fren: a.fren, sinyal: a.sinyal, gece: dunya.geceMi, t: t + a.id, v: a.v, cakar: !!a.ozel.acil || sim.destek.liste.some((e) => e.arac === a && e.durum !== 'ayriliyor') } as any);
  }
  for (const [id, md] of modeller) if (!gorulen.has(id)) { sahne.remove(md.kok); modeller.delete(id); polisler.araclar.delete(id); }

  const yg = new Set<number>();
  for (const y of sim.yayalar.liste) {
    yg.add(y.id);
    let md = yayaModel.get(y.id);
    if (!md) { md = Object.assign(insan(y.renk), { faz: y.id }); sahne.add(md.kok); yayaModel.set(y.id, md); }
    const d = uzak(y.x, y.z, ben.x, ben.z); md.kok.visible = d < 130;
    if (!md.kok.visible) continue;
    const yuruyor = y.bekle <= 0 && !(y.gecis && !y.yolda);
    md.faz += dt * (y.kacis > 0 ? 12 : y.v * 4.5); md.kok.position.set(y.x, 0, y.z); md.kok.rotation.y = y.a; md.yuru(md.faz, yuruyor ? (y.kacis > 0 ? 3.5 : y.v) : 0);
    md.bas.rotation.set(0, y.bekle > 0 && !y.tepki ? Math.sin(t * 0.7 + y.id) * 0.8 : 0, 0);
    const telefonda = y.tepki === 'telefon' || y.id % 9 === 0;
    if (telefonda) { md.kol[1].rotation.set(-0.5, 0, -0.15); md.kol[0].rotation.x *= 0.4; if (y.tepki === 'telefon') md.kol[1].rotation.set(-1.5, 0, 0.1); else md.kol[1].rotation.set(-2.5, 0, 0.35); }
    else md.kol[1].rotation.z = 0;
  }
  for (const [id, md] of yayaModel) if (!yg.has(id)) { sahne.remove(md.kok); yayaModel.delete(id); }

  olayCiz(dt, ben);
  // oyuncu ve ekipler
  const hedef = sim.kacak || (gr?.gorunur ? gr.hedef : null);
  // boştayken başını yakındaki sese çevirir
  let bak: [number, number] | null = hedef ? [hedef.x, hedef.z] : null;
  if (!bak && sim.yayaModu) { let d = 9; for (const a of sim.trafik.araclar) { const u = uzak(a.x, a.z, ben.x, ben.z); if (u < d && a.v > 2) { d = u; bak = [a.x, a.z]; } } }
  polisler.guncelle(dt, { fren: giris.fren > 0 || giris.sert ? 1 : 0, gaz: sim.motor.gazY, bakis: hedef ? aciFark(Math.atan2(hedef.x - m.x, hedef.z - m.z), m.a) : 0, kask: kaskKam && !sim.yayaModu && !sim.gecis && mod !== 'menu', gizle: mod === 'nisan' || (mod === 'kamera' && sim.yayaModu), gece: dunya.geceMi, parlaklik: A.parlaklik, bakHedef: bak });
  // destek sireni
  let sm = 1e9, sy = 0;
  for (const e of sim.destek.liste) if (e.durum === 'yolda') { const d = uzak(e.arac.x, e.arac.z, ben.x, ben.z); if (d < sm) { sm = d; sy = Math.sin(aciFark(kamA, Math.atan2(e.arac.x - ben.x, e.arac.z - ben.z))); } }
  ses.uzakSiren(mod === 'oyun' ? sm : 1e9, sy, t);
  if (sim.yayaModu && sim.yaya.guc < 0.45 && (adimNefes -= dt) <= 0) { adimNefes = 0.55 + sim.yaya.guc; ses.nefes(1 - sim.yaya.guc); }
  if (Math.random() < dt / 14 && mod === 'oyun') ses.cal('uzak-korna');
  // takip işareti: yalnız doğrulanmış ve görünen hedef
  const h = sim.kacak || gr?.hedef;
  ok.visible = !!(h && gr && gr.gorunur && (gr.dogrulandi || gr.durum === 'eskort'));
  if (ok.visible) { ok.position.set(h!.x, 2.9 + Math.sin(t * 4) * 0.15, h!.z); ok.scale.setScalar(Math.max(1, uzak(h!.x, h!.z, ben.x, ben.z) / 30)); }
  ok.rotation.y = t * 2;
}

// olaya ait kişiler, çanta ve park işaretleri
const olayKisi = new Map<string, Insan & { faz: number }>(), parkModel = new Map<number, THREE.Group>();
let cantaModel: THREE.Group | null = null;
function olayCiz(dt: number, ben: { x: number; z: number }) {
  const o = sim.gorev?.olay, var_ = new Set<string>();
  for (const k of o?.kisiler ?? []) {
    const anahtar = k.id + k.model; var_.add(anahtar);
    let md = olayKisi.get(anahtar);
    if (!md) {
      md = Object.assign(insan(k.id, false, k.model), { faz: 0 }); sahne.add(md.kok); olayKisi.set(anahtar, md);
      if (k.canta !== undefined) { const c = canta(k.canta); c.position.set(-0.34, 0.75, 0); md.kok.add(c); }
    }
    md.kok.visible = uzak(k.x, k.z, ben.x, ben.z) < 130; md.faz += dt * k.v * 4.5;
    md.kok.position.set(k.x, 0, k.z); md.kok.rotation.y = k.a; md.yuru(md.faz, k.v);
    if (k.eller) { md.kol[0].rotation.set(0, 0, 2.6); md.kol[1].rotation.set(0, 0, -2.6); }
  }
  for (const [a, md] of olayKisi) if (!var_.has(a)) { sahne.remove(md.kok); olayKisi.delete(a); }
  const c = o?.canta;
  if (c && c.durum !== 'alindi') {
    if (!cantaModel) { cantaModel = canta(c.renk); sahne.add(cantaModel); }
    const k = sim.kacak;
    if (c.durum === 'elde' && k) cantaModel.position.set(k.x - Math.cos(k.a) * 0.34, 0.75, k.z + Math.sin(k.a) * 0.34);
    else cantaModel.position.set(c.x, 0.02, c.z);
  } else if (cantaModel) { sahne.remove(cantaModel); cantaModel = null; }
  const pv = new Set<number>();
  for (const p of sim.parklar) {
    pv.add(p.episode);
    let md = parkModel.get(p.episode);
    if (!md) { md = parkIsareti(p.ihlal, p.bolge, p.tabela); sahne.add(md); parkModel.set(p.episode, md); }
  }
  for (const [e, md] of parkModel) if (!pv.has(e)) { sahne.remove(md); parkModel.delete(e); }
}

// ---------------- telefon ----------------
const telefon = new Telefon({
  sim, ses, cizer, sahne, katman: $('katman'), sokak: () => $('sokak').textContent || 'Ara sokak',
  ac: (kamerada) => { mod = kamerada ? 'kamera' : 'form'; girisSifirla(); goster(false); },
  kapat: () => devam(),
});
function telefonAc() { if (mod !== 'oyun') return; if (!telefon.kullanilabilir()) return sim.mesaj('Sistem', 'Telefon için dur ya da motordan in.'); telefon.ana(); }

const silah = new Silah({ sim, ses, sahne, katman: $('katman'), ac: () => { mod = 'nisan'; girisSifirla(); goster(false); }, kapat: () => devam() });
function silahAc() { if (mod !== 'oyun') return; const n = silah.engel(); if (n) return sim.mesaj('Sistem', n); silah.ac(); }

// ---------------- kamera ----------------
let kamA = sim.motor.a, sarsinti = 0, kamIvme = 0, onceV = 0, kamYatis = 0;
const kamP = new THREE.Vector3(), kamB = new THREE.Vector3(), kamBak = new THREE.Vector3();
let kamGecis = 0, onceMod = false;
function kameraAdim(dt: number) {
  const m = sim.motor, dik = innerHeight > innerWidth, hiz = Math.abs(m.v);
  let fov = (dik ? 74 : 58) + (A.azHareket ? 0 : Math.min(dik ? 18 : 14, hiz * 0.6));
  if (mod === 'menu') {
    const a = m.a + Math.PI * 0.74 + Math.sin(performance.now() / 6500) * 0.35;
    fov = dik ? 58 : 44;
    kamera.position.set(m.x + Math.sin(a) * 3.7, 1.35, m.z + Math.cos(a) * 3.7); kamera.lookAt(m.x - (dik ? 0 : Math.cos(a) * 1.15), dik ? 0.5 : 0.8, m.z + (dik ? 0 : Math.sin(a) * 1.15));
  } else {
    const gc = sim.gecis, yayada = sim.yayaModu && !gc || gc?.tur === 'yaklas' || (gc?.tur === 'in' && gc.t > 1.2) || (gc?.tur === 'bin' && gc.t < 1.3);
    const p = sim.yayaModu && gc?.tur !== 'bin' ? sim.yaya : m;
    if ((yorungeT -= dt) <= 0 && !parmak.size) { yorunge += -yorunge * Math.min(1, dt * 3); kamPitch += -kamPitch * Math.min(1, dt * (sim.yayaModu ? 0 : 3)); }
    const telsizde = polisler.surucu.telsizElde;
    const hedefA = yayada ? (gc ? m.a : yayaKam) : m.a - m.dire * 0.16 + (giris.arka ? Math.PI : 0) + yorunge;
    kamA += aciFark(hedefA, kamA) * Math.min(1, dt * (giris.arka ? 20 : gc ? 2.2 : yayada ? 12 : 6.5));
    // hızlanınca kamera geride kalır, frende yaklaşır
    const ivme = dt > 0 ? (m.v - onceV) / dt : 0; onceV = m.v;
    kamIvme += (sinirla(ivme * 0.075, -0.55, 0.5) - kamIvme) * Math.min(1, dt * 3.5);
    kamYatis += (m.yatis - kamYatis) * Math.min(1, dt * 6);
    const s = Math.sin(kamA), c = Math.cos(kamA);
    if (kaskKam && !sim.yayaModu && !gc) {
      const ba = m.a + (giris.arka ? Math.PI : 0) + yorunge, yan = Math.sin(-kamYatis) * 1.45, ger = 0.26;
      kamera.position.set(m.x - Math.sin(m.a) * ger - Math.cos(m.a) * yan, 1.62 * Math.cos(kamYatis) - m.yunuslama * 0.6, m.z - Math.cos(m.a) * ger + Math.sin(m.a) * yan);
      kamera.lookAt(m.x + Math.sin(ba) * 12, -1.6 - m.yunuslama * 6 - kamPitch * 8, m.z + Math.cos(ba) * 12); kamera.rotateZ(A.azHareket ? 0 : kamYatis * 0.25); fov += 6;
    } else {
      const yv = sim.yaya.v;
      let geri = yayada ? (telsizde ? 2.2 : 3.2 + yv * 0.08) : 4.4 + (A.azHareket ? 0 : kamIvme + hiz * 0.008);
      const tam = geri, kutular = sim.kutular();
      // duvara ve araca girmez: öne gelir
      const dolu = (u: number) => !sim.yol.gorur(p.x, p.z, p.x - s * (u + 0.4), p.z - c * (u + 0.4)) || kutular.some((k) => k.en > 1.2 && daireKutu(p.x - s * u, p.z - c * u, 0.3, k));
      while (geri > 1.2 && dolu(geri)) geri -= 0.3;
      const omuz = yayada ? (telsizde ? 0.75 : 0.55) : 0, yuk = (yayada ? (telsizde ? 1.8 : 2.05) : 1.92) + (tam - geri) * 0.3 + kamPitch * 3.2;
      const bob = yayada && A.sarsinti && yv > 2.5 ? Math.abs(Math.sin(sim.t * yv * 1.7)) * 0.022 : 0;
      kamP.set(p.x - s * geri - c * omuz, yuk + bob, p.z - c * geri + s * omuz);
      kamB.set(p.x + s * (yayada ? 2.5 : 4.5) - c * omuz, (yayada ? 1.3 : 1.12) - kamPitch * 0.6, p.z + c * (yayada ? 2.5 : 4.5) + s * omuz);
      // biriyle ilgilenirken kamera yandan ikisini birlikte gösterir; arabanın içine girmez
      const kisi = sim.asayis.kisi, isl = sim.asayis.islem, karsi = kisi && kisi.durum !== 'arabada' && kisi.durum !== 'gidiyor' ? kisi : isl?.arac;
      const ikili = yayada && !gc && !telsizde && !!karsi && sim.yaya.v < 1.5 && uzak(p.x, p.z, karsi.x, karsi.z) < (kisi ? 3.5 : 5);
      if (ikili) {
        const ox = (p.x + karsi!.x) / 2, oz = (p.z + karsi!.z) / 2, hat = Math.atan2(p.x - karsi!.x, p.z - karsi!.z);
        const uz = dik ? 4.6 : kisi ? 3.4 : 4.6, dolu = (x: number, z: number) => !sim.yol.gorur(ox, oz, x, z) || kutular.some((k) => daireKutu(x, z, 0.5, k));
        const acilar = kisi ? [1.45, -1.45, 1.0, -1.0, 0.5, -0.5] : [0.75, -0.75, 0.35, -0.35, 1.2, -1.2, 0];
        const aci = acilar.find((a) => !dolu(ox + Math.sin(hat + a) * uz, oz + Math.cos(hat + a) * uz)) ?? 0;
        kamP.set(ox + Math.sin(hat + aci) * uz, kisi ? 1.85 : 2.5, oz + Math.cos(hat + aci) * uz);
        kamB.set(ox, kisi ? 1.15 : 0.9, oz); kamGecis = Math.max(kamGecis, 0.4); fov = dik ? 66 : 50;
      }
      // mod değişirken kamera sıçramadan süzülür
      if (gc || onceMod !== yayada) kamGecis = 1.2;
      onceMod = yayada;
      if (kamGecis > 0) { kamGecis -= dt; const k = Math.min(1, dt * 5); kamera.position.lerp(kamP, k); kamBak.lerp(kamB, k); }
      else { kamera.position.copy(kamP); kamBak.copy(kamB); }
      kamera.lookAt(kamBak);
      if (!yayada && !A.azHareket) kamera.rotateZ(kamYatis * 0.25);
      if (yayada && !ikili) fov = (dik ? 70 : 54) + yv * 1.6;
    }
    if (A.sarsinti && !A.azHareket) {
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
  s.destek = sim.destek.liste.filter((e) => e.durum !== 'ayriliyor').map((e) => [e.arac.x, e.arac.z, e.tur === 'ambulans' ? '+' : e.tur === 'cekici' ? 'Ç' : e.tur === 'yunus' ? 'Y' : 'P']);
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
  $('siren-gaz').classList.toggle('gizli', !sim.siren || sim.yayaModu);
  const gd = sim.gorev as any;
  if (A.otoSiren && gd && (gd.durum === 'takip' || gd.durum === 'kacis') && !gd.sirenKapali && !gd.otoSirenAcildi && !sim.yayaModu) { gd.otoSirenAcildi = true; sim.sirenAc(true); }
  if (sim.motor.vites !== sonVites) { if (sim.motor.vites > sonVites && !sim.yayaModu) ses.cal('vites'); sonVites = sim.motor.vites; }
  if (giris.fren && !sonFren && sim.motor.v > 11 && !sim.yayaModu) ses.cal('fren');
  sonFren = !!giris.fren;
  $('siren').classList.toggle('acik', sim.siren); $('cakar').classList.toggle('acik', sim.cakar);
  ustTuslar();
  $('islem').classList.toggle('motorda', !sim.yayaModu);
  if (datBasili) sim.kornaT = 1;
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
  if (g && g.durum !== 'cagri' && g.olay && !g.olay.devir) {
    const h = sim.kacak, y = h ? [h.x, h.z] : g.olay.yer, d = Math.round(uzak(y[0], y[1], p.x, p.z));
    yaziKoy(k, `<h4>${g.t.ad}</h4>${h && !g.gorunur ? '🔍 görüş yok' : `📍 ${d} m`}<br>${g.olay.metin}${h ? `<div class="cubuk"><i style="width:${Math.round(g.yakalaT * 100)}%"></i></div>` : ''}`);
  } else if (g && g.durum !== 'cagri') {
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
  // bağlamsal düğmeler
  const gc = sim.gecis, yaya = sim.yayaModu && !gc;
  const e = sim.eylem().tur;
  eylemTuru = gc ? '' : e || (yaya && sim.kacak ? 'kos' : '');
  const b = $('eylem');
  b.classList.toggle('gizli', !eylemTuru);
  const html = { olay: sim.eylem().etiket ?? '', kontrol: 'Kontrol et', dur: '📢 “Dur” anonsu', teslim: 'Teslim al', yakala: `${sim.kacak?.durum === 'teslim' ? 'Kelepçele' : 'Yakala'} (basılı tut)<i style="width:${(g?.yakalaT || 0) * 100}%"></i>`, kos: 'Koş / yakala (basılı tut)' }[eylemTuru] || '';
  if (html !== sonHtml) { sonHtml = html; b.innerHTML = html; }
  const binebilir = yaya && uzak(sim.yaya.x, sim.yaya.z, m.x, m.z) < 3, inebilir = !sim.yayaModu && !gc && Math.abs(m.v) < 0.5;
  $('inbin').classList.toggle('gizli', !(binebilir || inebilir));
  yaziKoy($('inbin'), binebilir ? 'Motora bin' : 'Motordan in');
  const sec = sim.asayis.secenekler(), panel = $('islem');
  panel.classList.toggle('gizli', !sec.liste.length);
  yaziKoy(panel.firstElementChild as HTMLElement, sec.baslik);
  yaziKoy(panel.lastElementChild as HTMLElement, sec.liste.map((o) => `<button data-id="${o.id}">${o.ad}</button>`).join(''));
  panel.classList.toggle('cok', sec.liste.length > 4);
  if (!$('kumanda').classList.contains('gizli')) { if (sim.yayaModu) $('kumanda').classList.add('gizli'); else kumandaCiz(); }
  $('kumanda-ac').classList.toggle('gizli', sim.yayaModu);
  $('yaya-dugme').classList.toggle('gizli', !yaya);
  $('silah-ac').classList.toggle('gizli', !yaya || !!silah.engel());
  $('ust-sag').classList.toggle('yaya', sim.yayaModu);
  $('korna-hizli').classList.toggle('gizli', sim.yayaModu);
  $('gosterge').classList.toggle('yaya', yaya);
  if (yaya) { ($('devir').firstElementChild as HTMLElement).style.width = `${Math.round(sim.yaya.guc * 100)}%`; $('durum').textContent = sim.yaya.yorgun ? 'NEFESLEN' : 'DAYANIKLILIK'; }
  $('pedal').classList.toggle('gizli', sim.yayaModu || !!gc);
  $('ikili').classList.toggle('gizli', !A.ikili || sim.yayaModu || !!gc); $('direksiyon').classList.toggle('gizli', !!gc || (A.ikili && !sim.yayaModu));
  yaziKoy($('destek-durum'), sim.destek.liste.filter((x) => x.durum !== 'ayriliyor').map((x) => `<div>${EKIPLER[x.tur].ad}: ${x.durum === 'yolda' ? `${x.t < 4 ? 'kabul etti' : 'yolda'} · ~${x.eta} sn · ${Math.round(x.kalan)} m` : x.durum === 'olayda' ? (x.t < 6 ? 'olay yerinde' : 'görevde') : 'göreve dönüyor'}</div>`).join(''));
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
  giris.kos = dokKos || dokEylemKos || k('ShiftLeft', 'ShiftRight');
  giris.yakala = dokYakala || k('KeyR');
  giris.arka = k('KeyB');
  giris.kam = yayaKam;
  // "Koş / yakala" basılıyken çubuk boşsa şüpheliye kendisi koşar
  const kc = sim.kacak;
  if (sim.yayaModu && !sim.gecis && dokEylemKos && kc && !giris.ix && !giris.iz) {
    const d = uzak(sim.yaya.x, sim.yaya.z, kc.x, kc.z);
    giris.kam = Math.atan2(kc.x - sim.yaya.x, kc.z - sim.yaya.z); giris.iz = d > 1.2 ? 1 : 0; giris.kos = d > 2.5;
    yayaKam += aciFark(giris.kam, yayaKam) * 0.05;
  }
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
  const calisiyor = mod === 'oyun' || mod === 'menu' || mod === 'kamera' || mod === 'nisan';
  if (calisiyor) {
    girisOku();
    birikim += dt;
    let n = 0;
    while (birikim >= AYAR.adim && n++ < 8) {
      birikim -= AYAR.adim;
      if (mod === 'oyun') { (giris as any).zipla = ziplaIste; ziplaIste = false; sim.adim(AYAR.adim, giris); }
      else if (mod === 'menu') { // menüde şehir yaşar, görev ilerlemez
        sim.trafik.oyuncu = { x: sim.motor.x, z: sim.motor.z, a: sim.motor.a, v: 0, ex: 1e9 }; sim.trafik.bakis = sim.motor.a; sim.trafik.siren = false;
        sim.t += AYAR.adim; sim.trafik.adim(AYAR.adim); sim.yayalar.adim(AYAR.adim, sim.trafik);
        if (Math.floor(sim.t) !== Math.floor(sim.t - AYAR.adim)) { sim.trafik.doldur(sim.trafikSayi); sim.yayalar.uret(sim.motor.x, sim.motor.z, sim.yayaSayi, 25); }
      }
      if ((mod as Mod) === 'sonuc') break;
    }
    if (n >= 8) birikim = 0;
    const p = sim.yayaModu ? sim.yaya : sim.motor;
    if (mod === 'kamera') telefon.yerlestir();
    silah.adim(dt, mod === 'nisan');
    dunya.gece(!!(sim.gorev?.t.gece && sim.gorev.durum !== 'cagri'));
    if (mod !== 'durak') canli.adim(dt, { x: p.x, z: p.z, v: sim.yayaModu ? sim.yaya.v : Math.abs(sim.motor.v), siren: sim.siren }, A.kalite === 'dusuk');
    if ((akisT -= dt) <= 0) { akisT = 0.15; dunya.akis(p.x, p.z); }
    if ((lambaT -= dt) <= 0) { lambaT = 0.25; dunya.lambaGuncelle((d, a) => sim.trafik.lamba(d, a)); }
    esle(dt); kameraAdim(dt); dunya.golgeTakip(p.x, p.z);
    if (mod === 'oyun') { hud(dt); ses.guncelle(sim.motor.v, sim.motor.gazY, sim.siren, sim.t, true, sim.motor.devir, sim.motor.kayma); }
    else ses.guncelle(0, 0, false, sim.t, mod === 'menu');
    zaman.value = sim.t; cizer.info.reset();
    if (mod === 'oyun') { lastikIzi(); kaliteBak(dt); }
    if (mod === 'kamera') cizer.render(sahne, telefon.kamera);
    else if (mod === 'nisan') cizer.render(sahne, silah.kamera);
    else if (A.kalite === 'dusuk') cizer.render(sahne, kamera);
    else son.ciz(cizer, sahne, kamera, mod === 'oyun' && A.bulanik && !A.azHareket && !sim.yayaModu ? sinirla((Math.abs(sim.motor.v) - 10) / 24, 0, 1) * 0.085 : 0, dunya.geceMi);
  }
}
cizer.shadowMap.type = THREE.PCFShadowMap;
cizer.info.autoReset = false;
$('katman').innerHTML = '';
ayarUygula(); anaMenu(); boyut();
requestAnimationFrame(dongu);
(window as any).__oyun = { ses, telefon, telefonAc, silah, silahAc, sim, dunya, cizer, canli, polisler, kamera, get mod() { return mod; }, basla };
