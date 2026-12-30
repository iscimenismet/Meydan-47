// OSM (Overpass JSON ya da .osm XML) -> data/bolge.json
// Kullanım: node tools/isle.mjs [girdi]
import { readFileSync, writeFileSync } from 'node:fs';
const girdi = process.argv[2] || 'data/adana-osm.json';
const LAT0 = 36.9968, LON0 = 35.3230;
const KX = Math.cos(LAT0 * Math.PI / 180) * 111320, KZ = 110574;
const yuv = (v) => Math.round(v * 10) / 10;

function oku(yol) {
  const m = readFileSync(yol, 'utf8');
  if (!m.trimStart().startsWith('<')) return JSON.parse(m);
  const els = [], oz = (s) => Object.fromEntries([...s.matchAll(/([\w:]+)="([^"]*)"/g)].map((a) => [a[1], a[2]]));
  for (const b of m.matchAll(/<(node|way)\b([^>]*?)(\/>|>([\s\S]*?)<\/\1>)/g)) {
    const a = oz(b[2]), ic = b[4] || '';
    const tags = Object.fromEntries([...ic.matchAll(/<tag k="([^"]*)" v="([^"]*)"/g)].map((t) => [t[1], t[2].replace(/&apos;/g, "'").replace(/&quot;/g, '"').replace(/&amp;/g, '&')]));
    if (b[1] === 'node') els.push({ type: 'node', id: +a.id, lat: +a.lat, lon: +a.lon, tags });
    else els.push({ type: 'way', id: +a.id, nodes: [...ic.matchAll(/<nd ref="(\d+)"/g)].map((n) => +n[1]), tags });
  }
  return { elements: els, osm3s: {} };
}

const ham = oku(girdi);
const dugum = new Map(), yollar = [];
for (const e of ham.elements) {
  if (e.type === 'node') {
    const o = dugum.get(e.id) || { x: (e.lon - LON0) * KX, z: -(e.lat - LAT0) * KZ, tags: {} };
    if (e.tags) Object.assign(o.tags, e.tags);
    dugum.set(e.id, o);
  } else if (e.type === 'way') yollar.push(e);
}

const SINIF = { trunk: 0, trunk_link: 0, primary: 1, primary_link: 1, secondary: 2, secondary_link: 2, tertiary: 3, tertiary_link: 3, unclassified: 4, residential: 4, living_street: 4, service: 5 };
const motorlu = yollar.filter((w) => {
  const t = w.tags || {};
  return t.highway in SINIF && !['private', 'no'].includes(t.access) && t.area !== 'yes' && t.tunnel !== 'yes' && !['parking_aisle', 'driveway'].includes(t.service)
    && w.nodes.every((n) => dugum.has(n));
});

// kavşak düğümleri: birden çok yolun paylaştığı ya da yol ucu olan düğümler
const kullanim = new Map();
for (const w of motorlu) w.nodes.forEach((n, i) => kullanim.set(n, (kullanim.get(n) || 0) + (i === 0 || i === w.nodes.length - 1 ? 2 : 1)));
let kenarlar = [];
for (const w of motorlu) {
  const t = w.tags, sinif = SINIF[t.highway];
  const tek = t.oneway === '-1' ? -1 : (t.oneway === 'yes' || t.junction === 'roundabout' ? 1 : 0);
  const serit = parseInt(t.lanes) || 0;
  let gen = [11, tek ? 9 : 13, tek ? 8.4 : 11, 8.4, tek ? 6.4 : 7.2, 4.6][sinif];
  if (serit) gen = Math.max(4.6, Math.min(16, serit * 3.1 + 0.8));
  if (t.highway.endsWith('_link')) gen = 5.5;
  let bas = 0;
  for (let i = 1; i < w.nodes.length; i++) {
    if (kullanim.get(w.nodes[i]) >= 2 || i === w.nodes.length - 1) {
      let ns = w.nodes.slice(bas, i + 1);
      if (tek === -1) ns.reverse();
      kenarlar.push({ a: ns[0], b: ns[ns.length - 1], ns, sinif, tek: tek ? 1 : 0, gen, ad: t.name || '', tahmin: !serit });
      bas = i;
    }
  }
}

// en büyük güçlü bağlı bileşen (tek yönlere uyarak her yerden her yere gidilebilsin)
function bilesen(ks) {
  const g = new Map(), tg = new Map();
  const ekle = (m, a, b) => { if (!m.has(a)) m.set(a, []); m.get(a).push(b); if (!m.has(b)) m.set(b, []); };
  for (const k of ks) { ekle(g, k.a, k.b); ekle(tg, k.b, k.a); if (!k.tek) { ekle(g, k.b, k.a); ekle(tg, k.a, k.b); } }
  const gorulen = new Set(), sira = [];
  for (const s of g.keys()) {
    if (gorulen.has(s)) continue;
    gorulen.add(s);
    const yg = [[s, 0]];
    while (yg.length) {
      const u = yg[yg.length - 1], v = g.get(u[0])[u[1]++];
      if (v === undefined) { sira.push(u[0]); yg.pop(); } else if (!gorulen.has(v)) { gorulen.add(v); yg.push([v, 0]); }
    }
  }
  const atanan = new Set(); let en = new Set();
  for (let i = sira.length - 1; i >= 0; i--) {
    if (atanan.has(sira[i])) continue;
    const c = new Set([sira[i]]), yg = [sira[i]]; atanan.add(sira[i]);
    while (yg.length) for (const v of tg.get(yg.pop())) if (!atanan.has(v)) { atanan.add(v); c.add(v); yg.push(v); }
    if (c.size > en.size) en = c;
  }
  return en;
}
const oncekiSayi = kenarlar.length;
const scc = bilesen(kenarlar);
kenarlar = kenarlar.filter((k) => scc.has(k.a) && scc.has(k.b));

const kimlik = new Map(), N = [];
const dno = (id) => { if (!kimlik.has(id)) { kimlik.set(id, N.length); const d = dugum.get(id); N.push([yuv(d.x), yuv(d.z)]); } return kimlik.get(id); };
const adlar = [''];
const E = kenarlar.map((k) => {
  let ad = adlar.indexOf(k.ad); if (ad < 0) { ad = adlar.length; adlar.push(k.ad); }
  return [dno(k.a), dno(k.b), k.sinif, k.tek, yuv(k.gen), ad, k.ns.flatMap((n) => [yuv(dugum.get(n).x), yuv(dugum.get(n).z)])];
});

// yol parçaları için ızgara (çakışma sınaması)
const HUCRE = 40, izgara = new Map();
for (const e of E) {
  const p = e[6];
  for (let i = 0; i + 3 < p.length; i += 2) {
    const s = [p[i], p[i + 1], p[i + 2], p[i + 3], e[4] / 2];
    for (let gx = Math.floor((Math.min(s[0], s[2]) - 20) / HUCRE); gx <= Math.floor((Math.max(s[0], s[2]) + 20) / HUCRE); gx++)
      for (let gz = Math.floor((Math.min(s[1], s[3]) - 20) / HUCRE); gz <= Math.floor((Math.max(s[1], s[3]) + 20) / HUCRE); gz++) {
        const a = gx + ',' + gz; if (!izgara.has(a)) izgara.set(a, []); izgara.get(a).push(s);
      }
  }
}
function yolaUzaklik(x, z) { // asfalt kenarına uzaklık (negatifse yolun üstünde)
  let en = 99;
  for (const [ax, az, bx, bz, yg] of izgara.get(Math.floor(x / HUCRE) + ',' + Math.floor(z / HUCRE)) || []) {
    const dx = bx - ax, dz = bz - az, t = Math.max(0, Math.min(1, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz || 1)));
    en = Math.min(en, Math.hypot(x - ax - dx * t, z - az - dz * t) - yg);
  }
  return en;
}
const icinde = (x, z, p) => {
  let ic = false;
  for (let i = 0, j = p.length - 2; i < p.length; j = i, i += 2)
    if ((p[i + 1] > z) !== (p[j + 1] > z) && x < (p[j] - p[i]) * (z - p[i + 1]) / (p[j + 1] - p[i + 1]) + p[i]) ic = !ic;
  return ic;
};
const halka = (w) => w.nodes.slice(0, -1).filter((n) => dugum.has(n)).flatMap((n) => [yuv(dugum.get(n).x), yuv(dugum.get(n).z)]);

