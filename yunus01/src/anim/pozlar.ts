// Bütün hareketler: her biri zamana (ya da adım fazına) bağlı bir poz fonksiyonudur.
import { DURUS, poz, karis, ayna, kopya, type Poz, type V } from './iskelet.ts';

const PI = Math.PI, sin = Math.sin, cos = Math.cos;
export const yumusak = (t: number) => (t <= 0 ? 0 : t >= 1 ? 1 : t * t * (3 - 2 * t));
/** Anahtar kareler arasında yumuşak geçiş. */
export function kare(k: [number, Poz][], t: number): Poz {
  if (t <= k[0][0]) return k[0][1];
  for (let i = 1; i < k.length; i++) if (t < k[i][0]) return karis(k[i - 1][1], k[i][1], yumusak((t - k[i - 1][0]) / (k[i][0] - k[i - 1][0])));
  return k[k.length - 1][1];
}
const yukari = (v: V, dy: number): V => [v[0], v[1] + dy, v[2]];

// ---------------- yürüyüş ve koşu ----------------
export interface Adim { boy: number; durus: number; yon: [number, number]; kalca: number; egim: number; kaldir: number; kol: number; kosu: number; }
export const YURUYUS: Record<string, Adim> = {
  Walk: { boy: 0.62, durus: 0.6, yon: [0, 1], kalca: 0.945, egim: 0.04, kaldir: 0.09, kol: 0.17, kosu: 0 },
  FastWalk: { boy: 0.74, durus: 0.55, yon: [0, 1], kalca: 0.93, egim: 0.09, kaldir: 0.11, kol: 0.24, kosu: 0.15 },
  Jog: { boy: 0.76, durus: 0.37, yon: [0, 1], kalca: 0.92, egim: 0.17, kaldir: 0.2, kol: 0.24, kosu: 0.75 },
  Sprint: { boy: 0.86, durus: 0.29, yon: [0, 1], kalca: 0.9, egim: 0.32, kaldir: 0.34, kol: 0.36, kosu: 1 },
  WalkBack: { boy: 0.5, durus: 0.62, yon: [0, -1], kalca: 0.945, egim: -0.02, kaldir: 0.08, kol: 0.1, kosu: 0 },
  StrafeLeft: { boy: 0.34, durus: 0.6, yon: [1, 0], kalca: 0.93, egim: 0.04, kaldir: 0.07, kol: 0.05, kosu: 0 },
  StrafeRight: { boy: 0.34, durus: 0.6, yon: [-1, 0], kalca: 0.93, egim: 0.04, kaldir: 0.07, kol: 0.05, kosu: 0 },
};
/** Bir çevrimde alınan yol (m): animasyon hızı buradan bulunur, böylece ayak yerde kaymaz. */
export const cevrimYolu = (a: Adim) => a.boy / a.durus;
export function adimPozu(a: Adim, faz: number): Poz {
  const p = kopya(DURUS), r = a.kosu;
  const ayak = (f: number, yan: number): [V, number] => {
    f = ((f % 1) + 1) % 1;
    let s: number, y = 0.11, egim: number;
    if (f < a.durus) { const u = f / a.durus; s = a.boy * (0.5 - u); y += 0.05 * yumusak((u - 0.65) / 0.35); egim = -0.22 * (1 - yumusak(u * 4)) + 0.5 * yumusak((u - 0.7) / 0.3); }
    else { const u = (f - a.durus) / (1 - a.durus); s = a.boy * (yumusak(u) - 0.5); y += a.kaldir * sin(PI * u) + 0.05 * (1 - u); egim = 0.5 + (-0.72) * yumusak(u) + 0.45 * r * sin(PI * u); }
    return [[yan * 0.12 + a.yon[0] * s, y, a.yon[1] * s + (a.yon[0] ? yan * 0.04 : 0)], egim];
  };
  const [L, eL] = ayak(faz, 1), [R, eR] = ayak(faz + 0.5, -1);
  p.ayL = L; p.ayR = R; p.ayLR = [eL, 0.06, 0]; p.ayRR = [eR, -0.06, 0];
  const c = cos(2 * PI * faz), zipla = r > 0.5 ? 0.035 * -cos(4 * PI * faz) : 0.018 * cos(4 * PI * faz);
  p.kalca = [0.015 * (1 - r) * sin(2 * PI * faz), a.kalca + zipla, 0];
  p.kalcaR = [a.egim * 0.4, -0.08 * c * a.yon[1], 0.03 * sin(2 * PI * faz) * (1 - r)];
  p.govde = [a.egim * 0.6, 0.16 * c * a.yon[1], 0];
  p.bas = [-a.egim * 0.6 + 0.03 * r * sin(4 * PI * faz), -0.08 * c * a.yon[1], 0];
  // kollar bacaklarla çapraz çalışır
  const el = (s: number, yan: number): V => [yan * (0.31 - 0.04 * r), 0.82 + 0.27 * r + a.kol * r * 0.5 * s, 0.05 + 0.13 * r + a.kol * s + a.egim * 0.25];
  p.elL = el(-c * a.yon[1], 1); p.elR = el(c * a.yon[1], -1);
  p.dirsekL = [0.45, 0, -1]; p.dirsekR = [-0.45, 0, -1];
  p.parmakL = p.parmakR = -0.45 + 0.4 * r;
  p.kese = 0.1 * r * sin(4 * PI * faz + 1);
  return p;
}

