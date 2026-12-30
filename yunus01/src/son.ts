// Son işlem shader'ları: parlama, hıza bağlı bulanıklık, ACES ton eşleme, renk ve köşe karartma.
import * as THREE from 'three';
const VS = 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }';
const mat = (fs: string, u: Record<string, THREE.IUniform>) => new THREE.ShaderMaterial({ vertexShader: VS, fragmentShader: 'varying vec2 vUv;\n' + fs, uniforms: u, depthTest: false, depthWrite: false });

export class Son {
  private sahneRT = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, samples: 4 });
  private a = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, depthBuffer: false });
  private b = this.a.clone();
  private kam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
  private kare = new THREE.Mesh(new THREE.PlaneGeometry(2, 2));
  private s = new THREE.Scene();
  private esik = mat('uniform sampler2D t; uniform vec2 px; void main(){ vec3 c = vec3(0.0); for(int i=-1;i<=1;i+=2) for(int j=-1;j<=1;j+=2) c += texture2D(t, vUv + px*vec2(i,j)).rgb; c *= 0.25; float l = max(c.r, max(c.g, c.b)); gl_FragColor = vec4(c * max(l - 1.15, 0.0) / max(l, 0.001), 1.0); }', { t: { value: null }, px: { value: new THREE.Vector2() } });
  private bulanik = mat('uniform sampler2D t; uniform vec2 d; void main(){ vec3 c = texture2D(t,vUv).rgb*0.227; c += (texture2D(t,vUv+d*1.385).rgb + texture2D(t,vUv-d*1.385).rgb)*0.316; c += (texture2D(t,vUv+d*3.231).rgb + texture2D(t,vUv-d*3.231).rgb)*0.070; gl_FragColor = vec4(c,1.0); }', { t: { value: null }, d: { value: new THREE.Vector2() } });
  private birlestir = mat(`uniform sampler2D t, p; uniform float hiz, gece;
vec3 aces(vec3 x){ return clamp((x*(2.51*x+0.03))/(x*(2.43*x+0.59)+0.14), 0.0, 1.0); }
void main(){
  vec2 yon = vUv - vec2(0.5, 0.56);
  float g = hiz * smoothstep(0.16, 0.75, length(yon));
  vec3 c = vec3(0.0);
  if (g > 0.001) { for (int i = 0; i < 9; i++) c += texture2D(t, vUv - yon * g * float(i) / 8.0).rgb; c /= 9.0; }
  else c = texture2D(t, vUv).rgb;
  c += texture2D(p, vUv).rgb * mix(0.55, 1.1, gece);
  c = aces(c * mix(0.92, 1.15, gece));
  float l = dot(c, vec3(0.299, 0.587, 0.114));
  c = mix(vec3(l), c, 1.1);                                  // canlılık
  c *= mix(vec3(0.97, 0.99, 1.04), vec3(1.05, 1.01, 0.95), smoothstep(0.1, 0.8, l)); // serin gölge, sıcak ışık
  c = pow(c, vec3(1.0/2.2));
  c *= 1.0 - 0.34 * smoothstep(0.35, 0.95, length(vUv - 0.5));
  c += (fract(sin(dot(vUv, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
  gl_FragColor = vec4(c, 1.0);
}`, { t: { value: null }, p: { value: null }, hiz: { value: 0 }, gece: { value: 0 } });
  constructor() { this.s.add(this.kare); this.kare.frustumCulled = false; }
  boyut(w: number, h: number, ornek: number) {
    if (this.sahneRT.samples !== ornek) { this.sahneRT.samples = ornek; this.sahneRT.dispose(); }
    this.sahneRT.setSize(w, h); const ww = Math.max(2, w >> 2), hh = Math.max(2, h >> 2); this.a.setSize(ww, hh); this.b.setSize(ww, hh);
    this.esik.uniforms.px.value.set(1 / w, 1 / h);
  }
  private gec(r: THREE.WebGLRenderer, m: THREE.Material, hedef: THREE.WebGLRenderTarget | null) { this.kare.material = m; r.setRenderTarget(hedef); r.render(this.s, this.kam); }
  ciz(r: THREE.WebGLRenderer, sahne: THREE.Scene, kamera: THREE.Camera, hiz: number, gece: boolean) {
    r.setRenderTarget(this.sahneRT); r.render(sahne, kamera);
    this.esik.uniforms.t.value = this.sahneRT.texture; this.gec(r, this.esik, this.a);
    const d = this.bulanik.uniforms.d.value as THREE.Vector2;
    for (let i = 1; i <= 2; i++) {
      this.bulanik.uniforms.t.value = this.a.texture; d.set(i / this.a.width, 0); this.gec(r, this.bulanik, this.b);
      this.bulanik.uniforms.t.value = this.b.texture; d.set(0, i / this.a.height); this.gec(r, this.bulanik, this.a);
    }
    const u = this.birlestir.uniforms; u.t.value = this.sahneRT.texture; u.p.value = this.a.texture; u.hiz.value = hiz; u.gece.value = gece ? 1 : 0;
    this.gec(r, this.birlestir, null);
  }
}
