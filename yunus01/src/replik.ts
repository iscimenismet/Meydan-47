// Telsiz ve saha konuşmaları: her durum için en az dört seçenek; aynısı üst üste gelmez.
const R = {
  yolda: ['Merkez, anlaşıldı. Olay yerine intikal ediyoruz.', 'Anlaşıldı merkez, yoldayız.', 'Merkez, ekip olay yerine hareket etti.', 'Tamamdır merkez, birkaç dakikaya oradayız.'],
  geldik: ['Merkez, destek ekibi olay yerinde.', 'Merkez, olay yerine vardık.', 'Ekip olay yerinde, merkez.', 'Merkez, adrese ulaştık, devralıyoruz.'],
  selam: ['Arkadaşlar, destek için geldik.', 'Yunus 01, yanındayız.', 'Geldik meslektaşım, durum nedir?', 'Buradayız, söyle ne yapıyoruz.'],
  kaciyor: ['Merkez, şahıs yaya olarak uzaklaşıyor.', 'Kaçıyor! Peşindeyiz merkez.', 'Merkez, şüpheli koşarak uzaklaşıyor, takipteyiz.', 'Şahıs kaçtı, yaya takip başlıyor.'],
  dur: ['Polis! Lütfen durun!', 'Dur! Polis!', 'Olduğun yerde kal, polis!', 'Kaçma, dur!'],
  sakin: ['Sakin olun, ellerinizi görebileceğimiz şekilde tutun.', 'Ellerin görünsün, ani hareket yapma.', 'Tamam, sakin. Ellerini kaldır.', 'Kimse zarar görmeyecek, ellerini göreyim.'],
  kontrolde: ['Merkez, olay kontrol altında.', 'Merkez, şahıs kontrol altında.', 'Durum sakin merkez, işlem tamam.', 'Merkez, sorun çözüldü.'],
  donuyor: ['Anlaşıldı merkez, devriyeye devam ediyoruz.', 'Merkez, ekip araca dönüyor, devriyedeyiz.', 'Buradaki işimiz bitti, devriyeye çıkıyoruz.', 'Merkez, müsaitiz, devriyeye devam.'],
  kayip: ['Gözden kaybettim, son gördüğüm yere bakıyorum.', 'Şahsı göremiyorum, çevreyi tarıyorum.', 'İz kayboldu, sokak aralarına bakıyoruz.', 'Görüş yok, son konuma gidiyorum.'],
  gel: ['Anlaşıldı, arkandayım.', 'Tamam, seninle geliyorum.', 'Peki, önden git.', 'Takipteyim meslektaşım.'],
  bekle: ['Tamam, burayı tutuyorum.', 'Anlaşıldı, burada bekliyorum.', 'Peki, nöbet bende.', 'Buradayım, haber ver.'],
  don: ['Anlaşıldı, araca dönüyorum.', 'Tamam, ekip otosuna geçiyorum.', 'Peki, kolay gelsin.', 'Araca geçiyorum.'],
  vatandas: ['Vatandaşla ben ilgilenirim.', 'Tamam, bir konuşayım.', 'Anlaşıldı, bilgi alıyorum.', 'Hemen soruyorum.'],
  kimlik: ['Kimliğini kontrol ediyorum.', 'Tamam, sorgusunu yapıyorum.', 'Anlaşıldı, GBT bende.', 'Kimliği alıyorum.'],
  ambulans: ['Ambulans istiyorum.', 'Sağlık ekibini çağırıyorum.', 'Merkeze ambulans bildiriyorum.', 'Hemen sağlık talep ediyorum.'],
  trafik: ['Trafiği ben alıyorum.', 'Tamam, yolu düzenliyorum.', 'Anlaşıldı, araçları yönlendiriyorum.', 'Trafik bende.'],
  rapor: ['Tutanağı hazırlıyorum.', 'Anlaşıldı, raporu yazıyorum.', 'Olay kaydını giriyorum.', 'Notları alıyorum.'],
  bitir: ['Görev tamam, anlaşıldı.', 'Tamamdır, toparlanıyoruz.', 'Anlaşıldı, işlem bitti.', 'Peki, olayı kapatıyoruz.'],
  yolkes: ['Yolu kesiyorum, araçlar geçmesin.', 'Tamam, yol kontrolü bende.', 'Anlaşıldı, barikat konumundayız.', 'Yolu kapatıyoruz.'],
  bindir: ['Şahsı ekip otosuna alıyorum.', 'Gel bakalım, araca geçiyoruz.', 'Başına dikkat et, bin.', 'Şüpheliyi araca naklediyorum.'],
  vatandasCevap: ['Kolay gelsin memur bey, bir sorun yok.', 'Az önce biri koşarak geçti.', 'Ben bir şey görmedim vallahi.', 'Şu sokağa doğru gitti sanırım.'],
  supheliKac: ['Yakalayamazsın!', 'Ben bir şey yapmadım!', 'Bırakın beni!', 'Benimle işiniz yok!'],
  supheliTeslim: ['Tamam, teslim oluyorum! Ellerim havada.', 'Tamam abi, tamam, duruyorum.', 'Yoruldum, pes.', 'Tamam memur bey, bir şey yapmayın.'],
  surucuSelam: ['Buyurun memur bey?', 'Hayırdır memur bey, bir sorun mu var?', 'İyi günler, ne oldu?', 'Acelem vardı da…'],
  surucuItiraz: ['Ama ben yavaş gidiyordum!', 'Bu seferlik affetseniz?', 'Vallahi şuradan şuraya gidiyordum.', 'Peki, haklısınız.'],
} as const;
export type Durum = keyof typeof R;
const son = new Map<Durum, number>();
export function replik(d: Durum): string {
  const l = R[d]; let i = Math.floor(Math.random() * l.length);
  if (i === son.get(d)) i = (i + 1) % l.length;
  son.set(d, i); return l[i];
}
export const REPLIKLER = R;
