// Hatalı park tutanağı: paketin doğrulama kuralı (code/game.mjs › issue) ve cihazdaki kayıt.
export interface Delil { photo: string; plate: string; zone: string; violation: string; plateVisible: boolean; signVisible: boolean; stationary: boolean; episode: number; confirmed: boolean; yer: string; saat: string; }

/** Neden kesilemeyeceğini söyler; boşsa tutanak geçerlidir. */
export function eksik(e: Delil, kayit: Map<string, Delil>): string {
  if (!e.photo) return 'Fotoğraf yok.';
  if (!e.plateVisible) return 'Plaka karede okunmuyor.';
  if (!e.signVisible) return 'Yasak tabelası / işareti karede yok.';
  if (!e.stationary) return 'Araç duruyor olmalı; bekleyen trafik ihlal sayılmaz.';
  if (!e.plate || !e.confirmed) return 'Plakayı doğrula.';
  if (!e.zone || !e.episode) return 'Bu araç için bir park ihlali tespit edilmedi.';
  if (e.zone !== e.violation) return 'Seçilen ihlal türü fotoğrafla uyuşmuyor.';
  if (kayit.has(JSON.stringify([e.plate, e.episode]))) return 'Bu park için zaten tutanak kesilmiş.';
  return '';
}
export function issue(e: Delil, kayit: Map<string, Delil>) {
  if (eksik(e, kayit)) return false;
  kayit.set(JSON.stringify([e.plate, e.episode]), { ...e }); return true;
}

// ---- IndexedDB (yoksa yalnız bu oturum) ----
const bellek: Delil[] = [];
function ac(): Promise<IDBDatabase | null> {
  return new Promise((coz) => {
    try {
      const r = indexedDB.open('yunus01', 1);
      r.onupgradeneeded = () => r.result.createObjectStore('tutanak', { autoIncrement: true });
      r.onsuccess = () => coz(r.result); r.onerror = () => coz(null);
    } catch { coz(null); }
  });
}
export async function sakla(e: Delil): Promise<boolean> {
  bellek.push(e);
  const db = await ac(); if (!db) return false;
  return new Promise((coz) => { try { const t = db.transaction('tutanak', 'readwrite'); t.objectStore('tutanak').add(e); t.oncomplete = () => coz(true); t.onerror = () => coz(false); } catch { coz(false); } });
}
export async function gecmis(): Promise<Delil[]> {
  const db = await ac(); if (!db) return [...bellek].reverse();
  return new Promise((coz) => { try { const r = db.transaction('tutanak').objectStore('tutanak').getAll(); r.onsuccess = () => coz((r.result as Delil[]).reverse().slice(0, 30)); r.onerror = () => coz([...bellek].reverse()); } catch { coz([...bellek].reverse()); } });
}