const parklar = yollar.filter((w) => w.tags && (w.tags.leisure === 'park' || /grass|recreation|cemetery/.test(w.tags.landuse || ''))).map((w) => ({ ad: w.tags.name || '', p: halka(w) })).filter((p) => p.p.length > 5);
const sular = yollar.filter((w) => w.tags && w.tags.natural === 'water').map((w) => halka(w)).filter((p) => p.length > 5);

let tohum = 47; const rast = () => (tohum = (tohum * 16807) % 2147483647) / 2147483647;
const binalar = []; let atilan = 0;
for (const w of yollar) {
  if (!w.tags?.building) continue;
  const p = halka(w); if (p.length < 6) continue;
  let temiz = true;
  for (let i = 0; i < p.length && temiz; i += 2) {
    const j = (i + 2) % p.length, n = Math.ceil(Math.hypot(p[j] - p[i], p[j + 1] - p[i + 1]) / 2) || 1;
    for (let s = 0; s < n; s++) if (yolaUzaklik(p[i] + (p[j] - p[i]) * s / n, p[i + 1] + (p[j + 1] - p[i + 1]) * s / n) < 0.6) { temiz = false; break; }
  }
  if (!temiz) { atilan++; continue; }
  const kat = parseInt(w.tags['building:levels']) || 3 + Math.floor(rast() * 6);
  binalar.push({ h: yuv(Math.min(kat, 16) * 3.1), p, k: w.tags['building:levels'] ? 1 : 0 });
}

