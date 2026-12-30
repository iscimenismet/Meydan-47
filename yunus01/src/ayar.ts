// Tüm oynanış ayarları tek yerde. Hızlar m/s.
export const AYAR = {
  adim: 1 / 60,
  motor: { ivme: 5.6, azami: 125 / 3.6, fren: 7.8, sertFren: 11, geri: 5 / 3.6, geriBekle: 0.45, yanalIvme: 9, enAzYaricap: 2.6 },
  gorus: { mesafe: 95, yakin: 22, aci: 1.95, uyari: 2, arama: 6, kayip: 45 },
  durdurma: { enAz: 7, enCok: 27, sure: 8, azalma: 0.06 },
  siren: { enAz: 25, enCok: 70 },
  trafik: { dusuk: 18, orta: 28, yuksek: 36 },
  yaya: { dusuk: 14, orta: 22, yuksek: 30 },
  supheli: { egitim: 12.5, normal: 14.5, gece: 15.5 },
  yaya_mod: { yuru: 1.9, kos: 4.9, kacak: 3.9, yakala: 2.1 },
  cagriGecikmesi: 17,
};
