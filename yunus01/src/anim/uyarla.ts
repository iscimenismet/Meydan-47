// Pozlar Yunus sürücüsünün ölçülerine göre yazıldı; uzun boylu, düz bacaklı mavi polise uyarlar.
import { kopya, type Poz } from './iskelet.ts';
export function uyarla(p: Poz): Poz {
  const o = kopya(p);
  o.kalca[1] -= 0.038; o.elL[1] += 0.035; o.elR[1] += 0.035;
  return o;
}
