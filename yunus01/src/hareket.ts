// Yaya fiziği: ivme, dayanıklılık, atlama, sendeleme; motordan iniş ve biniş geçişleri.
import { AYAR } from './ayar.ts';
import { uzak, sinirla, aciFark, type Yol } from './yol.ts';
import { daireKutu, type Kutu, type Motor } from './surus.ts';

export interface YayaBen { x: number; z: number; a: number; v: number; y: number; vy: number; vx: number; vz: number; ileri: number; yanal: number; guc: number; yorgun: boolean; sendele: number; frenT: number; kosuT: number; }
export const yeniYaya = (x = 0, z = 0, a = 0): YayaBen => ({ x, z, a, v: 0, y: 0, vy: 0, vx: 0, vz: 0, ileri: 0, yanal: 0, guc: 1, yorgun: false, sendele: 0, frenT: 0, kosuT: 0 });
export const INIS_SURE = 2.5;
export interface Gecis { tur: 'in' | 'bin' | 'yaklas'; t: number; yan: 1 | -1; }
export interface YayaGirdi { ix?: number; iz?: number; kam?: number; kos?: boolean; zipla?: boolean; }

/** Motora göre (yana, ileri) yerel noktanın dünya karşılığı. yana: + sol. */
export const motorNokta = (m: { x: number; z: number; a: number }, yana: number, ileri: number): [number, number] =>
  [m.x + Math.cos(m.a) * yana + Math.sin(m.a) * ileri, m.z - Math.sin(m.a) * yana + Math.cos(m.a) * ileri];

export function yayaAdim(y: YayaBen, g: YayaGirdi, dt: number, yol: Yol, kutular: Kutu[]): string | null {
  const A = AYAR.yaya_mod;
  let olay: string | null = null;
  const ix = g.ix || 0, iz = g.iz || 0, b = Math.min(1, Math.hypot(ix, iz)), kam = g.kam ?? y.a;
  y.sendele = Math.max(0, y.sendele - dt); y.frenT = Math.max(0, y.frenT - dt);
  const kosuyor = !!g.kos && b > 0.3 && y.sendele <= 0;
  // dayanıklılık
  const hiz0 = Math.hypot(y.vx, y.vz);
  if (hiz0 > 3.9) y.guc -= dt / 16; else if (hiz0 > 2.8) y.guc -= dt / 50; else y.guc += dt / (b < 0.1 ? 7 : 13);
  y.guc = sinirla(y.guc, 0, 1);
  if (y.guc <= 0) y.yorgun = true; else if (y.guc > 0.35) y.yorgun = false;
  // geri ve yan adımda yüz kameranın baktığı yöne döner
  const geri = !kosuyor && b > 0.05 && (iz < -0.3 || (Math.abs(ix) > 0.7 && Math.abs(iz) < 0.3));
  let hiz = 0;
  if (b > 0.05 && y.sendele <= 0) {
    if (geri) hiz = b * (iz < -0.3 ? 1.3 : 1.45);
    else if (kosuyor) hiz = y.yorgun ? 2.3 : y.guc < 0.3 ? 3.4 + (A.kos - 3.4) * (y.guc / 0.3) : A.kos;
    else hiz = b <= 0.55 ? 1.5 * (b / 0.55) : 1.5 + (A.yuru + 0.5 - 1.5) * ((b - 0.55) / 0.45);
    if (y.yorgun) hiz = Math.min(hiz, 2.3);
  }
  const yon = kam - Math.atan2(ix, iz);
  const hx = b > 0.05 ? Math.sin(yon) * hiz : 0, hz = b > 0.05 ? Math.cos(yon) * hiz : 0;
  // yön: ani tersine dönüşte denge kaybı
  if (!geri && b > 0.3 && hiz0 > 4.4 && y.y <= 0 && Math.abs(aciFark(yon, Math.atan2(y.vx, y.vz))) > 2.5) { y.sendele = 0.9; olay = 'sendele'; }
  if (b > 0.05 && y.sendele <= 0) { const hedef = geri ? kam : yon; y.a += aciFark(hedef, y.a) * Math.min(1, dt * (hiz0 > 3 ? 7 : 11)); }
  // ivme: tam hızdan sıfıra bir anda düşülmez
  if (y.y <= 0) {
    const dx = hx - y.vx, dz = hz - y.vz, d = Math.hypot(dx, dz), en = (Math.hypot(hx, hz) < hiz0 ? 8.5 : 7) * dt;
    if (d > en) { y.vx += dx / d * en; y.vz += dz / d * en; } else { y.vx = hx; y.vz = hz; }
    if (b < 0.05 && hiz0 > 3.6 && y.frenT <= 0 && y.kosuT > 0.6) { y.frenT = 0.6; y.kosuT = 0; olay = 'fren'; }
  }
  y.kosuT = hiz0 > 3.6 ? y.kosuT + dt : y.frenT > 0 ? y.kosuT : 0;
  // atlama
  if (g.zipla && y.y <= 0 && y.sendele <= 0) { y.vy = 3.5; y.y = 0.001; y.guc = Math.max(0, y.guc - 0.06); olay = 'atla'; }
  if (y.y > 0) { y.vy -= 11 * dt; y.y += y.vy * dt; if (y.y <= 0) { y.y = 0; y.vy = 0; olay = 'in'; } }
  let nx = y.x + y.vx * dt, nz = y.z + y.vz * dt;
  const x0 = nx, z0 = nz;
  for (const s of yol.duvar.al(nx, nz)) {
    const ex = s[2] - s[0], ez = s[3] - s[1], t = sinirla(((nx - s[0]) * ex + (nz - s[1]) * ez) / (ex * ex + ez * ez || 1), 0, 1);
    const cx = nx - s[0] - ex * t, cz = nz - s[1] - ez * t, d = Math.hypot(cx, cz);
    if (d < 0.35 && d > 1e-4) { nx += cx / d * (0.35 - d); nz += cz / d * (0.35 - d); }
  }
  // alçak engel (scooter, motor) atlanarak geçilir
  for (const k of kutular) { if (y.y > 0.35 && k.en < 1) continue; const c = daireKutu(nx, nz, 0.3, k); if (c) { nx += c[0] * c[2]; nz += c[1] * c[2]; } }
  const itme = Math.hypot(nx - x0, nz - z0) / Math.max(dt, 1e-4);
  if (itme > 3.6 && hiz0 > 4.2 && y.sendele <= 0) { y.sendele = 0.9; y.vx *= 0.25; y.vz *= 0.25; olay = 'sendele'; }
  const yx = (nx - y.x) / dt, yz = (nz - y.z) / dt;
  y.x = nx; y.z = nz;
  y.v = Math.hypot(yx, yz);
  y.ileri = yx * Math.sin(y.a) + yz * Math.cos(y.a); y.yanal = yx * Math.cos(y.a) - yz * Math.sin(y.a);
  return olay;
}

