// Özgün 3B modeller: araçlar, polis motosikleti, ekip ve yayalar. Tümü koddan üretilir; +z öne bakar.
import * as THREE from 'three';
import { Kur, yazi } from './geo.ts';

export const MAT = new THREE.MeshLambertMaterial({ vertexColors: true });
const onbellek = new Map<string, THREE.BufferGeometry>();
function geo(ad: string, f: (k: Kur) => void) { let g = onbellek.get(ad); if (!g) { const k = new Kur(); f(k); onbellek.set(ad, g = k.geo()); } return g; }
export function parca(ad: string, f: (k: Kur) => void, mat: THREE.Material = MAT) { const m = new THREE.Mesh(geo(ad, f), mat); m.castShadow = true; return m; }
const isik = (renk: number) => new THREE.MeshBasicMaterial({ color: renk });
const STOP = isik(0x7a0c0c), STOP_A = isik(0xff2a1a), SINYAL = isik(0xffa000), FAR = isik(0xfff6d8), FAR_SONUK = isik(0xb9bcb8), SIYAH = isik(0x151515);
const kup = new THREE.BoxGeometry(1, 1, 1);
const lamba = (mat: THREE.Material, x: number, y: number, z: number, w: number, h: number, d: number) => { const m = new THREE.Mesh(kup, mat); m.position.set(x, y, z); m.scale.set(w, h, d); return m; };
const TEKER = 0x17181a, CAM = 0x27394a;

export interface AracModel { kok: THREE.Group; guncelle(d: { fren: boolean; sinyal: number; gece: boolean; t: number; ambulans?: boolean }): void; }

