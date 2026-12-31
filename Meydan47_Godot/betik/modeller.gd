class_name Modeller
## Low-poly modeller koddan üretilir. Her model köşe renkli tek bir ağdır.

static var _bellek := {}
static var _mat := {}

const GENEL := """shader_type spatial;
render_mode ambient_light_disabled;
uniform vec3 h_tepe = vec3(.3);
uniform vec3 h_ufuk = vec3(.3);
uniform vec3 h_yer = vec3(.2);
vec3 gokten(float y){ return y > 0.0 ? mix(h_ufuk, h_tepe, sqrt(y)) : mix(h_ufuk, h_yer, .6 + .4 * sqrt(-y)); }
uniform float puruz = .8;
uniform float parlak = .25;
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
uniform float cam = 0.0;
uniform vec3 gok = vec3(.5, .58, .68);
varying vec3 wp;
varying vec3 wn;
float rast(vec2 p){ vec3 q = fract(p.xyx * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; }
void fragment(){
 // Renk hafif soldurulur; duvarda ince sıva tanesi ve yağmur izi, çatıda kiremit, camda gök yansıması.
 vec3 k = pow(COLOR.rgb, vec3(1.75)), n = abs(wn);
 bool yatay = n.y > .7;
 if (cam > .5) {
  vec3 r = reflect(-VIEW, NORMAL); r = (INV_VIEW_MATRIX * vec4(r, 0.0)).xyz;
  float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0), h = rast(floor(wp.xz * .7 + wp.y * .55));
  vec3 g = mix(gok * .28, gok, smoothstep(-.25, .55, r.y + (h - .5) * .3));
  k = mix(k, g, .16 + .16 * h + .5 * f);
 } else {
  k = mix(k, vec3(dot(k, vec3(.3, .55, .15))), .16);
  vec2 u = yatay ? wp.xz : vec2(wp.x + wp.z, wp.y);
  vec4 a = texture(doku, u * .33), b = texture(doku, u * .04);
  float iz = texture(doku, vec2(u.x * .55, u.y * .035)).a - .5;
  k *= 1.0 + (a.r - .5) * .17 + (b.g - .5) * .15 + (a.a - .5) * .07 + (yatay ? 0.0 : iz * .13);
  if (COLOR.a > .85 && COLOR.a < .95) {
   // Alaturka kiremit: eğim yönünde bindirmeli sıra, yarım yuvarlak oluk
   vec2 q = n.x > n.z ? vec2(wp.z, wp.x) : wp.xz; q /= vec2(.27, .36);
   float px = clamp(max(fwidth(q.x), fwidth(q.y)) * 1.3, 0.0, 1.0), s = fract(q.x), t = fract((n.x > n.z ? sign(wn.x) : sign(wn.z)) * q.y);
   float ton = (rast(floor(q)) - .5) * .3, ol = sin(s * 3.1416), sr = smoothstep(.78, .98, t);
   k *= mix(1.0 + ton, 1.0, px * .8) * mix(.62 + .5 * ol, .94, px) * mix(1.0 - .5 * sr, .92, px);
  }
  k *= mix(.68, 1.0, smoothstep(-.1, 1.1, wp.y + (b.a - .5) * .4));
  k *= mix(1.0, .66, smoothstep(.45, .95, max(k.r, max(k.g, k.b))));   // beyaz yüzey güneşte patlamasın
 }
 ALBEDO = k; ROUGHNESS = puruz; SPECULAR = parlak;
 EMISSION = k * gokten(normalize(wn).y * .8);
}"""
const ISIK := """shader_type spatial;
render_mode unshaded;
void fragment(){
 float f = step(.5, fract(TIME * 2.6 + UV.x * .5));
 float yan = UV.y > .5 ? mix(.35, 1.0, f) : 1.0;
 ALBEDO = pow(COLOR.rgb, vec3(1.75)) * yan * (UV.y > .5 ? 1.5 : 1.1);
}"""

## Araç gövdesi: tekerlek döner, ön teker kırılır, gövde süspansiyonla yatar. Değerler araç başına verilir.
const ARAC_KOSE := """
uniform float donme = 0.0;
uniform float direksiyon = 0.0;
uniform vec2 egim = vec2(0.0);
uniform float fren = 0.0;
uniform float tepe = 0.0;
uniform float taban = 0.0;
vec3 rx(vec3 p, float a){ float c = cos(a), s = sin(a); return vec3(p.x, c*p.y - s*p.z, s*p.y + c*p.z); }
vec3 ry(vec3 p, float a){ float c = cos(a), s = sin(a); return vec3(c*p.x + s*p.z, p.y, -s*p.x + c*p.z); }
vec3 rz(vec3 p, float a){ float c = cos(a), s = sin(a); return vec3(c*p.x - s*p.y, s*p.x + c*p.y, p.z); }
void vertex(){
 if (TEKER && UV.x > .5) {
  vec3 o = vec3(UV2.x, UV.y, UV2.y);
  float yon = UV.x > 1.5 ? direksiyon : 0.0;
  VERTEX = ry(rx(VERTEX - o, -donme / UV.y), yon) + o;
  NORMAL = ry(rx(NORMAL, -donme / UV.y), yon);
 } else {
  vec3 o = vec3(0.0, .4, 0.0);
  VERTEX = rz(rx(VERTEX - o, egim.x), egim.y) + o;
  NORMAL = rz(rx(NORMAL, egim.x), egim.y);
 }
}
"""
## Çakar düzeni: her yan üç kısa çakış yapar, sonra karşıya geçer.
## t: lambanın soldan sağa yeri (0-1). Sağ sol üçlü çakma ile ortadan dışa akan desen sırayla döner; faz araca özeldir.
const CAKAR := """
uniform float faz = 0.0;
float cakar(float t){
 float z = TIME + faz, f = fract(z * 1.25);
 if (mod(floor(z * .3125), 3.0) > 1.5) return exp(-fract(z * 2.1 - abs(t - .5) * 1.5) * 3.6);
 float acik = (t < .5) == (f < .5) ? 1.0 : 0.0;
 return acik * exp(-fract(fract(f * 2.0) * 3.0) * 2.4);
}
// Çevreye düşen ışık hızlı çakmaz, sağ sol dalgalanır (göz yormasın).
float vuran(float yan){ return pow(max(0.0, sin(6.2832 * (fract((TIME + faz) * 1.25) + yan * .5))), .7); }
"""
const ARAC_ISIK := """
void fragment(){
 vec3 k = pow(COLOR.rgb, vec3(1.75));
 if (UV.y > .5) {
  // Mercek: sıra sıra LED, yakında tek tek seçilir
  float c = cakar(UV.x) * tepe, w = fwidth(yi.x) + fwidth(yi.y) + fwidth(yi.z);
  vec2 g = fract(vec2(yi.x * 24.0, (yi.y + yi.z) * 24.0)) - .5;
  float led = mix(smoothstep(.46, .12, length(g)), .55, clamp(w * 30.0, 0.0, 1.0));
  ALBEDO = k * (.3 + .25 * led) + c * (k * (1.2 + 2.6 * led) + vec3(.55) * led * led);
 }
 else if (UV.x > 4.5) ALBEDO = k * mix(.55, 2.2, fren) + vec3(.25, .04, .04) * fren;
 else ALBEDO = k * 1.15;
}"""

## Boya ve cam gökyüzünü yansıtır; etek kısmı yol tozundan koyulaşır.
const ARAC_BOYA := """
uniform vec3 gok : source_color = vec3(.62, .78, .95);
uniform vec3 yer : source_color = vec3(.2, .22, .26);
uniform float cam = 0.0;
varying float yuk;
varying vec3 yp;
float ran(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float gur(vec2 p){
 vec2 i = floor(p), f = fract(p);
 f = f * f * (3.0 - 2.0 * f);
 return mix(mix(ran(i), ran(i + vec2(1, 0)), f.x), mix(ran(i + vec2(0, 1)), ran(i + vec2(1, 1)), f.x), f.y);
}
// Keskin sınır: her uzaklıkta bir piksel genişliğinde yumuşar.
float kes(float v, float e){ return clamp((v - e) / max(fwidth(v), 1e-4) + .5, 0.0, 1.0); }
float gur2(vec2 p){ return gur(p) * .62 + gur(p * 2.07 + 11.3) * .27 + gur(p * 4.3 + 5.1) * .11; }
// Üç renkli kamuflaj. u aracın boyunca, v yandan tavana sarılarak ilerler; desen köşede kopmaz.
// a hangi boya takımı olduğunu söyler.
vec3 kamo(vec3 p, float a){
 vec2 q = vec2(p.z + p.x * .62, p.y - p.x * .8);
 if (a > .57 && a < .65) {
  // Köşeli kum-gri: kırık çizgilerle bölünen yamalar
  float u = q.x * .52 + abs(fract(q.y * .42 + .2) - .5) * 1.9 - q.y * .22;
  float h = q.x * .41 - abs(fract(q.y * .61 + .6) - .5) * 1.5 + 5.3;
  float d = q.x * .83 + abs(fract(q.y * .77 + .1) - .5) * 1.2 + q.y * .4;
  vec3 c = mix(vec3(.79, .73, .59), vec3(.75, .75, .74), kes(abs(fract(h) - .5), .37));
  c = mix(c, vec3(.45, .43, .38), kes(abs(fract(u) - .5), .355));
  return mix(c, vec3(.6, .56, .47), kes(abs(fract(d) - .5), .455));
 }
 // Kenarı kıvrımlandıran bükme
 vec2 w = q + vec2(gur2(q * .95 + 3.7) - .5, gur2(q * .95 + 21.4) - .5) * vec2(1.35, .9);
 vec3 r1, r2, r3; float f, h;
 if (a > .74 && a < .86) {        // kum üstüne dik yeşil bantlar, aralarında küçük siyah lekeler
  float k = a > .78 ? 0.0 : 2.3;
  r1 = vec3(.82, .67, .44); r2 = vec3(.33, .4, .27); r3 = vec3(.16, .17, .175);
  f = sin(w.x * 2.35 + k + sin(w.y * 1.55 + k) * .9) + (gur(q * .6 + k * 5.0) - .5) * 1.5;
  h = gur2(w * vec2(1.15, 1.0) + vec2(17.0 + k * 3.0, 8.2)) - max(f, 0.0) * .07;
  return mix(mix(r1, r2, kes(f, .42)), r3, kes(h, .655));
 }
 if (a > .86) { r1 = vec3(.32, .38, .335); r2 = vec3(.42, .285, .225); r3 = vec3(.165, .18, .18); }     // gri-yeşil, kızıl kahve, siyah
 else { r1 = vec3(.49, .53, .38); r2 = vec3(.48, .355, .3); r3 = vec3(.18, .19, .18); }                 // açık yeşil, kızıl kahve, siyah
 f = gur2(w * vec2(.95, .8) + 4.0);
 h = gur2(w * vec2(1.05, .9) + 31.0);
 return mix(mix(r1, r2, kes(f, .54)), r3, kes(h, .59));
}
// Tel kafes: cam yüzeyinde UV metre ölçüsündedir. x yatay-dikey tel, y türü (UV2.x).
float tel(vec2 p, float ad, float kal){
 vec2 w = fwidth(p) + 1e-5;
 vec2 d = abs(fract(p / ad + .5) - .5) * ad;
 vec2 e = clamp((kal - d) / w + .5, 0.0, 1.0);
 vec2 uz = clamp(w / ad * 1.6 - .3, 0.0, 1.0);
 e = mix(e, vec2(min(1.0, 2.0 * kal / ad)), uz);
 return 1.0 - (1.0 - e.x) * (1.0 - e.y);
}
void fragment(){
 vec3 ham = COLOR.a < .95 ? kamo(yp, COLOR.a) * COLOR.r * 2.0 : COLOR.rgb;
 vec3 k = pow(ham * .97 + .03, vec3(1.7));
 vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
 vec3 y = reflect(-v, n);
 // Sahte çevre yansıması: gök, ufuktaki parlak bant ve çevredeki yapıların silueti.
 float ac = y.z / (abs(y.x) + abs(y.z) + .001) * 1.6 + step(0.0, y.x) * 3.2;
 float ev = .05 + .13 * fract(sin(floor(ac * 4.5) * 12.7) * 43.7);
 vec3 cev = mix(yer, gok * mix(1.15, .72, smoothstep(.05, .75, y.y)), smoothstep(-.07, .03, y.y));
 cev = mix(cev, yer * 1.5, (1.0 - smoothstep(ev, ev + .03, y.y)) * smoothstep(-.02, .03, y.y) * .7);
 cev += gok * .5 * exp(-abs(y.y - .24) * 12.0) + gok * .35 * smoothstep(.72, .97, y.y);
 float fr = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
 float a = max(k.r, max(k.g, k.b));
 float lastik = TEKER && UV.x > .5 ? .25 : 1.0;
 k *= mix(.72, 1.0, smoothstep(.15, 1.05, yuk));
 // Kullanılmış araç: etekte çamur, yanlarda akıntı izi, düz yüzeylerde ince toz. Cam temiz kalır.
 float kir = (1.0 - cam) * (COLOR.a < .95 ? .45 : .8);
 vec2 yy = vec2(yp.x + yp.z, yp.y);
 float le = gur(yy * vec2(1.7, 2.3) + yp.x) * .6 + gur(yy * vec2(5.1, 6.0)) * .4;
 float cam_ = smoothstep(1.25, .25, yuk + (le - .5) * .9) * (.35 + .65 * le);
 float iz = smoothstep(.62, .95, gur(vec2(yy.x * 9.0, yp.y * .7 + 3.0))) * smoothstep(.55, .1, abs(n.y)) * smoothstep(.5, 1.3, yuk);
 float toz = smoothstep(.55, .95, n.y) * (.25 + .5 * le);
 k = mix(k, vec3(dot(k, vec3(.3, .59, .11))), .12 * kir);
 k *= 1.0 - (iz * .1 + (1.0 - le) * .08) * kir;
 k = mix(k, vec3(.17, .135, .095), cam_ * .52 * kir);
 k = mix(k, vec3(.36, .33, .28), toz * .2 * kir);
 lastik *= 1.0 - (cam_ * .75 + toz * .5 + iz * .3) * kir;
  ALBEDO = k * mix(.6, .86, smoothstep(.9, .3, a));
 // Askeri boya mattır: kamuflajlılar ve koyu, soluk renkli zırhlılar.
 float mat = COLOR.a < .95 || UV.y < -.5 ? .12 : 1.0;
 ROUGHNESS = mix(mix(.82, .3, mat) + (cam_ + toz * .5) * .35, .06, cam); SPECULAR = mix(.42 * mat + .1, .85, cam);
 EMISSION = cev * mix((.05 + .36 * fr) * smoothstep(.0, .12, a + .03) * lastik * mat, .2 + .62 * fr, cam);
 // Gölgede kalan yüzler gökten ve yerden seken ışıkla okunur kalır.
 EMISSION += k * mix(yer * 1.6, gok, n.y * .5 + .5) * .17 * (1.0 - cam);
 if (cam > .5 && UV2.x > .5) {
  // 1 kum, 2 sık siyah, 3 zeytin, 4 beyaz, 5 lacivert, 6 koyu gri
  vec3 r = UV2.x < 1.5 ? vec3(.62, .46, .26) : UV2.x < 2.5 ? vec3(.06, .063, .068) : UV2.x < 3.5 ? vec3(.2, .24, .13) : UV2.x < 4.5 ? vec3(.62, .64, .66) : UV2.x < 5.5 ? vec3(.05, .09, .3) : vec3(.1, .11, .12);
  bool sik = UV2.x > 1.5 && UV2.x < 2.5;
  vec2 u = sik ? vec2(UV.x + UV.y, UV.x - UV.y) * .707 : UV;
  float t = tel(u, sik ? .026 : .052, sik ? .0045 : .0068);
  float g = tel(u + vec2(.007, .012), sik ? .026 : .052, sik ? .0045 : .0068) * .5;
  EMISSION *= 1.0 - g; ALBEDO *= 1.0 - g;
  ALBEDO = mix(ALBEDO, r, t); ROUGHNESS = mix(ROUGHNESS, .7, t); SPECULAR = mix(SPECULAR, .2, t);
  EMISSION = mix(EMISSION, r * mix(yer * 1.6, gok, n.y * .5 + .5) * .22, t);
 }
}"""
## Araca özel gölgelendirici değeri. Örnek değişkeni (instance uniform) kullanılmaz: motor web'de sahne başına
## yalnız 16 örneğe yer ayırır, kalabalık filoda çakar ve far sönük kalır. Değeri olan araç malzemesinin kopyasını taşır.
static var _ozel: Array[WeakRef] = []
static func deger(d: MeshInstance3D, ad: String, v: Variant) -> void:
	var e: Dictionary = d.get_meta("deger", {})
	if e.has(ad) and e[ad] == v: return
	if e.is_empty(): d.set_meta("deger", e)
	e[ad] = v
	for i in d.mesh.get_surface_count():
		var m := d.get_surface_override_material(i) as ShaderMaterial
		if m == null:
			m = d.mesh.surface_get_material(i).duplicate()
			d.set_surface_override_material(i, m)
			_ozel.append(weakref(m))
		m.set_shader_parameter(ad, v)

static func gokyuzu(gece: bool, kar := false) -> void:
	malzeme(1).set_shader_parameter("gok", Vector3(.05, .07, .15) if gece else (Vector3(.6, .68, .76) if kar else Vector3(.42, .56, .7)))
	for t in [3, 4]:
		malzeme(t).set_shader_parameter("gok", Color("2c3c6e") if gece else (Color("e4eff8") if kar else Color("a9d3f2")))
		malzeme(t).set_shader_parameter("yer", Color("0e1424") if gece else Color("4a525e"))
	_ozel = _ozel.filter(func(w): return w.get_ref() != null)
	for w in _ozel: for ad in ["gok", "yer"]: w.get_ref().set_shader_parameter(ad, malzeme(3).get_shader_parameter(ad))

## 0 boya, 1 cam, 2 ışık; araçta aynı üçlü 3, 4, 5 olarak hareketlidir.
## Hava araçlarının boyası: hazır modelin gövde rengi, parçanın yerine göre gerçek yangın uçağı ve
## orman helikopteri desenine çevrilir. Köşe rengi: e41c24 gövde, f8faff karın ve şeritler, ffc219 ince çizgi.
const DESEN_UCAK := """
vec3 desen(vec3 c, vec3 p){
 vec3 sari = vec3(.99, .78, .05), kirmizi = vec3(.80, .09, .07), turuncu = vec3(.95, .34, .08), siyah = vec3(.09, .09, .10);
 bool govde = distance(c, vec3(.894, .110, .141)) < .12, beyaz = distance(c, vec3(.973, .980, 1.0)) < .08;
 if (beyaz) return kirmizi;
 if (!govde) return c;
 float ax = abs(p.x);
 if (ax < 1.2 && p.z > 3.8 && p.y > 2.7 && ax < .35) {        // dikey kuyruk: bayrak ve hücum kenarında kesik şerit
  vec2 q = vec2(p.z - 6.15, p.y - 4.15);
  if (abs(q.x) < .42 && abs(q.y) < .28) {
   bool ay = distance(q, vec2(-.08, 0.0)) < .17 && distance(q, vec2(-.035, 0.0)) > .135;
   return ay || distance(q, vec2(.14, 0.0)) < .055 ? vec3(1.0) : vec3(.86, .05, .08);
  }
  return p.z < 4.25 + (p.y - 2.7) * .72 && fract(p.y * 1.7) < .55 ? kirmizi : sari;
 }
 if (p.z > 4.8 && ax >= .35) return turuncu;                  // yatay kuyruk
 if (abs(ax - 3.1) < .72 && p.z < .8 && p.y > 2.2) {          // motor yuvaları
  if (p.z < -2.55 && p.z > -3.0) return kirmizi;
  return p.y > 3.02 ? siyah : sari;
 }
 if (ax > 8.0) return turuncu;                                // kanat uçları
 if (ax > 6.9 && ax < 7.25 && p.y > 2.4) return kirmizi;
 if (ax < 1.2 && p.y < 2.6) {
  if (p.z < -5.5 && p.y > 1.85) return siyah;                  // burun üstü yansıma önleyici
  if (p.y < .92 || (p.y > 1.04 && p.y < 1.18) || (p.y > 1.62 && p.y < 1.74)) return kirmizi;
 }
 return sari;
}
"""
const DESEN_HELI := """
vec3 desen(vec3 c, vec3 p){
 vec3 ak = vec3(.96, .97, .96), turuncu = vec3(.95, .63, .05), yesil = vec3(.03, .45, .24), koyu = vec3(.11, .12, .14);
 bool govde = distance(c, vec3(.894, .110, .141)) < .12;
 if (distance(c, vec3(1.0, .761, .098)) < .08 && p.y < 2.3) return yesil;
 if (!govde) return c;
 float ust = 1.45 + clamp((p.z - 1.4) * .42, 0.0, .8);       // turuncu bant kuyruğa doğru yükselir
 if (p.z > 5.7) {                                             // kuyruk dikmesi
  vec2 q = vec2(p.z - 6.55, p.y - 2.55);
  if (abs(q.x) < .24 && abs(q.y) < .16) {
   bool ay = distance(q, vec2(-.045, 0.0)) < .095 && distance(q, vec2(-.018, 0.0)) > .076;
   return ay || distance(q, vec2(.08, 0.0)) < .032 ? vec3(1.0) : vec3(.86, .05, .08);
  }
  return p.y > 3.05 ? koyu : turuncu;
 }
 if (p.z > 3.0 && p.y > ust + .1) return koyu;               // kuyruk kirişinin sırtı
 if (p.y > ust && p.y < ust + .11) return yesil;
 if (p.z > -1.15 && p.y > .98 && p.y <= ust) {
  if (p.z < 3.9 && fract((p.z - p.y * .85) * 1.05) < .11) return ak;      // eğik beyaz şeritler
  return turuncu;
 }
 return ak;
}
"""
static func hava_boyasi(k: int) -> ShaderMaterial:
	var tur := 100 + k
	if not _mat.has(tur):
		var sh := Shader.new()
		var kod: String = GENEL.replace("void vertex(){", "varying vec3 ym;\nvoid vertex(){ ym = VERTEX;")
		kod = kod.replace("void fragment(){", (DESEN_UCAK if k == 43 else DESEN_HELI) + "void fragment(){")
		sh.code = kod.replace("pow(COLOR.rgb, vec3(1.75))", "pow(desen(COLOR.rgb, ym), vec3(1.75))")
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("doku", Doga.doku())
		_mat[tur] = m
	return _mat[tur]