/** NPC ve polisleri duvar ve araçların dışında tutar. */
export function disariIt(yol: Yol, kutular: Kutu[], x: number, z: number, r = 0.32): [number, number] {
  for (const s of yol.duvar.al(x, z)) {
    const ex = s[2] - s[0], ez = s[3] - s[1], t = sinirla(((x - s[0]) * ex + (z - s[1]) * ez) / (ex * ex + ez * ez || 1), 0, 1);
    const cx = x - s[0] - ex * t, cz = z - s[1] - ez * t, d = Math.hypot(cx, cz);
    if (d < r && d > 1e-4) { x += cx / d * (r - d); z += cz / d * (r - d); }
  }
  for (const k of kutular) { const c = daireKutu(x, z, r, k); if (c) { x += c[0] * c[2]; z += c[1] * c[2]; } }
  return [x, z];
}
/** İniş tarafında duvar ya da araç var mı; boş taraf yoksa null. */
export function inisYani(m: Motor, yol: Yol, kutular: Kutu[]): 1 | -1 | null {
  for (const yan of [1, -1] as const) {
    let bos = true;
    for (const u of [0.55, 0.95]) {
      const [x, z] = motorNokta(m, yan * u, -0.2);
      if (!yol.gorur(m.x, m.z, x, z) || kutular.some((k) => daireKutu(x, z, 0.3, k))) bos = false;
    }
    if (bos) return yan;
  }
  return null;
}
/** Binme noktasına doğru doğal adımlarla yürütür; vardıysa true. */
export function yaklas(y: YayaBen, m: Motor, yan: number, dt: number): boolean {
  const [hx, hz] = motorNokta(m, yan * 0.78, -0.2), d = uzak(y.x, y.z, hx, hz);
  if (d > 0.06) {
    const hiz = Math.min(1.4, 0.4 + d * 2), a = Math.atan2(hx - y.x, hz - y.z), ad = Math.min(d, hiz * dt);
    y.x += Math.sin(a) * ad; y.z += Math.cos(a) * ad; y.a += aciFark(a, y.a) * Math.min(1, dt * 9); y.v = y.ileri = hiz; y.yanal = 0;
    return false;
  }
  y.v = y.ileri = y.yanal = 0; y.vx = y.vz = 0;
  y.a += aciFark(m.a, y.a) * Math.min(1, dt * 8);
  if (Math.abs(aciFark(m.a, y.a)) > 0.05) return false;
  y.a = m.a; y.x = hx; y.z = hz;
  return true;
}
