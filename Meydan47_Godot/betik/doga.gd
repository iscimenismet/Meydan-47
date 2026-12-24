class_name Doga
## Doğal çevre: dokulu zemin, organik ağaç, çalı, çim adası, kollu trafik ışığı, trafikte bekleyen araçlar.
## Doku dosyası yoktur; gürültü dokusu ilk kullanımda üretilir ve bütün yüzeyler onu paylaşır.

static var _b := {}
static var sade := false      # "Hızlı" kalitede her yerde hafif bitki

## Zemin türü köşe renginin saydamlığında taşınır.
const ASFALT := .9
const CIM := .8
const BOYA := .7
const TAS := .6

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
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
uniform float kar = 0.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float rast(vec2 p){ return fract(sin(dot(p, vec2(12.99, 78.23))) * 4375.5); }
void fragment(){
 vec2 u = wp.xz;
 float t = COLOR.a;
 vec3 k = pow(COLOR.rgb, vec3(1.75));
 vec4 a = texture(doku, u * .21), b = texture(doku, u * .017 + .31);
 float ince = a.r - .5, leke = b.g - .5, orta = a.a - .5;
 float pur = .92;
 if (t > .85 && t < .95) {
  // Asfalt: agrega, yağ lekesi, yama ve ince çatlak
  float cat = texture(doku, u * .045).b;
  k *= 1.0 + ince * .5 + leke * .75 + orta * .22;
  k *= mix(.68, 1.0, smoothstep(.0, .05, cat + b.a * .12 - .03));
  vec2 y = floor(u / vec2(7.0, 11.0)); float r = rast(y);
  vec2 yk = fract(u / vec2(7.0, 11.0));
  if (r > .86) k *= mix(1.0, .8, step(.12, yk.x) * step(yk.x, .72) * step(.2, yk.y) * step(yk.y, .62));
 } else if (t > .75 && t < .85) {
  // Çim: tutam tutam açık ve kuru yerler
  k *= 1.0 + ince * .9 + orta * .8 + leke * .6;
  k = mix(k, k * vec3(1.2, 1.06, .85), smoothstep(.05, .3, leke + orta * .3));
 } else if (t > .65 && t < .75) {
  // Yol boyası: aşınmış
  float as = smoothstep(-.12, .1, ince + orta * .7 + leke * .5);
  k = mix(k * .5, k * .92, as);
 } else if (t < .65) {
  // Döşeme taşı: şaşırtmalı sıra, her taş ayrı tonda, derzler koyu
  vec2 q = u / vec2(.9, .45); q.x += .5 * mod(floor(q.y), 2.0);
  vec2 h = floor(q), f = abs(fract(q) - .5) * 2.0;
  float w = clamp(max(fwidth(q.x), fwidth(q.y)) * 1.6, 0.0, 1.0);
  float derz = max(smoothstep(.94, .97, f.x), smoothstep(.88, .94, f.y));
  k *= 1.0 + mix((rast(h) - .5) * .3, 0.0, w) + leke * .7 + orta * .2 + ince * .22;
  k *= 1.0 - .42 * mix(derz, .16, w);
 } else k *= 1.0 + ince * .25 + leke * .4 + orta * .16;
 k = mix(k, vec3(.72, .79, .86) * (1.0 + leke * .3), kar * smoothstep(-.1, .16, leke + orta * .5));
 ALBEDO = k; ROUGHNESS = pur; SPECULAR = .2;
}"""

static func zemin_mat(kar := false) -> ShaderMaterial:
	var ad := "z%d" % int(kar)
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
 vec3 o = MODEL_MATRIX[3].xyz;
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
static func trafikte(i: int) -> ArrayMesh:
	i = posmod(i, 16)
	var ad := "t%d" % i
	if _b.has(ad): return _b[ad]
	var b := Modeller.Kurucu.new()
	var r := Color(ARABA[i % 10])
	var tek := func(z: Array, w: float):
		for q in z:
			b.kutu(0, 0, q, w, .62, .64, Color("16191c"), .98)
			for s in [-1, 1]: b.kutu(s * (w / 2 + .005), .17, q, .02, .28, .28, Color("8d9398"))
	if i < 13:
		var suv := i >= 10
		var h := .2 if suv else 0.0
		b.kutu(0, .28, 0, 1.74, .34, 4.35, r.darkened(.15), 1.02)
		b.kutu(0, .6, 0, 1.78, .28 + h, 4.35, r, .96)
		b.k = 1
		b.kutu(0, .86 + h, .25, 1.6, .5, 2.5, Color("1f2a33"), .8)
		b.k = 0
		b.kutu(0, 1.34 + h, .25, 1.3, .06, 2.02, r)
		for s in [-1, 1]:
			b.kutu(s * .96, .86 + h, -.72, .2, .14, .12, r.darkened(.2))
			b.kutu(s * .62, .62, -2.13, .4, .15, .08, Color("e9e7da"))
			b.kutu(s * .62, .62, 2.13, .4, .15, .08, Color("8f2420"))
		b.kutu(0, .4, -2.17, 1.0, .18, .04, Color("202428"))
		b.kutu(0, .5, 2.18, .5, .12, .03, Color("dcdcd4"))
		tek.call([-1.38, 1.35], 1.8)
	else:
		var bz := Color(["c3bba8", "d9d6cc", "a9aba8"][i - 13])
		b.kutu(0, .3, 0, 1.95, .3, 5.9, Color("2c3034"))
		b.kutu(0, .55, .95, 2.15, 2.15, 3.95, bz)
		b.kutu(0, 2.7, .95, 2.05, .05, 3.8, bz.lightened(.12))
		b.kutu(0, .55, -1.95, 2.0, 1.0, 1.7, bz.darkened(.06), .98)
		b.k = 1
		b.kutu(0, 1.5, -1.75, 1.85, .7, 1.3, Color("1f2a33"), .86)
		b.k = 0
		b.kutu(0, 2.18, -1.65, 1.62, .06, 1.1, bz)
		for s in [-1, 1]:
			b.kutu(s * .72, .75, -2.82, .32, .2, .06, Color("e9e7da"))
			b.kutu(s * .9, .7, 2.94, .2, .28, .05, Color("8f2420"))
			b.kutu(s * 1.1, 1.35, -2.2, .12, .34, .16, Color("202428"))
		b.kutu(0, .75, 2.94, .05, 1.8, .04, bz.darkened(.3))
		tek.call([-1.9, 1.75], 2.0)
	_b[ad] = b.bitir()
	return _b[ad]

## Yola yapışık ok: 0 düz, 1 sola.
static func ok(b, x: float, z: float, yon: float) -> void:
	var c := renk("d3d2c8", BOYA)
	b.kutu(x, .004, z + yon * .8, .16, .018, 2.0, c)
	var u := Vector3(x, .024, z - yon * 1.3)
	b.yuz(u, Vector3(x + yon * .42, .024, z - yon * .2), Vector3(x - yon * .42, .024, z - yon * .2), Vector3(x - yon * .42, .024, z - yon * .2), c)
