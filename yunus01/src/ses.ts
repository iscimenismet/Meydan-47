// Sesler paketin kayıtlarından çalınır; kayıt açılamazsa Web Audio ile üretilen yedek devreye girer.
const KAYIT = import.meta.glob('../varlik/v3/ses/*.mp3', { query: '?inline', import: 'default', eager: true }) as Record<string, string>;
const TEK: Record<string, [string, string, number]> = { // olay → [kayıt, kanal, ses]
  telsiz: ['radio_on', 'telsiz', 0.7], 'telsiz-kapat': ['radio_off', 'telsiz', 0.6], korna: ['horn', 'siren', 0.7], carpma: ['impact', 'motor', 0.6], kaza: ['impact', 'motor', 1],
  mars: ['start', 'motor', 0.8], vites: ['gear', 'motor', 0.45], fren: ['brake', 'motor', 0.5], foto: ['camera', 'telsiz', 0.8], kapi: ['door', 'ortam', 0.8], kapiKapat: ['door', 'ortam', 1],
  kelepce: ['handcuff', 'ortam', 0.9], anahtar: ['switch', 'telsiz', 0.5], cagri: ['call', 'telsiz', 0.8], iptal: ['cancel', 'telsiz', 0.7], ceza: ['ticket', 'telsiz', 0.8],
  atis: ['shot', 'ortam', 0.9], sarjor: ['reload', 'ortam', 0.8], kilif: ['holster', 'ortam', 0.8], canta: ['bag', 'ortam', 0.8],
};
export class Ses {
  c: AudioContext | null = null;
  duzey = { motor: 0.7, siren: 0.6, telsiz: 0.8, ortam: 0.5 };
  private k: Record<string, GainNode> = {};
  private osc: OscillatorNode[] = []; private suz!: BiquadFilterNode; private mg!: GainNode; private rg!: GainNode; private rf!: BiquadFilterNode; private sg!: GainNode; private so!: OscillatorNode; private so2!: OscillatorNode; private gurultu!: AudioBuffer; private kg!: GainNode;
  ac() {
    if (this.c) { this.c.resume(); return; }
    try {
      const c = (this.c = new AudioContext());
      for (const ad of ['motor', 'siren', 'telsiz', 'ortam']) { const g = c.createGain(); g.connect(c.destination); this.k[ad] = g; }
      this.ayar();
      this.gurultu = c.createBuffer(1, c.sampleRate * 2, c.sampleRate);
      const d = this.gurultu.getChannelData(0); let son = 0; for (let i = 0; i < d.length; i++) { son = son * 0.6 + (Math.random() * 2 - 1) * 0.4; d[i] = son; }
      this.suz = c.createBiquadFilter(); this.suz.type = 'lowpass'; this.suz.Q.value = 3; this.mg = c.createGain(); this.mg.gain.value = 0;
      // egzoz: yumuşak kırpma ile hırıltı
      const bozucu = c.createWaveShaper(), egri = new Float32Array(1024); for (let i = 0; i < 1024; i++) egri[i] = Math.tanh((i / 512 - 1) * 2.6); bozucu.curve = egri;
      bozucu.connect(this.suz).connect(this.mg).connect(this.k.motor);
      const ger = new Float32Array(16), san = new Float32Array(16); for (let i = 1; i < 16; i++) san[i] = (i % 2 ? 1 : 0.6) / Math.pow(i, 0.85);
      const dalga = c.createPeriodicWave(ger, san);
      for (const [kat, ses] of [[1, 0.55], [1.5, 0.3], [0.5, 0.5]]) { const o = c.createOscillator(); o.setPeriodicWave(dalga); o.detune.value = kat * 7; const g = c.createGain(); g.gain.value = ses; o.connect(g).connect(bozucu); o.start(); this.osc.push(o); (o as any).kat = kat; }
      const dongu = (tip: BiquadFilterType, f: number, hedef: GainNode, g0: number) => { const s = c.createBufferSource(); s.buffer = this.gurultu; s.loop = true; const fl = c.createBiquadFilter(); fl.type = tip; fl.frequency.value = f; const g = c.createGain(); g.gain.value = g0; s.connect(fl).connect(g).connect(hedef); s.start(); return [g, fl] as const; };
      [this.rg, this.rf] = dongu('bandpass', 700, this.k.ortam, 0); [this.kg] = dongu('bandpass', 2300, this.k.motor, 0); dongu('lowpass', 260, this.k.ortam, 0.16); dongu('bandpass', 1500, this.k.ortam, 0.012);
      // korna hoparlörü: kare + testere, orta frekans tınısı
      this.so = c.createOscillator(); this.so.type = 'square'; this.so2 = c.createOscillator(); this.so2.type = 'sawtooth';
      const sf = c.createBiquadFilter(); sf.type = 'peaking'; sf.frequency.value = 1500; sf.Q.value = 1.2; sf.gain.value = 9; const sl = c.createBiquadFilter(); sl.type = 'lowpass'; sl.frequency.value = 3200;
      this.sg = c.createGain(); this.sg.gain.value = 0; this.so.connect(sf); this.so2.connect(sf); sf.connect(sl).connect(this.sg).connect(this.k.siren); this.so.start(); this.so2.start();
      void this.coz();
    } catch { this.c = null; }
  }
  private tampon: Record<string, AudioBuffer> = {};
  private dongu: Record<string, GainNode & { kaynak?: AudioBufferSourceNode }> = {};
  /** Kayıtlar açıldıkça döngüler kurulur (motor, rüzgâr, lastik, sirenler, şehir). */
  private async coz() {
    const c = this.c!;
    await Promise.all(Object.entries(KAYIT).map(async ([yol, uri]) => {
      const ad = yol.split('/').pop()!.replace('.mp3', '');
      try { this.tampon[ad] = await c.decodeAudioData(Uint8Array.from(atob(uri.slice(uri.indexOf(',') + 1)), (x) => x.charCodeAt(0)).buffer); } catch { /* yedek ses kullanılır */ }
    }));
    for (const [ad, kanal] of [['idle', 'motor'], ['cruise', 'motor'], ['high', 'motor'], ['wind', 'ortam'], ['tyre', 'motor'], ['wail', 'siren'], ['yelp', 'siren'], ['dual', 'siren'], ['city', 'ortam'], ['traffic', 'ortam']]) {
      const b = this.tampon[ad]; if (!b) continue;
      const g = c.createGain() as GainNode & { kaynak?: AudioBufferSourceNode }; g.gain.value = 0; g.connect(this.k[kanal]);
      const s = c.createBufferSource(); s.buffer = b; s.loop = true; s.loopStart = 0.05; s.loopEnd = b.duration - 0.05; s.connect(g); s.start(); g.kaynak = s; this.dongu[ad] = g;
    }
  }
  get kayitli() { return Object.keys(this.tampon).length; }
  private kazanc(ad: string, v: number, tc = 0.06) { this.dongu[ad]?.gain.setTargetAtTime(v, this.c!.currentTime, tc); }
  private calKayit(ad: string, kanal: string, guc: number, hiz = 1) {
    const b = this.tampon[ad]; if (!b) return false;
    const c = this.c!, s = c.createBufferSource(), g = c.createGain(); s.buffer = b; s.playbackRate.value = hiz; g.gain.value = guc; s.connect(g).connect(this.k[kanal]); s.start();
    s.onended = () => { s.disconnect(); g.disconnect(); };
    return true;
  }
  konusma = true;
  ayar() { if (this.c) for (const [ad, g] of Object.entries(this.k)) g.gain.value = (this.duzey as any)[ad]; }
  guncelle(hiz: number, gaz: number, siren: boolean, t: number, calisiyor: boolean, devir = 0.1, kayma = 0) {
    if (!this.c) return;
    const n = this.c.currentTime, v = Math.abs(hiz);
    // telsiz konuşurken motor ve siren 6 dB kısılır
    const kis = globalThis.speechSynthesis?.speaking ? 0.5 : 1;
    this.k.motor.gain.setTargetAtTime(this.duzey.motor * kis, n, 0.08); this.k.siren.gain.setTargetAtTime(this.duzey.siren * kis, n, 0.08);
    const ornek = !!this.dongu.idle;
    if (ornek) {
      // devre göre rölanti → seyir → yüksek geçişi; aynı anda en çok ikisi yüksek
      const u = Math.max(0, Math.min(1, (devir - 0.1) / 0.9)), yuk = calisiyor ? 0.5 + gaz * 0.35 : 0;
      const ag = [Math.max(0, 1 - u * 2.6), u < 0.38 ? u / 0.38 : Math.max(0, 1 - (u - 0.38) / 0.5), Math.max(0, (u - 0.45) / 0.55)];
      (['idle', 'cruise', 'high'] as const).forEach((ad, i) => { this.kazanc(ad, ag[i] * yuk); const k = this.dongu[ad]?.kaynak; if (k) k.playbackRate.setTargetAtTime([0.9 + u * 1.2, 0.72 + u * 0.75, 0.7 + u * 0.5][i], n, 0.05); });
      this.mg.gain.setTargetAtTime(0, n, 0.05);
    } else {
      const f = 34 + devir * 118;
      for (const o of this.osc) o.frequency.setTargetAtTime(f * (o as any).kat, n, 0.035);
      this.suz.frequency.setTargetAtTime(320 + devir * 1400 + gaz * 900, n, 0.05);
      this.mg.gain.setTargetAtTime(calisiyor ? 0.085 + gaz * 0.09 + devir * 0.05 : 0, n, 0.05);
    }
    this.kg.gain.setTargetAtTime(calisiyor && !this.dongu.tyre ? kayma * 0.35 : 0, n, 0.04);
    this.kazanc('tyre', calisiyor ? kayma * 0.7 : 0, 0.03);
    const ruzgar = calisiyor ? Math.min(1, v * v / 900) : 0;
    this.kazanc('wind', ruzgar * 0.65, 0.2); this.kazanc('city', 0.22, 0.5); this.kazanc('traffic', calisiyor ? 0.12 : 0, 0.5);
    this.rg.gain.setTargetAtTime(calisiyor && !this.dongu.wind ? Math.min(0.35, v * v / 3000) : 0, n, 0.2); this.rf.frequency.setTargetAtTime(500 + v * 35, n, 0.2);
    // tek siren döngüsü duyulur: seçilen ton
    const acik = siren && calisiyor, kayitli = !!this.dongu.wail;
    for (const [tip, ad] of [['wail', 'wail'], ['yelp', 'yelp'], ['hilo', 'dual']]) this.kazanc(ad, acik && this.tip === tip ? 0.5 : 0, 0.02);
    this.sg.gain.setTargetAtTime(acik && !kayitli ? 0.055 : 0, n, 0.05);
    const sf = this.sirenHz(t);
    this.so.frequency.setTargetAtTime(sf, n, 0.015); this.so2.frequency.setTargetAtTime(sf * 1.006, n, 0.015);
  }
  /** Siren tonu: wail (uzun inip çıkan), yelp (hızlı), hilo (iki sesli). */
  tip: 'wail' | 'yelp' | 'hilo' = 'wail';
  private sirenHz(t: number) {
    if (this.tip === 'hilo') return (t % 1.1) < 0.55 ? 660 : 880;
    const periyot = this.tip === 'yelp' ? 0.34 : 4.2, u = (t % periyot) / periyot;
    // elektronik sirenin eğrisi: hızlı yükselir, ağır iner
    const k = u < 0.42 ? Math.sin((u / 0.42) * Math.PI / 2) : Math.cos(((u - 0.42) / 0.58) * Math.PI / 2);
    return 610 + k * 790;
  }
  private uz: { o: OscillatorNode; g: GainNode; p: StereoPannerNode } | null = null;
  /** Destek aracının sireni: uzaklığa ve yöne göre. */
  uzakSiren(mesafe: number, yan: number, t: number) {
    if (!this.c) return;
    const c = this.c;
    if (!this.uz) { const o = c.createOscillator(), g = c.createGain(), p = c.createStereoPanner(), f = c.createBiquadFilter(); o.type = 'sawtooth'; f.type = 'lowpass'; f.frequency.value = 1400; g.gain.value = 0; o.connect(f).connect(g).connect(p).connect(this.k.siren); o.start(); this.uz = { o, g, p }; }
    this.uz.g.gain.setTargetAtTime(mesafe < 250 ? 0.11 / (1 + mesafe / 22) : 0, c.currentTime, 0.1);
    this.uz.p.pan.setTargetAtTime(Math.max(-1, Math.min(1, yan)), c.currentTime, 0.1);
    const eski = this.tip; this.tip = 'wail'; this.uz.o.frequency.setTargetAtTime(this.sirenHz(t + 1.7), c.currentTime, 0.02); this.tip = eski;
  }
  // ---- kumandanın anlık tuşları ----
  private anlik: Record<string, { o: OscillatorNode[]; g: GainNode } | undefined> = {};
  private anlikAc(ad: string, frekanslar: number[], guc: number) {
    const c = this.c!; this.anlikKapat(ad, 0.02);
    const g = c.createGain(), f = c.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = 2600; g.gain.value = 0; g.gain.setTargetAtTime(guc, c.currentTime, 0.015);
    const o = frekanslar.map((hz) => { const o = c.createOscillator(); o.type = 'sawtooth'; o.frequency.value = hz; o.connect(f); o.start(); return o; });
    f.connect(g).connect(this.k.siren);
    return (this.anlik[ad] = { o, g });
  }
  private anlikKapat(ad: string, sure: number) {
    const a = this.anlik[ad]; if (!a) return; const t = this.c!.currentTime;
    a.g.gain.cancelScheduledValues(t); a.g.gain.setTargetAtTime(0, t + sure * 0.7, Math.max(0.01, sure * 0.15));
    for (const o of a.o) o.stop(t + sure + 0.2); this.anlik[ad] = undefined;
  }
  /** Kısa “viu”: hızlı yükselip düşen tek çığlık. */
  viu() {
    if (!this.c) return; const t = this.c.currentTime, a = this.anlikAc('viu', [560, 566], 0.13);
    for (const o of a.o) { o.frequency.setValueAtTime(o.frequency.value, t); o.frequency.exponentialRampToValueAtTime(1500, t + 0.22); o.frequency.exponentialRampToValueAtTime(620, t + 0.46); }
    this.anlikKapat('viu', 0.5);
  }
  /** “Dat”: tuş basılı kaldıkça havalı korna. */
  dat(acik: boolean) { if (!this.c) return; if (acik) this.anlikAc('dat', [311, 370, 624], 0.12); else this.anlikKapat('dat', 0.14); }
  /** Manuel siren: basılıyken yükselir, bırakınca ağır ağır söner. */
  manuel(acik: boolean) {
    if (!this.c) return; const t = this.c.currentTime;
    if (acik) { const a = this.anlikAc('manuel', [480, 484], 0.12); for (const o of a.o) { o.frequency.setValueAtTime(o.frequency.value, t); o.frequency.setTargetAtTime(1420, t, 0.55); } return; }
    const a = this.anlik.manuel; if (!a) return;
    for (const o of a.o) { const v = o.frequency.value; o.frequency.cancelScheduledValues(t); o.frequency.setValueAtTime(v, t); o.frequency.exponentialRampToValueAtTime(420, t + 1.4); }
    this.anlikKapat('manuel', 1.4);
  }
  /** Bot sesi: zemine göre tını. */
  adim(yuzey: 'asfalt' | 'beton' | 'cim', guc: number) {
    if (!this.c) return;
    if (this.calKayit(Math.random() < 0.5 ? 'foot1' : 'foot2', 'ortam', 0.25 + guc * 0.4, yuzey === 'cim' ? 0.8 : yuzey === 'beton' ? 1.15 : 1)) return;
    const f = yuzey === 'cim' ? 450 : yuzey === 'beton' ? 1700 : 950;
    this.patla(yuzey === 'cim' ? 0.12 : 0.07, f, 0.16 + guc * 0.3, 'ortam');
    if (guc > 0.55) { this.patla(0.09, 4200, 0.05 * guc, 'ortam'); this.ton(150 + Math.random() * 60, 0.04, 0.03, 'ortam'); } // teçhizat ve kumaş
  }
  nefes(guc: number) { if (this.c) { this.patla(0.42, 1300, 0.12 * guc, 'ortam'); } }
  sus() { this.c?.suspend(); globalThis.speechSynthesis?.cancel(); }
  devam() { this.c?.resume(); }
  private ton(f: number, sure: number, g: number, kanal = 'telsiz', gecikme = 0, tip: OscillatorType = 'sine') {
    const c = this.c!, o = c.createOscillator(), k = c.createGain(), t = c.currentTime + gecikme;
    o.type = tip; o.frequency.value = f; k.gain.setValueAtTime(g, t); k.gain.exponentialRampToValueAtTime(0.001, t + sure);
    o.connect(k).connect(this.k[kanal]); o.start(t); o.stop(t + sure + 0.02);
  }
  private patla(sure: number, f: number, g: number, kanal: string) {
    const c = this.c!, s = c.createBufferSource(), fl = c.createBiquadFilter(), k = c.createGain();
    s.buffer = this.gurultu; fl.type = 'lowpass'; fl.frequency.value = f; k.gain.setValueAtTime(g, c.currentTime); k.gain.exponentialRampToValueAtTime(0.001, c.currentTime + sure);
    s.connect(fl).connect(k).connect(this.k[kanal]); s.start(); s.stop(c.currentTime + sure);
  }
  /** Türkçe seslendirme (tarayıcının kendi sesi; cihazda Türkçe ses yoksa susar). */
  konus(metin: string, kim: 'polis' | 'merkez' | 'sivil') {
    const ss = globalThis.speechSynthesis; if (!ss || !this.duzey.telsiz || !this.konusma) return;
    const ses = ss.getVoices().find((v) => v.lang.toLowerCase().startsWith('tr'));
    if (ss.getVoices().length && !ses) return;
    const u = new SpeechSynthesisUtterance(metin.replace(/[“”…]/g, '')); u.lang = 'tr-TR'; if (ses) u.voice = ses;
    u.pitch = kim === 'merkez' ? 0.85 : kim === 'sivil' ? 1.2 : 1; u.rate = 1.08; u.volume = this.duzey.telsiz;
    ss.cancel(); ss.speak(u);
  }
  cal(ne: string) {
    if (!this.c) return;
    const k = TEK[ne]; if (k && this.calKayit(k[0], k[1], k[2], ne === 'kapiKapat' ? 0.75 : 1)) return;
    if (ne === 'telsiz') { this.patla(0.12, 3500, 0.25, 'telsiz'); this.ton(1250, 0.08, 0.14, 'telsiz', 0.05); this.ton(1650, 0.08, 0.12, 'telsiz', 0.14); }
    else if (ne === 'korna') { this.ton(415, 0.4, 0.2, 'siren', 0, 'sawtooth'); this.ton(523, 0.4, 0.15, 'siren', 0, 'sawtooth'); }
    else if (ne === 'carpma') this.patla(0.25, 700, 0.8, 'motor');
    else if (ne === 'kaza') { this.patla(0.7, 1400, 1, 'motor'); this.ton(90, 0.4, 0.5, 'motor'); }
    else if (ne === 'onay') { this.ton(880, 0.1, 0.2); this.ton(1320, 0.18, 0.2, 'telsiz', 0.1); }
    else if (ne === 'sehpa') { this.ton(190, 0.09, 0.25, 'motor', 0, 'square'); this.patla(0.08, 3000, 0.3, 'motor'); }
    else if (ne === 'vizor') { this.ton(2100, 0.03, 0.08, 'ortam'); this.ton(1500, 0.03, 0.07, 'ortam', 0.05); }
    else if (ne === 'mars') { for (let i = 0; i < 7; i++) this.ton(70 + i * 7, 0.09, 0.2, 'motor', i * 0.08, 'sawtooth'); this.patla(0.5, 600, 0.5, 'motor'); }
    else if (ne === 'dur-motor') { this.ton(75, 0.5, 0.2, 'motor', 0, 'sawtooth'); this.ton(48, 0.6, 0.2, 'motor', 0.2, 'sawtooth'); }
    else if (ne === 'kumas') this.patla(0.35, 2600, 0.07, 'ortam');
    else if (ne === 'uzak-korna') { this.ton(392, 0.35, 0.025, 'ortam', 0, 'sawtooth'); this.ton(494, 0.35, 0.02, 'ortam', 0, 'sawtooth'); }
    else if (ne === 'havali') { for (const f of [311, 370]) { this.ton(f, 0.7, 0.16, 'siren', 0, 'sawtooth'); this.ton(f * 2.01, 0.7, 0.07, 'siren', 0, 'square'); } }
    else if (ne === 'foto') { this.patla(0.05, 6000, 0.5, 'telsiz'); this.ton(3100, 0.03, 0.08, 'telsiz', 0.07); }
    else if (ne === 'kapi') { this.ton(240, 0.05, 0.2, 'ortam', 0, 'square'); this.patla(0.09, 2200, 0.35, 'ortam'); }
    else if (ne === 'kapiKapat') { this.ton(80, 0.16, 0.45, 'ortam'); this.patla(0.14, 900, 0.6, 'ortam'); }
    else if (ne === 'kelepce') { for (let i = 0; i < 5; i++) this.ton(2400 + i * 90, 0.025, 0.09, 'ortam', i * 0.05, 'square'); }
    else if (ne === 'uyari') { this.ton(990, 0.12, 0.2); this.ton(740, 0.18, 0.2, 'telsiz', 0.13); }
    else if (ne === 'anons') { this.ton(700, 0.15, 0.25, 'siren', 0, 'square'); this.ton(950, 0.25, 0.25, 'siren', 0.16, 'square'); }
  }
}