## Boyaması doku olan yüzey (helikopter gövdesi): genel gölgeleyici, renk köşeden değil dokudan.
static func boyali(ad: String) -> ShaderMaterial:
	if not _mat.has(ad):
		var sh := Shader.new()
		var kod: String = GENEL.replace("void vertex(){", "uniform sampler2D boya : filter_linear_mipmap, repeat_enable;\nvoid vertex(){")
		sh.code = kod.replace("pow(COLOR.rgb, vec3(1.75))", "pow(texture(boya, UV).rgb, vec3(1.75))")
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("doku", Doga.doku())
		m.set_shader_parameter("boya", load("res://model/%s.res" % ad))
		_mat[ad] = m
	return _mat[ad]

static func malzeme(tur := 0) -> ShaderMaterial:
	if not _mat.has(tur):
		var sh := Shader.new()
		var bas := "shader_type spatial;\n" + ("render_mode unshaded;\n" if tur == 5 else "") + "const bool TEKER = %s;\n" % ("true" if tur == 3 else "false")
		if tur == 5: sh.code = bas + ARAC_KOSE.replace("void vertex(){", "varying vec3 yi;\nvoid vertex(){\n yi = VERTEX;") + CAKAR + ARAC_ISIK
		elif tur > 2: sh.code = bas + ARAC_KOSE.replace("void vertex(){", "varying float yuk;\nvarying vec3 yp;\nvoid vertex(){\n yuk = VERTEX.y + taban; yp = VERTEX + vec3(0.0, taban, 0.0);") + ARAC_BOYA.replace("varying float yuk;\nvarying vec3 yp;", "")
		else: sh.code = ISIK if tur == 2 else GENEL
		var m := ShaderMaterial.new()
		m.shader = sh
		if tur < 2: m.set_shader_parameter("doku", Doga.doku())
		if tur in [1, 4]:
			m.set_shader_parameter("puruz", .12)
			m.set_shader_parameter("parlak", .8)
			m.set_shader_parameter("cam", 1.0)
		_mat[tur] = m
	return _mat[tur]