export function aracModel(tur: string, renk: number, en: number, boy: number, ozel: any): AracModel {
  const kok = new THREE.Group();
  const iki = en < 1;
  const ad = tur + renk + (ozel.kask ?? '') + (ozel.serit ?? '');
  if (iki) {
    kok.add(parca('2t' + tur, (k) => { k.teker(0, 0.28, 0.66, 0.28, 0.13, TEKER); k.teker(0, 0.28, -0.6, 0.28, 0.15, TEKER); }));
    kok.add(parca(ad, (k) => {
      k.kutu(0, 0.5, -0.15, 0.4, 0.34, 1.0, renk, 0, 0.8).kutu(0, 0.34, 0.2, 0.34, 0.08, 0.5, 0x333333).kutu(0, 0.66, 0.55, 0.36, 0.7, 0.16, renk, 0, 0.6).kutu(0, 1.05, 0.5, 0.62, 0.05, 0.05, 0x222222).kutu(0, 0.72, -0.25, 0.3, 0.1, 0.62, 0x1c1c1c);
      // sürücü
      k.kutu(0, 1.08, -0.18, 0.4, 0.55, 0.26, 0x3b4252).kutu(-0.13, 0.82, 0.02, 0.13, 0.13, 0.46, 0x2b2b30).kutu(0.13, 0.82, 0.02, 0.13, 0.13, 0.46, 0x2b2b30).kutu(-0.13, 0.56, 0.23, 0.11, 0.42, 0.11, 0x2b2b30).kutu(0.13, 0.56, 0.23, 0.11, 0.42, 0.11, 0x2b2b30);
      k.kutu(-0.24, 1.15, 0.12, 0.09, 0.09, 0.55, 0x3b4252).kutu(0.24, 1.15, 0.12, 0.09, 0.09, 0.55, 0x3b4252);
      const kask = ozel.kask ?? (tur === 'kurye' ? 0xd32f2f : 0x30343a);
      k.kutu(0, 1.52, -0.14, 0.32, 0.3, 0.34, kask, 0, 0.7).kutu(0, 1.5, 0.04, 0.27, 0.11, 0.04, 0x111418);
      if (ozel.hedef !== undefined || ozel.serit !== undefined || tur === 'kurye') {
        k.kutu(0, 0.98, -0.66, 0.44, 0.38, 0.36, tur === 'kurye' ? 0x2e9c5a : 0x202225);
        if (ozel.serit) k.kutu(0, 0.98, -0.66, 0.47, 0.1, 0.39, 0xe0201c);
      }
    }));
  } else {
    const tk = 'dt' + en + boy;
    kok.add(parca(tk, (k) => { const r = en > 2.3 ? 0.48 : 0.34; for (const x of [-en / 2 + 0.14, en / 2 - 0.14]) for (const z of [boy / 2 - 0.85, -boy / 2 + 0.95]) { k.teker(x, r, z, r, 0.26, TEKER); k.teker(x + Math.sign(x) * 0.135, r, z, r * 0.55, 0.02, 0xaeb3b8, 8); } }));
    kok.add(parca(ad + boy, (k) => {
      if (tur === 'otobus') {
        k.kutu(0, 1.65, 0, en, 2.3, boy, renk).kutu(0, 2.05, 0, en + 0.03, 0.85, boy - 0.8, CAM).kutu(0, 2.9, 0, en - 0.2, 0.2, boy - 0.6, 0xdde3e8).kutu(0, 2.0, boy / 2 + 0.01, en - 0.2, 1.25, 0.05, CAM);
      } else if (tur === 'minibus' || tur === 'panelvan' || tur === 'ambulans') {
        k.kutu(0, 1.0, -0.2, en, 1.15, boy - 0.4, renk).kutu(0, 1.95, -0.45, en - 0.05, 0.8, boy - 1.1, renk, 0, 0.92).kutu(0, 0.8, boy / 2 - 0.35, en - 0.1, 0.7, 0.7, renk, 0, 0.9)
          .kutu(0, 1.9, boy / 2 - 0.96, en - 0.2, 0.62, 0.08, CAM);
        if (tur === 'minibus') k.kutu(0, 1.92, -0.45, en + 0.02, 0.5, boy - 1.9, CAM).kutu(0, 1.2, -0.2, en + 0.03, 0.14, boy - 0.5, 0x2a62b8);
        if (tur === 'ambulans') { k.kutu(0, 1.3, -0.4, en + 0.03, 0.3, boy - 0.9, 0xd4232a).kutu(0, 1.95, -0.7, en + 0.04, 0.55, 0.18, 0xd4232a).kutu(0, 1.95, -0.7, en + 0.045, 0.18, 0.55, 0xd4232a); }
      } else {
        const hb = ozel.plaka !== undefined || tur === 'taksi';
        k.kutu(0, 0.66, 0, en, 0.55, boy, renk, 0, 0.96).kutu(0, 1.17, hb ? -0.42 : -0.25, en - 0.14, 0.5, boy * (hb ? 0.55 : 0.48), CAM, 0, 0.72).kutu(0, 1.44, hb ? -0.42 : -0.25, en - 0.5, 0.07, boy * (hb ? 0.4 : 0.34), renk);
        if (tur === 'taksi') k.kutu(0, 1.58, -0.3, 0.6, 0.2, 0.25, 0xffe36a).kutu(0, 0.72, 0, en + 0.02, 0.1, boy * 0.7, 0x222222);
      }
      k.kutu(0, 0.45, boy / 2, en - 0.05, 0.22, 0.12, 0x2a2c30).kutu(0, 0.45, -boy / 2, en - 0.05, 0.22, 0.12, 0x2a2c30);
    }));
  }
  const y = iki ? 0.72 : 0.78, ax = iki ? 0.14 : en / 2 - 0.3, arka = iki ? -0.68 : -boy / 2 - 0.06, on = iki ? 0.66 : boy / 2 + 0.06;
  const stoplar: THREE.Mesh[] = [];
  if (iki) stoplar.push(lamba(STOP, 0, y, -0.66, 0.14, 0.09, 0.05));
  else for (const x of [ax, -ax]) { const m = lamba(STOP, x, y, arka, 0.34, 0.17, 0.05); stoplar.push(m); kok.add(m); }
  if (iki) kok.add(stoplar[0]);
  // kırık sol stop: modelin +x tarafı aracın soludur
  if (ozel.kirikStop) { const m = stoplar[0]; m.material = SIYAH; stoplar.shift(); kok.add(lamba(isik(0xdddddd), ax + 0.05, y + 0.03, arka - 0.03, 0.09, 0.05, 0.02)); }
  const farlar = (iki ? [0] : [ax, -ax]).map((x) => lamba(FAR_SONUK, x, iki ? 0.85 : 0.72, on, iki ? 0.16 : 0.32, 0.13, 0.05));
  kok.add(...farlar);
  const sinyaller = [1, -1].map((s) => { const g = new THREE.Group(); g.add(lamba(SINYAL, s * (iki ? 0.22 : en / 2 - 0.06), y, arka + 0.02, 0.1, 0.12, 0.08), lamba(SINYAL, s * (iki ? 0.22 : en / 2 - 0.06), y, on - 0.02, 0.1, 0.12, 0.08)); g.visible = false; kok.add(g); return g; });
  if (ozel.plaka) {
    const t = yazi(ozel.plaka, '#111', '#f4f4f4', 256, 56, 40), pm = new THREE.MeshBasicMaterial({ map: t });
    for (const [z, a] of [[arka - 0.035, Math.PI], [on + 0.035, 0]]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(0.78, 0.18), pm); p.position.set(0, 0.56, z); p.rotation.y = a; kok.add(p); }
  }
  let cakar: THREE.Mesh[] = [];
  if (tur === 'ambulans') { cakar = [lamba(isik(0xff2222), 0.45, 2.42, boy / 2 - 1.4, 0.45, 0.14, 0.22), lamba(isik(0x2255ff), -0.45, 2.42, boy / 2 - 1.4, 0.45, 0.14, 0.22)]; kok.add(...cakar); }
  return {
    kok,
    guncelle({ fren, sinyal, gece, t }) {
      for (const s of stoplar) s.material = fren ? STOP_A : STOP;
      for (const f of farlar) f.material = gece ? FAR : FAR_SONUK;
      const yanik = (t * 2.6) % 1 < 0.5;
      sinyaller[0].visible = sinyal < 0 && yanik; sinyaller[1].visible = sinyal > 0 && yanik;
      if (cakar.length) { cakar[0].visible = (t * 5) % 1 < 0.5; cakar[1].visible = !cakar[0].visible; }
    },
  };
}