// ---------------- boşta ve tek seferlik beden hareketleri ----------------
export function bekle(t: number): Poz {
  const n = sin(t * 1.7), p = kopya(DURUS);
  p.kalca = [0, 0.965 + 0.004 * n, 0]; p.govde = [0.02 + 0.012 * n, 0, 0]; p.omuzL = p.omuzR = 0.025 * n;
  p.elL = yukari(p.elL, 0.006 * n); p.elR = yukari(p.elR, 0.006 * n);
  return p;
}
const agirlik = (yan: number) => poz({ kalca: [0.07 * yan, 0.955, 0], kalcaR: [0, 0, -0.05 * yan], govde: [0.02, 0, 0.03 * yan], bas: [0, 0, 0.02 * yan] });
export const yorgun = (t: number): Poz => {
  const n = sin(t * 4.2);
  return poz({ kalca: [0, 0.86, -0.12], kalcaR: [0.35, 0, 0], govde: [0.55 + 0.07 * n, 0, 0], bas: [-0.35 - 0.05 * n, 0, 0], elL: [0.17, 0.6, 0.14], elR: [-0.17, 0.6, 0.14], dirsekL: [1, 0, -0.3], dirsekR: [-1, 0, -0.3], ayL: [0.19, 0.11, 0.04], ayR: [-0.19, 0.11, 0], dizL: [0.2, 0, 1], dizR: [-0.2, 0, 1], omuzL: 0.08 * n, omuzR: 0.08 * n });
};
const comel = poz({ kalca: [0, 0.78, -0.08], kalcaR: [0.25, 0, 0], govde: [0.3, 0, 0], bas: [-0.3, 0, 0], elL: [0.3, 0.8, -0.2], elR: [-0.3, 0.8, -0.2] });
const havada = poz({ kalca: [0, 1.0, 0], govde: [0.18, 0, 0], ayL: [0.14, 0.42, 0.16], ayR: [-0.14, 0.36, -0.12], ayLR: [0.2, 0, 0], ayRR: [0.4, 0, 0], elL: [0.36, 1.15, 0.28], elR: [-0.36, 1.12, 0.2] });
export const zipla = (t: number) => kare([[0, DURUS], [0.1, comel], [0.28, havada], [0.5, havada]], t);
export const in_ = (t: number) => kare([[0, havada], [0.09, comel], [0.35, DURUS]], t);
export const frenAdimi = (t: number) => kare([
  [0, poz({ kalca: [0, 0.9, -0.1], govde: [-0.12, 0, 0], ayL: [0.13, 0.11, 0.34], ayR: [-0.13, 0.13, -0.2], elL: [0.4, 1.0, 0.25], elR: [-0.4, 1.0, 0.1] })],
  [0.18, poz({ kalca: [0, 0.91, -0.06], govde: [-0.08, 0, 0], ayL: [0.13, 0.11, 0.1], ayR: [-0.13, 0.11, 0.26], elL: [0.38, 0.92, 0.1], elR: [-0.38, 0.95, 0.15] })],
  [0.45, DURUS]], t);