class Kurucu:
	var katman := [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
	var dolu := [false, false, false]
	var k := 0           # etkin yüzey: 0 boya, 1 cam, 2 ışık
	var uv := Vector2.ZERO
	var uv2 := Vector2.ZERO
	var jant := [Color("d5dfe8"), Color("4c5a69")]
	var sac := false      # kollu jant yerine delikli çelik jant
	var mat := false      # mat askeri boya
	var pah := false      # büyük kutuların kenarı kırılır, kenar boyası hafif aşınık görünür
	var kapak := false    # arazi tekerinde düz jant kapağı
	var uvl := []         # doluysa ucgen köşe başına bu UV'leri kullanır
	var yum := .8         # bu kosinüsün üstündeki komşu yüzler tek yüzey gibi yumuşar
	var izle := false     # yere oturan kutuların izini toplar (temas gölgesi)
	var iz := []
	var agirlikli := false # dar pahlar komşu geniş yüzün normalini alır: kenar yuvarlak, yüz düz görünür
	func _init() -> void: for s in katman: s.begin(Mesh.PRIMITIVE_TRIANGLES)
	func yuz(a: Vector3, b: Vector3, c: Vector3, d: Vector3, renk: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		var st: SurfaceTool = katman[k]
		dolu[k] = true
		for p in ([a, b, c] if c == d else ([a, c, d] if a == b else [a, b, c, a, c, d])):
			st.set_uv(Vector2(0, -1) if mat and k == 0 and uv == Vector2.ZERO else uv)
			st.set_uv2(uv2)
			st.set_color(renk)
			st.set_normal(n)
			st.add_vertex(p)
	func ucgen(p: Vector3, q: Vector3, r: Vector3, renk: Color) -> void:
		var n := (r - p).cross(q - p).normalized()
		var st: SurfaceTool = katman[k]
		var v := [p, q, r]
		dolu[k] = true
		for i in 3:
			st.set_uv(uvl[i] if uvl.size() == 3 else (Vector2(0, -1) if mat and k == 0 and uv == Vector2.ZERO else uv))
			st.set_uv2(uv2)
			st.set_color(renk)
			st.set_normal(n)
			st.add_vertex(v[i])
	## x,z merkez; y taban. ust: üst yüzeyin daralma oranı.
	func kutu(x: float, y: float, z: float, w: float, h: float, l: float, renk: Color, ust := 1.0, aci := 0.0) -> void:
		if izle and y < .3 and h > .3: iz.append([x, z, w, l, aci, y + h])
		if pah and k == 0 and minf(w, minf(h, l)) >= .1: return pahli(x, y, z, w, h, l, renk, ust, aci)
		var t := []
		for i in 2:
			var o := ust if i == 1 else 1.0
			for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var v := Vector2(s[0] * w * .5 * o, s[1] * l * .5 * o).rotated(aci)
				t.append(Vector3(x + v.x, y + h * i, z + v.y))
		yuz(t[4], t[5], t[6], t[7], renk)
		for i in 4:
			var j := (i + 1) % 4
			yuz(t[i], t[j], t[4 + j], t[4 + i], renk)
	## Dik ve üst kenarları kırık kutu.
	func pahli(x: float, y: float, z: float, w: float, h: float, l: float, renk: Color, ust: float, aci: float) -> void:
		var c := clampf(minf(w, minf(h, l)) * .14, .014, .045)
		var kn := renk.lightened(.09)
		var hal := []
		for q in [[0.0, 1.0, 0.0], [h - c, lerpf(1.0, ust, 1 - c / h), 0.0], [h, ust, c]]:
			var d := []
			var a: float = w * .5 * q[1] - q[2]
			var e: float = l * .5 * q[1] - q[2]
			for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var f: Array = [Vector2(s[0] * a, s[1] * (e - c)), Vector2(s[0] * (a - c), s[1] * e)]
				if s[0] * s[1] < 0: f.reverse()
				for v in f:
					var u: Vector2 = v.rotated(aci)
					d.append(Vector3(x + u.x, y + q[0], z + u.y))
			hal.append(d)
		for j in 2:
			for i in 8:
				var n := (i + 1) % 8
				yuz(hal[j][i], hal[j][n], hal[j + 1][n], hal[j + 1][i], kn if j == 1 or i % 2 == 0 else renk)
		var t: Array = hal[2]
		yuz(t[7], t[0], t[1], t[2], renk)
		yuz(t[7], t[2], t[3], t[6], renk)
		yuz(t[6], t[3], t[4], t[5], renk)
	func koni(x: float, y: float, z: float, r: float, h: float, renk: Color, n := 7, renk2 := Color.TRANSPARENT) -> void:
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var p := Vector3(x + cos(a) * r, y, z + sin(a) * r)
			var q := Vector3(x + cos(b) * r, y, z + sin(b) * r)
			var u := Vector3(x, y + h, z)
			if renk2.a > 0:
				var pm := p.lerp(u, .55)
				var qm := q.lerp(u, .55)
				yuz(p, q, qm, pm, renk.lightened(.08 * (i % 3)))
				yuz(pm, qm, u, u, renk2.darkened(.07 * (i % 2)))
			else: yuz(p, q, u, u, renk.lightened(.07 * (i % 3)))
	## Düz çokgen, dışa bakan yön n.
	func levha(p: Array, renk: Color) -> void:
		for i in range(1, p.size() - 1): yuz(p[0], p[i], p[i + 1], p[i + 1], renk)
	## Lastik, omuz, parlak jant dudağı, derin göbek, kollar ve bijonlar.
	## zirh: iki sıra kaydırmalı bloklu arazi lastiği, yanakta kaburga, iki parçalı çelik jant ve planet göbek.
	func tekerlek(x: float, z: float, r: float, on := false, zirh := false) -> void:
		if zirh and sac: return _arazi(x, z, r, on)
		uv = Vector2(2 if on else 1, r)
		uv2 = Vector2(x, z)
		var s := signf(x)
		var n := 16
		var lst := Color("262c35")
		var dort := func(q: Array, renk: Color):
			if s > 0: yuz(q[0], q[1], q[2], q[3], renk)
			else: yuz(q[3], q[2], q[1], q[0], renk)
		var f := func(aci: float, yr: float, dx: float) -> Vector3: return Vector3(x + s * dx, r + sin(aci) * yr, z + cos(aci) * yr)
		var halka := func(a: float, b: float, r0: float, d0: float, r1: float, d1: float, renk: Color): dort.call([f.call(a, r0, d0), f.call(b, r0, d0), f.call(b, r1, d1), f.call(a, r1, d1)], renk)
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			halka.call(a, b, r * .6, -.12, r * .97, -.15, lst.darkened(.3))
			halka.call(a, b, 0.0, -.03, r * .6, -.12, Color("11161d"))
			halka.call(a, b, r * .97, -.15, r, .08, lst if i % 2 else lst.darkened(.3))
			halka.call(a, b, r, .08, r * .93, .13, lst.lightened(.06))
			halka.call(a, b, r * .93, .13, r * .69, .135, lst.darkened(.15))
			halka.call(a, b, r * .69, .14, r * .62, .13, jant[0])
			halka.call(a, b, r * .62, .13, r * .56, .04, jant[1].darkened(.3))
			halka.call(a, b, r * .56, .04, 0.0, .04, Color("11161d"))
			if zirh and i % 2 == 0:
				var o := (a + b) * .5
				var q := [f.call(o - .13, r * 1.045, .02), f.call(o + .13, r * 1.045, .02), f.call(o + .1, r * .95, .15), f.call(o - .1, r * .95, .15)]
				dort.call(q, lst.lightened(.1))
				dort.call([f.call(o - .13, r * 1.045, -.14), f.call(o + .13, r * 1.045, -.14), q[1], q[0]], lst.lightened(.04))
		if sac:
			for i in n:
				var a := TAU * i / n
				var b := TAU * (i + 1) / n
				halka.call(a, b, r * .62, .12, r * .34, .06, jant[0].darkened(.08))
				halka.call(a, b, r * .34, .06, r * .27, .13, jant[0])
				halka.call(a, b, r * .27, .13, 0.0, .135, jant[1].lightened(.15))
				if i % 2 == 0: dort.call([f.call(a - .1, r * .42, .092), f.call(a + .1, r * .42, .092), f.call(a + .1, r * .52, .112), f.call(a - .1, r * .52, .112)], Color("11161d"))
		var kol := 0 if sac else (6 if zirh else 5)
		for i in kol:
			var a := TAU * i / kol
			var g := .26 if zirh else .2
			dort.call([f.call(a - g * .62, r * .63, .115), f.call(a + g * .62, r * .63, .115), f.call(a + g * 1.9, r * .17, .1), f.call(a - g * 1.9, r * .17, .1)], jant[0] if not zirh else jant[0].darkened(.08))
			var c := a + PI / kol
			var bj: Vector3 = f.call(c, r * .13, .125)
			kutu(bj.x, bj.y - .012, bj.z, .02, .024, .024, Color("cfd8e0"))
		if not sac: for i in 8: halka.call(TAU * i / 8, TAU * (i + 1) / 8, r * .19, .105, 0.0, .125, jant[1].lightened(.1))
		uv = Vector2.ZERO
		uv2 = Vector2.ZERO
	func _arazi(x: float, z: float, r: float, on: bool) -> void:
		uv = Vector2(2 if on else 1, r)
		uv2 = Vector2(x, z)
		var s := signf(x)
		var n := 22
		var lst := Color("343739")
		var j1: Color = jant[0]
		var dort := func(q: Array, renk: Color):
			if s > 0: yuz(q[0], q[1], q[2], q[3], renk)
			else: yuz(q[3], q[2], q[1], q[0], renk)
		var f := func(aci: float, yr: float, dx: float) -> Vector3: return Vector3(x + s * dx, r + sin(aci) * yr, z + cos(aci) * yr)
		var halka := func(a: float, b: float, r0: float, d0: float, r1: float, d1: float, renk: Color): dort.call([f.call(a, r0, d0), f.call(b, r0, d0), f.call(b, r1, d1), f.call(a, r1, d1)], renk)
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			halka.call(a, b, r * .6, -.17, r * .985, -.2, lst.darkened(.3))       # iç yanak
			halka.call(a, b, 0.0, -.06, r * .6, -.17, Color("15181c"))
			halka.call(a, b, r * .945, -.2, r * .945, .09, lst.darkened(.45))      # diş dibi
			halka.call(a, b, r * .945, .09, r * .86, .14, lst.darkened(.12))
			halka.call(a, b, r * .86, .14, r * .7, .15, lst.lightened(.05 if i % 2 else .0))
			halka.call(a, b, r * .7, .15, r * .62, .135, lst.darkened(.25))
			halka.call(a, b, r * .625, .155, r * .575, .15, j1.lightened(.14))      # jant dudağı
			halka.call(a, b, r * .575, .15, r * .53, .03, j1.darkened(.3))
			halka.call(a, b, r * .53, .03, r * .4, .05, j1.darkened(.06))
			halka.call(a, b, r * .4, .05, r * .27, .1, j1)
			# dıştaki bloklar: tepe, ön yüz, omuzdan yanağa inen kulak
			var o := a + TAU / n * .5
			var g := TAU / n * .31
			var u := [f.call(o - g, r * 1.012, -.03), f.call(o + g, r * 1.012, -.03), f.call(o + g * .9, r, .1), f.call(o - g * .9, r, .1)]
			var e := [f.call(o - g, r * .93, -.03), f.call(o + g, r * .93, -.03), f.call(o + g * .8, r * .84, .152), f.call(o - g * .8, r * .84, .152)]
			dort.call(u, lst.lightened(.1))
			dort.call([u[3], u[2], e[2], e[3]], lst.lightened(.03))
			dort.call([u[0], u[3], e[3], e[0]], lst.darkened(.2))
			dort.call([u[2], u[1], e[1], e[2]], lst.darkened(.2))
			var ic := [f.call(a - g, r * 1.012, -.2), f.call(a + g, r * 1.012, -.2), f.call(a + g, r * 1.012, -.05), f.call(a - g, r * 1.012, -.05)]
			dort.call(ic, lst.lightened(.08))
			for m in [[3, 0], [1, 2]]:
				var p1: Vector3 = ic[m[0]]
				var p2: Vector3 = ic[m[1]]
				var mr := Vector3(x, r, z)
				var kis := func(p: Vector3) -> Vector3: return Vector3(p.x, mr.y + (p.y - mr.y) * .93, mr.z + (p.z - mr.z) * .93)
				dort.call([p2, p1, kis.call(p1), kis.call(p2)], lst.darkened(.2))
		if kapak:
			for i in n:
				var a := TAU * i / n
				var b := TAU * (i + 1) / n
				halka.call(a, b, r * .56, .15, r * .5, .165, j1.lightened(.06))
				halka.call(a, b, r * .5, .165, r * .1, .175, j1)
				halka.call(a, b, r * .1, .175, 0.0, .18, j1.darkened(.3))
			for i in 8:
				var c: Vector3 = f.call(TAU * i / 8, r * .52, .16)
				kutu(c.x, c.y - .01, c.z, .02, .02, .02, j1.darkened(.35))
			uv = Vector2.ZERO
			uv2 = Vector2.ZERO
			return
		for i in 10:       # jant delikleri ve bijonlar
			var a := TAU * i / 10
			if i % 2 == 0: dort.call([f.call(a - .13, r * .42, .058), f.call(a + .13, r * .42, .058), f.call(a + .13, r * .51, .046), f.call(a - .13, r * .51, .046)], Color("0c0f12"))
			var c: Vector3 = f.call(a + .3, r * .335, .085)
			kutu(c.x, c.y - .015, c.z, .03, .03, .03, j1.lightened(.28))
		for i in 12:       # planet göbek
			var a := TAU * i / 12
			var b := TAU * (i + 1) / 12
			halka.call(a, b, r * .27, .1, r * .25, .16, j1.darkened(.1))
			halka.call(a, b, r * .25, .16, r * .12, .19, j1.lightened(.06))
			halka.call(a, b, r * .12, .19, 0.0, .2, Color("1a1d20"))
		uv = Vector2.ZERO
		uv2 = Vector2.ZERO
	## Binek tekeri: ince yanak, beş çift kollu alaşım jant, arkada fren diski.
	func binek_teker(x: float, z: float, r: float, on: bool, celik := false) -> void:
		uv = Vector2(2 if on else 1, r)
		uv2 = Vector2(x, z)
		var s := signf(x)
		var n := 24
		var lst := Color("22252a")
		var f := func(aci: float, yr: float, dx: float) -> Vector3: return Vector3(x + s * dx, r + sin(aci) * yr, z + cos(aci) * yr)
		var dort := func(q: Array, renk: Color):
			if s > 0: yuz(q[0], q[1], q[2], q[3], renk)
			else: yuz(q[3], q[2], q[1], q[0], renk)
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			for h in [[0.0, -.02, .64, -.1, Color("14171b")], [.64, -.1, 1.0, -.12, lst.darkened(.25)], [1.0, -.12, 1.0, .07, lst], [1.0, .07, .955, .105, lst.lightened(.05)], [.955, .105, .72, .11, lst.darkened(.08)], [.72, .115, .685, .115, jant[0].lightened(.12)], [.685, .115, .64, .02, jant[1]], [.64, .02, .3, .0, Color("33373c")], [.3, .0, 0.0, .0, Color("15181c")]]:
				dort.call([f.call(a, r * h[0], h[1]), f.call(b, r * h[0], h[1]), f.call(b, r * h[2], h[3]), f.call(a, r * h[2], h[3])], h[4])
		if celik:
			for i in n:
				var a := TAU * i / n
				var b := TAU * (i + 1) / n
				for h in [[.67, .09, .5, .075], [.5, .075, .3, .1], [.3, .1, 0.0, .105]]: dort.call([f.call(a, r * h[0], h[1]), f.call(b, r * h[0], h[1]), f.call(b, r * h[2], h[3]), f.call(a, r * h[2], h[3])], jant[0].darkened(.05 if h[0] > .4 else .2))
				if i % 3 == 0: dort.call([f.call(a - .08, r * .52, .082), f.call(a + .08, r * .52, .082), f.call(a + .08, r * .62, .09), f.call(a - .08, r * .62, .09)], lst)
		else:
			for i in 5:
				for e in [-1, 1]:
					var a: float = TAU * i / 5 + e * .16
					var u := [f.call(a - .085, r * .68, .1), f.call(a + .085, r * .68, .1), f.call(a - e * .1 + .1, r * .16, .085), f.call(a - e * .1 - .1, r * .16, .085)]
					dort.call(u, jant[0])
					for q in [[u[0], u[3]], [u[2], u[1]]]:
						var g: Vector3 = Vector3(s * .035, 0, 0)
						dort.call([q[0] - g, q[0], q[1], q[1] - g], jant[1])
						dort.call([q[1] - g, q[1], q[0], q[0] - g], jant[1])
			for i in 10:
				var a := TAU * i / 10
				var b := TAU * (i + 1) / 10
				dort.call([f.call(a, r * .2, .08), f.call(b, r * .2, .08), f.call(b, r * .15, .1), f.call(a, r * .15, .1)], jant[0])
				dort.call([f.call(a, r * .15, .1), f.call(b, r * .15, .1), f.call(0, 0, .1), f.call(0, 0, .1)], jant[1])
		uv = Vector2.ZERO
		uv2 = Vector2.ZERO
	## Yan görünüş çizgisini genişliğe uzatır. p: Vector2(z, y), önden arkaya üstten. cam_: cam olan kenarlar.
	func kasa(p: Array, w: float, bel: float, ust: float, renk: Color, cam_: Array) -> void:
		var hy: float = 0
		for q in p: hy = maxf(hy, q.y)
		var g := func(y: float) -> float: return w * .5 * (1.0 if y <= bel else lerpf(1.0, ust, (y - bel) / maxf(.01, hy - bel)))
		for i in p.size() - 1:
			var a: Vector2 = p[i]
			var b: Vector2 = p[i + 1]
			k = 1 if i in cam_ else 0
			var ga: float = g.call(a.y)
			var gb: float = g.call(b.y)
			yuz(Vector3(-ga, a.y, a.x), Vector3(ga, a.y, a.x), Vector3(gb, b.y, b.x), Vector3(-gb, b.y, b.x), Color("25506f") if i in cam_ else renk.lightened(.06 if absf(a.y - b.y) < .2 else 0.0))
			k = 0
			for s in [-1, 1]:
				var u := [Vector3(s * ga, a.y, a.x), Vector3(s * gb, b.y, b.x), Vector3(s * g.call(.3), .3, b.x), Vector3(s * g.call(.3), .3, a.x)]
				if s < 0: u.reverse()
				yuz(u[0], u[1], u[2], u[3], renk)
	## Birbirine yakın açılı komşu yüzlerin normalini ortalar: kaporta kavisli, köşeler keskin görünür.
	func _yumusat(v: PackedVector3Array, n: PackedVector3Array) -> PackedVector3Array:
		if agirlikli: return _agirlikli(v, n)
		var grup := {}
		for i in v.size():
			var a := Vector3i(v[i] * 400.0)
			if grup.has(a): grup[a].append(i)
			else: grup[a] = [i]
		var y := n.duplicate()
		for l in grup.values():
			if l.size() < 2 or l.size() > 60: continue
			for i in l:
				var t := Vector3.ZERO
				for j in l: if n[i].dot(n[j]) > .8: t += n[j]
				y[i] = t.normalized()
		return y
	func _agirlikli(v: PackedVector3Array, n: PackedVector3Array) -> PackedVector3Array:
		var grup := {}
		var al := PackedFloat32Array()
		al.resize(v.size())
		for i in v.size():
			if i % 3 == 0:
				var s := (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).length()
				for j in 3: al[i + j] = s
			var a := Vector3i(v[i] * 1000.0)
			if grup.has(a): grup[a].append(i)
			else: grup[a] = [i]
		var y := n.duplicate()
		for l in grup.values():
			if l.size() < 2 or l.size() > 60: continue
			for i in l:
				var t := Vector3.ZERO
				for j in l:
					var d := n[i].dot(n[j])
					if d > yum or d > .3 and al[j] > al[i] * 5.0: t += n[j] * al[j]
				if t.length_squared() > 0.0: y[i] = t.normalized()
		return y
	func bitir(kay := 0, yumusak := false) -> ArrayMesh:
		var m := ArrayMesh.new()
		for i in 3:
			if not dolu[i]: continue
			if (kay > 0 or yumusak) and i < 2:
				var d: Array = katman[i].commit_to_arrays()
				d[Mesh.ARRAY_NORMAL] = _yumusat(d[Mesh.ARRAY_VERTEX], d[Mesh.ARRAY_NORMAL])
				var st := SurfaceTool.new()
				st.create_from_arrays(d)
				st.index()
				st.commit(m)
			else:
				katman[i].index()
				katman[i].commit(m)
			m.surface_set_material(m.get_surface_count() - 1, Modeller.malzeme(i + kay))
		return m

## boy, en, yükseklik, gövde, kuşak 1, kuşak 2, biçim, yazı
const ARAC := {
	0: [4.6, 1.88, 1.46, "f4f8fc", "1557c9", "f4f8fc", "sedan", "POLİS"], 1: [7.4, 2.6, 3.2, "f4f8fc", "1557c9", "f4f8fc", "kamyon", "TOMA"], 2: [5.4, 2.3, 2.5, "f4f8fc", "1557c9", "f4f8fc", "apv", "POLİS"],
	37: [7.9, 2.6, 2.75, "2c5fb5", "ff7a1c", "2c5fb5", "tanker", "BİBER GAZI"], 38: [5.5, 2.3, 2.5, "1f3a86", "f4f8fc", "1f3a86", "apv", "DOLU"],
	39: [5.6, 2.1, 2.4, "f4f8fc", "7a4be0", "f4f8fc", "minibus", "YANKI"], 40: [6.9, 2.5, 2.5, "f4f8fc", "1557c9", "f4f8fc", "duvar", "SET"],
	3: [6.4, 2.3, 2.3, "f4f8fc", "ffb02e", "1b2736", "kamyonet", "BARİYER"], 4: [8.2, 2.4, 2.85, "f4f8fc", "1557c9", "f4f8fc", "otobus", "POLİS"], 6: [5.2, 2.05, 2.3, "f4f8fc", "1557c9", "f4f8fc", "minibus", "POLİS"],
	8: [4.7, 1.98, 1.82, "f4f8fc", "e3ee35", "1557c9", "suv", "TRAFİK"], 9: [5.4, 2.2, 2.16, "4a535c", "5b7690", "2c3a49", "suv", "PÖH"], 10: [5.0, 2.0, 2.25, "f4f8fc", "12b89d", "f4f8fc", "minibus", "İLETİŞİM"],
	11: [6.6, 2.25, 2.6, "1c56b4", "f4f8fc", "1c56b4", "otobus", "ÇEVİK"], 12: [5.9, 3.0, 2.5, "8c8b68", "", "", "kama", ""], 13: [7.3, 2.6, 3.1, "66793a", "8a9a5c", "66793a", "branda", ""],
	15: [6.0, 2.6, 2.64, "2a3542", "3f8fe8", "1a2838", "zirh", "PÖH"], 16: [7.8, 2.8, 2.3, "7d8767", "", "", "kama", "DESTEK"], 17: [5.8, 2.3, 2.15, "0f827b", "7ff0c8", "0f827b", "zirh", "POYRAZ"],
	18: [5.3, 2.0, 1.72, "252e3a", "c9a24a", "252e3a", "suv", ""], 19: [7.0, 2.45, 2.6, "e9eef2", "0a8a80", "0a6d68", "zirh", "BORA"], 20: [5.6, 2.15, 2.35, "2557a9", "ffb02e", "2557a9", "minibus", "SİS"],
	21: [5.4, 2.1, 2.45, "ffffff", "e8324a", "f6e23a", "minibus", "SAĞLIK"], 22: [4.7, 2.0, 1.85, "25465c", "deed27", "25465c", "suv", "BEKÇİ"], 23: [6.6, 2.55, 2.46, "24428b", "7ff0c8", "24428b", "zirh", "BULUT"],
	24: [5.4, 2.1, 1.95, "ff6a22", "ffffff", "ff6a22", "pikap", "KURTARMA"], 25: [7.8, 2.45, 2.95, "d8232c", "f6e23a", "d8232c", "itfaiye", "İTFAİYE"], 26: [9.0, 2.45, 2.7, "d8232c", "f4f8fc", "d8232c", "merdiven", "İTFAİYE"],
	27: [5.8, 2.15, 2.6, "ffffff", "e8324a", "f6e23a", "minibus", "AMBULANS"], 28: [5.0, 2.05, 2.15, "f4f8fc", "1557c9", "ffb02e", "minibus", "KÖPEKLİ TİM"], 29: [8.6, 2.45, 3.0, "17324f", "53e6cc", "17324f", "komuta", "KOMUTA"],
	31: [6.8, 2.3, 2.3, "ffb02e", "1b2736", "ffb02e", "cekici", "ÇEKİCİ"], 90: [5.8, 2.15, 2.6, "ffffff", "e8324a", "f6e23a", "minibus", "AMBULANS"], 91: [7.8, 2.45, 2.95, "d8232c", "f6e23a", "d8232c", "itfaiye", "İTFAİYE"],
	44: [8.6, 2.45, 3.0, "d8232c", "f6e23a", "d8232c", "sutankeri", "İTFAİYE"], 45: [6.66, 2.7, 2.9, "d8232c", "f6e23a", "d8232c", "ormanaraci", "İTFAİYE"],
	92: [8.4, 2.4, 2.8, "10a08f", "ffffff", "10a08f", "otobus", "TAHLİYE"], 32: [4.8, 2.0, 1.9, "f4f8fc", "1d3f7a", "d8342f", "suv", "JANDARMA"], 33: [6.2, 2.55, 2.78, "5d6b45", "8fb4e6", "", "zirh", "JANDARMA"],
	41: [6.0, 2.5, 2.66, "4b5259", "2c5fa8", "", "zirh", "JÖAK"],
	34: [6.7, 2.8, 3.0, "7f7d62", "", "", "zirh", ""], 35: [5.9, 2.15, 2.6, "223049", "ffb02e", "1b2736", "minibus", "BOMBA İMHA"], 36: [4.5, 1.84, 1.44, "59626d", "", "", "sedan", ""], 93: [4.4, 1.82, 1.42, "d94a3f", "", "", "sedan", ""], 94: [4.3, 1.82, 1.5, "eab02c", "", "", "suv", ""], 95: [4.4, 1.82, 1.42, "4f7fae", "", "", "sedan", ""], 96: [4.8, 1.95, 2.1, "8fa3b5", "", "", "minibus", ""], 97: [5.8, 2.5, 1.6, "07090d", "", "", "sedan", ""],
	47: [6.6, 11.6, 2.9, "f2b21e", "", "", "apv", ""],
	46: [15.3, 10.2, 3.8, "8b9096", "", "", "apv", ""]}
const ZIRHLI := [1, 2, 12, 15, 16, 17, 19, 23, 33, 34, 37, 38, 40, 41]      # kenarları kırık, kalın levha gövdeler
const MAT := [12, 15, 16, 33, 34, 41]      # mat askeri boya
## Kuşak: polis araçlarında satranç deseni.
static func _kusak(b: Kurucu, L: float, W: float, y: float, h: float, a: Color, c: Color, z0 := 0.0) -> void:
	var n := maxi(4, roundi(L / .52))
	for s in [-1, 1]:
		for sat in 2:
			for i in n:
				var r := a if (i + sat) % 2 == 0 else c
				var z := z0 - L * .47 + i * L * .94 / n
				var z2 := z + L * .94 / n
				var ya := y + sat * h * .5
				var x: float = s * (W * .5 + .014)
				var q := [Vector3(x, ya, z), Vector3(x, ya + h * .5, z), Vector3(x, ya + h * .5, z2), Vector3(x, ya, z2)]
				if s > 0: q.reverse()
				b.yuz(q[0], q[1], q[2], q[3], r)

static var _lamba := []       # kurulan araçtaki lambalar: [yer, renk, sağ sol yeri]
static var _lambalar := {}

## Tepe lambası: koyu kızak, pahlı uç kapakları, yanda dörder LED modül, ortada beyaz arama ışığı ve megafon ızgarası.
static func _tepe(b: Kurucu, y: float, z: float, w: float, r1: Color, r2: Color) -> void:
	var koyu := Color("151c26")
	for s in [-1, 1]: b.kutu(s * w * .4, y - .02, z, .08, .07, .22, koyu)
	b.kutu(0, y + .035, z, w * 1.02, .045, .37, koyu, .95)
	for s in [-1, 1]:
		var r := r1 if s < 0 else r2
		for i in 4:
			var u := .155 + i * .1
			b.k = 2
			b.uv = Vector2(.5 + s * u, 1)
			b.kutu(s * w * u, y + .08, z, w * .09, .105 - (.02 if i == 3 else 0.0), .33 - (.05 if i == 3 else 0.0), r.lightened(.07 * (i % 2)), .86)
			b.uv = Vector2.ZERO
			b.k = 0
			b.kutu(s * w * (u + .05), y + .078, z, .016, .1 - (.02 if i > 1 else 0.0), .31 - (.05 if i > 1 else 0.0), koyu, .9)
		_lamba.append([Vector3(s * w * .3, y + .15, z), r, .5 + s * .3])
	b.kutu(0, y + .08, z, w * .21, .1, .32, Color("232e3c"), .9)
	for i in 4: b.kutu(0, y + .182, z - .09 + i * .06, w * .15, .006, .025, koyu)
	b.k = 2
	b.kutu(0, y + .1, z - .165, w * .17, .055, .02, Color("fff6cf"))
	b.k = 0

## Tek mıknatıslı ya da kafesli lamba.
static func _tek(b: Kurucu, o: Vector3, en: float, boy: float, r: Color, t: float) -> void:
	b.k = 2
	b.uv = Vector2(t, 1)
	b.kutu(o.x, o.y, o.z, en, boy, en, r, .8)
	b.uv = Vector2.ZERO
	b.k = 0
	_lamba.append([o + Vector3(0, boy * .6, 0), r, t])

const PARILTI := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform float boy = 1.0;
""" + CAKAR + """
varying vec3 r;
void vertex(){
 float c = cakar(UV2.x);
 vec3 g = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
 // Yönlü lamba (UV2.y: -1 öne, 1 arkaya) yalnız baktığı yandan parlar; yoksa gövdenin içinden görünür
 if (UV2.y != 0.0) c *= smoothstep(-.05, .35, dot(normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, UV2.y, 0.0)).xyz), normalize(-g)));
 g += normalize(-g) * 2.4;
 g.xy += (UV - .5) * boy * (.55 + .45 * c) * vec2(1.35, 1.0);
 VERTEX = g; r = pow(COLOR.rgb, vec3(1.4)) * c;
}
void fragment(){
 vec2 p = (UV - .5) * 2.0;
 float d = length(p), h = max(0.0, 1.0 - d);
 float cizgi = max(0.0, 1.0 - abs(p.y) * 14.0) * max(0.0, 1.0 - abs(p.x));
 ALBEDO = r * (h * h * .55 + cizgi * cizgi * .5) + vec3(1.0) * dot(r, vec3(.5)) * pow(h, 9.0) * .9;
}"""

## Lambaların önünde kameraya dönük parıltı. Bütün lambalar tek ağdadır.
static func parilti(k: int) -> MeshInstance3D:
	var l: Array = _lambalar.get(k, [])
	if l.is_empty(): return null
	if not _mat.has("parilti"):
		var sh := Shader.new()
		sh.code = PARILTI
		_mat.parilti = ShaderMaterial.new()
		_mat.parilti.shader = sh
		_mat.parilti.render_priority = 5
	var ad := "pr%d" % k
	if not _bellek.has(ad):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x in l: for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			st.set_uv(Vector2(q[0], q[1]))
			st.set_uv2(Vector2(x[2], x[3] if x.size() > 3 else 0.0))
			st.set_color(x[1])
			st.add_vertex(x[0])
		st.set_material(_mat.parilti)
		_bellek[ad] = st.commit()
	var d := MeshInstance3D.new()
	d.mesh = _bellek[ad]
	d.extra_cull_margin = 3.0
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.name = "Parilti"
	return d

static func lamba_rengi(k: int) -> Array:
	var l: Array = _lambalar.get(k, [])
	return [l[0][1], l[-1][1], l[0][0].y] if not l.is_empty() else []

static func arac(k: int) -> ArrayMesh:
	if _bellek.has(k): return _bellek[k]
	if k == 18: return _passat()
	if HAZIR.has(k):
		_bellek[k] = _hazir_ag(HAZIR[k])
		if HAZIR_LAMBA.has(k): _lambalar[k] = HAZIR_LAMBA[k]
		return _bellek[k]
	_lamba = []
	var b := Kurucu.new()
	var koyu := Color("1b2736")
	var gri := Color("8fa3b5")
	if k == 30:
		b.kutu(0, .3, 0, .62, .2, .8, Color("24384f"), .8)
		b.kutu(0, .14, -.3, .24, .2, .24, koyu)
		for s in [-1, 1]:
			for z in [-1, 1]:
				b.kutu(s * .45, .4, z * .45, .5, .06, .08, gri, 1.0, s * z * -.78)
		b.k = 2
		b.uv = Vector2(1, 1)
		b.kutu(0, .5, .2, .16, .08, .16, Color("35f0c8"))
		b.k = 0
	else:
		b.pah = k in ZIRHLI
		b.mat = k in MAT
		Araclar.yap(b, k)
	_bellek[k] = b.bitir(3)
	_lambalar[k] = _lamba
	return _bellek[k]

## Hazır modelin ince sacları iki yüzden de görünür (üçgenleri ikiye katlamadan).
static func _iki_yuzlu(tur: int) -> ShaderMaterial:
	var ad := "iki%d" % tur
	if not _mat.has(ad):
		var m: ShaderMaterial = malzeme(tur).duplicate()
		var sh := Shader.new()
		sh.code = m.shader.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
		m.shader = sh
		_mat[ad] = m
		if tur < 5: _ozel.append(weakref(m))      # gökyüzü rengi bununla da değişsin
	return _mat[ad]

## Modeli hazır gelen askeri araçlar (kaynak/model/askeri_cevir.py).
const HAZIR := {12: "paletli", 13: "ural", 34: "kirpi", 45: "orman", 46: "f16", 47: "kucuk_ucak", 97: "makam"}
# Hazır modellerin yanıp sönen lambaları: [yer, renk, sağ sol yeri]
const HAZIR_LAMBA := {45: [[Vector3(-.85, 2.86, -2.0), Color("ff1020"), .2], [Vector3(.85, 2.86, -2.0), Color("ff1020"), .8]],
	97: [[Vector3(-.3, .63, -2.93), Color("ff1020"), .2, -1.0], [Vector3(.3, .63, -2.93), Color("1a3cff"), .8, -1.0]]}

static func _hazir_ag(ad: String) -> ArrayMesh:
	var m: ArrayMesh = load("res://model/%s.res" % ad)
	for i in m.get_surface_count():
		m.surface_set_material(i, malzeme(["boya", "cam", "isik"].find(m.surface_get_name(i)) + 3))
	return m

## Koruma aracı hazır modeldir (kaynak/model/passat_cevir.py): plakasında KORUMA yazar.
static func _passat() -> ArrayMesh:
	var m: ArrayMesh = load("res://model/passat.res")
	for i in m.get_surface_count():
		m.surface_set_material(i, _iki_yuzlu(["boya", "cam", "isik"].find(m.surface_get_name(i)) + 3))
	var mavi := Color("1a3cff")
	var kirmizi := Color("ff1020")
	m = _ust_lambasiz(m)
	# Tepe lambası: tavan boyunca ince bar; solda mavi, ortada beyaz, sağda kırmızı (önden bakışa göre)
	var b := Kurucu.new()
	var koyu := Color("0c0f14")
	for s in [-1, 1]: b.kutu(s * .42, 1.64, -.13, .06, .1, .12, koyu)
	b.kutu(0, 1.732, -.13, 1.18, .022, .2, koyu)
	b.k = 2
	for x in [[.36, mavi, .2], [.12, mavi, .2], [0.0, Color("f2f6ff"), .5], [-.12, kirmizi, .8], [-.36, kirmizi, .8]]:
		b.uv = Vector2(x[2], 1)
		var en: float = .232 if absf(x[0]) > .2 else .112
		if x[0] == 0.0: en = .12
		b.kutu(x[0] + signf(x[0]) * .008, 1.754, -.13, en, .052, .17, x[1], .92)
		b.uv = Vector2.ZERO
	for s in [-1, 1]:
		b.uv = Vector2(.5 - s * .3, 1)
		b.kutu(s * .54, 1.754, -.13, .11, .052, .17, mavi if s > 0 else kirmizi, .6)
	b.uv = Vector2.ZERO
	b.k = 0
	m = _ek_yuzey(m, b)
	# [yer, renk, sağ sol yeri, baktığı yön]
	_lambalar[18] = [[Vector3(.36, 1.82, -.13), mavi, .2], [Vector3(.275, .31, -2.9), mavi, .2, -1.0], [Vector3(-.275, .31, -2.9), kirmizi, .8, -1.0],
		[Vector3(-.36, 1.82, -.13), kirmizi, .8]]
	_bellek[18] = m
	return m

## Hazır ağdaki küçük tepe ve arka cam çakarları (ışık yüzeyinin 1,2 m üstü) atılmış kopya.
static func _ust_lambasiz(m: ArrayMesh) -> ArrayMesh:
	var k := ArrayMesh.new()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		if m.surface_get_name(i) == "isik":
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var sira = a[Mesh.ARRAY_INDEX]
			if sira == null or sira.is_empty(): sira = PackedInt32Array(range(v.size()))
			var kalan := PackedInt32Array()
			for t in range(0, sira.size(), 3):
				if maxf(v[sira[t]].y, maxf(v[sira[t + 1]].y, v[sira[t + 2]].y)) < 1.2:
					kalan.append_array([sira[t], sira[t + 1], sira[t + 2]])
			a[Mesh.ARRAY_INDEX] = kalan
		k.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		k.surface_set_material(i, m.surface_get_material(i))
	return k

## Hazır ağın kopyasına kurucudaki yüzeyleri ekler (kaynak dosyadaki ağ değişmez).
static func _ek_yuzey(m: ArrayMesh, b: Kurucu) -> ArrayMesh:
	var ek := b.bitir(3)
	for i in ek.get_surface_count():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ek.surface_get_arrays(i))
		m.surface_set_material(m.get_surface_count() - 1, ek.surface_get_material(i))
	return m

## Araç düğümü: gövde ağı, "Govde" altında yazılar ve taret, merdiven, pervane gibi hareketli parçalar.
static func arac_dugum(k: int) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	d.mesh = arac(k)
	var gv := Node3D.new()
	gv.name = "Govde"
	gv.position.y = .4
	d.add_child(gv)
	var ic := Node3D.new()
	ic.name = "Ic"
	ic.position.y = -.4
	gv.add_child(ic)
	var parca := func(ad: String, m: Mesh, p: Vector3) -> MeshInstance3D:
		var n := MeshInstance3D.new()
		n.name = ad
		n.mesh = m
		n.position = p
		if ad == "Kule": deger(n, "taban", p.y)
		ic.add_child(n)
		return n
	match k:
		43:
			Itfaiye.hava(43, parca)
			Itfaiye.hava_yazilari(ic, 43)
		5, 14, 42:
			if k == 42:
				var kv := Kurucu.new()
				kv.kutu(0, -3.6, 0, .05, 3.6, .05, Color("20262d"))          # ana halat
				kv.kutu(0, -3.75, 0, .2, .2, .2, Color("8fa3b5"), .8)        # döner kanca
				var n: Node3D = parca.call("Kova", kv.bitir(), Vector3(0, .3, 0))
				var t := MeshInstance3D.new()
				t.name = "Torba"
				t.mesh = kova()
				t.position.y = -3.7
				n.add_child(t)
			if k == 42:
				Itfaiye.hava(42, parca)
				Itfaiye.hava_yazilari(ic, 42)
			else:
				Itfaiye.kopter(k, parca)
		30:
			for x in [-1, 1]: for z in [-1, 1]:
				parca.call("Pervane%d%d" % [x + 1, z + 1], pervane(true), Vector3(x * .66, .47, z * .66))
		1: parca.call("Kule", kule(1), Vector3(0, 3.36, -1.55))
		17, 19, 20, 23, 37, 38, 39, 2, 12, 15, 16, 33, 34, 41:
			var ku = parca.call("Kule", kule(k), Araclar.taret_yeri(k))
			if k == 37:
				var pv := MeshInstance3D.new()
				pv.name = "Fan"
				pv.mesh = kule(42)
				pv.position = Vector3(0, .84, -.45)
				ku.add_child(pv)
		40:
			for s in [-1, 1]: parca.call("Kanat%d" % s, kule(140 if s > 0 else 141), Vector3(s * 1.27, .12, -3.98 if s > 0 else -4.14)).rotation.y = s * PI
		25, 91: parca.call("Kule", kule(25), Vector3(0, 3.03, -.95))
		45: parca.call("Kule", kule(25), Vector3(0, 2.55, 1.0))
		47:
			parca.call("PalOn", load("res://model/kucuk_ucak_kule.res"), Vector3(.025, 1.796, -3.052)).material_override = malzeme(0)
			var disk_: Node3D = parca.call("DiskPalOn", disk(), Vector3(.025, 1.796, -3.1))
			disk_.rotation.x = PI / 2
			disk_.scale = Vector3.ONE * .3
		26:
			var m = parca.call("Merdiven", merdiven(0), Vector3(0, 2.62, 2.6))
			var u := MeshInstance3D.new()
			u.name = "Uzanti"
			u.mesh = merdiven(1)
			m.add_child(u)
	if k == 45: _orman_yazilari(ic)
	elif k in Itfaiye.KARA: Itfaiye.yazilar(ic, k)
	if k == 47:
		for s in [-1.0, 1.0]: _yazi_koy(ic, "YK-47", Vector3(s * .47, 1.95, 1.1), s * PI / 2, .0042, Color("14181d"))
	if k in Itfaiye.KARA or k in [42, 43, 47] or not ARAC.has(k) or ARAC[k][7] == "": return d
	var a: Array = ARAC[k]
	if a[6] in ["kamyon", "apv", "zirh", "kama"] or k == 9:
		Zirh.yazilar(ic, k, a)
		return d
	var acik := Color(a[3]).get_luminance() > .55 and not k in MAT
	var r := Color("123a86") if acik and not k in [21, 27, 90] else (Color("c81f33") if acik else Color.WHITE)
	var t: String = a[6]
	# yan yazı: yükseklik, boyuna konum, ölçek
	var y: Array = {"sedan": [.79, .12, .0046], "suv": [1.0, .1, .0048], "pikap": [1.0, -.05, .0044], "minibus": [1.42, .62, .0062], "zirh": [1.36, .12, .0058], "kama": [1.02, .0, .006], "otobus": [1.08, .1, .0062], "kamyon": [1.52, 1.1, .0072],
		"kamyonet": [1.33, .49, .0034], "branda": [1.41, 1.1, .0055], "itfaiye": [2.42, 1.1, .0068], "merdiven": [1.62, 1.2, .0001], "komuta": [1.36, .4, .0075], "cekici": [1.355, -2.42, .0032], "tanker": [1.1, -.35, .0056], "duvar": [1.35, -2.5, .0034]}[t]
	if t == "minibus" and k in [6, 10]: y = [1.02, .5, .0042]
	if k == 26: y = [1.36, -3.3, .0032]
	if k == 39: y = [1.02, .5, .005]
	if k == 35: y = [1.1, .5, .0046]
	if k == 28: y = [1.12, .55, .0042]
	if k == 16: y = [1.98, 1.5, .0036]   # yan kafesin üstünde kalsın
	if k == 12: y = [1.3, .12, .0044]
	for s in [-1, 1]:
		var l := _yazi(a[7], r, y[2])
		l.position = Vector3(s * (a[1] * .5 + (.085 if t == "zirh" else .045)), y[0], y[1])
		l.rotation.y = s * PI / 2
		if t in ["sedan", "suv", "minibus", "pikap", "otobus"]:
			# şerit üstünde okunsun diye gövde renginde kontur
			l.outline_size = 20
			l.outline_modulate = Color(a[3])
		ic.add_child(l)
		if k == 9:
			# kısa adın altında tam ad
			var l2 := _yazi(Uniforma.TAM.special, r, .0017)
			l2.position = l.position + Vector3(s * .004, -.24, 0)
			l2.rotation = l.rotation
			ic.add_child(l2)
	if k in [0, 2, 8, 9, 15, 32, 33, 34]:
		# havadan tanıma numarası
		var l := _yazi("47-%02d" % (k + 10), r, .0062)
		l.position = Vector3(0, a[2] + (.012 if t != "zirh" else .02), a[0] * {"sedan": .125, "suv": .12, "zirh": .36}[t])
		l.rotation = Vector3(-PI / 2, 0, 0)
		if k != 9 and k != 32 and k != 34 and k != 15: ic.add_child(l)
		else: l.free()
	if t in ["otobus", "minibus", "komuta", "kamyon"] and not k in [20, 21, 27, 90, 35, 39]:
		var l := _yazi(a[7], r, .0042 if k == 28 else (.0058 if a[7].length() > 7 else .008))
		l.position = Vector3(0, a[2] + .035, a[0] * {"minibus": .36, "otobus": .42, "komuta": -.02, "kamyon": .44}[t])
		l.rotation = Vector3(-PI / 2, 0, 0)
		ic.add_child(l)
	return d

static func _yazi_koy(ic: Node3D, metin: String, p: Vector3, yan: float, olcek: float, renk := Color.WHITE) -> void:
	var l := _yazi(metin, renk, olcek)
	l.position = p
	l.rotation.y = yan
	ic.add_child(l)

## Orman arazözünün yazıları kurgusaldır: kurum amblemi ve marka adı yoktur.
static func _orman_yazilari(ic: Node3D) -> void:
	for s in [-1.0, 1.0]:
		_yazi_koy(ic, "ORMAN YANGIN", Vector3(s * 1.06, 2.26, 1.4), s * PI / 2, .0048)
		_yazi_koy(ic, "ACİL 112", Vector3(s * .99, 1.47, 1.3), s * PI / 2, .0034)
	_yazi_koy(ic, "ANKA", Vector3(0, 1.46, -3.16), PI, .0032)

## Su topu. Namlu -z yönüne bakar; ucu (0, .32, -1.55) noktasındadır.
static func kule(k: int) -> ArrayMesh:
	var ad := "kule%d" % k
	if not _bellek.has(ad) and HAZIR.has(k): _bellek[ad] = _hazir_ag(HAZIR[k] + "_kule")
	if not _bellek.has(ad):
		var b := Kurucu.new()
		if k != 1 and k != 25:
			b.mat = k in MAT
			b.pah = k in Araclar.SILAHLI
			Araclar.taret(b, k)
			_bellek[ad] = b.bitir(3 if k in Araclar.SILAHLI else 0)
			return _bellek[ad]
		if k == 1:
			Zirhli.su_kule(b)
			_bellek[ad] = b.bitir(3)
			return _bellek[ad]
		var o := 1.0 if k == 1 else .8
		b.kutu(0, -.12, 0, .74 * o, .16, .74 * o, Color("1b2736"), .9)
		b.kutu(0, .02, .05, .5 * o, .42, .62 * o, Color("28476b") if k == 1 else Color("a31a22"), .8)
		for s in [-1, 1]: b.kutu(s * .28 * o, .08, 0, .08, .4, .3, Color("8fa3b5"))
		if k == 1:
			# iki su topu yan yana, ortada kamera
			for s in [-1, 1]:
				Araclar.silindir(b, s * .22, .32, -1.28, -.2, .085, Color("8fa3b5"), 10)
				Araclar.silindir(b, s * .22, .32, -1.56, -1.26, .13, Color("1b2736"), 10)
				Araclar.silindir(b, s * .22, .32, -.62, -.5, .12, Color("51606f"), 10)
			b.kutu(0, .26, -.7, .5, .1, .16, Color("51606f"))
		else:
			b.kutu(0, .24, -.75, .17, .17, 1.1, Color("8fa3b5"))
			b.kutu(0, .2, -1.4, .25, .25, .3, Color("1b2736"))
		if k == 1:
			b.kutu(0, .46, -.2, .2, .18, .26, Color("0c1420"))
			b.k = 1
			b.kutu(0, .49, -.34, .13, .11, .03, Color("3f8ebc"))
			b.k = 0
		_bellek[ad] = b.bitir()
	return _bellek[ad]

## Merdiven bölümleri, tabla ekseninden -z yönüne uzanır. 0 ana gövde, 1 içinden çıkan uç ve sepet.
static func merdiven(i: int) -> ArrayMesh:
	var ad := "mrd%d" % i
	if not _bellek.has(ad):
		var b := Kurucu.new()
		Itfaiye.merdiven(b, i)
		_bellek[ad] = b.bitir()
	return _bellek[ad]

## Yere düşen far ve çakar ışığı.
static func isik_havuzu(L: float) -> MeshInstance3D:
	if not _mat.has("havuz"):
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float tepe = 0.0;
uniform float far = 0.0;
uniform float guc = .2;
uniform float boy = 5.0;
uniform float yuk = 2.2;
uniform float islak = 0.0;
uniform vec3 r1 = vec3(1.0, .08, .1);
uniform vec3 r2 = vec3(.1, .3, 1.0);
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
varying vec2 y;
varying vec3 wp;
varying vec3 l1;
varying vec3 l2;
""" + CAKAR + """
void vertex(){
 y = VERTEX.xz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 l1 = (MODEL_MATRIX * vec4(-.5, yuk, 0.0, 1.0)).xyz; l2 = (MODEL_MATRIX * vec4(.5, yuk, 0.0, 1.0)).xyz;
}
// Çatıdan yana açılan yelpaze: aracın dibi gölgede, ışık bir iki metre öteden başlar
float yelpaze(vec2 p){
 float d = length(p), u = max(0.0, 1.0 - d / 11.0);
 return u * u * smoothstep(.6, 3.2, d) * (.35 + .65 * smoothstep(-.2, .8, p.x / max(d, .01)));
}
void fragment(){
 float v1 = vuran(0.0), v2 = vuran(1.0);
 vec3 c = (r1 * yelpaze(vec2(-y.x, y.y)) * v1 + r2 * yelpaze(y) * v2) * tepe * guc;
 if (islak > 0.0) {
  // Lambaların ıslak zemindeki aynası
  vec3 r = reflect(normalize(wp - CAMERA_POSITION_WORLD), vec3(0.0, 1.0, 0.0));
  vec2 h = wp.xz + r.xz / max(r.y, .05) * yuk + (texture(doku, wp.xz * .21).rg - .5) * .9;
  float s = .45 + .55 * smoothstep(.06, .24, texture(doku, wp.xz * .017 + .31).g - .5);
  c += (r1 * exp(-length((h - l1.xz) * vec2(1.3, .5)) * 1.5) * v1 + r2 * exp(-length((h - l2.xz) * vec2(1.3, .5)) * 1.5) * v2) * s * tepe * islak;
 }
 float ileri = -y.y - boy * .5;
 float en = .55 + ileri * .2;
 float h = smoothstep(0.0, .6, ileri) * exp(-ileri * .22) * (exp(-pow((y.x - .6) / en, 2.0)) + exp(-pow((y.x + .6) / en, 2.0)));
 float ken = smoothstep(11.0, 9.0, abs(y.x)) * smoothstep(15.0, 12.0, abs(y.y));
 ALBEDO = c * ken + vec3(1.0, .93, .74) * h * far * ken;
}"""
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("doku", Doga.doku())
		_mat.havuz = m
	var d := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(22, 30)
	p.material = _mat.havuz
	d.mesh = p
	d.position.y = .075
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deger(d, "boy", L)
	d.name = "Havuz"
	return d

