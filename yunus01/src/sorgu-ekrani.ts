// GBT / araç sorgu ekranı ve durdurulan kişiyle konuşma penceresi.
import { sicil, konusma, sor, tavir, SORULAR, type Soru } from './sicil.ts';
import type { Kimlik, AracIslemi } from './asayis.ts';

const tl = (n: number) => n.toLocaleString('tr-TR') + ' ₺';
const esc = (s: string) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!);
export interface Eylem { id: string; ad: string; ana?: boolean; }

function basisli(kok: HTMLElement, secici: string, f: (b: HTMLElement) => void) {
  for (const b of kok.querySelectorAll<HTMLElement>(secici)) b.onclick = () => f(b);
}

export function gbtEkrani(kok: HTMLElement, o: { kimlik: Kimlik; arac?: AracIslemi; foto: string; bekle: boolean; eylemler: Eylem[]; sec: (id: string) => void }) {
  const k = o.kimlik, s = sicil(k), i = o.arac;
  const borc = s.cezalar.filter((c) => !c.odendi).reduce((t, c) => t + c.tutar, 0);
  const durum = k.arama ? ['kirmizi', `ARANIYOR — ${k.arama}`] : borc ? ['sari', `Arama yok · ödenmemiş ceza ${tl(borc)}`] : ['yesil', 'Arama kaydı yok'];
  const satir = (a: string, b: string, sinif = '') => `<div class="sat ${sinif}"><span>${a}</span><b>${b}</b></div>`;
  const doldur = () => {
    kok.innerHTML = `<div class="ortu gbt" id="gbt-ekran"><div class="ic">
      <header><b>GBT SORGU SONUCU</b><small>Kurgusal oyun verisi</small></header>
      <div class="durum ${durum[0]}">${esc(durum[1])}</div>
      <div class="kimlik">${o.foto ? `<img src="${o.foto}" alt="">` : '<div class="silik">👤</div>'}<div>
        ${satir('Ad Soyad', esc(k.ad))}${satir('T.C. No', k.no)}${satir('Doğum', `${s.dogum} · ${s.dogumYeri} (${k.yas})`)}${satir('Meslek', s.meslek)}${satir('Adres', s.adres)}</div></div>
      <h4>Adli kayıtlar (${s.kayitlar.length})</h4>
      ${s.kayitlar.length ? s.kayitlar.map((x) => satir(`${x.tarih} · ${x.konu}`, x.sonuc)).join('') : '<p>Kayıt bulunmuyor.</p>'}
      <h4>Trafik cezaları (${s.cezalar.length})${borc ? ` · borç ${tl(borc)}` : ''}</h4>
      ${s.cezalar.length ? s.cezalar.map((c) => satir(`${c.tarih} · ${c.tur}`, `${tl(c.tutar)} · ${c.odendi ? 'ödendi' : 'ÖDENMEDİ'}`, c.odendi ? '' : 'borc')).join('') : '<p>Ceza kaydı yok.</p>'}
      <h4>Sürücü belgesi</h4>${i?.ihlaller.includes('ehliyet') ? '<p class="borc">Geçerli sürücü belgesi YOK.</p>' : satir(`Sınıf ${s.ehliyet.sinif} · ${s.ehliyet.yil} yıllık`, `Ceza puanı ${s.ehliyet.puan}/100`)}
      ${i ? `<h4>Araç · ${i.plaka}</h4>${satir('Tip', `${s.arac.renk} ${i.arac.en < 1 ? 'motosiklet' : s.arac.model}, ${s.arac.yil}`)}${satir('Muayene', i.ihlaller.includes('muayene') ? 'SÜRESİ GEÇMİŞ' : 'Geçerli', i.ihlaller.includes('muayene') ? 'borc' : '')}${satir('Zorunlu sigorta', i.ihlaller.includes('sigorta') ? 'YOK' : 'Var', i.ihlaller.includes('sigorta') ? 'borc' : '')}` : ''}
      <div class="alt">${o.eylemler.map((e) => `<button data-e="${e.id}" class="${e.ana ? 'ana' : ''}">${e.ad}</button>`).join('')}<button data-e="" id="gbt-kapat">Kapat</button></div></div></div>`;
    basisli(kok, '[data-e]', (b) => o.sec(b.dataset.e!));
  };
  if (!o.bekle) return doldur();
  kok.innerHTML = `<div class="ortu gbt" id="gbt-ekran"><div class="ic"><header><b>GBT SORGUSU</b></header><p class="sorgulaniyor">Merkez sorguluyor… ${esc(k.no)}</p></div></div>`;
  setTimeout(() => { if (kok.querySelector('#gbt-ekran')) doldur(); }, 900);
}

export function konusmaEkrani(kok: HTMLElement, o: { kimlik: Kimlik; unvan: string; foto: string; cevaplandi: (metin: string) => void; kapat: () => void }) {
  const k = o.kimlik;
  const ciz = () => {
    const d = konusma(k);
    kok.innerHTML = `<div class="ortu gbt konusma" id="konusma"><div class="ic">
      <header>${o.foto ? `<img src="${o.foto}" alt="">` : ''}<div><b>${esc(o.unvan)}</b><small>Tavrı: ${tavir(d.gerginlik)}</small><i class="gerginlik"><i style="width:${d.gerginlik}%"></i></i></div></header>
      <div class="satirlar">${d.satirlar.slice(-3).map(([s, c]) => `<p class="ben">${esc(s)}</p><p class="o">${esc(c)}</p>`).join('') || '<p>Bir soru seç.</p>'}</div>
      ${d.ipuclari.length ? `<p class="ipucu">🔎 ${d.ipuclari.map(esc).join(' ')}</p>` : ''}
      <div class="sorular">${(Object.keys(SORULAR) as Soru[]).map((q) => `<button data-q="${q}" class="${d.sorulan.includes(q) ? 'soruldu' : ''}">${SORULAR[q]}</button>`).join('')}</div>
      <div class="alt"><button class="ana" id="konusma-kapat">Konuşmayı bitir</button></div></div></div>`;
    kok.querySelector<HTMLElement>('#konusma-kapat')!.onclick = o.kapat;
    basisli(kok, '[data-q]', (b) => { o.cevaplandi(sor(k, b.dataset.q as Soru)); ciz(); });
    const l = kok.querySelector('.satirlar')!; l.scrollTop = l.scrollHeight;
  };
  ciz();
}
