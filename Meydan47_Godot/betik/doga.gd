class_name Doga
## Doğal çevre: dokulu zemin, organik ağaç, çalı, çim adası, kollu trafik ışığı, trafikte bekleyen araçlar.
## Doku dosyası yoktur; gürültü dokusu ilk kullanımda üretilir ve bütün yüzeyler onu paylaşır.

static var _b := {}
static var sade := false      # "Hızlı" kalitede her yerde hafif bitki

## Zemin türü köşe renginin saydamlığında taşınır.
const ASFALT := .9
const CIM := .8
const BOYA := .7
const TAS := .6        # şaşırtmalı kesme taş
const KILIT := .5      # balıksırtı kilit parke
const PLAK := .4       # büyük kare granit
const PARKE := .3      # arnavut kaldırımı
const TOPRAK := .2
const BETON := .1      # derzli beton pano

static func renk(r: String, tur: float) -> Color:
	var c := Color(r)
	c.a = tur
	return c

## R ince tane, G büyük leke, B çatlak, A orta benek. Kenarları birbirine oturur.
static func doku() -> ImageTexture:
	if not _b.has("doku"):
		var n := 256
		var kanal := []
		for a in [[FastNoiseLite.TYPE_VALUE, .34, 2], [FastNoiseLite.TYPE_SIMPLEX_SMOOTH, .012, 4], [FastNoiseLite.TYPE_CELLULAR, .022, 2], [FastNoiseLite.TYPE_SIMPLEX_SMOOTH, .06, 3]]:
			var f := FastNoiseLite.new()
			f.seed = 47 + kanal.size()
			f.noise_type = a[0]
			f.frequency = a[1]
			f.fractal_octaves = a[2]
			if a[0] == FastNoiseLite.TYPE_CELLULAR:
				f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
				f.fractal_type = FastNoiseLite.FRACTAL_NONE
				f.domain_warp_enabled = true
				f.domain_warp_amplitude = 14
			var g := f.get_seamless_image(n, n)
			g.convert(Image.FORMAT_L8)
			kanal.append(g.get_data())
		var v := PackedByteArray()
		v.resize(n * n * 4)
		for i in n * n: for k in 4: v[i * 4 + k] = kanal[k][i]
		var r := Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, v)
		r.generate_mipmaps()
		_b.doku = ImageTexture.create_from_image(r)
	return _b.doku