// Boş parsellere temsili apartman (OSM bina kapsamı seyrek). [x,z,genişlik,derinlik,açı,yükseklik]
const uretilen = [], dolu = new Map(), DH = 30;
const engel = [...binalar.map((b) => b.p), ...parklar.map((p) => p.p), ...sular];
const engelKutu = engel.map((p) => { let a = 1e9, b = 1e9, c = -1e9, d = -1e9; for (let i = 0; i < p.length; i += 2) { a = Math.min(a, p[i]); c = Math.max(c, p[i]); b = Math.min(b, p[i + 1]); d = Math.max(d, p[i + 1]); } return [a, b, c, d, p]; });
function bosMu(x, z) {
  if (yolaUzaklik(x, z) < 2.6) return false;
  for (const [a, b, c, d, p] of engelKutu) if (x > a - 1 && x < c + 1 && z > b - 1 && z < d + 1 && icinde(x, z, p)) return false;
  for (const u of dolu.get(Math.floor(x / DH) + ',' + Math.floor(z / DH)) || []) {
    const dx = x - u[0], dz = z - u[1], c = Math.cos(u[4]), s = Math.sin(u[4]);
    if (Math.abs(dx * c + dz * s) < u[2] / 2 + 0.6 && Math.abs(-dx * s + dz * c) < u[3] / 2 + 0.6) return false;
  }
  return true;
}
for (const e of [...E].sort((a, b) => a[2] - b[2])) {
  const p = e[6];
  for (let i = 0; i + 3 < p.length; i += 2) {
    const dx = p[i + 2] - p[i], dz = p[i + 3] - p[i + 1], L = Math.hypot(dx, dz); if (L < 9) continue;
    const ux = dx / L, uz = dz / L, aci = Math.atan2(uz, ux);
    for (const yan of [-1, 1]) {
      for (let s = 2; s < L - 4;) {
        const gen = Math.min(9 + rast() * 9, L - s), der = 8 + rast() * 5, uzak = e[4] / 2 + 3.2 + der / 2;
        const x = p[i] + ux * (s + gen / 2) - uz * yan * uzak, z = p[i + 1] + uz * (s + gen / 2) + ux * yan * uzak;
        let ok = gen > 6 && Math.abs(x) < 1350 && Math.abs(z) < 1350;
        for (let a = -2; a <= 2 && ok; a++) for (let b = -2; b <= 2 && ok; b++) {
          const lx = a / 4 * gen, lz = b / 4 * der;
          if (!bosMu(x + lx * ux - lz * uz, z + lx * uz + lz * ux)) ok = false;
        }
        if (ok) {
          const u = [yuv(x), yuv(z), yuv(gen - 0.3), yuv(der), Math.round(aci * 1000) / 1000, yuv(3.1 * (3 + Math.floor(rast() * 7)))];
          uretilen.push(u);
          const r = Math.ceil((gen + der) / 2 / DH);
          for (let gx = -r; gx <= r; gx++) for (let gz = -r; gz <= r; gz++) { const a = (Math.floor(x / DH) + gx) + ',' + (Math.floor(z / DH) + gz); if (!dolu.has(a)) dolu.set(a, []); dolu.get(a).push(u); }
          s += gen;
        } else s += 4;
      }
    }
  }
}

const isaret = (tur) => [...dugum.values()].filter((d) => d.tags.highway === tur).map((d) => [yuv(d.x), yuv(d.z)]);
const cikti = {
  bilgi: {
    kaynak: 'OpenStreetMap (Overpass API)', tarih: ham.osm3s?.timestamp_osm_base || '', lisans: 'ODbL 1.0 — © OpenStreetMap contributors',
    merkez: [LAT0, LON0], sinir: { guney: 36.989, bati: 35.313, kuzey: 37.008, dogu: 35.337 },
    islem: { kenarOnce: oncekiSayi, kenar: E.length, dugum: N.length, gercekBina: binalar.length, yolaTasanBinaAtildi: atilan, temsiliBina: uretilen.length, genislikTahminli: kenarlar.filter((k) => k.tahmin).length },
  },
  alan: [(35.313 - LON0) * KX, -(37.008 - LAT0) * KZ, (35.337 - LON0) * KX, -(36.989 - LAT0) * KZ].map(yuv),
  adlar, N, E, binalar, uretilen, parklar, sular,
  isik: isaret('traffic_signals'), gecit: isaret('crossing'), durak: isaret('bus_stop'),
  agac: [...dugum.values()].filter((d) => d.tags.natural === 'tree').map((d) => [yuv(d.x), yuv(d.z)]),
};
writeFileSync('data/bolge.json', JSON.stringify(cikti));
console.log(cikti.bilgi.islem, (JSON.stringify(cikti).length / 1024 | 0) + ' KB');
console.log(adlar.length, 'sokak adı', parklar.filter((p) => p.ad).map((p) => p.ad + ' ' + Math.round(p.p[0]) + ',' + Math.round(p.p[1])).join(' | '));
