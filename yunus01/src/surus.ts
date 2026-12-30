// Motosiklet fiziği ve çarpışma. Çizimden bağımsız.
import { AYAR } from './ayar.ts';
import { Yol, sinirla } from './yol.ts';

export interface Girdi { gaz: number; fren: number; yon: number; sert: boolean; }
export interface Kutu { x: number; z: number; a: number; en: number; boy: number; v?: number; }
export interface Motor { x: number; z: number; a: number; v: number; yatis: number; yunuslama: number; dire: number; geriT: number; toparlan: number; kaldirim: boolean; vites: number; devir: number; vitesT: number; gazY: number; susV: number; kayma: number; }
export const yeniMotor = (x: number, z: number, a: number): Motor => ({ x, z, a, v: 0, yatis: 0, yunuslama: 0, dire: 0, geriT: 0, toparlan: 0, kaldirim: false, vites: 1, devir: 0.12, vitesT: 0, gazY: 0, susV: 0, kayma: 0 });
/** Vites üst hızları (m/s). */
const VITES = [0, 9, 14.5, 19.5, 24.5, 29.5, 35];

export function hizAdim(m: Motor, g: Girdi, dt: number): void {
  const M = AYAR.motor, onceki = m.v;
  // gaz kolu bir anda açılmaz
  m.gazY += ((m.toparlan > 0 ? 0 : g.gaz) - m.gazY) * Math.min(1, dt * (g.gaz > m.gazY ? 9 : 16));
  const gaz = m.gazY < 0.02 ? 0 : m.gazY;
  // vites ve devir
  const h = Math.abs(m.v);
  if (m.vitesT > 0) m.vitesT -= dt;
  else if (m.vites < 6 && h > VITES[m.vites] * 0.97) { m.vites++; m.vitesT = 0.16; }
  else if (m.vites > 1 && h < VITES[m.vites - 1] * 0.78) { m.vites--; m.vitesT = 0.08; }
  const alt = VITES[m.vites - 1] * 0.55, hedefDevir = h < 1 ? 0.1 + gaz * 0.25 : sinirla(0.18 + 0.82 * (h - alt) / (VITES[m.vites] - alt), 0.15, 1);
  m.devir += (hedefDevir - m.devir) * Math.min(1, dt * 14);
  const cekis = m.vitesT > 0 ? 0.45 : 0.9 + 0.24 * Math.sin(m.devir * Math.PI);
  if (g.sert) m.v = Math.sign(m.v) * Math.max(0, Math.abs(m.v) - M.sertFren * dt);
  else if (g.fren > 0) {
    if (m.v > 0.05) m.v = Math.max(0, m.v - M.fren * g.fren * dt);
    else { m.geriT += dt; m.v = m.geriT > M.geriBekle ? -M.geri : 0; }
  } else if (m.v < 0) m.v = 0;
  if (g.fren <= 0) m.geriT = 0;
  if (gaz > 0 && g.fren <= 0 && !g.sert) m.v = Math.min(M.azami, m.v + M.ivme * cekis * gaz * (1 - Math.pow(Math.max(0, m.v) / (M.azami * 1.04), 1.7)) * dt);
  else if (m.v > 0 && g.fren <= 0) m.v = Math.max(0, m.v - (0.9 + 0.0022 * m.v * m.v) * dt);
  if (m.kaldirim && m.v > 7) m.v -= 5 * dt;
  const ivme = (m.v - onceki) / dt;
  // süspansiyon: frende öne dalar, gazda geriye oturur, yaylanarak toparlar
  const hedef = sinirla(-ivme * 0.0085, -0.06, 0.085);
  m.susV += ((hedef - m.yunuslama) * 110 - m.susV * 11) * dt; m.yunuslama += m.susV * dt;
}

export function donusHizi(v: number, yon: number): number {
  const M = AYAR.motor, h = Math.abs(v);
  if (h < 0.05) return 0;
  return -yon * Math.min(h / M.enAzYaricap, M.yanalIvme / Math.max(h, 3), 2.4) * Math.sign(v);
}

export interface Temas { siddet: number; kutu?: Kutu; }
const YARI = 0.36, OFS = [0.68, -0.62];