export const donus = (t: number, yon: number) => {
  const p = poz({ ayL: [0.14, 0.11 + (yon > 0 ? 0.07 * sin(PI * Math.min(1, t / 0.3)) : 0), 0], ayR: [-0.14, 0.11 + (yon < 0 ? 0.07 * sin(PI * Math.min(1, t / 0.3)) : 0), 0], ayLR: [0, 0.3 * yon, 0], ayRR: [0, 0.3 * yon, 0], bas: [0, 0.4 * yon, 0], govde: [0.02, 0.2 * yon, 0] });
  return karis(DURUS, p, sin(PI * Math.min(1, t / 0.5)));
};
export const sendele = (t: number) => kare([[0, DURUS],
  [0.2, poz({ kalca: [0.06, 0.86, 0.14], kalcaR: [0.35, 0, -0.1], govde: [0.5, 0, -0.15], elL: [0.55, 1.15, 0.35], elR: [-0.5, 0.75, 0.4], ayL: [0.16, 0.11, 0.36], ayR: [-0.14, 0.24, -0.3], bas: [-0.3, 0, 0] })],
  [0.55, poz({ kalca: [-0.03, 0.9, 0.05], govde: [0.22, 0, 0.08], elL: [0.45, 1.0, 0.1], elR: [-0.45, 1.05, 0.15], ayR: [-0.16, 0.11, 0.2] })],
  [0.95, DURUS]], t);

// ---------------- yalnız üst beden: jestler ----------------
const el = (d: Partial<Poz>) => poz(d);
const sol = (v: V, pole: V = [1, -0.2, -0.4]): Partial<Poz> => ({ elL: v, dirsekL: pole });
const sag = (v: V, pole: V = [-1, -0.2, -0.4]): Partial<Poz> => ({ elR: v, dirsekR: pole });
const tut = (poza: Poz, gir: number, sure: number, cik: number, t: number) => kare([[0, DURUS], [gir, poza], [gir + sure, poza], [gir + sure + cik, DURUS]], t);

/** Telsiz: kemerdeki yuva ve çene önü (bilek konumları). */
export const TELSIZ_KEMER: V = [-0.25, 1.04, 0.07];
const kemerde = el({ ...sag(TELSIZ_KEMER, [-1, 0.1, -0.5]), elRR: [0.5, 0, 0], elRW: 0.7, parmakR: -0.7, basR: -0.3, bas: [0.12, -0.35, 0] });
const cenede = el({ ...sag([-0.115, 1.385, 0.215], [-1, -0.7, 0.1]), elRR: [-0.9, 0.55, -0.35], elRW: 1, parmakR: 0, basR: 0.35, bas: [0.17, -0.22, -0.06], govde: [0.03, -0.06, 0] });
export const telsizCek = (t: number) => kare([[0, DURUS], [0.45, kemerde], [0.62, poz({ parmakR: 0 }, kemerde)], [1.1, cenede]], t);
export const telsizKonus = (t: number) => poz({ bas: [0.17 + 0.04 * sin(t * 5.3), -0.22 + 0.05 * sin(t * 2.1), -0.06], omuzL: 0.03 * sin(t * 3.1), omuzR: 0.02 * sin(t * 4.3), basR: 0.6, govde: [0.03 + 0.012 * sin(t * 2.4), -0.06, 0] }, cenede);
export const telsizDinle = (t: number) => poz({ bas: [0.08, -0.12 + 0.1 * sin(t * 1.3), -0.1], basR: 0.15 }, cenede);
export const telsizTak = (t: number) => kare([[0, cenede], [0.55, kemerde], [0.7, poz({ parmakR: -0.8 }, kemerde)], [1.15, DURUS]], t);

