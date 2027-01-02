// Paketin bina yerleşimlerini oyun koordinatına çevirir (z = -kuzey) ve birini banka yapar.
import { readFileSync, writeFileSync } from 'node:fs';
const oku = (f) => JSON.parse(readFileSync(f, 'utf8'));
const y = oku('assets/map/placements.json').map((p) => ({ x: +p.x.toFixed(2), z: +(-p.y).toFixed(2), w: +p.w.toFixed(3), d: +p.d.toFixed(3), a: +p.a.toFixed(4), m: p.asset }));
const yollar = oku('assets/map/roads.json').ways.filter((w) => w.tags.name && /primary|secondary|tertiary|residential/.test(w.tags.highway));
const yakin = (x, z) => {
  let en = { d: 1e9 };
  for (const w of yollar) for (let i = 1; i < w.xy.length; i++) {
    const [ax, ay] = w.xy[i - 1], [bx, by] = w.xy[i], az = -ay, bz = -by, dx = bx - ax, dz = bz - az;
    const t = Math.max(0, Math.min(1, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz || 1)));
    const px = ax + dx * t, pz = az + dz * t, d = Math.hypot(px - x, pz - z);
    if (d < en.d) en = { d, x: px, z: pz, ad: w.tags.name };
  }
  return en;
};
const aday = y.map((p, i) => ({ i, p, r: yakin(p.x, p.z) })).filter((a) => Math.hypot(a.p.x, a.p.z) > 180 && Math.hypot(a.p.x, a.p.z) < 520).sort((a, b) => a.r.d - b.r.d)[0];
const banka = y[aday.i]; banka.m = 'Bank'; banka.w = banka.d = 1.45; banka.h = 1.7; banka.a = +(Math.atan2(aday.r.x - banka.x, aday.r.z - banka.z) + Math.PI).toFixed(4);  // modelin cephesi -z'ye bakar
writeFileSync('data/v3-yerlesim.json', JSON.stringify({ binalar: y, banka: { x: banka.x, z: banka.z, kapi: [+aday.r.x.toFixed(2), +aday.r.z.toFixed(2)], yol: aday.r.ad } }));
console.log('bina', y.length, 'banka', banka.x, banka.z, aday.r.ad, aday.r.d.toFixed(1));