const ZEMIN := """shader_type spatial;
render_mode ambient_light_disabled;
uniform vec3 h_tepe = vec3(.3);
uniform vec3 h_ufuk = vec3(.3);
uniform vec3 h_yer = vec3(.2);
vec3 gokten(float y){ return y > 0.0 ? mix(h_ufuk, h_tepe, sqrt(y)) : mix(h_ufuk, h_yer, .6 + .4 * sqrt(-y)); }
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
uniform sampler2D dip : repeat_disable, filter_linear, hint_default_black;
uniform sampler2D dip2 : repeat_disable, filter_linear, hint_default_black;
uniform vec4 alan = vec4(-64.0, -64.0, 128.0, 128.0);
uniform float kar = 0.0;
uniform float islak = 0.0;
varying vec3 wp;
varying float ust;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; ust = step(.6, (MODEL_MATRIX * vec4(NORMAL, 0.0)).y); }
float rast(vec2 p){ vec3 q = fract(p.xyx * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
// çizginin piksele düşen payı: uzakta titremez, yakında keskin kalır
float ciz(float d, float g, float px){ return (clamp(d + px * .5, -g, g) - clamp(d - px * .5, -g, g)) / px; }
void hucre(vec2 q, vec2 b, out float d, out vec2 y){
 vec2 m = (q - .5) * b, e = b * .5 - abs(m);
 d = min(e.x, e.y); y = e.x < e.y ? vec2(sign(m.x), 0.0) : vec2(0.0, sign(m.y));
}
void fragment(){
 vec2 u = wp.xz;
 float t = COLOR.a, px = max(.5 * (fwidth(u.x) + fwidth(u.y)), .0004);
 vec3 k = pow(COLOR.rgb, vec3(1.75));
 vec4 a = texture(doku, u * .21), b = texture(doku, u * .013 + .31), c = texture(doku, u * .87 + .17);
 float ince = (a.r - .5) * .55 + (c.r - .5) * .75, leke = b.g - .5, orta = a.a - .5;
 float pur = .9, par = .22, d = 1.0;
 vec2 eg = vec2(0.0), y = vec2(0.0), h = vec2(0.0);
 float derz = 0.0, boy = 0.0, pah = .02, ton = .2, ara = .007;
 if (t > .85 && t < .95) {
  // Asfalt: açık koyu agrega, bitümle kapatılmış çatlak, kesilip yamanmış kareler
  k *= 1.0 + (c.r - .5) * .75 + (a.r - .5) * .4 + leke * .34 + orta * .12;
  k += .035 * smoothstep(.7, .86, c.r);
  float cat = texture(doku, u * .11 + .2).b, yer = smoothstep(.6, .72, texture(doku, u * .021).a);
  k *= 1.0 - .4 * yer * (1.0 - smoothstep(.004, .022, cat));
  vec2 yh = floor(u / vec2(9.0, 13.0)), yk = (fract(u / vec2(9.0, 13.0)) - .5) * vec2(9.0, 13.0);
  float r = rast(yh);
  vec2 yb = vec2(.9 + 1.7 * fract(r * 7.0), .7 + 1.9 * fract(r * 13.0));
  vec2 ye = yb - abs(yk - vec2(1.5, -1.0) * (r - .5)); float yd = min(ye.x, ye.y);
  if (r > .66) { k *= mix(1.0, r > .84 ? .8 : 1.13, step(0.0, yd)); k *= 1.0 - .45 * ciz(yd, .025, px); }
  eg = vec2(c.r - .5, c.a - .5) * .16; pur = .84; par = .3;
 } else if (t > .75 && t < .85) {
  // Çim: tutam tutam, seyrek kuru yerler
  k *= 1.0 + (c.r - .5) * 1.0 + (a.r - .5) * .5 + orta * .55 + leke * .4;
  k = mix(k, k * vec3(1.22, 1.07, .84), smoothstep(.05, .3, leke + orta * .3));
  eg = vec2(c.r - .5, a.r - .5) * .7;
 } else if (t > .65 && t < .75) {
  // Yol boyası: aşınan yerde alttaki asfalt görünür
  float as = smoothstep(-.3, -.1, ince * .8 + orta * .5 + leke * .5);
  k = mix(vec3(.15, .152, .155), k * (.92 + ince * .3), as);
 } else if (t > .55 && t < .65) {
  vec2 bo = vec2(.72, .36), q = u / bo; q.x += .5 * mod(floor(q.y), 2.0);
  h = floor(q); hucre(fract(q), bo, d, y); boy = .36;
 } else if (t > .45 && t < .55) {
  // Balıksırtı: 1x2 parke, komşusu dik döner
  float w = .15; vec2 q = u / w, f = floor(q); float m = mod(f.x - f.y, 4.0);
  vec2 l;
  if (m < 1.5) { h = vec2(f.x - m, f.y); l = vec2(q.x - h.x, fract(q.y)); hucre(l * vec2(.5, 1.0), vec2(2.0 * w, w), d, y); }
  else { h = vec2(f.x, f.y - (3.0 - m)); l = vec2(fract(q.x), q.y - h.y); hucre(l * vec2(1.0, .5), vec2(w, 2.0 * w), d, y); h += .5; }
  boy = .17; ton = .26; pah = .016; ara = .006;
 } else if (t > .35 && t < .45) {
  vec2 q = u / .9; h = floor(q); hucre(fract(q), vec2(.9), d, y); boy = .9; ton = .15; pah = .012; ara = .006;
  k *= 1.0 + (c.r - .5) * .16; pur = .62; par = .42;
 } else if (t > .25 && t < .35) {
  // Yelpaze dizili küçük küp taş
  vec2 q = u / .19; float s = mod(q.x, 14.0) - 7.0; q.y += s * s * .085;
  h = floor(q); hucre(fract(q), vec2(.19), d, y); boy = .19; ton = .42; pah = .04; ara = .014;
 } else if (t > .15 && t < .25) {
  // Toprak: çakıl, kuru ve nemli yerler
  k *= 1.22 + (c.r - .5) * .7 + (a.r - .5) * .5 + orta * .3 + leke * .3;
  k = mix(k, k * vec3(.72, .68, .64), smoothstep(.02, .3, orta + leke));
  k += .07 * smoothstep(.74, .8, a.r) * vec3(1.0, .95, .88);
  eg = vec2(c.r - .5, a.r - .5) * .5;
 } else if (t < .15) {
  vec2 q = u / 4.2; h = floor(q); hucre(fract(q), vec2(4.2), d, y); boy = 4.2; ton = .09; ara = .016; pah = .03;
  float cat = texture(doku, u * .05 + .7).b, yer = smoothstep(.58, .7, texture(doku, u * .019 + .5).a);
  k *= 1.0 - .4 * yer * (1.0 - smoothstep(.01, .026, cat));
  k *= 1.0 - .22 * smoothstep(.1, .3, orta + leke * .6);
 } else k *= 1.0 + ince * .22 + leke * .25 + orta * .1;
 if (boy > 0.0) {
  float uz = smoothstep(.22, .7, px / boy), r = rast(h), r2 = rast(h + 17.3), n = 1.0 - uz;
  k *= 1.0 + ((r - .5) * ton + step(.955, r2) * (.5 - r) * ton * 1.6) * n;
  k *= mix(vec3(1.0), vec3(1.0 + (r2 - .5) * .09, 1.0, 1.0 - (r2 - .5) * .09), n);
  k *= 1.0 + ince * .24 + leke * .26 + orta * .16;
  derz = ciz(d, ara, px);
  k *= 1.0 - .62 * derz;
  k = mix(k, k * vec3(.8, .98, .62), derz * smoothstep(.08, .3, orta + leke * .5));
  eg = ((vec2(r, r2) - .5) * .075 + y * smoothstep(pah, 0.0, d) * .34 + vec2(c.r - .5, c.a - .5) * .07) * n;
  // ezilmiş sakız ve damla lekeleri
  vec2 sh = floor(u / .85), sk = (fract(u / .85) - .2 - .6 * vec2(rast(sh), rast(sh + 5.1))) * .85;
  float sr = rast(sh + 9.7);
  k *= 1.0 - .3 * step(.45, sr) * (1.0 - smoothstep(0.0, px + .006, length(sk) - .014 - .022 * sr)) * clamp(.05 / px, 0.0, 1.0);
 }
 // eşya ve duvar dibi: temas gölgesi, toz
 vec2 gu = (u - alan.xy) / alan.zw;
 float dar = texture(dip, gu).r, gen = texture(dip2, gu).r;
 k = mix(k, k * vec3(.8, .76, .7), gen * .7);
 k *= (1.0 - .5 * dar) * (1.0 - .42 * gen);
 if (kar > 0.0) {
  float ort = mix(.35, 1.0, smoothstep(-.34, .1, leke + orta * .22 + ince * .05 - derz * .04 + dar * .1));
  vec3 kr = vec3(.7, .77, .85) * (1.0 + leke * .22 + (c.r - .5) * .1);
  k = mix(k * mix(vec3(1.0), vec3(.72, .76, .8), kar), kr, kar * ort);
  eg = mix(eg, vec2(a.a - .5, b.a - .5) * .35 + vec2(c.r - .5, c.a - .5) * .1, ort);
 }
 if (islak > 0.0 && t < .95) {
  // Yağmur sonrası: zemin koyulaşır, çukurlarda su birikir
  float su = smoothstep(.06, .24, texture(doku, u * .017 + .31).g - .5 + leke * .5 + derz * .02) * step(.5, ust) * islak;
  if (t > .75 && t < .85) su = 0.0;
  if (t > .45 && t < .65) su *= .45;   // parke suyu derzden çeker
  k *= mix(1.0, .84, islak) * mix(1.0, .62, su);
  pur = mix(mix(pur, .5, islak), .1, su); par = mix(par + .1 * islak, .6, su);
  eg *= 1.0 - .93 * su;
 }
 if (ust > .5) NORMAL = normalize((VIEW_MATRIX * vec4(eg.x, 1.0, eg.y, 0.0)).xyz);
 ALBEDO = max(k, vec3(.004)); ROUGHNESS = pur; SPECULAR = par;
 EMISSION = k * gokten(ust > .5 ? .85 : 0.0);
 if (islak > 0.0 && ust > .5) {   // ıslak yüzeyde göğün aynası
  vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
  EMISSION += gokten(v.y) * (.02 + .5 * pow(1.0 - v.y, 5.0)) * (1.0 - pur) * 1.6;
 }
}"""