export const JESTLER: Record<string, { sure: number; f: (t: number) => Poz }> = {
  LookAround: { sure: 3.4, f: (t) => kare([[0, DURUS], [0.7, poz({ bas: [0, 0.95, 0], govde: [0.02, 0.2, 0] })], [1.5, poz({ bas: [0.03, 0.9, 0], govde: [0.02, 0.2, 0] })], [2.3, poz({ bas: [0, -0.95, 0], govde: [0.02, -0.2, 0] })], [3.4, DURUS]], t) },
  AdjustHelmet: { sure: 2.2, f: (t) => { const p = tut(el({ ...sol([0.19, 1.56, 0.1], [1, -0.5, 0.2]), ...sag([-0.19, 1.56, 0.1], [-1, -0.5, 0.2]), parmakL: -0.2, parmakR: -0.2 }), 0.6, 1.0, 0.6, t); if (t > 0.6 && t < 1.6) p.bas = [0.05 * sin(t * 12), 0.08 * sin(t * 9), 0]; return p; } },
  Visor: { sure: 2.6, f: (t) => { const p = kare([[0, DURUS], [0.6, el(sag([-0.13, 1.58, 0.24], [-1, -0.6, 0]))], [0.85, el(sag([-0.13, 1.66, 0.22], [-1, -0.6, 0]))], [1.3, DURUS], [1.6, DURUS], [2.1, el(sag([-0.13, 1.64, 0.23], [-1, -0.6, 0]))], [2.6, DURUS]], t); p.vizor = yumusak((t - 0.6) / 0.25) * (1 - yumusak((t - 2.1) / 0.25)); return p; } },
  AdjustGloves: { sure: 2.4, f: (t) => { const g = el({ ...sol([0.1, 1.12, 0.3]), ...sag([-0.02, 1.14, 0.3]), bas: [0.4, 0, 0], elLR: [0, -0.9, 0], elLW: 1, parmakL: -0.8 }); const p = tut(g, 0.55, 1.3, 0.55, t); if (t > 0.55 && t < 1.85) { p.elR = [-0.02 + 0.035 * sin(t * 8), 1.14, 0.3]; p.parmakL = -0.5 - 0.4 * sin(t * 5); } return p; } },
  CheckBelt: { sure: 2.2, f: (t) => tut(el({ ...sol([0.22, 1.01, 0.14]), ...sag([-0.22, 1.01, 0.14]), bas: [0.35, 0.2, 0] }), 0.6, 0.9, 0.7, t) },
  Watch: { sure: 2.6, f: (t) => tut(el({ ...sol([0.02, 1.25, 0.28], [1, -0.3, 0]), elLR: [-0.2, -1.35, 0.5], elLW: 1, bas: [0.42, 0.12, 0], govde: [0.08, 0, 0] }), 0.6, 1.3, 0.7, t) },
  Shoulders: { sure: 1.8, f: (t) => poz({ omuzL: 0.16 * sin(t * 3.5) * sin(PI * t / 1.8), omuzR: 0.16 * sin(t * 3.5 + 1) * sin(PI * t / 1.8), govde: [-0.08 * sin(PI * t / 1.8), 0, 0], bas: [-0.08 * sin(PI * t / 1.8), 0, 0.12 * sin(t * 3.5) * sin(PI * t / 1.8)] }) },
  Interact: { sure: 2, f: (t) => { const p = tut(el({ ...sag([-0.22, 1.15, 0.42], [-1, -0.8, 0]), parmakR: -0.85, elRR: [-0.2, 0.2, 0], elRW: 1 }), 0.4, 1.1, 0.5, t); if (t > 0.4 && t < 1.5) p.elR = [-0.22 + 0.04 * sin(t * 7), 1.15 + 0.03 * sin(t * 9), 0.42]; return p; } },
  Halt: { sure: 1.9, f: (t) => tut(el({ ...sag([-0.2, 1.42, 0.52], [-1, -1, 0]), elRR: [-1.45, 0, 0], elRW: 1, parmakR: -1, basR: -0.4, govde: [0.04, 0.1, 0] }), 0.35, 1.1, 0.45, t) },
  CallBackup: { sure: 2.4, f: (t) => { const p = tut(el({ ...sag([-0.38, 1.82, 0.12], [-1, -0.2, 0]), parmakR: -0.9, bas: [0, -0.35, 0] }), 0.5, 1.4, 0.5, t); if (t > 0.5 && t < 1.9) p.elR = [-0.38 + 0.13 * sin(t * 8), 1.8, 0.12]; return p; } },
  CollectInformation: { sure: 3.6, f: (t) => { const p = tut(el({ ...sol([0.08, 1.14, 0.3]), ...sag([-0.04, 1.18, 0.32]), elLR: [-0.5, -0.7, 0], elLW: 1, bas: [0.42, 0, 0] }), 0.6, 2.4, 0.6, t); if (t > 0.8 && t < 3) { p.elR = [-0.04 + 0.025 * sin(t * 13), 1.18 + 0.012 * sin(t * 19), 0.32]; p.bas = [0.3 + 0.14 * sin(t * 2), 0, 0]; } return p; } },
  Handcuff: { sure: 1.6, f: (t) => { const p = tut(el({ ...sol([0.09, 1.05, 0.45], [1, -0.5, 0]), ...sag([-0.09, 1.05, 0.45], [-1, -0.5, 0]), parmakL: 0, parmakR: 0, govde: [0.22, 0, 0], bas: [0.25, 0, 0] }), 0.4, 0.8, 0.4, t); if (t > 0.4 && t < 1.2) { p.elL = [0.09, 1.05 + 0.02 * sin(t * 15), 0.45]; } return p; } },
  // ---- tutulan duruşlar: oynatılınca son karede kalır ----
  HandsUp: { sure: 0.9, f: (t) => kare([[0, DURUS], [0.9, poz({ elL: [0.34, 1.83, 0.06], elR: [-0.34, 1.83, 0.06], dirsekL: [1, -0.4, -0.2], dirsekR: [-1, -0.4, -0.2], elLR: [-1.57, 0, 0], elRR: [-1.57, 0, 0], elLW: 1, elRW: 1, parmakL: -1, parmakR: -1, omuzL: 0.25, omuzR: -0.25 })]], t) },
  Cuffed: { sure: 0.8, f: (t) => kare([[0, DURUS], [0.8, poz({ elL: [0.05, 0.94, -0.2], elR: [-0.05, 0.93, -0.2], dirsekL: [1, 0, -0.4], dirsekR: [-1, 0, -0.4], parmakL: -0.3, parmakR: -0.3, govde: [0.08, 0, 0], bas: [0.22, 0, 0] })]], t) },
  HandsBehind: { sure: 0.9, f: (t) => kare([[0, DURUS], [0.9, poz({ elL: [0.04, 0.99, -0.18], elR: [-0.04, 0.99, -0.18], dirsekL: [1, 0.1, -0.5], dirsekR: [-1, 0.1, -0.5], govde: [-0.02, 0, 0] })]], t) },
  HandsBelt: { sure: 0.8, f: (t) => kare([[0, DURUS], [0.8, poz({ ...sol([0.17, 1.03, 0.13], [1, 0.3, -0.2]), ...sag([-0.17, 1.03, 0.13], [-1, 0.3, -0.2]) })]], t) },
  ArmsCross: { sure: 0.9, f: (t) => kare([[0, DURUS], [0.9, poz({ ...sol([-0.11, 1.2, 0.2], [1, -0.6, 0.3]), ...sag([0.11, 1.14, 0.22], [-1, -0.6, 0.3]), parmakL: -0.2, parmakR: -0.2 })]], t) },
  Notes: { sure: 4.5, f: (t) => { const p = tut(el({ ...sol([0.1, 1.17, 0.3], [1, -0.6, 0]), ...sag([-0.04, 1.2, 0.3], [-1, -0.6, 0]), parmakL: -0.3, parmakR: -0.1, bas: [0.45, 0, 0] }), 0.6, 3.2, 0.7, t); if (t > 0.6 && t < 3.8) { p.elR = [p.elR[0] + 0.022 * sin(t * 11), p.elR[1] + 0.008 * sin(t * 23), p.elR[2]]; if (t > 2.4 && t < 3) p.bas = [0.02, 0, 0]; } return p; } },
  Tablet: { sure: 4, f: (t) => { const p = tut(el({ ...sol([0.14, 1.2, 0.3], [1, -0.5, 0]), ...sag([-0.14, 1.2, 0.3], [-1, -0.5, 0]), bas: [0.4, 0, 0] }), 0.6, 2.7, 0.7, t); if (t > 1.2 && t < 2.6) p.elR = [-0.05 + 0.03 * sin(t * 7), 1.24, 0.31]; return p; } },
  Nod: { sure: 1.4, f: (t) => poz({ bas: [0.2 * Math.max(0, sin(t * 9)) * sin(PI * t / 1.4), 0, 0] }) },
  Point: { sure: 2.2, f: (t) => tut(el({ ...sag([-0.34, 1.33, 0.48], [-1, -1, 0]), elRR: [0, 0.3, 0], elRW: 1, parmakR: 0.3, isaretR: -1.5, bas: [0, -0.4, 0], govde: [0, -0.18, 0] }), 0.5, 1.1, 0.6, t) },
  Talk: { sure: 3.6, f: (t) => { const p = tut(el({ ...sol([0.2, 1.1, 0.26], [1, -0.6, 0]), ...sag([-0.2, 1.14, 0.28], [-1, -0.6, 0]), parmakL: -0.8, parmakR: -0.8 }), 0.5, 2.6, 0.5, t); const g = sin(PI * t / 3.6); p.elR = [p.elR[0], p.elR[1] + 0.07 * sin(t * 5.2) * g, p.elR[2] + 0.04 * sin(t * 3.7) * g]; p.elL = [p.elL[0], p.elL[1] + 0.04 * sin(t * 4.1 + 1) * g, p.elL[2]]; p.bas = [0.07 * sin(t * 4.3) * g, 0.1 * sin(t * 1.7) * g, 0]; return p; } },
  ShowID: { sure: 2.6, f: (t) => tut(el({ ...sag([-0.1, 1.2, 0.44], [-1, -0.8, 0]), elRR: [-0.3, 0.9, 0], elRW: 1, parmakR: -0.2, govde: [0.08, 0, 0] }), 0.6, 1.3, 0.7, t) },
  Photo: { sure: 2.2, f: (t) => tut(el({ ...sol([0.09, 1.44, 0.34], [1, -0.7, 0]), ...sag([-0.09, 1.44, 0.34], [-1, -0.7, 0]), parmakL: -0.1, parmakR: -0.1, bas: [0.05, 0, 0] }), 0.5, 1.2, 0.5, t) },
};
/** Boştayken rastgele seçilenler. */
export const BOSTA = ['LookAround', 'AdjustGloves', 'CheckBelt', 'ShiftWeight', 'Shoulders', 'Visor', 'Watch', 'AdjustHelmet', 'TelsizDinle'];
export const agirlikAktar = (t: number) => kare([[0, DURUS], [0.8, agirlik(1)], [2.2, agirlik(1)], [3.2, agirlik(-1)], [4.4, agirlik(-1)], [5.2, DURUS]], t);
export const kovala = (faz: number) => { const p = adimPozu(YURUYUS.Sprint, faz); p.bas = [-0.2, 0, 0]; p.parmakR = -0.7; return p; };

