// Sesler Web Audio ile üretilir; ilk dokunuşta açılır.
export class Ses {
  c: AudioContext | null = null;
  duzey = { motor: 0.7, siren: 0.6, telsiz: 0.8, ortam: 0.5 };
  private k: Record<string, GainNode> = {};
  private osc: OscillatorNode[] = []; private suz!: BiquadFilterNode; private mg!: GainNode; private rg!: GainNode; private rf!: BiquadFilterNode; private sg!: GainNode; private so!: OscillatorNode; private gurultu!: AudioBuffer;
  ac() {
    if (this.c) { this.c.resume(); return; }
    try {
      const c = (this.c = new AudioContext());
      for (const ad of ['motor', 'siren', 'telsiz', 'ortam']) { const g = c.createGain(); g.connect(c.destination); this.k[ad] = g; }
      this.ayar();
      this.gurultu = c.createBuffer(1, c.sampleRate * 2, c.sampleRate);
      const d = this.gurultu.getChannelData(0); let son = 0; for (let i = 0; i < d.length; i++) { son = son * 0.6 + (Math.random() * 2 - 1) * 0.4; d[i] = son; }
      this.suz = c.createBiquadFilter(); this.suz.type = 'lowpass'; this.mg = c.createGain(); this.mg.gain.value = 0; this.suz.connect(this.mg).connect(this.k.motor);
      for (const [tip, kat] of [['sawtooth', 1], ['square', 0.5], ['triangle', 2.01]] as [OscillatorType, number][]) { const o = c.createOscillator(); o.type = tip; const g = c.createGain(); g.gain.value = kat === 2.01 ? 0.25 : 0.5; o.connect(g).connect(this.suz); o.start(); this.osc.push(o); (o as any).kat = kat; }
      const dongu = (tip: BiquadFilterType, f: number, hedef: GainNode, g0: number) => { const s = c.createBufferSource(); s.buffer = this.gurultu; s.loop = true; const fl = c.createBiquadFilter(); fl.type = tip; fl.frequency.value = f; const g = c.createGain(); g.gain.value = g0; s.connect(fl).connect(g).connect(hedef); s.start(); return [g, fl] as const; };
      [this.rg, this.rf] = dongu('bandpass', 700, this.k.ortam, 0); dongu('lowpass', 260, this.k.ortam, 0.16); dongu('bandpass', 1500, this.k.ortam, 0.012);
      this.so = c.createOscillator(); this.so.type = 'square'; const sf = c.createBiquadFilter(); sf.type = 'lowpass'; sf.frequency.value = 2200; this.sg = c.createGain(); this.sg.gain.value = 0; this.so.connect(sf).connect(this.sg).connect(this.k.siren); this.so.start();
    } catch { this.c = null; }
  }
  ayar() { if (this.c) for (const [ad, g] of Object.entries(this.k)) g.gain.value = (this.duzey as any)[ad]; }
  guncelle(hiz: number, gaz: number, siren: boolean, t: number, calisiyor: boolean) {
    if (!this.c) return;
    const n = this.c.currentTime, v = Math.abs(hiz);
    const vites = Math.min(4, Math.floor(v / 8)), devir = v < 0.5 ? 0 : (v - vites * 8) / 8;
    const f = 42 + devir * 58 + vites * 9 + gaz * 8;
    for (const o of this.osc) o.frequency.setTargetAtTime(f * (o as any).kat, n, 0.06);
    this.suz.frequency.setTargetAtTime(260 + gaz * 750 + v * 18, n, 0.08);
    this.mg.gain.setTargetAtTime(calisiyor ? 0.09 + gaz * 0.09 + devir * 0.03 : 0, n, 0.08);
    this.rg.gain.setTargetAtTime(calisiyor ? Math.min(0.35, v * v / 3000) : 0, n, 0.2); this.rf.frequency.setTargetAtTime(500 + v * 35, n, 0.2);
    this.sg.gain.setTargetAtTime(siren && calisiyor ? 0.09 : 0, n, 0.05);
    const faz = (t % 1.3) / 1.3;
    this.so.frequency.setTargetAtTime(620 + (faz < 0.5 ? faz * 2 : 2 - faz * 2) * 640, n, 0.02);
  }
  sus() { this.c?.suspend(); }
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
  cal(ne: string) {
    if (!this.c) return;
    if (ne === 'telsiz') { this.patla(0.12, 3500, 0.25, 'telsiz'); this.ton(1250, 0.08, 0.14, 'telsiz', 0.05); this.ton(1650, 0.08, 0.12, 'telsiz', 0.14); }
    else if (ne === 'korna') { this.ton(415, 0.4, 0.2, 'siren', 0, 'sawtooth'); this.ton(523, 0.4, 0.15, 'siren', 0, 'sawtooth'); }
    else if (ne === 'carpma') this.patla(0.25, 700, 0.8, 'motor');
    else if (ne === 'kaza') { this.patla(0.7, 1400, 1, 'motor'); this.ton(90, 0.4, 0.5, 'motor'); }
    else if (ne === 'onay') { this.ton(880, 0.1, 0.2); this.ton(1320, 0.18, 0.2, 'telsiz', 0.1); }
    else if (ne === 'anons') { this.ton(700, 0.15, 0.25, 'siren', 0, 'square'); this.ton(950, 0.25, 0.25, 'siren', 0.16, 'square'); }
  }
}