## Temas gölgesi: yerdeki her nesnenin ayak izinden iki yumuşaklıkta harita. Sahne kurulurken bir kez çizilir.
static func dip(liste: Dictionary, iz: Array, alan: Rect2, kar: bool, ek := "") -> void:
	var n := 512
	var im := Image.create(n, n, false, Image.FORMAT_L8)
	var o := Vector2(n, n) / alan.size
	var kare := func(p: Vector2, x: Vector2, z: Vector2):
		# x ve z yarım kenar vektörleri; eğik duranlar satır satır doldurulur
		var d := (x.abs() + z.abs()) * o
		var m := (p - alan.position) * o
		var r := Rect2i(Vector2i((m - d).floor()), Vector2i((d * 2).ceil()) + Vector2i.ONE).intersection(Rect2i(0, 0, n, n))
		if r.size.x <= 0 or r.size.y <= 0: return
		if absf(x.x * x.y) < .02 and absf(z.x * z.y) < .02: im.fill_rect(r, Color.WHITE)
		else:
			var lx := x.length_squared()
			var lz := z.length_squared()
			for i in r.size.y: for j in r.size.x:
				var q := (Vector2(r.position + Vector2i(j, i)) + Vector2(.5, .5)) / o + alan.position - p
				if absf(q.dot(x)) <= lx and absf(q.dot(z)) <= lz: im.set_pixel(r.position.x + j, r.position.y + i, Color.WHITE)
	for m in liste:
		var a := _ayak(m)
		if a.size.x <= 0: continue
		var c := a.get_center()
		for t in liste[m]:
			var p: Vector3 = t * Vector3(c.x, 0, c.y)
			var x: Vector3 = t.basis.x * a.size.x * .5
			var z: Vector3 = t.basis.z * a.size.y * .5
			kare.call(Vector2(p.x, p.z), Vector2(x.x, x.z), Vector2(z.x, z.z))
	for q in iz: kare.call(Vector2(q[0], q[1]), Vector2(q[2] * .5, 0).rotated(q[4]), Vector2(0, q[3] * .5).rotated(q[4]))
	im.resize(n / 2, n / 2, Image.INTERPOLATE_BILINEAR)
	var g := im.duplicate() as Image
	g.resize(n / 4, n / 4, Image.INTERPOLATE_BILINEAR)
	g.resize(n / 8, n / 8, Image.INTERPOLATE_BILINEAR)
	# Kenar pikseli harita dışına tekrarlanır; dış çerçeve boş kalmazsa siyah şerit uzar.
	for q in [im, g]:
		var w: int = q.get_width()
		for r in [Rect2i(0, 0, w, 1), Rect2i(0, w - 1, w, 1), Rect2i(0, 0, 1, w), Rect2i(w - 1, 0, 1, w)]: q.fill_rect(r, Color.BLACK)
	var m2 := zemin_mat(kar, ek)
	m2.set_shader_parameter("dip", ImageTexture.create_from_image(im))
	m2.set_shader_parameter("dip2", ImageTexture.create_from_image(g))
	m2.set_shader_parameter("alan", Vector4(alan.position.x, alan.position.y, alan.size.x, alan.size.y))