// ---------------- motosiklet üstü ----------------
export const GIDON = { eksenZ: 0.5, x: 0.33, y: 1.095, z: 0.34 };
export interface Surus { v: number; ivme: number; dire: number; fren: number; gaz: number; t: number; yatis: number; yerde: number; bak: number; titre: number; dugme: number; }
export const SURUS_SIFIR: Surus = { v: 0, ivme: 0, dire: 0, fren: 0, gaz: 0, t: 0, yatis: 0, yerde: 0, bak: 0, titre: 0, dugme: 0 };
/** Gidon dönüşüyle birlikte tutamağın yeri (dönüş açısı radyan, + sola). */
export const tutamak = (yan: number, aci: number): V => {
  const x = yan * GIDON.x, z = GIDON.z - GIDON.eksenZ;
  return [x * cos(aci) + z * sin(aci), GIDON.y, GIDON.eksenZ - x * sin(aci) + z * cos(aci)];
};
export function surucuPozu(d: Surus, gidonAci: number): Poz {
  const hiz = Math.abs(d.v), bozuk = d.titre * sin(d.t * 41) + 0.0016 * sin(d.t * 57), ivme = Math.max(-1, Math.min(1, d.ivme / 7));
  const denge = hiz < 3 && !d.yerde ? sin(d.t * 3.1) * 0.035 : 0;
  const egil = 0.27 + hiz * 0.006 + Math.max(0, -ivme) * 0.14 - Math.max(0, ivme) * 0.07;
  const p = poz({
    kalca: [-d.yatis * 0.09 + denge, 0.885 + bozuk * 0.6 + Math.abs(d.yatis) * 0.01, -0.16 + Math.max(0, -ivme) * 0.035 - Math.max(0, ivme) * 0.025],
    kalcaR: [0.12, -d.dire * 0.08, d.yatis * 0.06], govde: [egil + bozuk, -d.dire * 0.06, d.yatis * 0.1 - denge],
    bas: [-egil * 0.85 - bozuk, Math.max(-0.9, Math.min(0.9, d.bak - d.dire * 0.3)), d.yatis * 0.3],
    elL: tutamak(1, gidonAci), elR: tutamak(-1, gidonAci), dirsekL: [1, -0.5 + bozuk * 8, -0.3], dirsekR: [-1, -0.5 - bozuk * 8, -0.3],
    elLR: [0, gidonAci, 0], elRR: [-d.gaz * 0.42, gidonAci, 0], elLW: 1, elRW: 1,
    ayL: [0.26, 0.45, -0.02], ayR: [-0.26, 0.45, -0.02], dizL: [0.35 + bozuk * 6, 0.15, 1], dizR: [-0.35 - bozuk * 6, 0.15, 1], ayLR: [0.1, 0.12, 0], ayRR: [0.1, -0.12, 0],
    parmakL: 0, parmakR: -0.55 * d.fren, isaretR: -0.35 * d.fren, basL: d.dugme,
  });
  if (d.yerde > 0) { // duruşta sol ayak yerde
    const u = yumusak(d.yerde);
    p.ayL = [0.26 + 0.2 * u, 0.45 - 0.34 * u + 0.08 * sin(PI * u), -0.02 - 0.08 * u]; p.ayLR = [0.1 * (1 - u), 0.12 + 0.2 * u, 0];
    p.kalca = [p.kalca[0] + 0.05 * u, p.kalca[1] - 0.025 * u, p.kalca[2]]; p.dizL = [0.6, 0, 1];
  }
  return p;
}
export function yolcuPozu(d: Surus): Poz {
  const ivme = Math.max(-1, Math.min(1, d.ivme / 7)), bozuk = d.titre * sin(d.t * 37 + 2) + 0.0014 * sin(d.t * 53);
  return poz({
    kalca: [-d.yatis * 0.07, 0.955 + bozuk * 0.6, -0.52], kalcaR: [0.05, 0, d.yatis * 0.04],
    govde: [0.14 - ivme * 0.09, 0, d.yatis * 0.06], bas: [-0.1, Math.max(-1, Math.min(1, d.bak * 1.2)), d.yatis * 0.2],
    elL: [0.18, 1.07, -0.24], elR: [-0.18, 1.07, -0.24], dirsekL: [1, -0.4, -0.5], dirsekR: [-1, -0.4, -0.5],
    ayL: [0.28, 0.48, -0.38], ayR: [-0.28, 0.48, -0.38], dizL: [0.6, 0.1, 1], dizR: [-0.6, 0.1, 1], parmakL: -0.2, parmakR: -0.2,
  });
}

