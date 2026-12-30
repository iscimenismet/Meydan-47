export interface Olcum { basari: boolean; yayaTemas: number; aracTemas: number; duvarTemas: number; kaldirim: number; yanlis: number; sure: number; par: number; }
/** 100 üzerinden: görev 50, sivil güvenliği 25, temiz sürüş 15, süre 10. */
export function puanla(o: Olcum) {
  const nedenler: string[] = [];
  const hedef = o.basari ? 50 : 0;
  if (!o.basari) nedenler.push('Görev hedefi tamamlanmadı: −50');
  const sivilK = Math.min(25, o.yayaTemas * 12 + o.aracTemas * 4 + o.yanlis * 2);
  if (o.yayaTemas) nedenler.push(`Yaya teması (${o.yayaTemas}): −${Math.min(25, o.yayaTemas * 12)}`);
  if (o.aracTemas) nedenler.push(`Araca çarpma (${o.aracTemas}): −${o.aracTemas * 4}`);
  if (o.yanlis) nedenler.push(`Yanlış araç durdurma (${o.yanlis}): −${o.yanlis * 2}`);
  const temizK = Math.min(15, o.duvarTemas * 3 + o.aracTemas * 2 + Math.floor(o.kaldirim / 2));
  if (o.duvarTemas) nedenler.push(`Duvar / direk teması (${o.duvarTemas}): −${o.duvarTemas * 3}`);
  if (o.kaldirim >= 2) nedenler.push(`Kaldırımda sürüş (${Math.round(o.kaldirim)} sn): −${Math.floor(o.kaldirim / 2)}`);
  const sure = o.basari ? Math.round(10 * Math.max(0, Math.min(1, 2 - o.sure / o.par))) : 0;
  if (o.basari && sure < 10) nedenler.push(`Hedef süre ${o.par} sn aşıldı: −${10 - sure}`);
  return { hedef, sivil: 25 - sivilK, temiz: 15 - temizK, sure, toplam: hedef + 25 - sivilK + 15 - temizK + sure, nedenler };
}
