// Görev telefonu: İhbarlar, Plaka sorgu, Kamera, Ceza ve Geçmiş. Dururken ya da yayayken açılır.
import * as THREE from 'three';
import { uzak } from './yol.ts';
import { daireKutu } from './surus.ts';
import { PARK_IHLAL, type ParkKaydi, type ParkIhlal } from './olaylar.ts';
import { eksik, issue, sakla, gecmis, type Delil } from './ceza.ts';
import type { Benzetim } from './benzetim.ts';
import type { Ses } from './ses.ts';

export interface TelefonBag {
  sim: Benzetim; ses: Ses; cizer: THREE.WebGLRenderer; sahne: THREE.Scene;
  katman: HTMLElement; sokak: () => string; ac: (kamera: boolean) => void; kapat: () => void;
}
export class Telefon {
  kamera = new THREE.PerspectiveCamera(55, 1, 0.15, 400);
  private yon = 0; private egim = -0.12; private yakin = 1;
  private kesilen = new Map<string, Delil>();
  private bag: TelefonBag;
  constructor(bag: TelefonBag) { this.bag = bag; }

  kullanilabilir() { const s = this.bag.sim; return !s.gecis && (s.yayaModu || Math.abs(s.motor.v) < 0.5); }
  ana() {
    this.bag.ac(false);
    const s = this.bag.sim, g = s.gorev;
    this.ekran(`<h2>📱 Telefon</h2><div class="uygulama"><button id="t-ihbar">🚨<br>İhbarlar</button><button id="t-plaka">🔎<br>Plaka</button><button id="t-kamera">📷<br>Kamera</button><button id="t-ceza">🧾<br>Ceza</button><button id="t-gecmis">🗂<br>Geçmiş</button></div><button id="t-kapat">Kapat</button>`);
    this.tik('t-ihbar', () => this.ekran(`<h2>İhbarlar</h2><p>${g ? `<b>${g.t.olay}</b><br>${g.durum === 'cagri' ? 'Bekliyor: ekrandan kabul et.' : g.t.cagri}` : 'Açık ihbar yok.'}</p>${g ? '' : '<button class="ana" id="t-iste">İhbar iste</button>'}<button id="t-geri">Geri</button>`, () => { this.tik('t-iste', () => { s.cagriBekle = 0; this.bag.kapat(); }); this.tik('t-geri', () => this.ana()); }));
    this.tik('t-plaka', () => this.plaka());
    this.tik('t-kamera', () => this.kameraAc());
    this.tik('t-ceza', () => this.ekran('<h2>Ceza</h2><p>Tutanak için önce aracın plakası ve yasak tabelası aynı karede görünecek biçimde fotoğraf çek.</p><button class="ana" id="t-cek">Kamerayı aç</button><button id="t-geri">Geri</button>', () => { this.tik('t-cek', () => this.kameraAc()); this.tik('t-geri', () => this.ana()); }));
    this.tik('t-gecmis', () => void this.gecmisEkrani());
    this.tik('t-kapat', () => this.bag.kapat());
  }
  private ekran(ic: string, sonra?: () => void) { this.bag.katman.innerHTML = `<div class="ortu" id="telefon"><div class="ic">${ic}</div></div>`; sonra?.(); }
  private tik(id: string, f: () => void) { const e = this.bag.katman.querySelector<HTMLElement>('#' + id); if (e) e.onclick = () => { this.bag.ses.cal('anahtar'); f(); }; }
  private ben() { const s = this.bag.sim; return s.yayaModu ? s.yaya : s.motor; }
  private plaka() {
    const s = this.bag.sim, b = this.ben();
    const yakin = s.trafik.araclar.filter((a) => a.ozel.plaka && uzak(a.x, a.z, b.x, b.z) < 30);
    this.ekran(`<h2>Plaka sorgu</h2>${yakin.length ? yakin.map((a, i) => `<button data-i="${i}">${a.ozel.plaka}</button>`).join('') : '<p>30 m içinde plakası okunan araç yok.</p>'}<p id="t-sonuc"></p><button id="t-geri">Geri</button>`, () => {
      for (const d of this.bag.katman.querySelectorAll<HTMLElement>('[data-i]')) d.onclick = () => { const a = yakin[+d.dataset.i!]; this.bag.ses.cal('telsiz'); this.bag.katman.querySelector('#t-sonuc')!.textContent = a.ozel.hedef ? `${a.ozel.plaka}: ARANIYOR. Takip/durdurma işlemi yap.` : `${a.ozel.plaka}: sorgu temiz.`; };
      this.tik('t-geri', () => this.ana());
    });
  }
  private async gecmisEkrani() {
    const l = await gecmis();
    this.ekran(`<h2>Geçmiş</h2>${l.length ? l.map((e) => `<div class="makbuz"><img src="${e.photo}" alt=""><span><b>${e.plate}</b><br>${PARK_IHLAL[e.violation as ParkIhlal]}<br><small>${e.yer} · ${e.saat}</small></span></div>`).join('') : '<p>Henüz tutanak yok.</p>'}<button id="t-geri">Geri</button>`, () => this.tik('t-geri', () => this.ana()));
  }