// ---------------- inme (binme = tersi) ----------------
export const INIS_SURE = 2.5;
/** Kök motosiklettir; sürücü sola (+x) iner. */
export function inis(t: number): Poz {
  const otur = surucuPozu({ ...SURUS_SIFIR }, 0);
  const sele = (d: Partial<Poz>) => poz(d, otur);
  const ayakta = poz({ kalca: [0.78, 0.965, -0.2], ayL: [0.92, 0.11, -0.2], ayR: [0.64, 0.11, -0.2], elL: [1.09, 0.8, -0.14], elR: [0.47, 0.8, -0.14] });
  const basar = surucuPozu({ ...SURUS_SIFIR, yerde: 1 }, 0);
  return kare([
    [0, otur],
    [0.2, sele({ govde: [0.42, 0, 0], bas: [-0.32, 0, 0] })],
    [0.42, basar],
    [0.65, poz({ bas: [-0.15, 0.85, 0], govde: [0.25, 0.15, 0] }, basar)],
    [0.9, poz({ ayL: [0.44, 0.13, -0.08], bas: [0.05, 0.4, 0] }, basar)],
    [1.15, poz({ kalca: [0.14, 1.09, -0.3], kalcaR: [0.35, 0, 0], govde: [0.5, 0, 0], bas: [-0.4, 0, 0], ayL: [0.44, 0.11, -0.1], ayR: [-0.34, 0.86, -0.5], dizR: [-1, 0.6, 0.2], ayRR: [0.9, -0.4, 0] }, basar)],
    [1.45, poz({ kalca: [0.3, 1.1, -0.27], kalcaR: [0.4, 0.2, -0.12], govde: [0.55, 0.1, 0], bas: [-0.4, 0, 0], ayL: [0.44, 0.11, -0.1], ayR: [-0.02, 1.2, -0.92], dizR: [-0.6, 1, -0.2], ayRR: [1.2, -0.2, 0], elR: [0.0, 1.15, 0.12], elRW: 0.2 }, basar)],
    [1.8, poz({ kalca: [0.48, 0.95, -0.22], kalcaR: [0.18, 0, 0], govde: [0.26, 0, 0], bas: [-0.15, 0, 0], ayL: [0.45, 0.11, -0.08], ayR: [0.6, 0.11, -0.34], dizL: [0.2, 0, 1], dizR: [-0.1, 0, 1], ayLR: [0, 0.1, 0], ayRR: [0, -0.05, 0], elL: [0.4, 1.12, 0.22], elR: [0.3, 0.86, -0.12], elLW: 0.8, elRW: 0, parmakL: -0.3, parmakR: -0.4 }, basar)],
    [2.15, poz({ kalca: [0.67, 0.955, -0.2], kalcaR: [0, 0, 0.04], govde: [0.08, 0, 0], ayL: [0.86, 0.17, -0.2], ayR: [0.62, 0.11, -0.3], elL: [0.96, 0.86, -0.1], elR: [0.36, 0.82, -0.18] }, ayakta)],
    [2.5, ayakta],
  ], t);
}
/** Arkadaki polis önce iner (sağa). */
export function yolcuInis(t: number): Poz {
  const otur = yolcuPozu({ ...SURUS_SIFIR });
  const ayakta = poz({ kalca: [-0.82, 0.965, -0.72], ayL: [-0.68, 0.11, -0.72], ayR: [-0.96, 0.11, -0.72], elL: [-0.51, 0.8, -0.66], elR: [-1.13, 0.8, -0.66] });
  return kare([
    [0, otur],
    [0.3, poz({ kalca: [-0.08, 1.06, -0.68], govde: [0.35, 0, 0], ayR: [-0.42, 0.34, -0.5], elL: [0.15, 1.12, -0.5] }, otur)],
    [0.65, poz({ kalca: [-0.32, 1.12, -0.7], kalcaR: [0.3, 0, 0.12], govde: [0.45, 0, 0], ayR: [-0.56, 0.11, -0.6], ayL: [-0.05, 1.22, -1.02], dizL: [0.6, 1, -0.2], elL: [-0.12, 1.14, -0.55], elR: [-0.6, 1.0, -0.55], ayLR: [1.1, 0.2, 0] }, otur)],
    [1.05, poz({ kalca: [-0.62, 0.95, -0.72], govde: [0.15, 0, 0], ayL: [-0.6, 0.11, -0.62], ayR: [-0.74, 0.11, -0.82], elL: [-0.3, 0.9, -0.6], elR: [-0.9, 0.85, -0.68] }, ayakta)],
    [1.5, ayakta],
  ], t);
}
export const DURAN_YER = { surucu: [0.78, -0.2] as [number, number], yolcu: [-0.82, -0.72] as [number, number] };
export { ayna };