## Ağın yerden yarım metre içindeki ayak izi.
static func _ayak(m: Mesh) -> Rect2:
	if not _b.has("ayak"): _b.ayak = {}
	if _b.ayak.has(m): return _b.ayak[m]
	var r := Rect2()
	var ilk := true
	if m.get_aabb().size.y > .3:
		for i in m.get_surface_count():
			var v: PackedVector3Array = m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for j in range(0, v.size(), 2 if v.size() < 6000 else 5):
				if v[j].y > .5: continue
				var q := Vector2(v[j].x, v[j].z)
				if ilk: r = Rect2(q, Vector2.ZERO)
				else: r = r.expand(q)
				ilk = false
	_b.ayak[m] = r
	return r

## Gece görevlerinde ıslak zemin.
static func islat(v: float) -> void:
	zemin_mat(false).set_shader_parameter("islak", v)

## ek: karakol ekranının zemini saha zeminiyle aynı gölge haritasını paylaşmasın diye ayrı tutulur.
static func zemin_mat(kar := false, ek := "") -> ShaderMaterial:
	var ad := "z%d%s" % [int(kar), ek]
	if not _b.has(ad):
		var sh := Shader.new()
		sh.code = ZEMIN
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("doku", doku())
		m.set_shader_parameter("kar", .8 if kar else 0.0)
		_b[ad] = m
	return _b[ad]