/** Motoru ilerletir; çarptıysa şiddeti (yaklaşma hızı) döndürür. */
export function motorAdim(m: Motor, g: Girdi, dt: number, yol: Yol, kutular: Kutu[]): Temas | null {
  if (m.toparlan > 0) m.toparlan -= dt;
  hizAdim(m, g, dt);
  m.dire += (g.yon - m.dire) * Math.min(1, dt * 9);
  // hızlıyken motor önce yatar, dönüş yatıştan doğar; yavaşken gidon doğrudan çevirir
  const istek = donusHizi(m.v, m.dire), hedefYatis = sinirla(Math.atan(m.v * istek / 9.8), -0.75, 0.75);
  m.yatis += (hedefYatis - m.yatis) * Math.min(1, dt * 8.5);
  const k = sinirla((Math.abs(m.v) - 4) / 8, 0, 1);
  const w = Math.abs(m.v) < 0.05 ? 0 : istek * (1 - k) + (Math.tan(m.yatis) * 9.8 / (m.v || 1)) * k;
  m.kayma = (g.sert && m.v > 6) || (g.fren > 0 && m.v > 17) || (Math.abs(m.yatis) > 0.62 && g.fren > 0) ? 1 : Math.max(0, m.kayma - dt * 6);
  let temas: Temas | null = null;
  const N = 3;
  for (let i = 0; i < N; i++) {
    m.a += w * dt / N;
    m.x += Math.sin(m.a) * m.v * dt / N; m.z += Math.cos(m.a) * m.v * dt / N;
    for (const o of OFS) {
      const dx = Math.sin(m.a), dz = Math.cos(m.a), px = m.x + dx * o, pz = m.z + dz * o;
      const it = (nx: number, nz: number, pay: number, kutu?: Kutu) => {
        m.x += nx * pay; m.z += nz * pay;
        const dik = -(dx * nx + dz * nz) * m.v; // yüzeye doğru hız
        if (dik <= 0.01) return;
        const siddet = dik + (kutu?.v || 0) * 0.3;
        if (!temas || siddet > temas.siddet) temas = { siddet, kutu };
        if (dik > 7) { m.v *= -0.08; m.toparlan = 1.3; }
        else {
          m.v *= 1 - Math.min(0.5, dik / (Math.abs(m.v) || 1) * 0.35);
          // duvar boyunca yönlen
          const t = Math.atan2(-nz, nx), f = Math.atan2(Math.sin(t - m.a), Math.cos(t - m.a)), f2 = Math.abs(f) > Math.PI / 2 ? f - Math.PI * Math.sign(f) : f;
          m.a += f2 * 0.12;
        }
      };
      for (const s of yol.duvar.al(px, pz)) {
        const ex = s[2] - s[0], ez = s[3] - s[1], t = sinirla(((px - s[0]) * ex + (pz - s[1]) * ez) / (ex * ex + ez * ez || 1), 0, 1);
        const cx = px - s[0] - ex * t, cz = pz - s[1] - ez * t, d = Math.hypot(cx, cz);
        if (d < YARI && d > 1e-4) it(cx / d, cz / d, YARI - d);
      }
      for (const k of kutular) {
        const c = daireKutu(px, pz, YARI, k);
        if (c) it(c[0], c[1], c[2], k);
      }
    }
  }
  const y = yol.enYakin(m.x, m.z);
  m.kaldirim = !y || y.d > y.e.gen / 2 + 0.3;
  return temas;
}

/** Daire ile yönlü kutu: [nx, nz, giriş] ya da null. */
export function daireKutu(px: number, pz: number, r: number, k: Kutu): [number, number, number] | null {
  const dx = px - k.x, dz = pz - k.z;
  if (Math.abs(dx) > 9 || Math.abs(dz) > 9) return null;
  const s = Math.sin(k.a), c = Math.cos(k.a);
  const u = dx * s + dz * c, v = dx * -c + dz * s; // u: ileri, v: sağa
  const hu = k.boy / 2, hv = k.en / 2;
  const cu = sinirla(u, -hu, hu), cv = sinirla(v, -hv, hv);
  let nu = u - cu, nv = v - cv, d = Math.hypot(nu, nv), pay: number;
  if (d > 1e-4) { if (d >= r) return null; nu /= d; nv /= d; pay = r - d; }
  else { const au = hu - Math.abs(u), av = hv - Math.abs(v); if (au < av) { nu = Math.sign(u) || 1; nv = 0; pay = au + r; } else { nu = 0; nv = Math.sign(v) || 1; pay = av + r; } }
  return [nu * s - nv * c, nu * c + nv * s, pay];
}