  // ---- kamera ----
  kameraAc() {
    const s = this.bag.sim, b = this.ben();
    this.bag.ac(true);
    const p = this.enYakinPark();
    this.yon = p && uzak(p.arac.x, p.arac.z, b.x, b.z) < 25 ? Math.atan2(p.arac.x - b.x, p.arac.z - b.z) : b.a; this.egim = -0.1; this.yakin = 1;
    this.ekran(`<div class="vizor"></div><div class="kamera-alt"><button id="k-geri">Kapat</button><button id="k-cek" class="ana">● Çek</button><button id="k-yakin">2×</button></div><p class="kamera-ipucu">Parmağınla sürükle · plaka ve tabela aynı karede olsun</p>`);
    const o = this.bag.katman.querySelector<HTMLElement>('#telefon')!; o.classList.add('kamera');
    let son: { x: number; y: number; id: number } | null = null;
    o.onpointerdown = (e) => { if ((e.target as HTMLElement).closest('button')) return; son = { x: e.clientX, y: e.clientY, id: e.pointerId }; };
    o.onpointermove = (e) => { if (!son || son.id !== e.pointerId) return; this.yon += (e.clientX - son.x) * 0.004 / this.yakin; this.egim = Math.max(-0.6, Math.min(0.3, this.egim + (e.clientY - son.y) * 0.003 / this.yakin)); son = { x: e.clientX, y: e.clientY, id: e.pointerId }; this.yerlestir(); };
    o.onpointerup = o.onpointercancel = () => (son = null);
    this.tik('k-geri', () => this.ana());
    this.tik('k-yakin', () => { this.yakin = this.yakin === 1 ? 2 : 1; this.yerlestir(); });
    this.bag.katman.querySelector<HTMLElement>('#k-cek')!.onclick = () => this.cek();
    this.yerlestir();
    void s;
  }
  /** Kamera oyuncunun göz hizasında, hafif önünde. */
  yerlestir() {
    const b = this.ben(), s = this.bag.sim, y = s.yayaModu ? 1.6 : 1.5;
    this.kamera.aspect = innerWidth / innerHeight; this.kamera.fov = (innerHeight > innerWidth ? 68 : 50) / this.yakin; this.kamera.updateProjectionMatrix();
    const x = b.x + Math.sin(this.yon) * 0.55, z = b.z + Math.cos(this.yon) * 0.55;
    this.kamera.position.set(x, y, z);
    this.kamera.lookAt(x + Math.sin(this.yon) * Math.cos(this.egim), y + Math.sin(this.egim), z + Math.cos(this.yon) * Math.cos(this.egim));
    this.kamera.updateMatrixWorld(true);
  }
  /** Testler ve hızlı nişan için: kamerayı bir noktaya çevirir. */
  bakNokta(x: number, z: number, y = 0.6) { const b = this.ben(), d = Math.hypot(x - b.x, z - b.z); this.yon = Math.atan2(x - b.x, z - b.z); this.egim = Math.atan2(y - 1.55, Math.max(1, d - 0.55)); this.yerlestir(); }
  private enYakinPark() { const b = this.ben(); return [...this.bag.sim.parklar].sort((a, c) => uzak(a.arac.x, a.arac.z, b.x, b.z) - uzak(c.arac.x, c.arac.z, b.x, b.z))[0]; }
  private karede(p: THREE.Vector3) { const q = p.clone().project(this.kamera); return q.z < 1 && Math.abs(q.x) < 0.94 && Math.abs(q.y) < 0.9 ? q : null; }
  /** Arada duvar ya da başka bir araç var mı? */
  private engelsiz(x: number, z: number, haric: object) {
    const k = this.kamera.position, s = this.bag.sim;
    if (!s.yol.gorur(k.x, k.z, x, z)) return false;
    const L = Math.hypot(x - k.x, z - k.z);
    for (let t = 0.6; t < L - 0.5; t += 0.4) { const px = k.x + ((x - k.x) * t) / L, pz = k.z + ((z - k.z) * t) / L; if (s.trafik.araclar.some((a) => a !== haric && daireKutu(px, pz, 0.05, a))) return false; }
    return true;
  }
  /** Karedeki plaka okunur mu, yasak tabelası görünüyor mu? */
  incele(p: ParkKaydi) {
    const a = p.arac, k = this.kamera.position, ix = Math.sin(a.a), iz = Math.cos(a.a), sx = Math.cos(a.a), sz = -Math.sin(a.a);
    let plaka = false;
    for (const yon of [-1, 1]) { // arka ve ön plaka
      const u = yon < 0 ? a.boy / 2 + 0.05 : a.boy / 2 + 0.03, x = a.x + ix * u * yon, z = a.z + iz * u * yon;
      if ((k.x - x) * ix * yon + (k.z - z) * iz * yon < 0.5 || Math.hypot(k.x - x, k.z - z) > 16) continue;
      const kose = [[-1, 0.45], [1, 0.45], [1, 0.59], [-1, 0.59]].map(([m, y]) => this.karede(new THREE.Vector3(x + sx * 0.31 * m, y, z + sz * 0.31 * m)));
      if (kose.some((q) => !q)) continue;
      const genislik = (Math.abs(kose[1]!.x - kose[0]!.x) / 2) * innerWidth;
      if (genislik >= 16 && this.engelsiz(x, z, a)) plaka = true;
    }
    const tabela = !!this.karede(new THREE.Vector3(p.tabela[0], 2.2, p.tabela[1])) && this.bag.sim.yol.gorur(k.x, k.z, p.tabela[0], p.tabela[1]);
    return { plaka, tabela };
  }
  private cek() {
    const { cizer, sahne, ses, sim } = this.bag;
    this.yerlestir(); cizer.render(sahne, this.kamera);
    const kaynak = cizer.domElement, t = document.createElement('canvas'); t.width = 360; t.height = Math.round((360 * kaynak.height) / kaynak.width);
    t.getContext('2d')!.drawImage(kaynak, 0, 0, t.width, t.height);
    const foto = t.toDataURL('image/jpeg', 0.8);
    ses.cal('foto');
    // karede merkeze en yakın ihlalli araç
    const aday = sim.parklar.map((p) => ({ p, q: this.karede(new THREE.Vector3(p.arac.x, 0.7, p.arac.z)), r: this.incele(p) })).filter((x) => x.q).sort((a, b) => Math.hypot(a.q!.x, a.q!.y) - Math.hypot(b.q!.x, b.q!.y))[0];
    this.onizle(foto, aday?.p, aday?.r ?? { plaka: false, tabela: false });
  }
  private onizle(foto: string, p: ParkKaydi | undefined, r: { plaka: boolean; tabela: boolean }) {
    const plaka = p?.arac.ozel.plaka as string | undefined;
    const karisik = (s: string, n: number) => s.slice(0, -1) + ((+s.slice(-1) + n) % 10);
    const secenek = plaka && r.plaka ? [plaka, karisik(plaka, 3), karisik(plaka, 7)].sort() : [];
    const delil: Delil = { photo: foto, plate: '', zone: p?.ihlal ?? '', violation: '', plateVisible: r.plaka, signVisible: r.tabela, stationary: !!p && p.arac.v < 0.1, episode: p?.episode ?? 0, confirmed: false, yer: this.bag.sokak(), saat: new Date().toLocaleString('tr-TR', { hour: '2-digit', minute: '2-digit', day: '2-digit', month: '2-digit' }) };
    this.ekran(`<h2>Fotoğraf</h2><img class="onizleme" src="${foto}" alt="çekilen kare"><p>Plaka: ${r.plaka ? '✔ okunuyor' : '✖ okunmuyor'} · Tabela: ${r.tabela ? '✔ görünüyor' : '✖ görünmüyor'}</p>
      ${secenek.length ? `<h3>Fotoğraftaki plaka</h3><div class="secim" id="t-plakalar">${secenek.map((x) => `<button data-p="${x}">${x}</button>`).join('')}</div><h3>İhlal türü</h3><div class="secim" id="t-turler">${Object.entries(PARK_IHLAL).map(([id, ad]) => `<button data-v="${id}">${ad}</button>`).join('')}</div><p>${delil.yer} · ${delil.saat}</p>` : ''}
      <p id="t-hata"></p>${secenek.length ? '<button class="ana" id="t-onay">Tutanağı onayla</button>' : ''}<button id="t-tekrar">Tekrar çek</button><button id="t-vazgec">Vazgeç</button>`, () => {
      const sec = (kok: string, f: (d: DOMStringMap) => void) => { for (const b of this.bag.katman.querySelectorAll<HTMLElement>(`#${kok} button`)) b.onclick = () => { for (const q of b.parentElement!.children) q.classList.remove('acik'); b.classList.add('acik'); f(b.dataset); }; };
      sec('t-plakalar', (d) => { delil.plate = d.p!; delil.confirmed = d.p === plaka; });
      sec('t-turler', (d) => (delil.violation = d.v!));
      this.tik('t-tekrar', () => this.kameraAc());
      this.tik('t-vazgec', () => this.ana());
      this.tik('t-onay', () => void this.kes(delil, p!, plaka!));
    });
  }
  private async kes(e: Delil, p: ParkKaydi, plaka: string) {
    const hata = this.bag.katman.querySelector('#t-hata')!;
    if (e.plate && e.plate !== plaka) { hata.textContent = 'Seçilen plaka fotoğraftakiyle uyuşmuyor.'; return; }
    const neden = !e.violation && e.plate ? 'İhlal türünü seç.' : eksik(e, this.kesilen);
    if (neden || !issue(e, this.kesilen)) { hata.textContent = neden; this.bag.ses.cal('iptal'); return; }
    p.yazildi = true; this.bag.ses.cal('ceza');
    const kalici = await sakla(e), s = this.bag.sim;
    s.asayis.sayac.puan += 20;
    this.ekran(`<h2>✔ Tutanak kesildi</h2><img class="onizleme" src="${e.photo}" alt=""><p><b>${e.plate}</b> · ${PARK_IHLAL[e.violation as ParkIhlal]}<br>${e.yer} · ${e.saat}<br>+20 oyun puanı</p>${kalici ? '' : '<p>⚠ Bu tarayıcı kayıt tutmuyor; tutanak yalnız bu oturumda görünür.</p>'}<button class="ana" id="t-tamam">Tamam</button>`, () => this.tik('t-tamam', () => this.bag.kapat()));
  }
}