## Yaprak: rüzgârda salınır, renk ve ışık benek benek kırılır.
const YAPRAK := """shader_type spatial;
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
varying vec3 yp;
varying vec3 on;
varying float ton;
void vertex(){
 vec3 o = MODEL_MATRIX[3].xyz + vec3(UV2.x, 0.0, UV2.y);   // birleştirilmiş ağda ağacın yeri UV2'dedir
 ton = fract(o.x * .37 + o.z * .61);
 float r = sin(TIME * 1.3 + o.x * .4 + o.z * .3 + VERTEX.y) * .035 + sin(TIME * 2.9 + VERTEX.x * 3.0 + o.z) * .012;
 VERTEX.xz += r * smoothstep(.4, 3.0, VERTEX.y) * COLOR.a;
 yp = VERTEX; on = abs(NORMAL);
}
void fragment(){
 vec2 u = on.y > max(on.x, on.z) ? yp.xz : (on.x > on.z ? yp.zy : yp.xy);
 vec4 a = texture(doku, u * .31 + ton), b = texture(doku, u.yx * .12 + ton * 3.0);
 float y = (a.r - .5) * 1.9 + (a.a - .5) * .9 + (b.a - .5) * .7;
 vec3 k = pow(COLOR.rgb, vec3(1.75)) * clamp(1.0 + y, .25, 2.0);
 k *= mix(vec3(.86, .95, .9), vec3(1.22, 1.08, .8), ton);
 ALBEDO = max(k, vec3(.006, .01, .004)); ROUGHNESS = .95; SPECULAR = .12;
 NORMAL = normalize(NORMAL + vec3(a.a - .5, b.r - .5, 0.0) * 1.1);
 BACKLIGHT = k * .35;
}"""

static func yaprak_mat() -> ShaderMaterial:
	if not _b.has("yaprak"):
		var sh := Shader.new()
		sh.code = YAPRAK
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("doku", doku())
		_b.yaprak = m
	return _b.yaprak

static func _ucgen(st: SurfaceTool, v: Array, n: Array, r: Array) -> void:
	var y: Vector3 = (v[2] - v[0]).cross(v[1] - v[0])
	var s := [0, 1, 2] if y.dot(n[0] + n[1] + n[2]) > 0 else [0, 2, 1]
	for i in s:
		st.set_color(r[i])
		st.set_normal(n[i])
		st.add_vertex(v[i])

static var _kure := []
## Bir kez bölünmüş yirmi yüzlü.
static func _birim_kure() -> Array:
	if _kure.is_empty():
		var f := (1 + sqrt(5.0)) / 2
		var k := [Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0), Vector3(0, -1, f), Vector3(0, 1, f), Vector3(0, -1, -f), Vector3(0, 1, -f), Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)].map(func(v): return v.normalized())
		for t in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
			var a: Vector3 = k[t[0]]
			var b: Vector3 = k[t[1]]
			var c: Vector3 = k[t[2]]
			var ab := (a + b).normalized()
			var bc := (b + c).normalized()
			var ca := (c + a).normalized()
			_kure.append_array([[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]])
	return _kure

