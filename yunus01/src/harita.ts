// Mini harita ve tam harita.
import { Yol, Nokta, uzak } from './yol.ts';
const OLCEK = 0.75; // px / m
export function haritaTuvali(yol: Yol) {
  const [x0, z0, x1, z1] = yol.veri.alan, pay = 150;
  const c = document.createElement('canvas'); c.width = (x1 - x0 + pay * 2) * OLCEK; c.height = (z1 - z0 + pay * 2) * OLCEK;
  const x = c.getContext('2d')!;
  const px = (a: number) => (a - x0 + pay) * OLCEK, pz = (b: number) => (b - z0 + pay) * OLCEK;
  x.fillStyle = '#1b2442'; x.fillRect(0, 0, c.width, c.height);
  const alan = (p: number[], renk: string) => { x.fillStyle = renk; x.beginPath(); for (let i = 0; i < p.length; i += 2) i ? x.lineTo(px(p[i]), pz(p[i + 1])) : x.moveTo(px(p[i]), pz(p[i + 1])); x.fill(); };
  for (const p of yol.veri.parklar) alan(p.p, '#2e5a3c');
  for (const p of yol.veri.sular) alan(p, '#2b5d86');
  for (const b of yol.veri.binalar) alan(b.p, '#2c375e');
  x.lineCap = 'round'; x.lineJoin = 'round';
  for (const k of [...yol.kenar].sort((a, b) => b.sinif - a.sinif)) {
    x.strokeStyle = k.sinif <= 1 ? '#f0c96a' : k.sinif <= 3 ? '#d7dcef' : '#8b95bd'; x.lineWidth = Math.max(2.5, k.gen * OLCEK * 0.7);
    x.beginPath(); k.pts.forEach((p, i) => (i ? x.lineTo(px(p[0]), pz(p[1])) : x.moveTo(px(p[0]), pz(p[1])))); x.stroke();
  }
  return { c, px, pz, dunya: (cx: number, cz: number): Nokta => [cx / OLCEK + x0 - pay, cz / OLCEK + z0 - pay], olcek: OLCEK };
}
export type HaritaTuvali = ReturnType<typeof haritaTuvali>;
export interface Isaretler { ben: { x: number; z: number; a: number }; motor?: Nokta; hedef?: Nokta; cagri?: Nokta; bolge?: { x: number; z: number; r: number; aci: number }; rota?: Nokta[]; guzergah?: Nokta[]; iz?: Nokta[]; gozlem?: Nokta[][]; destek?: [number, number, string][]; ambulans?: Nokta; }

export function isaretCiz(x: CanvasRenderingContext2D, h: HaritaTuvali, s: Isaretler, b: number) {
  const cizgi = (p: Nokta[], renk: string, w: number) => { x.strokeStyle = renk; x.lineWidth = w * b; x.beginPath(); p.forEach((q, i) => (i ? x.lineTo(h.px(q[0]), h.pz(q[1])) : x.moveTo(h.px(q[0]), h.pz(q[1])))); x.stroke(); };
  if (s.guzergah) cizgi(s.guzergah, '#ff8a3c', 4);
  if (s.rota) cizgi(s.rota, '#35c8ff', 4);
  if (s.iz) cizgi(s.iz, '#35c8ff', 3);
  if (s.gozlem) for (const g of s.gozlem) cizgi(g, '#ff4a55', 4);
  const nokta = (p: Nokta, renk: string, harf: string, r = 9) => { x.fillStyle = renk; x.beginPath(); x.arc(h.px(p[0]), h.pz(p[1]), r * b, 0, 6.29); x.fill(); x.fillStyle = '#fff'; x.font = `bold ${11 * b}px system-ui`; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(harf, h.px(p[0]), h.pz(p[1])); };
  if (s.bolge) {
    const q = s.bolge; x.fillStyle = 'rgba(255,90,90,.18)'; x.strokeStyle = '#ff6b6b'; x.lineWidth = 2 * b;
    x.beginPath(); x.arc(h.px(q.x), h.pz(q.z), q.r * h.olcek, 0, 6.29); x.fill(); x.stroke();
    for (const d of [-0.8, 0.8]) cizgi([[q.x, q.z], [q.x + Math.sin(q.aci + d) * q.r, q.z + Math.cos(q.aci + d) * q.r]], '#ff9a9a', 2);
  }
  if (s.cagri) nokta(s.cagri, '#e3232f', '!');
  if (s.hedef) nokta(s.hedef, '#e3232f', '◎');
  if (s.ambulans) nokta(s.ambulans, '#fff', '', 6), nokta(s.ambulans, '#e3232f', '+', 4);
  if (s.motor) nokta(s.motor, '#c21b24', 'M');
  for (const d of s.destek || []) nokta([d[0], d[1]], '#19a35a', d[2], 8);
  x.save(); x.translate(h.px(s.ben.x), h.pz(s.ben.z)); x.rotate(Math.PI - s.ben.a);
  x.fillStyle = '#2f6bff'; x.strokeStyle = '#fff'; x.lineWidth = 2 * b; x.beginPath(); x.moveTo(0, -11 * b); x.lineTo(7 * b, 8 * b); x.lineTo(0, 4 * b); x.lineTo(-7 * b, 8 * b); x.closePath(); x.fill(); x.stroke(); x.restore();
}
export function miniCiz(cv: HTMLCanvasElement, h: HaritaTuvali, s: Isaretler) {
  const x = cv.getContext('2d')!, W = cv.width, olc = 1.25; // tuval pikseli başına büyütme
  x.setTransform(1, 0, 0, 1, 0, 0); x.fillStyle = '#1b2442'; x.fillRect(0, 0, W, W);
  x.translate(W / 2, W * 0.6); x.rotate(s.ben.a - Math.PI); x.scale(olc, olc); x.translate(-h.px(s.ben.x), -h.pz(s.ben.z));
  x.drawImage(h.c, 0, 0);
  isaretCiz(x, h, s, 1.1);
  // ekran dışındaki hedef için kenar oku
  const t = s.hedef || s.cagri;
  x.setTransform(1, 0, 0, 1, 0, 0);
  if (t && uzak(t[0], t[1], s.ben.x, s.ben.z) > 85) {
    const a = Math.atan2(t[0] - s.ben.x, t[1] - s.ben.z) - s.ben.a, r = W / 2 - 16, ox = W / 2 - Math.sin(a) * r, oz = W / 2 - Math.cos(a) * r;
    x.fillStyle = '#e3232f'; x.beginPath(); x.arc(ox, oz, 12, 0, 6.29); x.fill(); x.fillStyle = '#fff'; x.font = 'bold 15px system-ui'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText('!', ox, oz);
  }
  // kuzey
  const n = s.ben.a - Math.PI - Math.PI / 2, r = W / 2 - 15;
  x.fillStyle = '#fff'; x.font = 'bold 18px system-ui'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText('K', W / 2 + Math.cos(n) * r, W / 2 + Math.sin(n) * r);
}