/** GLB'ye pişirilen bütün klipler. */
export function klipListesi(): { ad: string; sure: number; dongu: boolean; f: (t: number) => Poz }[] {
  const adim = (ad: string, a = YURUYUS[ad]) => ({ ad, sure: 1, dongu: true, f: (t: number) => adimPozu(a, t) });
  const d = (ad: string, sure: number, f: (t: number) => Poz, dongu = false) => ({ ad, sure, dongu, f });
  const s = (e: Partial<Surus>) => (t: number) => surucuPozu({ ...SURUS_SIFIR, ...e, t }, (e.dire || 0) * 0.3);
  return [
    d('Idle', PI * 2 / 1.7, bekle, true), ...Object.keys(YURUYUS).map((k) => adim(k)), d('Chase', 1, kovala, true),
    d('TurnLeft', 0.5, (t) => donus(t, 1)), d('TurnRight', 0.5, (t) => donus(t, -1)), d('Stop', 0.45, frenAdimi), d('Jump', 0.5, zipla), d('Land', 0.35, in_), d('Stumble', 0.95, sendele),
    d('Exhausted', PI * 2 / 4.2, yorgun, true), d('ShiftWeight', 5.2, agirlikAktar),
    d('RadioDraw', 1.1, telsizCek), d('RadioTalk', 4, telsizKonus, true), d('RadioListen', 4, telsizDinle, true), d('RadioHolster', 1.15, telsizTak),
    ...Object.entries(JESTLER).map(([ad, j]) => d(ad, j.sure, j.f)),
    d('DismountBike', INIS_SURE, inis), d('MountBike', INIS_SURE, (t) => inis(INIS_SURE - t)),
    d('BikeIdle', 2, s({ yerde: 1 }), true), d('BikeAccelerate', 1, s({ v: 12, ivme: 5, gaz: 1 }), true), d('BikeBrake', 1, s({ v: 9, ivme: -7, fren: 1 }), true),
    d('BikeLeanLeft', 1, s({ v: 14, yatis: -0.5, dire: -0.5 }), true), d('BikeLeanRight', 1, s({ v: 14, yatis: 0.5, dire: 0.5 }), true),
  ];
}