## Yaprak öbeği: pürüzlü küre ve yüzeyinden taşan tek tek yapraklar. Alt yarı gölgede kalır.
static func _obek(st: SurfaceTool, m: Vector3, r: Vector3, renk_: Color, gr: FastNoiseLite, rs: RandomNumberGenerator, yaprak: int, alt: float, ust: float, orta: Vector3, sade := false) -> void:
	var yer := func(d: Vector3) -> Vector3: return m + d * r * (1.0 + gr.get_noise_3dv((m + d) * 40) * .42)
	var ren := func(p: Vector3) -> Color:
		var c := renk_.darkened(.5 * (1 - smoothstep(alt, ust, p.y))).lightened(.1 * smoothstep(alt, ust, p.y))
		c.a = 1.0
		return c
	var kure := _birim_kure()
	for q in kure.size() / 4 if sade else kure.size():
		var t: Array = kure[q] if not sade else [kure[q * 4][0], kure[q * 4 + 1][1], kure[q * 4 + 2][2]]
		var v: Array = t.map(yer)
		_ucgen(st, v, t.map(func(d): return (d * .55 + ((m + d * r) - orta).normalized() * .6).normalized()), v.map(ren))
	for i in yaprak:
		var d := Vector3(rs.randfn(), rs.randfn() + .3, rs.randfn()).normalized()
		var p: Vector3 = yer.call(d)
		var x := d.cross(Vector3(rs.randfn(), rs.randfn(), rs.randfn())).normalized()
		var y := d.cross(x)
		var b := rs.randf_range(.14, .27) * r.x
		var c: Color = ren.call(p).lightened(rs.randf_range(-.05, .12))
		_ucgen(st, [p - x * b, p + x * b, p + (d * .8 + y).normalized() * b * 2.1], [d, d, d], [c, c, c])

static func _govde(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float) -> void:
	var c := Color("5b4a3b")
	c.a = 0.0
	for i in 6:
		var u := Vector3(cos(i * TAU / 6), 0, sin(i * TAU / 6))
		var w := Vector3(cos((i + 1) * TAU / 6), 0, sin((i + 1) * TAU / 6))
		_ucgen(st, [a + u * r0, a + w * r0, b + w * r1], [u, w, w], [c, c, c])
		_ucgen(st, [a + u * r0, b + w * r1, b + u * r1], [u, w, u], [c, c, c])

## Yapraklı ağaç, dört ayrı biçim. Taban y=0, boy yaklaşık 4 metre.
## uzak: beşte bir üçgenle aynı görünüş.
static func agac(i := 0, uzak := false) -> ArrayMesh:
	i = posmod(i, 4)
	uzak = uzak or sade
	var ad := "a%d%d" % [i, int(uzak)]
	if not _b.has(ad):
		var rs := RandomNumberGenerator.new()
		rs.seed = 100 + i
		var gr := FastNoiseLite.new()
		gr.seed = i
		gr.frequency = .03
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var gen: float = [1.0, .85, 1.15, .95][i]
		var y: float = [2.5, 2.75, 2.35, 2.6][i]
		var c := Color(["5f7d3a", "4f7038", "6d8240", "577a44"][i])
		var orta := Vector3(0, y, 0)
		_govde(st, Vector3.ZERO, Vector3(.06, 1.7, .03), .15, .1)
		for d in 0 if uzak else 3:
			var ac := d * 2.1 + i
			_govde(st, Vector3(.05, 1.5, .02), Vector3(cos(ac) * .6, 2.3, sin(ac) * .6) * Vector3(gen, 1, gen), .07, .035)
		_obek(st, orta + Vector3(0, .35, 0), Vector3(.95, .85, .95) * gen, c, gr, rs, 8 if uzak else 40, y - .9, y + 1.0, orta, uzak)
		var ob := 4 if uzak else 6
		for d in ob:
			var ac := d * TAU / ob + rs.randf() * .7
			var m := orta + Vector3(cos(ac) * .82 * gen, rs.randf_range(-.4, .35), sin(ac) * .82 * gen)
			_obek(st, m, Vector3.ONE * rs.randf_range(.55, .78) * gen, c.lightened(rs.randf_range(-.06, .08)), gr, rs, 3 if uzak else 22, y - .9, y + 1.0, orta, uzak)
		var ag := st.commit()
		ag.surface_set_material(0, yaprak_mat())
		_b[ad] = ag
	return _b[ad]