static func _yazi(t: String, r: Color, b: float) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Arayuz.baslik_font
	l.font_size = 72
	l.pixel_size = b
	l.modulate = r
	l.outline_size = 0
	l.shaded = false
	return l

static func pervane(kucuk := false) -> ArrayMesh:
	var ad := "p%d" % int(kucuk)
	if not _bellek.has(ad):
		var b := Kurucu.new()
		if kucuk:
			b.kutu(0, 0, 0, 1.0, .03, .1, Color("24364a"))
			b.kutu(0, 0, 0, .1, .03, 1.0, Color("24364a"))
		else:
			for i in 4: b.kutu(cos(i * PI / 2) * 2.1, 0, sin(i * PI / 2) * 2.1, 3.7, .05, .26, Color("24364a"), 1.0, i * PI / 2)
			b.kutu(0, -.1, 0, .5, .24, .5, Color("8fa3b5"), .8)
		_bellek[ad] = b.bitir()
	return _bellek[ad]

## Yangın kovası: askı ipleri, üstte açık ağız, aşağı daralan kaburgalı turuncu torba, altta boşaltma vanası.
## Başlangıç noktası askı kancasıdır.
static func kova() -> ArrayMesh:
	if _bellek.has("kova"): return _bellek.kova
	var b := Kurucu.new()
	var n := 12
	var halka := func(i: int, r: float, y: float) -> Vector3: return Vector3(cos(TAU * i / n) * r, y, sin(TAU * i / n) * r)
	for i in n:
		var renk := Color("e8541c") if i % 2 else Color("ff7426")
		for q in [[1.15, -1.5, 1.05, -2.3], [1.05, -2.3, .55, -3.0]]:
			var v := [halka.call(i, q[2], q[3]), halka.call(i + 1, q[2], q[3]), halka.call(i + 1, q[0], q[1]), halka.call(i, q[0], q[1])]
			b.yuz(v[0], v[1], v[2], v[3], renk)
			b.yuz(v[1], v[0], v[3], v[2], renk.darkened(.35))
		var a: Vector3 = halka.call(i, 1.2, -1.5)
		var c: Vector3 = halka.call(i + 1, 1.2, -1.5)
		b.yuz(a, c, c + Vector3(0, .13, 0), a + Vector3(0, .13, 0), Color("ffc23c"))
		b.yuz(c, a, a + Vector3(0, .13, 0), c + Vector3(0, .13, 0), Color("ffc23c"))
		b.ucgen(halka.call(i, 1.05, -1.55), halka.call(i + 1, 1.05, -1.55), Vector3(0, -1.55, 0), Color("3f86b8"))
		b.ucgen(halka.call(i + 1, .55, -3.0), halka.call(i, .55, -3.0), Vector3(0, -3.05, 0), Color("20262d"))
		if i % 2 == 0:
			var u: Vector3 = halka.call(i, 1.15, -1.45)
			var w := Vector3(-sin(TAU * i / n), 0, cos(TAU * i / n)) * .028
			for f in [1, -1]:
				b.yuz(u - w * f, u + w * f, w * f, -w * f, Color("20262d"))
	b.kutu(0, -3.3, 0, .34, .3, .34, Color("20262d"), 1.2)
	_bellek.kova = b.bitir()
	return _bellek.kova

## Dönen ana rotorun hareket bulanıklığı.
static func disk() -> PlaneMesh:
	if not _bellek.has("disk"):
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment(){ vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x);
 float k = .5 + .5 * sin(a * 4.0 - TIME * 31.0);
 ALBEDO = vec3(.1, .15, .22); ALPHA = step(r, .98) * smoothstep(.05, .3, r) * (.1 + .16 * k * k); }"""
		var m := ShaderMaterial.new()
		m.shader = sh
		var p := PlaneMesh.new()
		p.size = Vector2(8, 8)
		p.material = m
		_bellek.disk = p
	return _bellek.disk

# --- Animasyonlu figür -------------------------------------------------------
# Tek ağ, kemik yerine köşe kimlikleri: UV.x = parça, UV.y = boya türü, UV2.x = takılı eşya grubu.
# Hareketi gölgelendirici hesaplar; bu yüzden yüzlerce kişi tek çizimle canlanır.
enum { DUR, YURU, KALKAN, COP, NISAN, TESLIM, SAKIN, TEDAVI, FIRLAT, KAVGA, YATIS, KELEPCE, HORTUM, ANONS, YUMRUK, COMEL, TRAFIK, TASI, KELEPCE_YURU, SARSIL, GOZ, SU, SPREY, SURUS, KOSU, ATES, DIZ_NISAN, BOMBA, KUSAN, DIZ_ATES, NISAN_YURU, SOK, GARD, HAMLE, BLOK, DUS, ZORLA, TAHRIK, KALKAN_VUR, SELAM, HAVA, YOKUS, INIS_YURU, KAYA_YURU, GOZLE, ISARET, TELSIZ, SOLUK, ASKI, CANTA, SASIR, IRKIL, ATLA, ENGEL, TIRMAN, EGIL_YURU, ZAFER, TOPALLA, TETIKTE, KOSAR, DAG_YURU, OTUR }
# OTUR'a kadar 64'ten az poz vardır: üst bitler başın dönüşünü taşır (bkz. gölgelendiricideki bk).
const DEGDI := .42          # vuruş pozlarında temas anı (ilerlemenin kesri)
const CEK := NISAN          # telefonla çeker: boş elle nişan duruşu
const KORKULUK := SAKIN     # korkuluğa yaslanır
const ESYA := {"": 0, "cop": 1, "tufek": 2, "kalkan": 3, "megafon": 4, "hortum": 5, "canta": 6, "tas": 7, "isaret": 8, "sprey": 9, "plastik": 10, "gazatar": 11, "tabanca": 12, "pankart": 13, "sopa": 14, "mesale": 15}
const BAS := {"kep": 1, "kask": 2, "bere": 3, "itfaiye": 4, "kisa": 5, "uzun": 6, "bere2": 7, "baret": 8, "sef": 9,
	"bandana": 10, "karmaske": 11, "kapuson": 12, "gozluk": 13, "baretli": 14, "bandana2": 15}
const BOYA := ["1557c9", "24384f", "2b3a4c", "d8342f", "e3ee35", "12b89d", "2f7fe0", "66793a", "159c86", "f0982a", "f4f7fb", "c9d92a", "37c79f", "ff7a2b", "3d6fa8", "16305c",
	"e23a38", "f08a24", "c22e50", "4f7fae", "f2b632", "7a5bc0", "3f9b6c", "d9dee6", "8a4b3a", "2d3446", "5b2333", "e06a9a", "b8c94a", "6b7f93", "9a2f3a", "f6c531"]
const PANTOLON := ["16294a", "23324a", "3b4a63", "5a4a3c", "2b2f38", "c2a878", "55702f", "2a2a2e"]
const TEN := ["ffd3a0", "e8b07c", "c68a58", "8d5a3a"]

## INSTANCE_CUSTOM: x eylem, y faz, z eşya + başlık, w renkler. COLOR.a: önceki eylem + geçiş oranı.
## Çoklu ağ verisi yarım duyarlıklı saklanır; faz bu yüzden 0-62.8 arasında tutulur, sıklıklar .1'in katıdır.
## Uzun silahlar ayrı parçadır (10): silah gövdeye göre konumlanır, iki el kabzaya ve el kundağına uzanır.
const FIGUR := """shader_type spatial;
/*KIP*/
varying float parlak;
varying float isi;
uniform vec3 boya[32];
uniform vec3 pant[8];
uniform vec3 ten[4];
varying vec3 renk;
vec3 dx(vec3 p, vec3 o, float a){ p -= o; float c = cos(a), s = sin(a); return vec3(p.x, c*p.y - s*p.z, s*p.y + c*p.z) + o; }
vec3 dz(vec3 p, vec3 o, float a){ p -= o; float c = cos(a), s = sin(a); return vec3(c*p.x - s*p.y, s*p.x + c*p.y, p.z) + o; }
vec3 dy(vec3 p, vec3 o, float a){ p -= o; float c = cos(a), s = sin(a); return vec3(c*p.x + s*p.z, p.y, -s*p.x + c*p.z) + o; }
float gec(float a, float b, float x){ return smoothstep(a, b, x); }
// Hızlanarak varan savuruş: temas anında en hızlı.
float sav(float a, float b, float x){ float t = clamp((x - a) / (b - a), 0.0, 1.0); return t*t*t; }
// Ters kinematik: omuz S, dirsek D, el H düz dururken; el T noktasına gider, dirsek kutup yönüne kırılır.
mat3 dondur(vec3 a, vec3 b){ vec3 v = cross(a, b); float c = dot(a, b), h = 1.0 / max(.02, 1.0 + c);
 return mat3(vec3(c + h*v.x*v.x, h*v.x*v.y + v.z, h*v.x*v.z - v.y), vec3(h*v.x*v.y - v.z, c + h*v.y*v.y, h*v.y*v.z + v.x), vec3(h*v.x*v.z + v.y, h*v.y*v.z - v.x, c + h*v.z*v.z)); }
