const AD = 'yunus01';
export const VARSAYILAN = {
  ayar: { hassasiyet: 1, olcek: 1, solak: false, ikili: false, azHareket: false, sarsinti: true, bulanik: true, otoKalite: true, otoGaz: false, kaydirSiren: true, kaydirEsik: 38, otoSiren: false, konusma: true, parlaklik: 0.8, kalite: 'orta', motor: 0.7, siren: 0.6, telsiz: 0.8, ortam: 0.5, siklik: 45, ayik: false },
  rekor: {} as Record<string, number>, vardiya: 0, yakalama: 0,
};
export type Kayit = typeof VARSAYILAN;
export function yukle(): Kayit {
  const k: Kayit = JSON.parse(JSON.stringify(VARSAYILAN));
  try { const v = JSON.parse(localStorage.getItem(AD) || 'null'); if (v) { Object.assign(k.ayar, v.ayar); Object.assign(k.rekor, v.rekor); k.vardiya = v.vardiya || 0; k.yakalama = v.yakalama || 0; } } catch { /* kayıt izni yok */ }
  return k;
}
export function yaz(k: Kayit) { try { localStorage.setItem(AD, JSON.stringify(k)); } catch { /* kayıt izni yok */ } }