// ---- insanlar ----
const TEN = [0xd9a27a, 0xc68a62, 0xe6b894, 0xa9714e];
const GOMLEK = [0x3f7fbf, 0xc94f4f, 0xf0efe8, 0x4f9a68, 0xe0a63a, 0x7a5aa8, 0x2f333b, 0x55b0b5];
export interface Insan { kok: THREE.Group; yuru(faz: number, hiz: number): void; bas: THREE.Object3D; kol: THREE.Object3D[]; bacak: THREE.Object3D[]; }
export function insan(renk: number, polis = false): Insan {
  const kok = new THREE.Group(), ten = TEN[renk % 4], ust = polis ? 0x14203c : GOMLEK[renk % 8], alt = polis ? 0x101624 : [0x2f3a4f, 0x4a4038, 0x23252a, 0x6b7280][renk % 4];
  const k = 'i' + renk + polis;
  kok.add(parca(k + 'g', (q) => {
    q.kutu(0, 1.22, 0, 0.42, 0.56, 0.24, ust, 0, 1).kutu(0, 0.93, 0, 0.36, 0.14, 0.23, alt);
    if (polis) q.kutu(0, 1.2, 0, 0.44, 0.07, 0.26, 0xd8e04a).kutu(0, 1.33, -0.125, 0.3, 0.14, 0.02, 0xe8ecf4);
  }));
  const bas = parca(k + 'b', (q) => {
    q.kutu(0, 0.14, 0, 0.23, 0.26, 0.23, ten, 0, 0.85);
    if (polis) q.kutu(0, 0.2, 0, 0.31, 0.27, 0.33, 0xf2f2f2, 0, 0.72).kutu(0, 0.16, 0.16, 0.27, 0.11, 0.05, 0x141c28).kutu(0, 0.27, 0, 0.32, 0.05, 0.34, 0xc4202a);
    else q.kutu(0, 0.3, -0.01, 0.25, 0.08, 0.25, [0x1d1510, 0x3a2717, 0x101010, 0x6a5240][renk % 4]);
  });
  bas.position.y = 1.5; kok.add(bas);
  const uzuv = (ad: string, x: number, y: number, boyut: number, w: number, c: number, uc: number) => {
    const p = new THREE.Group(); p.position.set(x, y, 0);
    p.add(parca(ad, (q) => q.kutu(0, -boyut / 2, 0, w, boyut, w, c).kutu(0, -boyut - 0.03, ad.endsWith('a') ? 0.04 : 0, w + 0.01, 0.1, ad.endsWith('a') ? w + 0.1 : w, uc)));
    kok.add(p); return p;
  };
  const bacak = [uzuv(k + 'a', 0.1, 0.9, 0.82, 0.15, alt, 0x15161a), uzuv(k + 'a', -0.1, 0.9, 0.82, 0.15, alt, 0x15161a)];
  const kol = [uzuv(k + 'k', 0.27, 1.45, 0.55, 0.11, ust, polis ? 0x101010 : ten), uzuv(k + 'k', -0.27, 1.45, 0.55, 0.11, ust, polis ? 0x101010 : ten)];
  return {
    kok, bas, kol, bacak,
    yuru(faz, hiz) {
      const g = Math.min(1, hiz / 1.5) * (hiz > 2.5 ? 0.9 : 0.5), s = Math.sin(faz) * g;
      bacak[0].rotation.x = s; bacak[1].rotation.x = -s; kol[0].rotation.x = -s; kol[1].rotation.x = s;
      kok.rotation.x = hiz > 2.5 ? 0.12 : 0;
    },
  };
}