void kol(vec3 S, vec3 D, vec3 H, vec3 T, vec3 kutup, bool on, inout vec3 p, inout vec3 n){
 float a = length(D - S), c = length(H - D), l = clamp(length(T - S), .1, a + c - .003);
 vec3 y = normalize(T - S); float x = (l*l + a*a - c*c) / (2.0*l);
 vec3 dk = S + y*x + normalize(kutup - y*dot(kutup, y)) * sqrt(max(0.0, a*a - x*x));
 if (on) { mat3 R = dondur(normalize(H - D), normalize(S + y*l - dk)); p = dk + R*(p - D); n = R*n; }
 else { mat3 R = dondur(normalize(D - S), normalize(dk - S)); p = S + R*(p - S); n = R*n; }
}
// G kabza yeri, A eğim-dönüş-yatış-ön el uzaklığı, dönen değer ellerin silahta olma oranı. ey 0 taşıma, 1 yürüyüş, 24 koşu, 4 nişan, 25 ateş.
float silah(int ey, float f, int esya, float bukme, float govde, out vec3 G, out vec4 A){
 float sn = sin(f); bool tb = esya == 12;
 float on = tb ? .012 : (esya == 11 ? .17 : .19);
 if (ey == 4 || (ey >= 25 && ey <= 30 && ey != 27 && ey != 28)) {
  bool at = ey == 25 || ey == 29;
  float t0 = esya == 11 ? .35 : 0.0;
  float gt = at ? exp(-(f - t0)*(esya == 11 ? 6.0 : 9.0)) * step(t0, f) * (esya == 2 ? .5 : (tb ? .8 : 1.0)) : 0.0;
  float yk = 0.0, dl = 0.0;
  if (at && esya == 10) { on -= .1 * gec(.28, .4, f) * (1.0 - gec(.48, .62, f)); dl = .12 * gec(.24, .36, f) * (1.0 - gec(.55, .75, f)); }
  // Gaz fırlatıcı: namlu yükselir, ateş, sonra gövdeye çekilip kapsül doldurulur.
  if (at && esya == 11) { yk = gec(0.0, .3, f) * (1.0 - gec(.7, .95, f)); dl = gec(.8, 1.0, f) * (1.0 - gec(1.65, 1.9, f)); }
  float so = at ? 0.0 : (ey == 30 ? abs(cos(f))*.018 : sn*.005);
  G = tb ? vec3(.02, 1.24 + so, -.43 + gt*.05) : vec3(.087, 1.215 + so - dl*.13, -.27 + gt*.08 - dl*.03);
  A = vec4(bukme + gt*(tb ? .3 : .16) + yk*.5 - dl*.45, -govde + dl*.35, dl*.55, on);
  return 1.0;
 }
 if (ey == 58) { G = vec3(.09, 1.08, -.3); A = vec4(bukme - .5, .45 - govde, .05, on); return 1.0; }
 if (ey == 0 || ey == 1 || ey == 6 || ey == 41 || ey == 42 || (ey >= 44 && ey <= 47) || ey == 50 || ey == 55 || ey == 56 || ey == 57 || ey == 60) {
  float z = ey == 1 || ey == 41 || ey == 42 || ey == 55 || ey == 57 || ey == 60 ? sn : sn*.25;
  G = tb ? vec3(.05, .96 + z*.012, -.34) : vec3(.17, 1.02 + z*.012, -.29);
  A = tb ? vec4(-.75, .15, 0.0, on) : vec4(-.5 + z*.02, 1.0 + z*.03, .12, on);
  return 1.0;
 }
 // Havaya ateş: tabanca sağ elde, baş üstünde, namlu gökte.
 if (ey == 40) { float gt = exp(-f*9.0); G = vec3(.24, 1.86 - gt*.05, -.1); A = vec4(1.42 + gt*.12, 0.0, 0.0, on); return 1.0; }
 if (ey == 24 || ey == 59) { G = tb ? vec3(.06, .98 + sn*.03, -.33) : vec3(.16 + sn*.02, .95 + sn*.02, -.29); A = vec4(tb ? -.5 : .55, tb ? .2 : 1.0 + sn*.08, 0.0, on); return 1.0; }
 G = tb ? vec3(.3, .7, .0) : vec3(.06, 1.08, .3); A = tb ? vec4(-1.57, 0.0, 0.0, on) : vec4(-.85, 1.57, 0.0, on);
 return 0.0;
}
// Sol elin fişekliğe gidiş gelişi.
float cep(int ey, float f, int esya){ return esya == 11 && (ey == 25 || ey == 29) ? gec(.98, 1.18, f) * (1.0 - gec(1.34, 1.55, f)) : 0.0; }
// k omuz (sol öne, sağ öne, sol yana, sağ yana), d dirsek ve kalça, b diz-eğilme-alçalma, g dönüş-baş-yatış-bilek, y omuz dönüşü ve baş eğimi
void poz(int ey, float f, int esya, float ki, out vec4 k, out vec4 d, out vec4 b, out vec4 g, out vec4 y){
 float sn = sin(f);
 k = vec4(.06, .06, -.12, .12); d = vec4(.25, .25, 0.0, 0.0); b = vec4(0.0); g = vec4(0.0); y = vec4(0.0);
 if (ey == 0) {
  // Duruş: ağırlık bir bacakta, öbür diz gevşek. Eller kişiye göre yelekte, belde ya da yanda durur.
  float ag = sin(f*.4), nf = sin(f*1.2)*.5 + .5;
  k.x = .04 + sn*.03; k.y = .05 - sn*.03; d.x = .3 + ki*.2; d.y = .24 + ki*.25;
  g.y = sin(f*.3)*.5 + sin(f*.7)*.15; g.x = sin(f*.3)*.1; b.z = .01 + ki*.04 + nf*.012; y.z = .05 - ki*.08;
  y.w = ag*.04; b.x = .03 + max(0.0, ag)*.28; b.y = .03 + max(0.0, -ag)*.28; d.z = b.x*.55 + .03; d.w = b.y*.55 - .05;
  if (esya == 0 && ki < .28) { k.x = .42; k.y = .38; d.x = 1.55; d.y = 1.5; y.x = .75; y.y = .7; }
  else if (esya == 0 && ki < .5) { k.y = -.32; d.y = 1.35; k.w = .42; y.y = .5; }
 }
 if (ey == 1 || ey == 17 || ey == 18 || ey == 41 || ey == 42 || ey == 43 || ey == 55 || ey == 57 || ey == 60) {
  // Adım: bacak öne savrulurken diz bükülür, basarken açılır; topuk basınca hafif esner. Ağırlık basan ayağın üstüne geçer.
  float a = .5 + ki*.12, kl = .3 + fract(ki*7.0)*.28, gs = sin(f - .35);
  d.z = .07 + a*sn; d.w = .07 - a*sn;
  b.x = .07 + .95*pow(max(0.0, cos(f + .5)), 1.6) + .17*pow(max(0.0, cos(f - 2.0)), 4.0);
  b.y = .07 + .95*pow(max(0.0, -cos(f + .5)), 1.6) + .17*pow(max(0.0, -cos(f - 2.0)), 4.0);
  k.x = .03 - kl*gs; k.y = .03 + kl*gs; d.x = .22 + .38*max(0.0, -sin(f - .6)); d.y = .22 + .38*max(0.0, sin(f - .6));
  y.w = cos(f)*.028; b.z = .035 + ki*.06 + .012*cos(2.0*f + .8); g.x = sn*(.09 + ki*.07); g.y = -g.x*.95 + sin(f*.1)*.22; y.z = .04;
 }
 if (ey == 24 || ey == 59) {
  float a = .78 + ki*.14, gs = sin(f - .2);
  d.z = .2 + a*sn; d.w = .2 - a*sn;
  b.x = .3 + 1.45*pow(max(0.0, cos(f + .6)), 1.4) + .2*pow(max(0.0, cos(f - 2.1)), 4.0);
  b.y = .3 + 1.45*pow(max(0.0, -cos(f + .6)), 1.4) + .2*pow(max(0.0, -cos(f - 2.1)), 4.0);
  k.x = -.1 - .75*gs; k.y = -.1 + .75*gs; d.x = 1.45 - gs*.3; d.y = 1.45 + gs*.3; y.x = .22; y.y = .22;
  y.w = cos(f)*.016; b.z = .17 + ki*.08; g.x = sn*.2; g.y = -sn*.19; y.z = -.08;
  if (ey == 59) { d.z = .12 + a*.62*sn; d.w = .12 - a*.62*sn; b.x *= .7; b.y *= .7; b.z *= .6; g.x *= .6; g.y *= .6; }
 }
 // Dağ yürüyüşleri: yokuşta öne yüklenir, inişte ağırlığı geride ve alçakta tutar, taşlıkta kollarıyla dengelenir.
 if (ey == 41) { b.z += .34; d.z += .2; d.w += .2; b.x += .25; b.y += .25; y.z -= .14; }
 if (ey == 42) { b.z -= .13; b.x += .34; b.y += .34; d.z += .08; d.w += .08; k.z = -.3; k.w = .3; y.z += .16; }
 if (ey == 43) { d.z = .1 + (d.z - .07)*.7; d.w = .1 + (d.w - .07)*.7; b.x += .2; b.y += .2; float dn = sin(f*.5 + ki*6.0); k.z = -.75 - dn*.3; k.w = .75 - dn*.3; k.x = .3; k.y = .3; d.x = .5; d.y = .5; y.w = dn*.07; b.z = .2; y.z = .3; }
 if (ey == 55) { d.z = .55 + (d.z - .07)*.75; d.w = .55 + (d.w - .07)*.75; b.x += .85; b.y += .85; b.z += .34; y.z = -.2; }
 if (ey == 57) { d.w = .06 + (d.w - .07)*.35; b.y = .12 + b.y*.2; float ak = max(0.0, -cos(f + .5)); y.w = ak*.11; b.z += .2 + ak*.12; y.z = .25; }
 // Dağ timinin kendi hâlleri: çevreyi tarama, el işareti, telsiz, soluklanma, teçhizat düzeltme, çanta.
 if (ey == 44) { g.y = sin(f*.55)*.95; g.x = sin(f*.55 - .5)*.38; b.x = .14; b.y = .12; d.z = .14; d.w = -.12; b.z = .08; }
 if (ey == 45) {
  float yu = gec(0.0, .3, f) * (1.0 - gec(1.0, 1.2, f)), gs = gec(1.0, 1.25, f) * (1.0 - gec(1.7, 2.0, f));
  k.x = .2 + yu*.35 + gs*1.35; k.z = -1.45*yu; d.x = .3 + yu*1.45 - gs*.2; y.x = 0.0; g.x = -.12*gs; b.z = .04; d.z = .16; d.w = -.14; b.x = .14; b.y = .12;
 }
 if (ey == 46) { k.x = 1.05 + sin(f*1.7)*.04; k.z = -.3; d.x = 2.5; y.x = .42; g.y = -.22 + sin(f*.6)*.14; y.z = .14 + sin(f*2.3)*.03; b.z = .09; }
 if (ey == 47) { float nf = sin(f*1.4); b.z = .34 + nf*.09; y.z = .28 - nf*.06; b.x = .34; b.y = .3; d.z = .2; d.w = .14; k.x = .28 + nf*.08; k.y = .28 + nf*.08; k.z = -.14 - nf*.04; k.w = .14 + nf*.04; }
 if (ey == 48) {
  float sc = step(0.0, sin(f*.45)), oy = sin(f*3.0);
  k.x = mix(1.15, 2.35, sc); k.y = k.x + oy*.08; d.x = mix(2.25, 2.2, sc); d.y = d.x - oy*.1; y.x = mix(.5, .35, sc); y.y = y.x; y.z = mix(.3, .12, sc); b.z = .1; y.w = oy*.015*(1.0 - sc);
 }
 if (ey == 49) { b.w = -.42; d.z = 1.45; b.x = 1.6; d.w = -.15; b.y = 1.55; b.z = .46; k.x = .75 + sin(f*3.1)*.18; k.y = .75 - sin(f*2.3)*.18; d.x = 1.05; d.y = 1.05; y.x = .35; y.y = .35; y.z = .45; g.y = sin(f*.4)*.12; }
 if (ey == 50) { float s = gec(0.0, .16, f) * (1.0 - gec(.5, 1.0, f)); b.z = .06 - .28*s; b.x = .12 + .42*s; b.y = .1 + .42*s; d.z = .1 + .32*s; d.w = -.08 - .3*s; y.z = -.28*s; k.x = .3 + .6*s; k.y = .3 + .6*s; d.x = .6 + .8*s; d.y = .6 + .8*s; }
 if (ey == 51) {
  float s = gec(0.0, .14, f) * (1.0 - gec(.62, 1.0, f));
  b.z = .72*s; b.x = .12 + 1.2*s; b.y = .1 + 1.15*s; d.z = .1 + .75*s; d.w = -.05 + .35*s; k.x = .2 + 2.0*s; k.y = .2 + 1.7*s; k.z = -.12 - .25*s; k.w = .12 + .25*s; d.x = .3 + 1.9*s; d.y = .3 + 1.9*s; y.z = .45*s; g.x = .2*s;
 }
 if (ey == 52) { float s = 1.0 - gec(.2, 1.0, f); b.x = .12 + 1.3*s; b.y = .12 + 1.2*s; d.z = .08 + .78*s; d.w = -.05 + .55*s; b.z = .08 + .42*s; k.x = .3 + .5*s; k.y = .3 + .4*s; k.z = -.12 - .65*s; k.w = .12 + .65*s; y.z = .2*s; }
 if (ey == 53) {
  float a = sin(clamp(f*1.6, 0.0, 1.0)*3.1416), c = sin(clamp(f*1.6 - .6, 0.0, 1.0)*3.1416);
  d.z = .1 + 1.25*a; b.x = .15 + 1.35*a; d.w = -.1 + 1.0*c; b.y = .15 + 1.6*c; b.z = .2; k.x = .5; k.y = .5; k.z = -.7; k.w = .7; y.z = .3;
 }
 if (ey == 54) { float a = sin(f*1.2); b.z = .66; y.z = -.35; k.x = 1.35 + a*.55; d.x = .55 - a*.25; k.y = 1.1 - a*.55; d.y = .6 + a*.25; k.z = -.22; k.w = .22; d.z = .85 + a*.5; b.x = 1.25 + a*.4; d.w = .2 - a*.4; b.y = .7 - a*.35; }
 if (ey == 56) { float c = max(0.0, sin(f*1.6)) * step(0.0, sin(f*.4)); k.x = .15 + c*2.5; k.z = -.2; d.x = .25 + c*.9; b.z = .1 - c*.12; y.z = .12 - c*.25; b.x = .14; b.y = .1; d.z = .12; d.w = -.1; }
 if (ey == 58) { float a = sin(f*.5); b.x = .3; b.y = .24; d.z = .3; d.w = -.2; b.z = .16; g.x = -.22 + a*.2; g.y = .2 + a*.32; y.z = .06; }
 if (ey == 17) { k.x = .9; k.y = .9; d.x = .9; d.y = .9; b.z = .16; }
 if (ey == 18) { k.x = -.55; k.y = -.55; d.x = .9; d.y = .9; k.z = .35; k.w = -.35; b.z = .32; y.z = .35; }
 if (ey == 2) { float it = pow(max(0.0, sin(f*.6)), 6.0); k.x = 1.05 + it*.4; d.x = .5 - it*.4; k.z = .25; k.y = .85; d.y = 1.75; d.z = .35 + it*.25; d.w = -.4; b.x = .35; b.y = .3; b.z = .16 + it*.16; b.w = -.07; }
 // Vuruşlar: gard, geri kurma, hızlanan savuruş, temas (.42), devam, garda dönüş. Tam kısım vuruşun türü, kesir ilerleme.
 if (ey == 3 || ey == 33 || ey == 38) {
  float v = fract(f); int tr = int(floor(f + .0005));
  float kur = gec(0.0, .27, v) * (1.0 - gec(.42, .58, v)), vur = sav(.27, .42, v) * (1.0 - gec(.58, .97, v)), dev = gec(.42, .56, v) * (1.0 - gec(.62, .97, v));
  // sağ kol: omuz, dirsek, yana açılma, omuz dönüşü. Gard, kurma, temas, savrulup geçme.
  vec4 gd = vec4(1.05, 1.8, .1, .1), kr = gd, vr = gd, dv = gd;
  // sol kol aynı düzende
  vec4 sg = vec4(1.05, 1.75, -.05, .3), sk = sg, sv = sg;
  float gk = -.35, gv = .4, gd2 = .55, ek = -.1, ev = .28;       // gövde dönüşü ve eğimi
  float on0 = .32, on1 = .68, ar0 = -.3, ar1 = -.56, dz0 = .28, dz1 = .62, da0 = .2, da1 = .16;    // ön ve arka bacak
  float bl = 0.0;
  if (ey == 3) {
   if (tr == 0) { kr = vec4(2.35, 1.5, .5, -.35); vr = vec4(1.28, .16, .1, .15); dv = vec4(.75, .3, -.1, .85); gk = -.65; gv = .25; gd2 = .6; bl = .3; }
   else if (tr == 1) { kr = vec4(1.6, 1.6, .0, 1.15); vr = vec4(1.42, .12, .05, .1); dv = vec4(1.25, .2, .3, -.55); gk = .55; gv = -.1; gd2 = -.45; bl = .2; }
   else if (tr == 2) { kr = vec4(3.0, 1.45, .1, 0.0); vr = vec4(1.72, .1, -.05, .2); dv = vec4(1.0, .2, -.05, .3); gk = -.3; gv = .22; gd2 = .3; ek = -.2; ev = .3; bl = .25; }
   else if (tr == 3) { kr = vec4(.1, 1.75, .12, .1); vr = vec4(1.3, .06, 0.0, .25); dv = vec4(1.25, .2, 0.0, .25); gk = -.6; gv = .5; gd2 = .42; ev = .3; }
   else { kr = vec4(1.75, 1.4, .85, -.5); vr = vec4(.82, .08, .25, .2); dv = vec4(.6, .15, 0.0, .8); gk = -.6; gv = .3; gd2 = .6; ev = .42; dz1 = .95; on1 = .85; bl = .15; }
   sv = vec4(.55, 1.6, -.15, .1);
  }
  if (ey == 33) {
   gd = vec4(1.0, 2.05, .02, .3);
   if (tr == 0) { kr = vec4(.55, 2.2, .3, .05); vr = vec4(1.6, .06, 0.0, .3); dv = vec4(1.52, .3, 0.0, .45); gk = -.5; gv = .62; gd2 = .7; ev = .26; }
   else if (tr == 1) { kr = gd; vr = vec4(.95, 2.1, .02, .35); dv = vr; sk = vec4(1.2, 1.35, -.75, -.35); sv = vec4(1.58, 1.0, -.1, .75); gk = .5; gv = -.55; gd2 = -.75; ev = .2; }
   else if (tr == 2) { kr = vec4(.7, 1.7, .35, 0.0); vr = vec4(.2, .9, .6, -.2); dv = vr; sk = vec4(1.2, 1.7, -.2, .3); sv = vec4(1.0, 1.4, -.55, 0.0); gk = -.15; gv = .3; gd2 = .15; ek = .05; ev = -.3; }
   else if (tr == 3) { kr = vec4(.75, 2.1, .1, .1); vr = vec4(1.52, .22, 0.0, .12); dv = vec4(1.5, .08, 0.0, .1); sk = vec4(.75, 2.1, -.1, .1); sv = vec4(1.52, .2, 0.0, .12); gk = 0.0; gv = 0.0; gd2 = 0.0; ek = -.12; ev = .42; on1 = .85; }
   else if (tr == 4) { gd = vec4(1.5, 1.6, .2, 0.0); kr = vec4(3.15, 1.6, .15, 0.0); vr = vec4(1.75, .1, -.05, .2); dv = vec4(.95, .15, -.1, .4); gk = -.4; gv = .3; gd2 = .45; ek = -.28; ev = .34; bl = .25; }
   else { gd = vec4(1.5, 1.6, .2, 0.0); kr = vec4(1.7, 1.2, 1.0, -.7); vr = vec4(1.45, .1, .1, .1); dv = vec4(1.2, .35, -.1, 1.1); gk = -.8; gv = .3; gd2 = .8; ev = .24; bl = .2; }
  }
  if (ey == 38) { gd = vec4(.85, 1.75, .1, .1); kr = vec4(.6, 1.9, .1, 0.0); vr = vec4(.5, 1.9, .15, 0.0); dv = vr; sg = vec4(1.05, .5, .25, 0.0); sk = vec4(.72, 1.35, .2, 0.0); sv = vec4(1.42, .06, .12, 0.0); gk = .25; gv = -.38; gd2 = -.3; ek = 0.0; ev = .4; on1 = .9; ar1 = -.7; }
  vec4 sa = mix(mix(mix(gd, kr, kur), vr, vur), dv, dev), so = mix(mix(sg, sk, kur), sv, vur);
  k.y = sa.x; d.y = max(.03, sa.y); k.w = sa.z; y.y = sa.w; k.x = so.x; d.x = max(.03, so.y); k.z = so.z; y.x = so.w;
  g.x = mix(mix(mix(-.18, gk, kur), gv, vur), gd2, dev); g.y = -g.x*.82; g.w = (kur - vur*.4)*bl;
  b.z = mix(mix(.1, ek, kur), ev, vur) + dev*.05; y.z = .12 - kur*.06 + vur*.1; y.w = (kur*.03 - vur*.02);
  d.z = mix(on0, on1, vur) - kur*.12; d.w = mix(ar0, ar1, vur) + kur*.06; b.x = mix(dz0, dz1, vur) + kur*.14; b.y = mix(da0, da1, vur) + kur*.2;
  // Tekme: diz karna çekilir, taban ileri basar, kalça açılır.
  if (ey == 33 && tr == 2) { d.w = mix(mix(-.3, 1.35, kur), 1.5, vur); b.y = mix(mix(.2, 1.95, kur), .1, vur); d.z = mix(.25, -.12, max(kur, vur)); b.x = mix(.25, .22, vur); }
 }
 // Gard: dizler yaylanır, ağırlık bir ayaktan öbürüne geçer, eller yüzün önünde küçük daireler çizer.
 if (ey == 32) {
  float a = sin(f*.9 + ki*5.0), h = abs(sin(f*.9 + ki*3.0));
  k.x = 1.12 + sn*.07; d.x = 1.8 - a*.12; k.y = .98 + sin(f + 2.1)*.07; d.y = 2.0 + a*.1; y.x = .32; y.y = .32; k.z = -.03;
  g.x = -.3 + a*.12; g.y = -g.x*.85 + sin(f*.37)*.08; b.z = .16 + h*.05; y.z = .16; y.w = a*.035;
  d.z = .34 + a*.07; d.w = -.32 + a*.07; b.x = .34 + h*.2; b.y = .24 + (1.0 - h)*.2;
  if (esya == 1 || esya == 14) { k.y = 1.55 + a*.1; d.y = 1.65 + sn*.1; y.y = -.1; k.w = .22; }
 }
 // Savunma: darbe gelmeden kol ya da kalkan kalkar, temasta geri teper, ayak geri basıp tutar.
 if (ey == 34) {
  float v = fract(f); bool kl = f >= 1.0;
  float hz = gec(.05, .32, v) * (1.0 - gec(.72, 1.0, v)), te = step(.4, v) * exp(-(max(v, .4) - .4)*7.0) * gec(.4, .45, v);
  k.x = mix(1.05, kl ? 1.34 : 1.95, hz) - te*(kl ? .42 : .3); d.x = mix(kl ? .5 : 1.7, kl ? .34 : 1.45, hz) + te*(kl ? .75 : .35); k.z = kl ? .2 : 0.0; y.x = kl ? 0.0 : mix(.3, .75, hz);
  k.y = mix(1.0, kl ? 1.0 : 1.75, hz); d.y = mix(1.9, 1.7, hz); y.y = mix(.3, .6, hz);
  g.x = kl ? -.12 : -.2; g.x += te*.25; g.y = -g.x*.7; b.z = mix(.12, .3, hz) - te*.62; y.z = .22*hz + te*.15;
  d.z = .36 - te*.1; b.x = .4 + te*.25; d.w = -.42 - te*.32; b.y = .26 + te*.1; y.w = te*.03;
 }
 // Yere düşme: sırtüstü devrilir, dizini çeker, dirseğine dayanıp doğrulur.
 if (ey == 35) {
  float v = clamp(f, 0.0, 1.0), du = gec(.03, .2, v), ka = gec(.58, .8, v), dy2 = gec(.78, 1.0, v);
  g.z = du*(1.0 - ka*.62) * (1.0 - dy2) ; float yt = du * (1.0 - dy2);
  k.x = mix(.3, 1.5, (1.0 - du)*gec(0.0, .06, v)) + yt*.25; k.y = mix(.3, 1.6, (1.0 - du)*gec(0.0, .06, v)) + yt*.1; k.z = -.75*yt; k.w = .75*yt; d.x = .5 + ka*.4; d.y = .7 + ka*.5;
  d.z = .25 + yt*.7 + ka*(1.0 - dy2)*.5; b.x = .4 + yt*.9 + ka*(1.0 - dy2)*.6; d.w = .05 + yt*.25 + ka*(1.0 - dy2)*.8; b.y = .3 + yt*.45 + ka*(1.0 - dy2)*1.0;
  b.z = -.2*gec(0.0, .05, v)*(1.0 - du) + ka*(1.0 - dy2)*.75 + dy2*(1.0 - gec(.9, 1.0, v))*.4; y.z = .45*yt; g.y = sin(f*22.0)*.25*yt*(1.0 - ka);
 }
 // Barikata, kalkana ya da kapıya yüklenme: iki el dayalı, bacaklar iter, gövde sarsılır.
 if (ey == 36) {
  float it = pow(max(0.0, sin(f*.55 + ki*4.0)), 3.0), tt = sin(f*2.3)*.03;
  k.x = 1.32 + tt + it*.12; k.y = 1.26 - tt + it*.12; d.x = .7 - it*.55; d.y = .78 - it*.6; k.z = .04; k.w = -.04; y.x = .1; y.y = .1;
  b.z = .34 + it*.2 + tt; g.x = sin(f*.55)*.12; g.y = -g.x*.6 + sin(f*.8)*.12; y.z = .1 - it*.25; y.w = sin(f*.4)*.02;
  d.z = .62 + it*.12; b.x = .85 - it*.2; d.w = -.5 - it*.12; b.y = .3 - it*.14;
 }
 // Kışkırtma: kolları açıp çağırır, parmağıyla gösterip bağırır, yumruğunu sallar, başının üstünde alkış tutar.
 if (ey == 37) {
  float a = sin(f*.62), h = abs(sin(f*.62)), sc = fract(ki*3.7 + floor(f*.045)*.37);
  d.z = .16 + a*.13; d.w = -.14 + a*.13; b.x = .14 + h*.26; b.y = .12 + (1.0 - h)*.24; y.w = a*.04; g.x = a*.16; g.y = -g.x*.7 + sin(f*.23)*.2; b.z = .06 + h*.05; y.z = -.06;
  if (sc < .3) { float c = max(0.0, sin(f*1.25)); k.x = .95 + c*.2; k.y = .95 + c*.2; k.z = -.85; k.w = .85; d.x = .45 + c*1.0; d.y = .45 + c*1.0; b.z = -.05 + c*.1; y.z = -.18; }
  else if (sc < .55) { float c = pow(max(0.0, sin(f*1.1)), 2.0); k.y = 1.45 + c*.12; d.y = .5 - c*.45; k.w = .05; y.y = .1; k.x = .35; d.x = .9; b.z = .16 + c*.12; g.x = .18 + c*.14; g.y = -g.x*.8; }
  else if (sc < .82) { float c = max(0.0, sin(f*1.0)); k.y = 2.35 + c*.45; d.y = 1.25 - c*.85; k.w = .12; k.x = .4 + a*.1; d.x = 1.1; b.z = .02 + c*.06; }
  else { float c = abs(sin(f*.9)); k.x = 2.75; k.y = 2.75; k.z = -.42 + c*.5; k.w = .42 - c*.5; d.x = .35; d.y = .35; y.z = -.2; b.z = 0.0; }
  if (esya == 14) { k.y = 2.3 + sin(f*.9)*.35; d.y = .8; }
 }
 // Nişan: sol ayak önde, gövde yan, baş hedefte. Tabancada gövde hedefe dönük, iki kol ileride.
 if (ey == 4 || ey == 25 || ey == 26 || ey == 29 || ey == 30) {
  bool at = ey == 25 || ey == 29, tb = esya == 12; float t0 = esya == 11 ? .35 : 0.0;
  float gt = at ? exp(-(f - t0)*7.0) * step(t0, f) * (esya == 2 ? .4 : (esya == 11 ? 1.4 : 1.0)) : 0.0;
  float dl = at && esya == 11 ? gec(.8, 1.0, f) * (1.0 - gec(1.65, 1.9, f)) : 0.0;
  d.z = .34; d.w = -.34 - gt*.1; b.x = .32; b.y = .12 + gt*.15; b.z = .13 - gt*.2 + (at ? 0.0 : sn*.006); b.w = -.05;
  g.x = tb ? 0.0 : -.6 - gt*.12; g.y = tb ? 0.0 : .52 + gt*.1 - dl*.1; y.z = (tb ? .06 : .16) + dl*.32;
  // Diz üstü: sol ayak basar, sağ diz yerde. Yürürken namlu hedefte, adımlar kısa.
  if (ey == 26 || ey == 29) { d.z = 1.17; b.x = 1.24; d.w = -.3 - gt*.03; b.y = 1.46; b.w = -.215; b.z = .07 - gt*.13; }
  if (ey == 30) { d.z = .1 + sn*.44; d.w = .02 - sn*.44; b.x = .26 + .7*pow(max(0.0, cos(f + .5)), 1.5); b.y = .26 + .7*pow(max(0.0, -cos(f + .5)), 1.5); y.w = cos(f)*.02; b.z = .17; b.w = -.075 - abs(sn)*.025; g.x *= .8; g.y *= .8; }
 }
 // Ses bombası: iki el göğüste, pim çekilir, kol geriye kurulur, omuz üstünden atılır.
 if (ey == 27) {
  float pm = gec(0.0, .14, f) * (1.0 - gec(.36, .46, f)), ck = gec(.2, .3, f), v = clamp((f - .42) / .5, 0.0, 1.0);
  k.y = v < .45 ? mix(.3, 2.95, gec(0.0, .45, v)) : mix(2.95, .55, gec(.45, .8, v)); d.y = v < .45 ? 1.45 : mix(1.45, .15, gec(.45, .7, v));
  k.x = mix(1.5, .25, gec(.45, .9, v)); d.x = .15; g.x = mix(-.55, .55, gec(.4, .8, v)) * gec(0.0, .2, v); g.y = -g.x*.7;
  b.z = mix(-.2, .38, gec(.35, .8, v)) * gec(0.0, .25, v); d.z = .2 + .5*gec(.3, .65, v); b.x = .3; d.w = -.4; b.y = .2; b.w = -.05;
  k.x = mix(k.x, .72, pm); d.x = mix(d.x, 1.42, pm); y.x = .62*pm - ck*pm*.8; k.y = mix(k.y, .72, pm); d.y = mix(d.y, 1.42, pm); y.y = .62*pm; y.z = .3*pm;
 }
 // Silah değiştirme: sağ el omuz arkasına uzanır, öne alır.
 if (ey == 28) { float u = gec(0.0, .3, f) * (1.0 - gec(.75, 1.0, f)); k.y = mix(.5, 2.75, u); d.y = mix(1.2, 2.35, u); k.w = .1*u; k.x = mix(.5, 1.0, u); d.x = 1.4; y.x = .4*u; g.x = -.38*u; g.y = .5*u; b.z = .1*u; d.z = .16; d.w = -.16; b.x = .14; b.y = .1; b.w = -.03; y.z = .1*u; }
 if (ey == 5) { k.x = 2.75 + sn*.06; k.y = 2.75 - sn*.06; k.z = -.3; k.w = .3; d.x = .35; d.y = .35; }
 if (ey == 6) { k.x = 1.15 + sn*.22; k.y = 1.15 + sin(f + 1.2)*.22; d.x = .45; d.y = .45; k.z = .15; k.w = -.15; d.z = .12; d.w = -.12; g.y = sn*.2; b.z = .06; }
 if (ey == 7) { b.w = -.42; d.z = 1.45; b.x = 1.6; d.w = -.15; b.y = 1.55; b.z = .55 + sn*.05; k.x = 1.0 + sn*.2; k.y = 1.0 + sn*.2; d.x = .15; d.y = .15; k.z = .3; k.w = -.3; y.z = .3; }
 if (ey == 8) { float v = clamp(f, 0.0, 1.0); k.y = v < .5 ? mix(-.4, 2.9, v*2.0) : mix(2.9, .5, (v - .5)*2.0); d.y = v < .5 ? 1.3 : mix(1.3, .2, (v - .5)*2.0); k.x = mix(1.5, .3, v); d.x = .3; d.z = .75*gec(.2, .6, v); b.x = .35; d.w = -.45; b.y = .2; b.z = mix(-.25, .4, v); g.x = mix(-.6, .5, v); b.w = -.05; }
 if (ey == 9 || ey == 14) { float a = sin(f*1.3), c = sin(f*1.3 + 3.14); a = max(0.0, a)*max(0.0, a); c = max(0.0, c)*max(0.0, c); k.x = .9 + a*.75; d.x = 1.75 - a*1.65; k.y = .9 + c*.75; d.y = 1.75 - c*1.65; k.z = .2; k.w = -.2; d.z = .35 + a*.15; d.w = -.3; b.x = .3; b.y = .2; g.x = (c - a)*.4; b.z = .12 + max(a, c)*.12; b.w = -.05 + sin(f*2.6)*.015; g.y = -g.x*.7; y.z = .12; }
 if (ey == 14) { k.x = 2.6 + sn*.35; k.y = .3 + sin(f*.6)*.3; d.x = .3; d.y = .5; k.z = .2; k.w = 0.0; g.x = sin(f*.8)*.15; d.z = sin(f*.8)*.4; d.w = -d.z; b.x = .1; b.y = .1; b.w = abs(sin(f*.8))*.04; b.z = -.06; y.z = -.2; }
 if (ey == 10) { g.z = 1.0; k.x = .2; k.y = .3; k.z = -.55; k.w = .5; d.x = .5; d.y = .3; d.z = .12; d.w = -.04; b.x = .3; y.x = 0.0; g.y = .35; }
 if (ey == 11) { b.w = -.46; d.z = .1; b.x = 1.65; d.w = .1; b.y = 1.65; k.x = -.55; k.y = -.55; d.x = .9; d.y = .9; k.z = .35; k.w = -.35; b.z = .22 + sn*.02; y.z = .4; }
 if (ey == 12) { k.x = 1.0; k.y = .95; d.x = .5; d.y = .85; k.z = .55; d.z = .4; d.w = -.4; b.x = .3; b.z = .16 + sn*.025; b.w = -.05 + sin(f*3.0)*.006; }
 if (ey == 39) { k.y = .04; k.w = .05; d.y = .1; k.x = .02; d.x = .08; k.z = -.07; y.z = -.05; b.z = -.02; }
 if (ey == 13) { k.y = 1.9; d.y = 1.5; k.w = -.25; k.x = .8 + sn*.3; d.x = .8; g.y = sn*.12; }
 if (ey == 15) { b.w = -.5; d.z = 1.7; b.x = 2.1; d.w = 1.5; b.y = 2.0; b.z = .7; k.x = 2.5; k.y = 2.5; d.x = 2.0; d.y = 2.0; k.z = .3; k.w = -.3; }
 if (ey == 16) { k.y = 1.5 + sin(f*.8)*1.1; d.y = .35; k.x = 1.5; k.z = -.9; d.x = .1; g.y = sin(f*.5)*.5; }
 // Darbe: önce hızlı savrulma, sonra sendeleyip toparlanma. 0 soldan, 1 sağdan, 2 bacak çözülür, 3 baş ve göğüs geri.
 if (ey == 19) {
  float v = min(fract(f), 1.0), s = gec(0.0, .1, v) * (1.0 - gec(.34, 1.0, v)), sl = sin(v*15.0)*exp(-v*4.0)*.12; int tr = int(floor(f + .0005));
  float yn = tr == 1 ? -1.0 : 1.0;
  b.z = .15 - s*.34; g.x = yn*(.1 + s*.8) + sl; g.y = yn*s*.35; k.x = 1.15 + s*.6; k.y = 1.05 + s*.7; d.x = 1.9 - s*.4; d.y = 1.9 - s*.4; y.x = .45; y.y = .45;
  d.z = .22 + s*.42; b.x = .22 + s*.6; d.w = -.25 - s*.45; b.y = .2 + s*.3; y.z = .2 + s*.35; y.w = yn*s*.07 + sl*.2;
  if (tr == 2) { b.z = .15 + s*.62; g.x = .15*s; g.y = 0.0; k.x = .9 - s*.2; k.y = .9 - s*.35; d.x = 1.4 - s*.9; d.y = 1.4 - s*1.0; d.z = .2 + s*.85; b.x = .25 + s*1.25; d.w = -.2 - s*.1; b.y = .25 + s*.75; y.z = .25; }
  if (tr == 3) { b.z = .1 - s*.62; g.x = sl; k.x = .8 + s*.55; k.y = .75 + s*.5; k.z = -s*.7; k.w = s*.75; d.x = 1.3 - s*.5; d.y = 1.3 - s*.45; y.x = 0.0; y.y = 0.0; y.z = -s*.5; d.z = .2 + s*.6; b.x = .25 + s*.3; d.w = -.3 - s*.5; b.y = .3 + s*.15; }
  if (esya == 3) { k.x = 1.02 - s*.25; d.x = .55 + s*.4; k.z = .15; y.x = 0.0; }
 }
 // Göz yakan gaz: eller yüzde, iki büklüm, öksürük nöbetleri ve sendeleme.
 if (ey == 20) { float ok = pow(max(0.0, sin(f*.7)), 4.0) * (.6 + .4*sin(f*3.0)); b.z = .42 + ok*.38; k.x = 1.55 + sn*.06; k.y = 1.45 - sn*.06; d.x = 1.75 + sin(f*2.0)*.1; d.y = 1.85 - sin(f*2.0)*.1; y.x = .62; y.y = .62; y.z = .35 + ok*.3; g.y = sin(f*.6)*.25; g.x = sin(f*.5)*.3; d.z = .35 + sin(f*.8)*.3; d.w = -.1 - sin(f*.8)*.3; b.x = .45 + ok*.25; b.y = .35; b.w = -.09 - ok*.05; }
 // Tazyikli su: kollar yüzü örter, gövde geri itilir, ayaklar kayar.
 if (ey == 21) { b.z = -.32 + sn*.1; k.x = 1.75 + sn*.1; k.y = 1.6 - sn*.1; d.x = 1.35; d.y = 1.5; y.x = .75; y.y = .75; d.z = .75 + sn*.12; b.x = .35; d.w = -.05; b.y = .5; b.w = -.1; g.x = .25; y.z = .45; }
 // Sprey: sağ kol gergin, sol el gardda, yarım dönük duruş.
 if (ey == 22) {
  // f saniye: kutu kemerden çekilir, kol uzar, yüz hizasında iki yana süpürür, yerine takılır.
  float uz = gec(.13, .32, f) * (1.0 - gec(1.32, 1.52, f)), sp = sin((f - .3)*7.0) * .24 * uz, ti = sin(f*60.0) * .014 * uz;
  k.y = mix(-.3, 1.52, uz) + ti; d.y = mix(.95, .07, uz); k.w = mix(.12, 0.0, uz); y.y = .1*uz + sp; g.w = 0.0;
  k.x = mix(.7, 1.42, uz); d.x = mix(1.2, .8, uz); k.z = .14; y.x = -.15*uz;
  g.x = mix(-.12, .3, uz) + sp*.35; g.y = -g.x*.8 + sp*.4; y.z = mix(.3, .05, uz);
  d.z = mix(.12, .5, uz); d.w = mix(-.12, -.44, uz); b.x = .2 + .22*uz; b.y = .14; b.z = .05 + .1*uz; b.w = -.03 - .05*uz;
 }
 // Barikat sökme: eğilip kavrar, geriye yaslanarak çeker.
 if (ey == 31) { float v = fract(f), c = gec(.3, .72, v) * (1.0 - gec(.86, 1.0, v)), yn = mod(floor(f), 2.0) < .5 ? 1.0 : -1.0; b.z = .56 - c*.66; k.x = 1.2 - c*.35; k.y = 1.2 - c*.35; d.x = .12 + c*1.0; d.y = .12 + c*1.0; k.z = .12; k.w = -.12; d.z = .62 - c*.1; b.x = .75 - c*.3; d.w = -.32 - c*.12; b.y = .3 + c*.4; b.w = -.14 + c*.03; g.x = yn*c*.28; g.y = -g.x*.6; y.z = .12; }
 // Sol el "geri dur" der, baş kalabalıkta.
 if (ey == 40) { d.z = .22; d.w = -.2; b.x = .12; b.y = .1; k.x = 1.35 + sn*.05; d.x = .28; k.z = -.12; y.z = .04; b.z = -.03; }
 if (ey == 23) { d.z = 1.25; d.w = 1.25; b.x = 1.35; b.y = 1.35; k.x = 1.05; k.y = 1.05; d.x = .35; d.y = .35; b.z = .3; y.z = -.2; k.z = -.1; k.w = .1; }
 // Zırhlının içinde yolcu: eller dizlerin üstünde.
 if (ey == 61) { d.z = 1.3; d.w = 1.22; b.x = 1.35; b.y = 1.3; k.x = .42; k.y = .36; d.x = .95 + sin(f*.6)*.08; d.y = .9; b.z = .12; y.z = -.04 + sin(f*.9)*.03; g.y = sin(f*.37)*.3; k.z = -.08; k.w = .08; }
 if (esya == 3 && (ey == 0 || ey == 1 || ey == 3 || ey == 4 || ey == 6 || ey == 8 || ey == 24 || ey == 25 || ey == 30)) { if (ey == 4 || ey == 25 || ey == 30) { g.x = -.18; g.y = .16; k.y = 1.4; d.y = .1; k.w = -.12; y.y = .1; b.z = .16; } k.x = 1.0 + (ey == 3 ? 0.0 : sn*.04); d.x = .55; k.z = .02; if (ey == 0) { k.y = .3; d.y = .9; } }
 // Pankart ve meşale baş üstünde, sopa omuz hizasında sallanır.
 if ((esya == 13 || esya == 15) && (ey == 0 || ey == 1 || ey == 9 || ey == 14 || ey == 24 || ey == 37)) { k.y = 2.25 + sin(f*.7)*.14; d.y = .55; k.w = -.12; }
 if (esya == 14 && (ey == 0 || ey == 1 || ey == 9 || ey == 14 || ey == 24)) { k.y = 1.5 + sn*.35; d.y = 1.2 - sn*.25; k.w = .1; }
 // Dövüş duruşunda iki ayak da yere basar: dizler, uzun kalan bacağa göre bükülür.
 if (ey == 3 || ey == 19 || ey == 32 || ey == 34 || ey == 36 || ey == 38 || (ey == 33 && int(floor(f + .0005)) != 2)) {
  float lt = min(min(.31*cos(d.z) + .25*cos(d.z - b.x), .56*cos(d.w)*.985), .56*cos(d.z)*.985);
  b.x = max(0.0, d.z + acos(clamp((lt - .31*cos(d.z)) / .25, -1.0, 1.0)));
  b.y = max(0.0, d.w + acos(clamp((lt - .31*cos(d.w)) / .25, -1.0, 1.0)));
 }
 // Ayakta duran pozlarda kalça yüksekliği bacak açılarından bulunur: basan ayak yere oturur, ne havada kalır ne gömülür.
 if (!(ey == 7 || ey == 10 || ey == 11 || ey == 15 || ey == 23 || ey == 26 || ey == 29 || ey == 49 || ey == 61)) {
  float bc = max(.31*cos(d.z) + .25*cos(d.z - b.x), .31*cos(d.w) + .25*cos(d.w - b.y)) - .56;
  b.w = bc * (ey == 1 || ey == 17 || ey == 18 || ey == 30 || (ey >= 41 && ey <= 43) || ey == 55 || ey == 57 || ey == 60 ? .9 : 1.0) + (ey == 24 ? sn*sn*.17 - .015 : (ey == 59 ? sn*sn*.09 - .01 : (ey == 14 ? abs(sin(f*.8))*.05 : 0.0)));
 }
}
void vertex(){
 int kx = int(INSTANCE_CUSTOM.x + .5);
 int ey = kx & 63, bk = kx >> 6;
 float f = INSTANCE_CUSTOM.y;
 int es = int(INSTANCE_CUSTOM.z + .5);
 int w = int(INSTANCE_CUSTOM.w + .5);
 int esya = es & 15, bas = (es >> 4) & 31, ek = es >> 9;
 int parca = int(UV.x + .5), tur = int(UV.y + .5), grup = int(UV2.x + .5);
 vec3 p = VERTEX, n = NORMAL;
 bool gor = grup == 0 || grup == esya || grup == bas + 20 || (grup == 1 && esya == 3);
 if (grup >= 40 && grup < 50) gor = ((bas >> (grup - 40)) & 1) == 1;
 if (grup == 50 || grup == 51) gor = ((ek >> (grup - 50)) & 1) == 1;
 if (grup == 60) gor = esya == 10 || esya == 11;
 bool uzun = esya == 2 || (esya >= 10 && esya <= 12);
 if (!gor) p = vec3(0.0, .8, 0.0);
 vec4 k, d, b, g, y;
 // Kişinin yürüyüş ve duruş farkı: görünüşünden türer, hep aynı kalır.
 float ki = fract(float(w * 7 + bas * 3 + ek) * .618034 + .13);
 poz(ey, f, esya, ki, k, d, b, g, y);
 vec3 G = vec3(0.0); vec4 A = vec4(0.0); float el = 0.0;
 if (uzun) el = silah(ey, f, esya, b.z, g.x, G, A);
 float gc = fract(COLOR.a) / .97;
 if (gc < .99) {
  vec4 k0, d0, b0, g0, y0;
  int ey0 = int(floor(COLOR.a + .001));
  poz(ey0, f, esya, ki, k0, d0, b0, g0, y0);
  gc = gc * gc * (3.0 - 2.0 * gc);
  if (uzun) { vec3 G0; vec4 A0; float el0 = silah(ey0, f, esya, b0.z, g0.x, G0, A0); G = mix(G0, G, gc); A = mix(A0, A, gc); el = mix(el0, el, gc); }
  k = mix(k0, k, gc); d = mix(d0, d, gc); b = mix(b0, b, gc); g = mix(g0, g, gc); y = mix(y0, y, gc);
 }
 if (bk > 0) g.y += float(bk - 8) * .16;
 vec3 O = vec3(0.0);
 vec3 oL = vec3(-.3, 1.14, 0.0), oR = vec3(.3, 1.14, 0.0), dL = vec3(-.33, .87, 0.0), dR = vec3(.33, .87, 0.0);
 vec3 kL = vec3(-.13, .66, 0.0), kR = vec3(.13, .66, 0.0), zL = vec3(-.14, .35, 0.0), zR = vec3(.14, .35, 0.0);
 if (parca == 10) { p = dy(dx(dz(p, O, A.z), O, A.x), O, A.y) + G; n = dy(dx(dz(n, O, A.z), O, A.x), O, A.y); }
 vec3 pi = p, ni = n;
 if (grup == 1 || grup == 14) { p = dx(p, vec3(.335, .6, 0.0), g.w); n = dx(n, O, g.w); }
 if (parca == 6) { p = dx(p, dL, d.x); n = dx(n, O, d.x); }
 if (parca == 7) { p = dx(p, dR, d.y); n = dx(n, O, d.y); }
 if (parca == 3 || parca == 6) { p = dy(dz(dx(p, oL, k.x), oL, k.z), oL, -y.x); n = dy(dz(dx(n, O, k.x), O, k.z), O, -y.x); }
 if (parca == 4 || parca == 7) { p = dy(dz(dx(p, oR, k.y), oR, k.w), oR, y.y); n = dy(dz(dx(n, O, k.y), O, k.w), O, y.y); }
 if (el > .001 && (parca == 3 || parca == 4 || parca == 6 || parca == 7)) {
  bool sol = parca == 3 || parca == 6;
  vec3 h = sol ? vec3(esya == 12 ? -.035 : 0.0, -.035, -A.w) : vec3(0.0, -.05, .01);
  h = dy(dx(dz(h, O, A.z), O, A.x), O, A.y) + G;
  if (sol) h = mix(h, vec3(-.2, .8, -.24), cep(ey, f, esya));
  if (sol) kol(oL, dL, vec3(-.335, .57, 0.0), h, vec3(-.55, -1.0, .1), parca == 6, pi, ni);
  else kol(oR, dR, vec3(.335, .57, 0.0), h, vec3(.75, -1.0, .2), parca == 7, pi, ni);
  if (ey == 40 && sol) el = 0.0;
  // El işareti, telsiz ve sevinçte sol el silahı bırakır.
  float e1 = sol && (ey == 45 || ey == 46 || ey == 56) ? 0.0 : el;
  p = mix(p, pi, e1); n = mix(n, ni, e1);
 }
 // Selam: sağ el şakakta, dirsek yana açık.
 if (ey == 39 && (parca == 4 || parca == 7)) kol(oR, dR, vec3(.335, .57, 0.0), vec3(.25, 1.53, -.21), vec3(1.0, -.25, .1), parca == 7, pi, ni);
 if (ey == 39 && (parca == 4 || parca == 7)) { p = pi; n = ni; }
 // Ayak bileği: basan ayak yere paralel kalır, geride kalan ayak parmak ucuna kalkar.
 if (parca == 8 || parca == 9) {
  float ba = parca == 8 ? b.x - d.z : b.y - d.w, ay = 1.0 - smoothstep(.1, .2, VERTEX.y);
  ba = clamp(ba * .82, -.62, .5) * ay * (1.0 - g.z);
  vec3 bo = vec3(0.0, .1, 0.0);
  p = dx(p, bo, ba); n = dx(n, O, ba);
 }
 if (parca == 8) { p = dx(p, zL, -b.x); n = dx(n, O, -b.x); }
 if (parca == 9) { p = dx(p, zR, -b.y); n = dx(n, O, -b.y); }
 if (parca == 1 || parca == 8) { p = dx(p, kL, d.z); n = dx(n, O, d.z); }
 if (parca == 2 || parca == 9) { p = dx(p, kR, d.w); n = dx(n, O, d.w); }
 if (parca == 5) { p = dy(dx(p, vec3(0.0, 1.27, 0.0), -y.z), O, g.y); n = dy(dx(n, O, -y.z), O, g.y); }
 bool ust = parca == 0 || (parca >= 3 && parca <= 7) || parca == 10;
 if (ust) { p = dy(p, O, g.x); n = dy(n, O, g.x); p = dx(p, vec3(0.0, .66, 0.0), -b.z); n = dx(n, O, -b.z); }
 if (ust) { p = dz(p, vec3(0.0, .66, 0.0), -y.w * 1.3); n = dz(n, O, -y.w * 1.3); }
 p.x += y.w * smoothstep(.05, .66, p.y);
 p.y += b.w;
 if (g.z > .001) { float a = g.z * 1.5708; p = dx(p, O, a); n = dx(n, O, a); p.y += .17 * g.z; p.z -= (ey == 35 ? .12 : .8) * g.z; }
 // Oran: küçük baş, uzun bacak; oyuncak görünümü kırar. Poz bittikten sonra uygulandığı için her hâlde tutar.
 if (parca == 5) p = vec3(0.0, 1.27, p.z * .06) + (p - vec3(0.0, 1.27, p.z * .06)) * .87;
 p.y += clamp(p.y, 0.0, .7) * .13;
 VERTEX = p; NORMAL = normalize(n);
 vec3 r = COLOR.rgb;
 if (tur == 1) r *= boya[w & 31];
 if (tur == 2) r *= pant[(w >> 5) & 7];
 if (tur == 3) r *= ten[(w >> 8) & 3];
 if (tur == 5 && (bas & 8) != 0) r = ten[(w >> 8) & 3];
 if (tur == 4) r *= (w & 3) != 0 ? boya[w & 31] : ten[(w >> 8) & 3];
 if (tur == 7) { int q = (w >> 5) & 3; r *= q == 0 ? vec3(.76, .2, .22) : (q == 1 ? vec3(.17, .19, .23) : (q == 2 ? vec3(.86, .87, .88) : vec3(.33, .42, .3))); }
 parlak = tur == 6 ? 1.0 : 0.0; isi = tur == 9 ? 1.0 : 0.0;
 renk = pow(r * .955 + .045, vec3(1.7));
 renk = mix(renk, vec3(dot(renk, vec3(.3, .55, .15))), .16);
}
void fragment(){
 float ke = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
 ALBEDO = renk; ROUGHNESS = mix(.8, .32, parlak); SPECULAR = mix(.2, .6, parlak);
 // Gölgede kalan yüz gökten ve yerden seken ışıkla okunur kalır.
 vec3 dn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
 EMISSION = renk * (.05 + .38 * mix(vec3(.5, .47, .42), vec3(.75, .88, 1.0), dn.y * .5 + .5)) + vec3(.07, .09, .12) * ke * ke * ke + renk * isi * 2.2;
 /*CAM*/
}"""

class Bebek:
	var st := SurfaceTool.new()
	var st2 := SurfaceTool.new()
	var cam := false          # açıkken parçalar saydam yüzeye gider
	var camli := false
	var suz := []             # sivil ağında tutulacak başlık grubu ve silahlı mı
	var sade := false         # uzak görünüm ve gölge: az kenarlı uzuv, küçük ayrıntı yok
	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	func bitir() -> ArrayMesh:
		# Ortak köşeler birleşir; köşe başına hesap telefonda belirgin azalır.
		st.index()
		var m := st.commit()
		if camli:
			st2.index()
			st2.commit(m)
		return m
	## z boyunca silindir: namlu, tambur, dürbün.
	func namlu(x: float, y: float, z0: float, z1: float, r: float, renk: Color, parca: int, grup := 0, n := 7, tur := 6) -> void:
		if sade: n = 4
		var h := func(z: float, i: int) -> Vector3: return Vector3(x + cos(TAU * i / n) * r, y + sin(TAU * i / n) * r, z)
		for i in n:
			dort(h.call(z1, i), h.call(z1, i + 1), h.call(z0, i + 1), h.call(z0, i), renk, parca, tur, grup)
			dort(h.call(z0, i), h.call(z0, i + 1), Vector3(x, y, z0), Vector3(x, y, z0), renk.darkened(.35), parca, tur, grup)
			dort(h.call(z1, i + 1), h.call(z1, i), Vector3(x, y, z1), Vector3(x, y, z1), renk, parca, tur, grup)
	func _yan(i: int, n: int, r: Vector2, egim: float) -> Vector3:
		var a := TAU * (i + .5) / n
		return Vector3(cos(a) * r.y, egim * (r.x + r.y) * .5, sin(a) * r.x).normalized()
	func dort(a: Vector3, b: Vector3, c: Vector3, d: Vector3, renk: Color, parca: int, tur: int, grup: int, yum := []) -> void:
		if not suz.is_empty() and ((grup >= 20 and grup < 40 and grup != suz[0]) or (grup in [1, 2, 12] and not suz[1])): return
		var n := (c - a).cross(b - a).normalized()
		var st := st2 if cam else self.st
		camli = camli or cam
		var kose := [a, b, c, d]
		# Tek noktada biten kapak dilimi tek üçgendir; sıfır alanlı eşi yazılmaz.
		for i in ([0, 1, 2] if c == d else [0, 1, 2, 0, 2, 3]):
			st.set_uv(Vector2(parca, tur))
			st.set_uv2(Vector2(grup, 0))
			st.set_color(renk)
			st.set_normal(n if yum.is_empty() else yum[i])
			st.add_vertex(kose[i])
	## Alt ve üst kesiti farklı, n kenarlı hacim. Yuvarlak uzuvlar için.
	func boru(c0: Vector3, c1: Vector3, r0: Vector2, r1: Vector2, renk: Color, parca: int, tur := 0, grup := 0, n := 8) -> void:
		if sade: n = 6 if maxf(r0.x, r1.x) > .13 else 5
		var h := func(c: Vector3, r: Vector2, i: int) -> Vector3:
			var a := TAU * (i + .5) / n
			return c + Vector3(cos(a) * r.x, 0, sin(a) * r.y)
		for i in n:
			var a: Vector3 = h.call(c0, r0, i)
			var b: Vector3 = h.call(c0, r0, i + 1)
			var c: Vector3 = h.call(c1, r1, i + 1)
			var d: Vector3 = h.call(c1, r1, i)
			var egim := ((r0.x + r0.y) - (r1.x + r1.y)) * .5 / maxf(.02, c1.distance_to(c0))
			var na := _yan(i, n, r0, egim)
			var nb := _yan(i + 1, n, r0, egim)
			dort(a, b, c, d, renk, parca, tur, grup, [na, nb, nb, na])
			dort(d, c, c1, c1, renk, parca, tur, grup)
			if not sade: dort(b, a, c0, c0, renk, parca, tur, grup)
	func kutu(c: Vector3, b: Vector3, renk: Color, parca: int, tur := 0, grup := 0) -> void:
		if sade and (maxf(b.x, maxf(b.y, b.z)) < .075 or b.x * b.y + b.y * b.z + b.x * b.z < .0045): return
		var h := b * .5
		for e in [[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.BACK, Vector3.RIGHT], [Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.UP, Vector3.BACK], [Vector3.BACK, Vector3.UP, Vector3.RIGHT], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]:
			var m: Vector3 = c + e[0] * h
			var u: Vector3 = e[1] * h
			var v: Vector3 = e[2] * h
			dort(m - u - v, m + u - v, m + u + v, m - u + v, renk, parca, tur, grup)

## Sivil figürü ("" tam, "h:başlık" yalnız o başlık, "h:başlık:s" silahlı) ya da birim üniforması.
static func figur(tip := "", sade := false) -> ArrayMesh:
	var ad := ("s_" if sade else "f_") + tip
	if _bellek.has(ad): return _bellek[ad]
	if tip != "" and not tip.begins_with("h:"):
		var bm := Uniforma.ag(tip, sade)
		for i in bm.get_surface_count(): bm.surface_set_material(i, _figur_mat(i == 1))
		_bellek[ad] = bm
		return bm
	var b := Bebek.new()
	b.sade = sade
	if tip != "":
		var pr := tip.split(":")
		b.suz = [20 + BAS[pr[1]], pr.size() > 2 and pr[2] == "s"]
	var ak := Color.WHITE
	for s in [-1, 1]:
		var L: int = 1 if s < 0 else 2
		var D: int = 8 if s < 0 else 9
		var K: int = 3 if s < 0 else 4
		var E: int = 6 if s < 0 else 7
		b.boru(Vector3(s * .14, .33, 0), Vector3(s * .125, .7, 0), Vector2(.095, .105), Vector2(.125, .14), ak, L, 2)
		b.boru(Vector3(s * .14, .08, 0), Vector3(s * .14, .37, 0), Vector2(.075, .085), Vector2(.095, .105), ak, D, 2)
		b.kutu(Vector3(s * .14, .065, -.05), Vector3(.165, .1, .33), Color("4a505c"), D)
		b.kutu(Vector3(s * .14, .018, -.05), Vector3(.18, .036, .35), Color("e6e9ed"), D)
		b.kutu(Vector3(s * .14, .11, -.1), Vector3(.07, .03, .13), Color("e6e9ed"), D)
		b.boru(Vector3(s * .14, .09, 0), Vector3(s * .14, .13, 0), Vector2(.09, .1), Vector2(.09, .1), Color(.85, .85, .85), D, 2)
		b.kutu(Vector3(s * .11, .56, .125), Vector3(.1, .1, .02), Color(.82, .82, .82), L, 2)
		b.boru(Vector3(s * .33, .85, 0), Vector3(s * .29, 1.16, 0), Vector2(.075, .08), Vector2(.1, .11), ak, K, 1)
		b.boru(Vector3(s * .335, .65, 0), Vector3(s * .33, .89, 0), Vector2(.06, .064), Vector2(.075, .08), ak, E, 4)
		b.boru(Vector3(s * .335, .64, 0), Vector3(s * .335, .67, 0), Vector2(.066, .07), Vector2(.066, .07), Color(.78, .78, .78), E, 4)
		Uniforma.el(b, s, Color.WHITE, 3)
	# gövde, boyun, baş
	b.boru(Vector3(0, .64, 0), Vector3(0, .95, 0), Vector2(.23, .15), Vector2(.26, .165), ak, 0, 1, 0, 10)
	b.boru(Vector3(0, .95, 0), Vector3(0, 1.19, 0), Vector2(.26, .165), Vector2(.29, .15), ak, 0, 1, 0, 10)
	b.boru(Vector3(0, 1.19, 0), Vector3(0, 1.24, 0), Vector2(.29, .15), Vector2(.12, .1), ak, 0, 1, 0, 10)
	b.boru(Vector3(0, .625, 0), Vector3(0, .68, 0), Vector2(.24, .16), Vector2(.243, .163), Color(.72, .72, .72), 0, 1, 0, 10)
	b.kutu(Vector3(0, .95, -.166), Vector3(.022, .46, .012), Color(.6, .6, .6), 0, 1)
	for s in [-1, 1]: b.kutu(Vector3(s * .13, .8, -.162), Vector3(.1, .1, .012), Color(.8, .8, .8), 0, 1)
	Uniforma.bas_yuz(b)
	# başlıklar (grup 20 + kimlik)
	var g := func(k: String) -> int: return 20 + BAS[k]
	var sac := Color("33241d")
	for k in ["kisa", "bandana", "gozluk"]:
		b.boru(Vector3(0, 1.47, .03), Vector3(0, 1.62, .02), Vector2(.175, .17), Vector2(.11, .12), sac, 5, 0, g.call(k), 9)
		b.kutu(Vector3(0, 1.57, -.11), Vector3(.25, .07, .13), sac, 5, 0, g.call(k))
	for k in ["uzun", "bandana2"]:
		b.boru(Vector3(0, 1.3, .08), Vector3(0, 1.5, .05), Vector2(.17, .13), Vector2(.18, .17), Color("4a2f22"), 5, 0, g.call(k), 9)
		b.boru(Vector3(0, 1.5, .02), Vector3(0, 1.63, .02), Vector2(.18, .18), Vector2(.1, .11), Color("4a2f22"), 5, 0, g.call(k), 9)
	b.boru(Vector3(0, 1.47, .01), Vector3(0, 1.64, .02), Vector2(.18, .19), Vector2(.1, .11), Color("3b4656"), 5, 0, g.call("bere2"), 9)
	b.boru(Vector3(0, 1.46, .01), Vector3(0, 1.51, .01), Vector2(.186, .196), Vector2(.186, .196), Color("4d5a6c"), 5, 0, g.call("bere2"), 9)
	# yüz örtüsü: burun üstünden boyna üçgen iner, düğümü ensede
	for k in ["bandana", "bandana2", "kapuson", "baretli", "gozluk"]:
		var q: int = g.call(k)
		b.boru(Vector3(0, 1.24, -.012), Vector3(0, 1.395, -.012), Vector2(.125, .135), Vector2(.177, .19), ak, 5, 7, q, 10)
		b.boru(Vector3(0, 1.17, -.09), Vector3(0, 1.27, -.05), Vector2(.03, .03), Vector2(.12, .11), Color(.88, .88, .88), 5, 7, q, 7)
		if k in ["bandana", "bandana2", "gozluk"]:
			b.kutu(Vector3(0, 1.37, .19), Vector3(.07, .05, .05), Color(.85, .85, .85), 5, 7, q)
			for s in [-1, 1]: b.kutu(Vector3(s * .035, 1.29, .2), Vector3(.035, .12, .02), Color(.85, .85, .85), 5, 7, q)
	# kar maskesi: yalnız gözler açık
	var km: int = g.call("karmaske")
	var kr := Color("20262f")
	b.boru(Vector3(0, 1.2, 0), Vector3(0, 1.395, -.012), Vector2(.115, .12), Vector2(.175, .186), kr, 5, 0, km, 10)
	b.boru(Vector3(0, 1.455, -.008), Vector3(0, 1.54, 0), Vector2(.171, .182), Vector2(.163, .173), kr, 5, 0, km, 10)
	b.boru(Vector3(0, 1.54, 0), Vector3(0, 1.625, .01), Vector2(.163, .173), Vector2(.08, .09), kr, 5, 0, km, 10)
	b.boru(Vector3(0, 1.38, .035), Vector3(0, 1.47, .035), Vector2(.176, .165), Vector2(.174, .163), kr, 5, 0, km, 10)
	b.kutu(Vector3(0, 1.415, -.183), Vector3(.03, .09, .02), kr, 5, 0, km)
	# kapüşon: gömlek renginde, alnı ve yanları örter
	var kp: int = g.call("kapuson")
	b.boru(Vector3(0, 1.22, .04), Vector3(0, 1.42, .035), Vector2(.19, .16), Vector2(.215, .2), Color(.86, .86, .86), 5, 1, kp, 10)
	b.boru(Vector3(0, 1.49, .012), Vector3(0, 1.58, .02), Vector2(.212, .222), Vector2(.18, .19), Color(.9, .9, .9), 5, 1, kp, 10)
	b.boru(Vector3(0, 1.42, .06), Vector3(0, 1.5, .05), Vector2(.215, .185), Vector2(.213, .195), Color(.88, .88, .88), 5, 1, kp, 10)
	b.boru(Vector3(0, 1.58, .02), Vector3(0, 1.67, .06), Vector2(.18, .19), Vector2(.05, .06), Color(.9, .9, .9), 5, 1, kp, 10)
	# kayak gözlüğü
	for k in ["gozluk", "baretli"]:
		b.kutu(Vector3(0, 1.43, -.185), Vector3(.27, .1, .05), Color("1a2029"), 5, 0, g.call(k))
		b.kutu(Vector3(0, 1.432, -.213), Vector3(.23, .068, .01), Color("f0a63a") if k == "gozluk" else Color("6fb4d6"), 5, 6, g.call(k))
		b.boru(Vector3(0, 1.41, .01), Vector3(0, 1.45, .01), Vector2(.183, .187), Vector2(.183, .187), Color("1a2029"), 5, 0, g.call(k), 10)
	var br: int = g.call("baretli")
	b.boru(Vector3(0, 1.5, .01), Vector3(0, 1.6, .01), Vector2(.2, .215), Vector2(.17, .185), Color("f2b632"), 5, 0, br, 10)
	b.boru(Vector3(0, 1.6, .01), Vector3(0, 1.67, .01), Vector2(.17, .185), Vector2(.07, .08), Color("f7c44a"), 5, 0, br, 10)
	b.kutu(Vector3(0, 1.505, -.21), Vector3(.27, .02, .13), Color("d99e22"), 5, 0, br)
	b.kutu(Vector3(0, 1.655, .01), Vector3(.05, .035, .3), Color("d99e22"), 5, 0, br)
	# kapüşonlu üst ve sırt çantası
	b.boru(Vector3(0, 1.12, .13), Vector3(0, 1.27, .1), Vector2(.13, .07), Vector2(.17, .12), Color(.84, .84, .84), 0, 1, 50, 9)
	b.kutu(Vector3(0, .79, -.175), Vector3(.27, .13, .03), Color(.86, .86, .86), 0, 1, 50)
	for s in [-1, 1]: b.kutu(Vector3(s * .045, 1.1, -.168), Vector3(.012, .16, .012), Color("eef1f4"), 0, 0, 50)
	b.kutu(Vector3(0, .98, .24), Vector3(.32, .4, .16), Color("2e3a4c"), 0, 0, 51)
	b.kutu(Vector3(0, .9, .335), Vector3(.24, .18, .05), Color("3c4b61"), 0, 0, 51)
	b.kutu(Vector3(0, 1.19, .24), Vector3(.09, .04, .03), Color("1a2029"), 0, 0, 51)
	for s in [-1, 1]: b.kutu(Vector3(s * .16, 1.02, -.005), Vector3(.05, .4, .35), Color("1f2836"), 0, 0, 51)
	# eldeki eşyalar. Ön kol aşağı bakarken modellenir, kolla birlikte döner.
	b.boru(Vector3(.335, .08, 0), Vector3(.335, .62, 0), Vector2(.026, .026), Vector2(.03, .03), Color("0b0f15"), 7, 0, 1, 6)
	if tip.ends_with(":b"):      # bıçaklı kişi: sopa yerine bıçak
		b.boru(Vector3(.335, .5, 0), Vector3(.335, .63, 0), Vector2(.024, .024), Vector2(.026, .026), Color("16181c"), 7, 0, 14, 6)
		b.kutu(Vector3(.335, .495, 0), Vector3(.03, .02, .09), Color("3a3f48"), 7, 0, 14)
		b.kutu(Vector3(.335, .325, 0), Vector3(.02, .34, .075), Color("eef3f8"), 7, 0, 14)
		b.kutu(Vector3(.335, .135, -.01), Vector3(.016, .06, .045), Color("eef3f8"), 7, 0, 14)
	else: b.boru(Vector3(.335, .02, 0), Vector3(.335, .66, 0), Vector2(.03, .03), Vector2(.024, .024), Color("9a6b3c"), 7, 0, 14, 6)
	Uniforma.silahlar(b, Color("1c222b"), false)
	b.boru(Vector3(.335, .5, 0), Vector3(.335, .59, 0), Vector2(.05, .05), Vector2(.045, .045), Color("7b8794"), 7, 0, 7, 6)
	# pankart: yazısız, kırmızı şeritli karton
	b.boru(Vector3(.335, .0, 0), Vector3(.335, .7, 0), Vector2(.018, .018), Vector2(.018, .018), Color("a97a48"), 7, 0, 13, 5)
	b.kutu(Vector3(.335, -.14, 0), Vector3(.72, .46, .025), Color("f1ede2"), 7, 0, 13)
	for z in [-.016, .016]:
		b.kutu(Vector3(.335, -.07, z), Vector3(.56, .07, .006), Color("c9302c"), 7, 0, 13)
		b.kutu(Vector3(.335, -.19, z), Vector3(.44, .06, .006), Color("2b3240"), 7, 0, 13)
	# el meşalesi
	b.boru(Vector3(.335, .3, 0), Vector3(.335, .62, 0), Vector2(.026, .026), Vector2(.026, .026), Color("c9302c"), 7, 0, 15, 6)
	b.boru(Vector3(.335, .12, 0), Vector3(.335, .3, 0), Vector2(.012, .012), Vector2(.05, .05), Color("ff6a4a"), 7, 9, 15, 6)
	b.boru(Vector3(.335, .2, 0), Vector3(.335, .31, 0), Vector2(.02, .02), Vector2(.03, .03), Color("fff0c0"), 7, 9, 15, 5)
	# takım elbise (konuk): beyaz gömlek, yaka ve kırmızı kravat; ceket gömlek rengiyle boyanır
	if tip.ends_with(":takim"):
		b.kutu(Vector3(0, 1.09, -.163), Vector3(.13, .22, .012), Color("f2f4f7"), 0)
		b.kutu(Vector3(0, 1.075, -.172), Vector3(.038, .2, .012), Color("b3202c"), 0)
		b.kutu(Vector3(0, 1.185, -.16), Vector3(.07, .045, .03), Color("b3202c"), 0)
		for x in [-1.0, 1.0]: b.kutu(Vector3(x * .082, 1.11, -.168), Vector3(.045, .2, .012), Color("141925"), 0)
	var m := b.bitir()
	for i in m.get_surface_count(): m.surface_set_material(i, _figur_mat(i == 1))
	_bellek[ad] = m
	return m

static func _figur_mat(cam := false) -> ShaderMaterial:
	var ad := "figur_cam" if cam else "figur"
	if not _mat.has(ad):
		var sh := Shader.new()
		sh.code = FIGUR if not cam else FIGUR.replace("/*KIP*/", "render_mode cull_disabled, depth_draw_never, shadows_disabled;").replace("/*CAM*/", "ALPHA = clamp(.2 + ke * .55, 0.0, .8); EMISSION += vec3(.16, .22, .28) * ke; ROUGHNESS = .1; SPECULAR = .8;")
		var mt := ShaderMaterial.new()
		mt.shader = sh
		for x in [["boya", BOYA], ["pant", PANTOLON], ["ten", TEN]]:
			var v := PackedVector3Array()
			for c in x[1]: v.append(Vector3(Color(c).r, Color(c).g, Color(c).b))
			mt.set_shader_parameter(x[0], v)
		_mat[ad] = mt
	return _mat[ad]

## ek: 1 kapüşonlu üst, 2 sırt çantası.
static func ozel(eylem: int, faz: float, esya: String, bas: String, gomlek: int, pantolon: int, ten: int, ek := 0) -> Color:
	return Color(eylem, fposmod(faz, TAU * 10), ESYA[esya] + BAS[bas] * 16 + ek * 512, gomlek + pantolon * 32 + ten * 256)

## Üniformalı kişi: görünüş farkı bitleri başlık alanında taşınır.
static func ozel_birim(eylem: int, faz: float, esya: String, fark: Vector2i) -> Color:
	return Color(eylem, fposmod(faz, TAU * 10), ESYA[esya] + fark.x * 16, fark.y * 256)

## Tek figürlük düğüm: portre ve karakol avlusu için.
static func figur_dugum(tip: String, eylem := DUR, no := 0, esya := "*") -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = figur(tip)
	mm.instance_count = 1
	mm.set_instance_color(0, Color(1, 1, 1, eylem + .97))
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	mm.set_instance_custom_data(0, ozel_birim(eylem, no * 1.7, Uniforma.BIRIM[tip][3] if esya == "*" else esya, Uniforma.fark(no)))
	var d := MultiMeshInstance3D.new()
	d.multimesh = mm
	return d

const KOPEK := """shader_type spatial;
// INSTANCE_CUSTOM: x adım fazı, y hız 0-1, z koku alma
void vertex(){
 float f = INSTANCE_CUSTOM.x, h = INSTANCE_CUSTOM.y;
 vec3 p = VERTEX;
 if (UV.x > .5 && UV.x < 4.5) {
  float a = sin(f + (UV.x > 1.5 && UV.x < 3.5 ? 3.14 : 0.0)) * .85 * h;
  float c = cos(a), s = sin(a);
  p -= vec3(0.0, .38, UV2.y); p = vec3(p.x, c*p.y - s*p.z, s*p.y + c*p.z); p += vec3(0.0, .38, UV2.y);
  p.y += max(0.0, cos(f + UV.x * 1.57)) * .05 * h;
 } else if (UV.x > 5.5) p.x += (p.z - .3) * sin(TIME * 9.0) * .7;
 else if (UV.x > 4.5) p.y += sin(f) * .03 * h - INSTANCE_CUSTOM.z * (.22 + .03 * sin(TIME * 12.0));
 if (UV.x < .5 || UV.x > 4.5) p.y += abs(sin(f)) * .07 * h;
 VERTEX = p;
}
void fragment(){ ALBEDO = pow(COLOR.rgb, vec3(1.75)); ROUGHNESS = .8; SPECULAR = .2; }"""

static func kopek() -> ArrayMesh:
	if not _bellek.has("k9"):
		var b := Kurucu.new()
		var g := Color("7a5230")
		var s := Color("2a1d14")
		b.kutu(0, .36, 0, .24, .26, .7, g, .85)
		b.kutu(0, .4, .02, .26, .2, .42, Color("1557c9"), .95)
		b.uv = Vector2(5, 0)
		b.kutu(0, .56, -.4, .2, .22, .24, g, .85)
		b.kutu(0, .56, -.56, .12, .12, .18, s)
		for x in [-1, 1]: b.kutu(x * .07, .77, -.36, .06, .13, .05, s, .4)
		var i := 1
		for z in [-.26, .26]: for x in [-1, 1]:
			b.uv = Vector2(i, 0)
			b.uv2 = Vector2(x * .08, z)
			b.kutu(x * .08, 0, z, .07, .4, .08, s)
			i += 1
		b.uv = Vector2(6, 0)
		b.kutu(0, .5, .42, .06, .06, .3, s)
		_bellek.k9 = b.bitir()
		var sh := Shader.new()
		sh.code = KOPEK
		var m := ShaderMaterial.new()
		m.shader = sh
		_bellek.k9.surface_set_material(0, m)
	return _bellek.k9

static func agac(kar := false) -> ArrayMesh:
	var ad := "a%d" % int(kar)
	if not _bellek.has(ad):
		var b := Kurucu.new()
		b.kutu(0, 0, 0, .3, 1.1, .3, Color("8c5a40"))
		if kar:
			# Katları sarkan dallı çam: her katın uçları aşağı iner, üstünde kar birikir.
			var rs := RandomNumberGenerator.new()
			rs.seed = 7
			for i in 6:
				var y := .75 + i * .52
				var r := 1.32 - i * .2
				var n := 14
				var uc := []
				for j in n:
					var a := TAU * (j + i * .37) / n
					var k := r * (rs.randf_range(.95, 1.08) if j % 2 else rs.randf_range(.62, .74))
					uc.append(Vector3(cos(a) * k, y - (.16 if j % 2 else .02) - r * .12, sin(a) * k))
				var te := Vector3(0, y + .78, 0)
				for j in n:
					var p: Vector3 = uc[j]
					var q: Vector3 = uc[(j + 1) % n]
					var o1 := p.lerp(te, .42) + Vector3(0, .05, 0)
					var o2 := q.lerp(te, .42) + Vector3(0, .05, 0)
					var c := Color("35574a").lightened(rs.randf_range(-.08, .07))
					b.yuz(p, q, o2, o1, c if (j * 5 + i) % 3 else Color("e4edf4"))
					b.yuz(o1, o2, te, te, Color("dfe9f1") if (j + i) % 2 else c.lightened(.05))
					b.yuz(q, p, Vector3(0, y + .1, 0), Vector3(0, y + .1, 0), Color("22372f"))
		else:
			return Doga.agac()
		_bellek[ad] = b.bitir()
	return _bellek[ad]

static func dag() -> ArrayMesh:
	if not _bellek.has("d"):
		var b := Kurucu.new()
		b.koni(0, 0, 0, 1, 1.5, Color("6c86a3"), 6, Color("f7fcff"))
		_bellek.d = b.bitir()
	return _bellek.d

static func konteyner(i: int) -> ArrayMesh:
	var ad := "c%d" % i
	if not _bellek.has(ad):
		var b := Kurucu.new()
		var r: Color = [Color("8f4a42"), Color("48698a"), Color("b08a4a"), Color("4d7a6c")][i % 4]
		b.kutu(0, 0, 0, 5.4, 2.2, 2.4, r)
		for j in 9: b.kutu(-2.4 + j * .6, .1, 0, .12, 2.0, 2.5, r.darkened(.18))
		_bellek[ad] = b.bitir()
	return _bellek[ad]

## Çelik duvar aracının bıraktığı panel, arkadan payandalı.
static func celik_panel() -> ArrayMesh:
	if not _bellek.has("panel"):
		var b := Kurucu.new()
		Araclar._panel(b, 0, 3.6, 0)
		for x in [-1.3, 1.3]:
			b.kutu(x, 0, .55, .12, .1, 1.1, Color("1b2736"))
			b.kutu(x, .1, .3, .09, 1.3, .09, Color("1b2736"))
		_bellek.panel = b.bitir()
	return _bellek.panel

## Polis bariyeri: boru çerçeve, dikey çubuklar, mavi levha, reflektör ve ağır ayaklar.
static func bariyer() -> ArrayMesh:
	if not _bellek.has("w"):
		var b := Kurucu.new()
		var boru := Color("c5d0da")
		for m in [-1.3, 1.3]:
			for y in [.2, .72, 1.16]: b.kutu(m, y, 0, 2.52, .065, .065, boru)
			for s in [-1, 1]:
				b.kutu(m + s * 1.24, .06, 0, .075, 1.2, .075, boru)
				b.kutu(m + s * .95, 0, 0, .14, .07, 1.15, Color("2a3f58"), .9)
				b.kutu(m + s * .95, .07, 0, .1, .16, .1, Color("2a3f58"))
			for i in 11: b.kutu(m - 1.05 + i * .21, .24, 0, .03, .48, .03, boru.darkened(.12))
			b.kutu(m, .76, 0, 2.38, .4, .05, Color("1557c9"))
			for i in 4: b.kutu(m - .9 + i * .6, .86, 0, .3, .2, .07, Color("f4f8fc") if i % 2 else Color("ffb02e"))
			b.kutu(m, 1.225, 0, 2.3, .05, .09, Color("d8342f"))
			for i in 4: b.kutu(m - .86 + i * .57, 1.226, 0, .28, .052, .095, Color("f4f8fc"))
		_bellek.w = b.bitir()
	return _bellek.w