## Üç metrelik çalı şeridi, x boyunca uzanır.
static func cali(i := 0, uzak := false) -> ArrayMesh:
	i = posmod(i, 3)
	uzak = uzak or sade
	var ad := "c%d%d" % [i, int(uzak)]
	if not _b.has(ad):
		var rs := RandomNumberGenerator.new()
		rs.seed = 300 + i
		var gr := FastNoiseLite.new()
		gr.seed = 9 + i
		gr.frequency = .03
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 4:
			var m := Vector3(-1.2 + k * .8, .3, rs.randf_range(-.07, .07))
			_obek(st, m, Vector3(.58, rs.randf_range(.4, .52), .46), Color(["57743a", "66803f", "4d6b3a"][i]).lightened(rs.randf_range(-.05, .08)), gr, rs, 0 if uzak else 14, .0, .75, m - Vector3(0, .3, 0), uzak)
		var ag := st.commit()
		ag.surface_set_material(0, yaprak_mat())
		_b[ad] = ag
	return _b[ad]

## Çim adası: beton bordür, içi çim.
static func ada(b, x: float, z: float, w: float, l: float) -> void:
	b.kutu(x, 0, z, w, .16, l, Color("a7a49b"))
	b.kutu(x, .02, z, w - .34, .17, l - .34, renk("66753f", CIM))

## Yolun üstüne uzanan kollu trafik ışığı. Kol +x yönüne gider.
static func isik_direk() -> ArrayMesh:
	if not _b.has("id"):
		var b := Modeller.Kurucu.new()
		var d := Color("6d7378")
		b.kutu(0, 0, 0, .5, .35, .5, Color("8d8b84"))
		b.kutu(0, .3, 0, .22, 5.3, .22, d, .75)
		b.kutu(2.9, 5.25, 0, 5.9, .15, .15, d)
		b.kutu(.75, 4.6, 0, .1, .1, .1, d)
		for x in [2.6, 5.5]:
			b.kutu(x, 4.45, 0, .36, .95, .28, Color("23282c"))
			b.k = 2
			for i in 3: b.kutu(x, 4.55 + i * .28, .15, .19, .19, .05, [Color("1c4a32"), Color("5a4a1a"), Color("f0483c")][i])
			b.k = 0
		b.kutu(0, 2.5, .2, .34, .5, .2, Color("23282c"))
		_b.id = b.bitir()
	return _b.id

const ARABA := ["3a3f45", "c9ccca", "24344e", "7d8287", "6b2a26", "e2e0d8", "8a7a5c", "1d2023", "4c5b52", "b8a23a"]
## Trafikteki araçlar: 0-9 otomobil, 10-12 SUV, 13-15 kapalı kasa kamyonet.
static func trafikte(i: int, uzak := false) -> ArrayMesh:
	i = posmod(i, 16)
	var ad := "t%d%d" % [i, int(uzak)]
	if _b.has(ad): return _b[ad]
	_b[ad] = Kaporta.trafik(["sedan", "hb", "suv", "sedan", "panel", "hb", "sedan", "suv", "hb", "sedan", "suv", "pikap", "hb", "kasa", "kasa", "kasa"][i], Color(ARABA[i % 10]) if i < 13 else Color(["c3bba8", "d9d6cc", "a9aba8"][i - 13]), uzak)
	return _b[ad]

## Yola yapışık ok: 0 düz, 1 sola.
static func ok(b, x: float, z: float, yon: float) -> void:
	var c := renk("d3d2c8", BOYA)
	b.kutu(x, .004, z + yon * .8, .16, .018, 2.0, c)
	var u := Vector3(x, .024, z - yon * 1.3)
	b.yuz(u, Vector3(x + yon * .42, .024, z - yon * .2), Vector3(x - yon * .42, .024, z - yon * .2), Vector3(x - yon * .42, .024, z - yon * .2), c)