// ---- oyuncunun polis motosikleti ----
export interface PolisModel {
  kok: THREE.Group;
  guncelle(d: { v: number; yatis: number; yunuslama: number; dire: number; fren: boolean; cakar: boolean; t: number; bakis: number; yayaModu: boolean; gece: boolean; parlaklik: number; dt: number }): void;
}
export function polisMotoru(): PolisModel {
  const kok = new THREE.Group(), egim = new THREE.Group(), govde = new THREE.Group();
  kok.add(egim); egim.add(govde);
  const K = 0xc21b24, S = 0x15171b, M = 0x8d949c, B = 0xf1f1f1;
  govde.add(parca('pg', (k) => {
    k.kutu(0, 0.5, 0.02, 0.34, 0.3, 0.62, 0x3a3d42).kutu(0, 0.42, 0.02, 0.42, 0.2, 0.3, M).kutu(0, 0.88, 0.2, 0.42, 0.24, 0.52, K, 0, 0.7).kutu(0, 0.74, 0.22, 0.46, 0.12, 0.6, S)
      .kutu(0, 0.83, -0.34, 0.34, 0.12, 0.74, S).kutu(0, 0.76, -0.66, 0.34, 0.18, 0.5, K, 0, 0.75).kutu(0, 0.7, 0.45, 0.5, 0.34, 0.26, K, 0, 0.8);
    // egzozlar, ayaklıklar, yan çantalar
    for (const s of [-1, 1]) {
      k.kutu(s * 0.2, 0.4, -0.52, 0.1, 0.11, 0.78, M).kutu(s * 0.2, 0.4, -0.93, 0.12, 0.13, 0.08, S).kutu(s * 0.28, 0.4, 0.1, 0.14, 0.04, 0.12, S).kutu(s * 0.3, 0.42, -0.34, 0.14, 0.04, 0.1, S);
      k.kutu(s * 0.34, 0.7, -0.72, 0.22, 0.34, 0.5, B, 0, 0.9).kutu(s * 0.455, 0.72, -0.72, 0.012, 0.07, 0.48, 0x2b50c8).kutu(s * 0.455, 0.63, -0.72, 0.012, 0.06, 0.48, K);
    }
    k.kutu(0, 1.0, -0.92, 0.42, 0.24, 0.34, B, 0, 0.88).kutu(0, 0.6, -0.95, 0.2, 0.2, 0.06, S);
  }));
  const yaziM = new THREE.MeshBasicMaterial({ map: yazi('POLİS', '#0d2a7a', '#f4f4f4', 256, 72, 58) });
  const etiket = (x: number, y: number, z: number, a: number, w = 0.4) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, w * 0.28), yaziM); m.position.set(x, y, z); m.rotation.y = a; govde.add(m); };
  etiket(0.458, 0.82, -0.72, Math.PI / 2); etiket(-0.458, 0.82, -0.72, -Math.PI / 2); etiket(0, 1.01, -1.095, Math.PI);
  // ön grup: maşa, teker, gidon, cam
  const on = new THREE.Group(); on.position.set(0, 0.9, 0.55); govde.add(on);
  on.add(parca('po', (k) => {
    for (const s of [-1, 1]) k.kutu(s * 0.12, -0.3, 0.16, 0.055, 0.66, 0.06, M).kutu(s * 0.38, 0.28, -0.1, 0.13, 0.055, 0.06, S).kutu(s * 0.43, 0.38, 0.02, 0.14, 0.09, 0.03, S).kutu(s * 0.36, 0.33, 0.02, 0.02, 0.1, 0.02, S);
    k.kutu(0, 0.28, -0.08, 0.66, 0.04, 0.04, S).kutu(0, 0.02, 0.2, 0.3, 0.14, 0.36, K, 0, 0.6).kutu(0, -0.3, 0.33, 0.18, 0.05, 0.46, K).kutu(0, 0.16, 0.14, 0.46, 0.3, 0.2, K, 0, 0.75);
  }));
  const camMat = new THREE.MeshLambertMaterial({ color: 0x9fd0ee, transparent: true, opacity: 0.38, side: THREE.DoubleSide, depthWrite: false });
  const cam = new THREE.Mesh(new THREE.PlaneGeometry(0.42, 0.34), camMat); cam.position.set(0, 0.45, 0.18); cam.rotation.x = -0.5; on.add(cam);
  const tekerYap = (ad: string) => parca(ad, (k) => { k.teker(0, 0, 0, 0.33, 0.15, TEKER, 18); k.teker(0, 0, 0, 0.19, 0.16, M, 10); k.teker(0.085, 0, 0, 0.13, 0.015, 0xd9dde2, 12); k.kutu(0, 0, 0, 0.175, 0.05, 0.36, S).kutu(0, 0, 0, 0.175, 0.36, 0.05, S); });
  const onTeker = tekerYap('pt'); onTeker.position.set(0, -0.57, 0.21); on.add(onTeker);
  const arkaTeker = tekerYap('pt'); arkaTeker.position.set(0, 0.33, -0.66); egim.add(arkaTeker);
  const far = lamba(FAR, 0, 0.17, 0.25, 0.22, 0.12, 0.03); on.add(far);
  const stop = lamba(STOP, 0, 0.76, -0.93, 0.22, 0.08, 0.03); govde.add(stop);
  const kirmizi = isik(0x55080c), mavi = isik(0x081455);
  const cakarlar = [lamba(kirmizi, 0.19, 0.99, 0.66, 0.1, 0.07, 0.08), lamba(mavi, -0.19, 0.99, 0.66, 0.1, 0.07, 0.08), lamba(kirmizi, 0.13, 1.16, -1.02, 0.12, 0.08, 0.1), lamba(mavi, -0.13, 1.16, -1.02, 0.12, 0.08, 0.1)];
  govde.add(...cakarlar);
  const nokta = new THREE.PointLight(0xff0000, 0, 14, 1.6); nokta.position.set(0, 1.6, -0.3); kok.add(nokta);
  const huzme = new THREE.SpotLight(0xfff2d0, 0, 45, 0.55, 0.6, 1); huzme.position.set(0, 1.1, 0.8); huzme.target.position.set(0, 0, 12); kok.add(huzme, huzme.target);
  // ekip: sürücü ve arkadaki polis
  const otur = (z: number, y: number, surucu: boolean) => {
    const i = insan(surucu ? 0 : 1, true); i.kok.position.set(0, y - 0.9, z); govde.add(i.kok);
    const ileri = surucu ? 0.22 : 0.1; i.kok.rotation.x = ileri; i.kok.position.z -= Math.sin(ileri) * 0.9;
    i.bacak.forEach((b, n) => { b.rotation.set(-1.25 - ileri, 0, (n ? -1 : 1) * 0.14); b.scale.y = 0.92; const diz = b.children[0] as THREE.Mesh; diz.scale.set(1, 0.55, 1); const alt = diz.clone(); alt.scale.set(1, 0.55, 1); const d = new THREE.Group(); d.position.set(0, -0.45, 0); d.rotation.x = 1.45; d.add(alt); b.add(d); });
    i.kol.forEach((k, n) => k.rotation.set(surucu ? -1.15 - ileri : -0.55, 0, (n ? -1 : 1) * (surucu ? 0.08 : 0.04)));
    return i;
  };
  const surucu = otur(-0.14, 0.93, true), yolcu = otur(-0.55, 0.98, false);
  let tekerA = 0, ayak = 0;
  return {
    kok,
    guncelle(d) {
      egim.rotation.z = -d.yatis - (d.yayaModu ? 0.12 : 0);
      govde.rotation.x = d.yunuslama * 0.7; govde.position.y = Math.abs(d.v) > 0.3 ? Math.sin(d.t * 31) * 0.003 : Math.sin(d.t * 47) * 0.0022;
      on.rotation.y = -d.dire * 0.45 / (1 + Math.abs(d.v) / 8);
      tekerA += d.v * d.dt / 0.33; onTeker.rotation.x = arkaTeker.rotation.x = tekerA;
      ayak += ((Math.abs(d.v) < 0.4 ? 1 : 0) - ayak) * Math.min(1, d.dt * 6);
      surucu.bacak[0].rotation.z = 0.14 + ayak * 0.42; surucu.bacak[0].rotation.x = -1.47 + ayak * 0.75;
      surucu.kok.visible = yolcu.kok.visible = !d.yayaModu;
      yolcu.bas.rotation.y += (Math.max(-1.3, Math.min(1.3, d.bakis)) - yolcu.bas.rotation.y) * Math.min(1, d.dt * 4);
      stop.material = d.fren ? STOP_A : STOP;
      const f = Math.floor(d.t * 7) % 2;
      kirmizi.color.set(d.cakar && f === 0 ? 0xff2430 : 0x55080c).multiplyScalar(d.cakar && f === 0 ? d.parlaklik : 1);
      mavi.color.set(d.cakar && f === 1 ? 0x2a6bff : 0x081455).multiplyScalar(d.cakar && f === 1 ? d.parlaklik : 1);
      nokta.color.set(f ? 0x2040ff : 0xff1020); nokta.intensity = d.cakar ? (d.gece ? 26 : 9) * d.parlaklik : 0;
      huzme.intensity = d.gece ? 60 : 0;
    },
  };
}
