class_name Modeller
## Low-poly modeller koddan üretilir. Her model köşe renkli tek bir ağdır.

static var _bellek := {}
static var _mat := {}

const GENEL := """shader_type spatial;
uniform float puruz = .8;
uniform float parlak = .25;
void fragment(){ ALBEDO = pow(COLOR.rgb, vec3(1.75)); ROUGHNESS = puruz; SPECULAR = parlak; }"""
const ISIK := """shader_type spatial;
render_mode unshaded;
void fragment(){
 float f = step(.5, fract(TIME * 2.6 + UV.x * .5));
 float yan = UV.y > .5 ? mix(.35, 1.0, f) : 1.0;
 ALBEDO = pow(COLOR.rgb, vec3(1.75)) * yan * (UV.y > .5 ? 1.5 : 1.1);
}"""

## Araç gövdesi: tekerlek döner, ön teker kırılır, gövde süspansiyonla yatar. Değerler araç başına verilir.
const ARAC_KOSE := """
instance uniform float donme = 0.0;
instance uniform float direksiyon = 0.0;
instance uniform vec2 egim = vec2(0.0);
instance uniform float fren = 0.0;
instance uniform float tepe = 0.0;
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
const CAKAR := """
float cakar(float yan){ float f = fract(TIME * 1.55 + yan * .5) * 2.0; return f < 1.0 ? step(.5, fract(f * 3.0 + .5)) : 0.0; }
"""
const ARAC_ISIK := """
void fragment(){
 vec3 k = pow(COLOR.rgb, vec3(1.75));
 if (UV.y > .5) ALBEDO = k * mix(.4, .3 + 1.7 * cakar(UV.x), tepe) + vec3(.16) * tepe * cakar(UV.x);
 else if (UV.x > 4.5) ALBEDO = k * mix(.55, 2.2, fren) + vec3(.25, .04, .04) * fren;
 else ALBEDO = k * 1.15;
}"""

## 0 boya, 1 cam, 2 ışık; araçta aynı üçlü 3, 4, 5 olarak hareketlidir.
static func malzeme(tur := 0) -> ShaderMaterial:
	if not _mat.has(tur):
		var sh := Shader.new()
		var bas := "shader_type spatial;\n" + ("render_mode unshaded;\n" if tur == 5 else "") + "const bool TEKER = %s;\n" % ("true" if tur == 3 else "false")
		if tur == 5: sh.code = bas + ARAC_KOSE + CAKAR + ARAC_ISIK
		elif tur > 2: sh.code = GENEL.replace("shader_type spatial;", bas).replace("void fragment", ARAC_KOSE + "void fragment")
		else: sh.code = ISIK if tur == 2 else GENEL
		var m := ShaderMaterial.new()
		m.shader = sh
		if tur in [1, 4]:
			m.set_shader_parameter("puruz", .12)
			m.set_shader_parameter("parlak", .8)
		_mat[tur] = m
	return _mat[tur]

class Kurucu:
	var katman := [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
	var dolu := [false, false, false]
	var k := 0           # etkin yüzey: 0 boya, 1 cam, 2 ışık
	var uv := Vector2.ZERO
	var uv2 := Vector2.ZERO
	func _init() -> void: for s in katman: s.begin(Mesh.PRIMITIVE_TRIANGLES)
	func yuz(a: Vector3, b: Vector3, c: Vector3, d: Vector3, renk: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		var st: SurfaceTool = katman[k]
		dolu[k] = true
		for p in [a, b, c, a, c, d]:
			st.set_uv(uv)
			st.set_uv2(uv2)
			st.set_color(renk)
			st.set_normal(n)
			st.add_vertex(p)
	## x,z merkez; y taban. ust: üst yüzeyin daralma oranı.
	func kutu(x: float, y: float, z: float, w: float, h: float, l: float, renk: Color, ust := 1.0, aci := 0.0) -> void:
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
	func tekerlek(x: float, z: float, r: float, on := false) -> void:
		uv = Vector2(2 if on else 1, r)
		uv2 = Vector2(x, z)
		var s := signf(x)
		var n := 14
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var f := func(aci: float, yr: float, dx: float) -> Vector3: return Vector3(x + s * dx, r + sin(aci) * yr, z + cos(aci) * yr)
			var c := [f.call(a, r, -.14), f.call(b, r, -.14), f.call(b, r, .12), f.call(a, r, .12)]
			if s > 0: yuz(c[3], c[2], c[1], c[0], Color("1a222d"))
			else: yuz(c[0], c[1], c[2], c[3], Color("1a222d"))
			var y := [f.call(a, r, .12), f.call(b, r, .12), f.call(b, r * .66, .13), f.call(a, r * .66, .13)]
			var j := [f.call(a, r * .66, .13), f.call(b, r * .66, .13), f.call(b, r * .16, .08), f.call(a, r * .16, .08)]
			var g := Color("d5dfe8") if i % 3 == 0 else Color("4c5a69")
			if s > 0:
				yuz(y[0], y[1], y[2], y[3], Color("10161e"))
				yuz(j[0], j[1], j[2], j[3], g)
			else:
				yuz(y[3], y[2], y[1], y[0], Color("10161e"))
				yuz(j[3], j[2], j[1], j[0], g)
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
	func bitir(kay := 0) -> ArrayMesh:
		var m := ArrayMesh.new()
		for i in 3:
			if not dolu[i]: continue
			katman[i].commit(m)
			m.surface_set_material(m.get_surface_count() - 1, Modeller.malzeme(i + kay))
		return m

## boy, en, yükseklik, gövde, kuşak 1, kuşak 2, biçim, yazı
const ARAC := {
	0: [4.6, 1.88, 1.46, "f4f8fc", "1557c9", "f4f8fc", "sedan", "POLİS"], 1: [6.4, 2.35, 2.9, "f4f8fc", "1557c9", "f4f8fc", "kamyon", "TOMA"], 2: [5.2, 2.3, 2.35, "2b4058", "7f97ae", "2b4058", "zirh", "ZIRHLI"],
	3: [6.0, 2.2, 2.3, "f4f8fc", "ffb02e", "1b2736", "kamyonet", "TRAFİK"], 4: [8.2, 2.4, 2.85, "f4f8fc", "1557c9", "f4f8fc", "otobus", "POLİS"], 6: [5.2, 2.05, 2.3, "f4f8fc", "1557c9", "f4f8fc", "minibus", "POLİS"],
	8: [4.7, 1.98, 1.82, "f4f8fc", "e3ee35", "1557c9", "suv", "TRAFİK"], 9: [5.2, 2.2, 2.1, "1f2f42", "5b7690", "1f2f42", "suv", "ÖZEL TİM"], 10: [5.0, 2.0, 2.25, "f4f8fc", "12b89d", "f4f8fc", "minibus", "İLETİŞİM"],
	11: [6.6, 2.25, 2.6, "1c56b4", "f4f8fc", "1c56b4", "otobus", "ÇEVİK"], 12: [5.9, 2.5, 2.35, "66793a", "8a9a5c", "66793a", "zirh", "DESTEK"], 13: [7.4, 2.45, 2.8, "66793a", "8a9a5c", "66793a", "branda", "DESTEK"],
	15: [5.8, 2.45, 2.45, "1a2838", "3f8fe8", "1a2838", "zirh", "ÖZEL TİM"], 16: [7.6, 2.6, 2.4, "5d7036", "8a9a5c", "5d7036", "zirh", "DESTEK"], 17: [6.0, 2.4, 2.4, "0f827b", "7ff0c8", "0f827b", "zirh", "POYRAZ"],
	18: [5.3, 2.0, 1.72, "151d28", "c9a24a", "151d28", "suv", "KORUMA"], 19: [6.4, 2.45, 2.45, "0a6d68", "7ff0c8", "0a6d68", "zirh", "BORA"], 20: [5.6, 2.15, 2.35, "2557a9", "ffb02e", "2557a9", "minibus", "SİS"],
	21: [5.4, 2.1, 2.45, "ffffff", "e8324a", "f6e23a", "minibus", "SAĞLIK"], 22: [4.7, 2.0, 1.85, "25465c", "deed27", "25465c", "suv", "BEKÇİ"], 23: [6.4, 2.45, 2.45, "24428b", "7ff0c8", "24428b", "zirh", "BULUT"],
	24: [5.3, 2.15, 2.05, "ff6a22", "ffffff", "ff6a22", "suv", "KURTARMA"], 25: [7.8, 2.45, 2.95, "d8232c", "f6e23a", "d8232c", "itfaiye", "İTFAİYE"], 26: [9.0, 2.45, 2.7, "d8232c", "f4f8fc", "d8232c", "merdiven", "İTFAİYE"],
	27: [5.8, 2.15, 2.6, "ffffff", "e8324a", "f6e23a", "minibus", "AMBULANS"], 28: [5.0, 2.05, 2.15, "f4f8fc", "1557c9", "ffb02e", "minibus", "KÖPEKLİ TİM"], 29: [8.6, 2.45, 3.0, "17324f", "53e6cc", "17324f", "komuta", "KOMUTA"],
	31: [6.8, 2.3, 2.3, "ffb02e", "1b2736", "ffb02e", "cekici", "ÇEKİCİ"], 90: [5.8, 2.15, 2.6, "ffffff", "e8324a", "f6e23a", "minibus", "AMBULANS"], 91: [7.8, 2.45, 2.95, "d8232c", "f6e23a", "d8232c", "itfaiye", "İTFAİYE"],
	92: [8.4, 2.4, 2.8, "10a08f", "ffffff", "10a08f", "otobus", "TAHLİYE"], 93: [4.4, 1.82, 1.42, "d94a3f", "", "", "sedan", ""], 94: [4.3, 1.82, 1.5, "eab02c", "", "", "suv", ""], 95: [4.4, 1.82, 1.42, "4f7fae", "", "", "sedan", ""], 96: [4.8, 1.95, 2.1, "8fa3b5", "", "", "minibus", ""]}
# biçim: kaput yüksekliği, bel, cam dibi z, tavan başı z, tavan sonu z, arka bel z, tavan daralması, pencere sayısı, teker r
const BICIM := {"sedan": [.84, .96, -.2, -.02, .22, .4, .8, 2, .34], "suv": [1.0, 1.12, -.23, -.09, .41, .485, .86, 3, .4], "minibus": [1.05, 1.22, -.4, -.24, .475, .5, .92, 3, .38],
	"otobus": [1.0, 1.15, -.495, -.465, .49, .5, .96, 6, .48], "zirh": [1.25, 1.4, -.34, -.24, .43, .49, .8, 3, .52]}

static func _kabin(b: Kurucu, z0: float, L: float, W: float, H: float, t: String, g: Color) -> void:
	var o: Array = BICIM[t]
	var kp: float = o[0]
	var bel: float = o[1]
	var f := func(q: float) -> float: return z0 + q * L
	var p := [Vector2(f.call(-.5), .32), Vector2(f.call(-.5), kp - .16), Vector2(f.call(-.485), kp), Vector2(f.call(o[2]), bel), Vector2(f.call(o[3]), H - .04), Vector2(f.call(o[3] + .03), H), Vector2(f.call(o[4] - .03), H), Vector2(f.call(o[4]), H - .05), Vector2(f.call(o[5]), bel)]
	if o[5] < .47: p.append(Vector2(f.call(.485), bel - .03))
	p.append_array([Vector2(f.call(.5), bel - .14), Vector2(f.call(.5), .32)])
	b.kasa(p, W, bel, o[6], g, [3, 7])
	# yan camlar gövdenin hemen dışında durur
	var y0 := bel + .04
	var y1 := H - .16
	var gen := func(y: float) -> float: return W * .5 * lerpf(1.0, o[6], (y - bel) / (H - bel)) + .012
	var on := func(y: float) -> float: return lerpf(f.call(o[2]), f.call(o[3]), (y - bel) / (H - bel)) + .13
	var ar := func(y: float) -> float: return lerpf(f.call(o[5]), f.call(o[4]), (y - bel) / (H - bel)) - .13
	b.k = 1
	var n: int = o[7]
	for i in n:
		for s in [-1, 1]:
			var q := []
			for x in [[y0, float(i) / n, .035], [y1, float(i) / n, .035], [y1, float(i + 1) / n, -.035], [y0, float(i + 1) / n, -.035]]:
				q.append(Vector3(s * gen.call(x[0]), x[0], lerpf(on.call(x[0]), ar.call(x[0]), x[1]) + x[2]))
			if s > 0: q.reverse()
			b.yuz(q[0], q[1], q[2], q[3], Color("2f6486"))
	b.k = 0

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

static func _tepe(b: Kurucu, y: float, z: float, w: float, r1: Color, r2: Color) -> void:
	b.kutu(0, y, z, w, .07, .32, Color("1b2736"))
	b.k = 2
	for s in [-1, 1]:
		b.uv = Vector2(0.0 if s < 0 else 1.0, 1)
		b.kutu(s * w * .26, y + .06, z, w * .42, .15, .27, r1 if s < 0 else r2, .92)
	b.uv = Vector2.ZERO
	b.k = 0

static func arac(k: int) -> ArrayMesh:
	if _bellek.has(k): return _bellek[k]
	var b := Kurucu.new()
	var koyu := Color("1b2736")
	var gri := Color("8fa3b5")
	if k == 5 or k == 14:
		var g := Color("1c56b4") if k == 5 else Color("5d7036")
		var ak := Color("f4f8fc") if k == 5 else Color("8a9a5c")
		b.kasa([Vector2(-2.7, .75), Vector2(-2.6, 1.05), Vector2(-1.5, 2.05), Vector2(-1.0, 2.3), Vector2(1.3, 2.35), Vector2(2.1, 1.9), Vector2(2.3, 1.5), Vector2(2.2, .9)], 1.9, 1.3, .72, g, [1, 2])
		b.kutu(0, .28, -.1, 1.5, .5, 4.2, g, 1.1)
		b.k = 1
		for s in [-1, 1]: b.kutu(s * .84, 1.32, -.9, .05, .62, 1.0, Color("2f6486"))
		b.k = 0
		for s in [-1, 1]: b.kutu(s * .955, .9, .3, .03, .3, 3.2, ak)
		b.kutu(0, 1.5, 3.7, .5, .45, 3.6, g, .8)
		b.kutu(0, 1.6, 5.3, .12, 1.5, .7, ak, .7)
		b.kutu(0, 2.0, 5.1, 1.6, .08, .5, g)
		b.kutu(0, 2.32, .2, .7, .32, 1.5, koyu, .8)
		b.kutu(0, 2.6, .1, .22, .4, .22, gri)
		for s in [-1, 1]:
			b.kutu(s * 1.05, .02, -.2, .13, .11, 3.8, gri)
			for z in [-1.2, 1.0]: b.kutu(s * .95, .08, z, .09, .65, .09, gri)
		b.k = 2
		b.uv = Vector2(0, 1)
		b.kutu(0, .2, 1.6, .2, .1, .2, Color("ff3247"))
		b.k = 0
	elif k == 30:
		b.kutu(0, .3, 0, .62, .2, .8, Color("24384f"), .8)
		b.kutu(0, .14, -.3, .24, .2, .24, koyu)
		for s in [-1, 1]:
			for z in [-1, 1]:
				b.kutu(s * .45, .4, z * .45, .5, .06, .08, gri, 1.0, s * z * -.78)
		b.k = 2
		b.uv = Vector2(1, 1)
		b.kutu(0, .5, .2, .16, .08, .16, Color("35f0c8"))
		b.k = 0
	elif k == 7:
		b.kasa([Vector2(-.55, .5), Vector2(-.72, 1.0), Vector2(-.45, 1.32), Vector2(-.3, .98), Vector2(.2, .92), Vector2(.7, 1.0), Vector2(.85, .7), Vector2(.4, .45)], .46, .9, .7, Color("f4f8fc"), [1])
		b.kutu(0, .42, 0, .36, .35, .8, koyu)
		b.kutu(0, .62, .05, .49, .16, .9, Color("1557c9"))
		b.kutu(0, 1.02, -.38, .82, .05, .06, koyu)
		b.kutu(0, .98, .72, .56, .4, .42, Color("f4f8fc"), .9)
		_tepe(b, 1.36, .74, .34, Color("ff3247"), Color("2f8bff"))
		b.tekerlek(.06, -.78, .38, true)
		b.tekerlek(-.06, -.78, .38, true)
		b.tekerlek(.06, .78, .38)
		b.tekerlek(-.06, .78, .38)
	else:
		var a: Array = ARAC[k]
		var L: float = a[0]
		var W: float = a[1]
		var H: float = a[2]
		var g := Color(a[3])
		var t: String = a[6]
		var ks := Color(a[4]) if a[4] != "" else g
		var k2 := Color(a[5]) if a[5] != "" else g
		var r := .5
		var bel := .95
		b.kutu(0, .22, 0, W - .16, .3, L - .12, koyu)
		if BICIM.has(t):
			_kabin(b, 0, L, W, H, t, g)
			r = BICIM[t][8]
			bel = BICIM[t][1]
		else:
			# Ayrı kabinli ağır araçlar
			var kb := 2.1
			_kabin(b, -L * .5 + kb * .5, kb, W, H * .92, "otobus", g)
			b.kutu(0, .5, kb * .5, W - .1, .25, L - kb, koyu)
			var z := kb * .5
			var bl := L - kb - .12
			match t:
				"kamyon":
					b.kutu(0, .75, z, W, H - .95, bl, g, .94)
					b.kutu(0, H - .2, z - .4, 1.0, .22, 1.0, Color("28476b"), .85)
					for s in [-1, 1]:
						b.kutu(s * (W * .5 + .02), 1.5, z + .3, .05, .75, 1.1, Color("dfe7ee"))
						b.kutu(s * (W * .5 - .02), H - .2, z + .8, .12, .12, bl * .55, gri)
					b.kutu(0, .35, -L * .5 - .28, W * .96, .75, .12, koyu, .9)
				"kamyonet":
					b.kutu(0, .75, z, W, .3, bl, gri)
					for i in 5: b.kutu(0, 1.05, z - bl * .4 + i * bl * .2, W - .3, .8, .14, Color("ffb02e") if i % 2 else Color.WHITE)
				"branda":
					b.kutu(0, .75, z, W, .55, bl, g)
					b.kutu(0, 1.3, z, W - .06, H - 1.35, bl, Color("948e5b"), .86)
					for i in 5: b.kutu(0, 1.3, z - bl * .45 + i * bl * .225, W, H - 1.3, .08, Color("7c774c"), .87)
				"itfaiye":
					b.kutu(0, .7, z, W, H - .85, bl, g)
					for s in [-1, 1]:
						for i in 3: b.kutu(s * (W * .5 + .01), .85, z - bl * .33 + i * bl * .33, .04, 1.05, bl * .28, Color("b9c6d2"))
						for i in 6: b.kutu(s * (W * .5 + .025), .95 + i * .16, z, .02, .02, bl * .92, Color("7d8ea0"))
						b.kutu(s * .5, H - .1, z, .08, .12, bl * .95, gri)
					for i in 9: b.kutu(0, H - .06, z - bl * .44 + i * bl * .11, 1.0, .06, .07, gri)
					b.kutu(0, 1.0, L * .5 - .03, W * .7, 1.0, .06, Color("dfe7ee"))
				"merdiven":
					b.kutu(0, .7, z, W, .75, bl, g)
					for s in [-1, 1]: for i in 3: b.kutu(s * (W * .5 + .01), .8, z - bl * .33 + i * bl * .33, .04, .55, bl * .28, Color("b9c6d2"))
					b.kutu(0, 1.45, z + bl * .28, 1.6, .35, 1.6, koyu, .85)
					for s in [-1, 1]: b.kutu(s * .55, 1.45, -L * .5 + 2.6, .14, .72, .14, gri)
				"komuta":
					b.kutu(0, .6, z, W + .05, H - .75, bl, g, .97)
					b.k = 1
					for s in [-1, 1]: for i in 3: b.kutu(s * W * .5, 1.55, z - bl * .3 + i * bl * .3, .1, .65, bl * .22, Color("2f6486"))
					b.k = 0
					b.kutu(0, H - .15, z + 1, 1.3, .15, 1.3, gri)
					b.koni(0, H + .75, z + 1, .75, -.65, Color("eef3f7"), 10)
					b.kutu(-.8, H - .15, z - 1.2, .1, 1.6, .1, gri)
				"cekici":
					b.kutu(0, .75, z, W, .16, bl + .3, gri)
					b.kutu(0, .9, z - bl * .42, W * .8, .9, .3, koyu)
					b.kutu(0, 1.5, z - bl * .1, .2, .2, bl * .75, Color("ffd257"))
					for s in [-1, 1]: b.kutu(s * W * .47, .9, z, .1, .16, bl, koyu)
			bel = 1.0
		if a[4] != "": _kusak(b, L, W, .58 if t == "sedan" else .66, .32 if t == "sedan" else .4, ks, k2)
		# çamurluk gölgesi, tekerlek, far, tampon, ayna
		var ak: Array = [-.335, .335]
		if k == 16: ak = [-.36, -.13, .13, .36]
		elif L > 7: ak = [-.36, .22, .36]
		for z in ak:
			for s in [-1, 1]:
				var m := []
				for i in 11: m.append(Vector3(s * (W * .5 + .02), r + sin(PI * i / 10 ) * r * 1.22, z * L + cos(PI * i / 10) * r * 1.22 * -s))
				b.levha(m, koyu)
				b.tekerlek(s * (W * .5 - .06), z * L, r, z == ak[0])
		b.kutu(0, .3, -L * .5 - .04, W * .98, .22, .16, koyu)
		b.kutu(0, .3, L * .5 + .04, W * .98, .22, .16, koyu)
		b.kutu(0, .58, -L * .5 - .01, W * .42, .22, .05, Color("0f1824"))
		b.kutu(0, .36, -L * .5 - .13, .52, .13, .02, Color("eef3f7"))
		b.k = 2
		for s in [-1, 1]:
			b.kutu(s * W * .37, .6, -L * .5 - .02, .34, .17, .06, Color("fff6cf"))
			b.uv = Vector2(5, 0)
			b.kutu(s * W * .4, .66, L * .5 + .01, .22, .24, .05, Color("e02330"))
			b.uv = Vector2.ZERO
		b.k = 0
		if k != 31: for s in [-1, 1]: b.kutu(s * (W * .5 + .12), bel + .05, -L * (.22 if t == "sedan" else (.27 if t in ["suv", "zirh"] else .43)), .2, .16, .1, koyu)
		if k < 93:
			var tz := {"sedan": .1, "suv": .02, "minibus": -.18, "otobus": -.42, "zirh": -.12}.get(t, -.5 + 1.0 / L) as float
			var kir := k in [21, 24, 25, 26, 27, 90, 91]
			var sari := k in [3, 13, 31, 29]
			_tepe(b, (H if BICIM.has(t) else H * .92) + .01, tz * L, W * .62, Color("ffb02e") if sari else Color("ff3247"), Color("ffb02e") if sari else (Color("ff3247") if kir and k != 27 and k != 90 else Color("2f8bff")))
		if k in [17, 19, 23]:
			b.kutu(0, H, .9, 1.5, .2, 1.7, koyu)
			for x in [-.52, 0, .52]: b.kutu(x, H + .2, .8, .34, .34, 1.7, gri, .92)
		if k == 20: for x in [-.45, .45]: b.kutu(x, H, .8, .6, .45, 2.6, Color("dfe7ee"), .8)
		if k in [21, 27, 90]:
			b.kutu(0, H + .01, 1, .34, .05, 1.2, Color("e8324a"))
			b.kutu(0, H + .01, 1, 1.2, .05, .34, Color("e8324a"))
		if k in [22, 24, 9, 18, 8]:
			for s in [-1, 1]: b.kutu(s * W * .33, H + .02, .7, .07, .1, 2.2, koyu)
			for i in 3: b.kutu(0, H + .08, .1 + i * .7, W * .7, .05, .08, koyu)
		if k in [2, 12, 15, 16]:
			b.kutu(0, H, .3, 1.1, .3, 1.1, g.lightened(.08), .8)
			b.kutu(0, H + .15, -.6, .12, .12, 1.0, koyu)
		if k == 28: for i in 4: b.kutu(W * .5 + .02, 1.3, .6 + i * .3, .03, .5, .06, koyu)
		if k == 10:
			for s in [-1, 1]: b.kutu(s * .4, H, .6, .36, .34, .5, koyu, .8)
		if k in [4, 11, 92]: b.kutu(0, H, 1.2, 1.3, .22, 2.2, Color("dfe7ee"), .9)
	_bellek[k] = b.bitir(3)
	return _bellek[k]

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
		ic.add_child(n)
		return n
	match k:
		5, 14:
			parca.call("Pervane", pervane(), Vector3(0, 3.0, .1))
			parca.call("Disk", disk(), Vector3(0, 3.02, .1))
			var a = parca.call("Kuyruk", pervane(true), Vector3(.24, 2.35, 5.3))
			a.rotation.z = PI / 2
		30:
			for x in [-1, 1]: for z in [-1, 1]:
				parca.call("Pervane%d%d" % [x + 1, z + 1], pervane(true), Vector3(x * .66, .47, z * .66))
		1: parca.call("Kule", kule(1), Vector3(0, 2.92, -.1))
		25, 91: parca.call("Kule", kule(25), Vector3(0, 2.72, -2.3))
		26:
			var m = parca.call("Merdiven", merdiven(0), Vector3(0, 1.95, 2.6))
			var u := MeshInstance3D.new()
			u.name = "Uzanti"
			u.mesh = merdiven(1)
			m.add_child(u)
	if not ARAC.has(k) or ARAC[k][7] == "": return d
	var a: Array = ARAC[k]
	var acik := Color(a[3]).get_luminance() > .55
	var sed: bool = a[6] in ["sedan", "suv"]
	for s in [-1, 1]:
		var l := _yazi(a[7], Color("123a86") if acik and not k in [21, 27, 90] else (Color("c81f33") if acik else Color.WHITE), .0048 if sed else .0068)
		l.position = Vector3(s * (a[1] * .5 + .035), 1.24 if not sed and a[6] != "minibus" and a[6] != "zirh" else (.86 if a[6] == "sedan" else 1.14), .55 if not sed else .1)
		if a[6] in ["otobus"]: l.position.y = 1.08
		l.rotation.y = s * PI / 2
		ic.add_child(l)
	if a[6] in ["otobus", "minibus", "kamyon", "komuta", "itfaiye"]:
		var l := _yazi(a[7], Color("123a86") if acik else Color.WHITE, .0058 if a[7].length() > 7 else .008)
		l.position = Vector3(0, a[2] + (.27 if a[6] == "otobus" else .06), a[0] * (.34 if a[6] == "minibus" else (.4 if a[6] == "kamyon" else .3)))
		l.rotation = Vector3(-PI / 2, 0, 0)
		ic.add_child(l)
	return d

## Su topu. Namlu -z yönüne bakar; ucu (0, .32, -1.55) noktasındadır.
static func kule(k: int) -> ArrayMesh:
	var ad := "kule%d" % k
	if not _bellek.has(ad):
		var b := Kurucu.new()
		var o := 1.0 if k == 1 else .8
		b.kutu(0, -.12, 0, .74 * o, .16, .74 * o, Color("1b2736"), .9)
		b.kutu(0, .02, .05, .5 * o, .42, .62 * o, Color("28476b") if k == 1 else Color("a31a22"), .8)
		for s in [-1, 1]: b.kutu(s * .28 * o, .08, 0, .08, .4, .3, Color("8fa3b5"))
		b.kutu(0, .24, -.75, .17, .17, 1.1, Color("8fa3b5"))
		b.kutu(0, .2, -1.4, .25, .25, .3, Color("1b2736"))
		if k == 1:
			b.kutu(.27, .4, -.2, .16, .16, .2, Color("0c1420"))
			b.k = 1
			b.kutu(.27, .42, -.31, .11, .11, .03, Color("3f8ebc"))
			b.k = 0
		_bellek[ad] = b.bitir()
	return _bellek[ad]

## Merdiven bölümleri, tabla ekseninden -z yönüne uzanır. 0 ana gövde, 1 içinden çıkan uç ve sepet.
static func merdiven(i: int) -> ArrayMesh:
	var ad := "mrd%d" % i
	if not _bellek.has(ad):
		var b := Kurucu.new()
		var ak := Color("eef3f7")
		var gri := Color("8fa3b5")
		var x := .42 if i == 0 else .32
		var l := 6.6 if i == 0 else 6.3
		var y := .28 if i == 0 else .42
		if i == 0: b.kutu(0, -.2, .1, 1.2, .55, 1.1, Color("1b2736"), .85)
		for s in [-1, 1]:
			b.kutu(s * x, y, -l * .5 + .2, .09, .1, l, ak if i == 0 else gri)
			b.kutu(s * x, y + .32, -l * .5 + .2, .07, .07, l, ak if i == 0 else gri)
			for j in 9: b.kutu(s * x, y, -.3 - j * l / 9.4, .05, .34, .05, gri)
		for j in 15: b.kutu(0, y + .02, -.2 - j * l / 15.2, x * 2, .06, .07, gri)
		if i == 1:
			b.kutu(0, y - .25, -l - .3, 1.25, .1, .9, Color("d8232c"))
			for s in [-1, 1]: b.kutu(s * .6, y - .2, -l - .3, .06, .85, .9, Color("dfe7ee"))
			b.kutu(0, y - .2, -l - .73, 1.25, .85, .06, Color("dfe7ee"))
		_bellek[ad] = b.bitir()
	return _bellek[ad]

## Yere düşen far ve çakar ışığı.
static func isik_havuzu(L: float) -> MeshInstance3D:
	if not _mat.has("havuz"):
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
instance uniform float tepe = 0.0;
instance uniform float far = 0.0;
instance uniform float guc = .2;
instance uniform float boy = 5.0;
instance uniform vec3 r1 = vec3(1.0, .08, .1);
instance uniform vec3 r2 = vec3(.1, .3, 1.0);
varying vec2 y;
""" + CAKAR + """
void vertex(){ y = VERTEX.xz; }
void fragment(){
 float a = max(0.0, 1.0 - length((y - vec2(-1.6, 0.0)) / vec2(6.0, 7.0)));
 float b = max(0.0, 1.0 - length((y - vec2(1.6, 0.0)) / vec2(6.0, 7.0)));
 vec3 c = (r1 * a * a * cakar(0.0) + r2 * b * b * cakar(1.0)) * tepe * guc;
 float ileri = -y.y - boy * .5;
 float en = .55 + ileri * .2;
 float h = smoothstep(0.0, .6, ileri) * exp(-ileri * .22) * (exp(-pow((y.x - .6) / en, 2.0)) + exp(-pow((y.x + .6) / en, 2.0)));
 ALBEDO = c + vec3(1.0, .93, .74) * h * far;
}"""
		var m := ShaderMaterial.new()
		m.shader = sh
		_mat.havuz = m
	var d := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(16, 30)
	p.material = _mat.havuz
	d.mesh = p
	d.position.y = .075
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.set_instance_shader_parameter("boy", L)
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
enum { DUR, YURU, KALKAN, COP, NISAN, TESLIM, SAKIN, TEDAVI, FIRLAT, KAVGA, YATIS, KELEPCE, HORTUM, ANONS, YUMRUK, COMEL, TRAFIK, TASI, KELEPCE_YURU, SARSIL, GOZ, SU, SPREY, SURUS, KOSU, ATES }
const ESYA := {"": 0, "cop": 1, "tufek": 2, "kalkan": 3, "megafon": 4, "hortum": 5, "canta": 6, "tas": 7, "isaret": 8, "sprey": 9}
const BAS := {"kep": 1, "kask": 2, "bere": 3, "itfaiye": 4, "kisa": 5, "uzun": 6, "bere2": 7, "baret": 8, "sef": 9}
const BOYA := ["1557c9", "24384f", "2b3a4c", "d8342f", "e3ee35", "12b89d", "2f7fe0", "66793a", "159c86", "f0982a", "f4f7fb", "c9d92a", "37c79f", "ff7a2b", "3d6fa8", "16305c",
	"e23a38", "f08a24", "c22e50", "4f7fae", "f2b632", "7a5bc0", "3f9b6c", "d9dee6", "8a4b3a", "2d3446", "5b2333", "e06a9a", "b8c94a", "6b7f93", "9a2f3a", "f6c531"]
const PANTOLON := ["16294a", "23324a", "3b4a63", "5a4a3c", "2b2f38", "c2a878", "55702f", "2a2a2e"]
const TEN := ["ffd3a0", "e8b07c", "c68a58", "8d5a3a"]

## INSTANCE_CUSTOM: x eylem, y faz, z eşya + başlık, w renkler. COLOR.a: önceki eylem + geçiş oranı.
## Çoklu ağ verisi yarım duyarlıklı saklanır; faz bu yüzden 0-62.8 arasında tutulur, sıklıklar .1'in katıdır.
const FIGUR := """shader_type spatial;
uniform vec3 boya[32];
uniform vec3 pant[8];
uniform vec3 ten[4];
varying vec3 renk;
vec3 dx(vec3 p, vec3 o, float a){ p -= o; float c = cos(a), s = sin(a); return vec3(p.x, c*p.y - s*p.z, s*p.y + c*p.z) + o; }
vec3 dz(vec3 p, vec3 o, float a){ p -= o; float c = cos(a), s = sin(a); return vec3(c*p.x - s*p.y, s*p.x + c*p.y, p.z) + o; }
vec3 dy(vec3 p, vec3 o, float a){ p -= o; float c = cos(a), s = sin(a); return vec3(c*p.x + s*p.z, p.y, -s*p.x + c*p.z) + o; }
float gec(float a, float b, float x){ return smoothstep(a, b, x); }
// k omuz (sol öne, sağ öne, sol yana, sağ yana), d dirsek ve kalça, b diz-eğilme-alçalma, g dönüş-baş-yatış-bilek, y omuz dönüşü ve baş eğimi
void poz(int ey, float f, int esya, out vec4 k, out vec4 d, out vec4 b, out vec4 g, out vec4 y){
 float sn = sin(f);
 k = vec4(.06, .06, -.12, .12); d = vec4(.25, .25, 0.0, 0.0); b = vec4(0.0); g = vec4(0.0); y = vec4(0.0);
 if (ey == 0) { k.x = .05 + sn*.04; k.y = .05 - sn*.04; g.y = sin(f*.4)*.4; b.z = .02 + sn*.015; b.w = -.01 + sn*.008; }
 if (ey == 1 || ey == 17 || ey == 18) { d.z = sn*.62; d.w = -sn*.62; b.x = max(0.0, -cos(f))*.8 + .08; b.y = max(0.0, cos(f))*.8 + .08; k.x = -sn*.5; k.y = sn*.5; d.x = .45; d.y = .45; b.z = .06; b.w = -.02 - abs(sn)*.045; g.x = sn*.1; g.y = -sn*.08; }
 if (ey == 24) { d.z = .18 + sn*.95; d.w = .18 - sn*.95; b.x = .3 + max(0.0, -cos(f))*1.35; b.y = .3 + max(0.0, cos(f))*1.35; k.x = -sn*.95; k.y = sn*.95; d.x = 1.5; d.y = 1.5; b.z = .24; b.w = -.05 + abs(cos(f))*.09; g.x = sn*.2; g.y = -sn*.18; }
 if (ey == 17) { k.x = .9; k.y = .9; d.x = .9; d.y = .9; b.z = .16; }
 if (ey == 18) { k.x = -.55; k.y = -.55; d.x = .9; d.y = .9; k.z = .35; k.w = -.35; b.z = .32; y.z = .35; }
 if (esya == 2 && (ey == 1 || ey == 0 || ey == 24)) { k.x = .95; k.z = .5; d.x = .7; k.y = .55; d.y = 1.2; }
 if (ey == 2) { float it = pow(max(0.0, sin(f*.6)), 6.0); k.x = 1.05 + it*.4; d.x = .5 - it*.4; k.z = .25; k.y = .85; d.y = 1.75; d.z = .35 + it*.25; d.w = -.4; b.x = .35; b.y = .3; b.z = .16 + it*.16; b.w = -.07; }
 // Cop: gard, geri kurma, vuruş, geri dönüş. Tam kısım vuruş yönü, kesir ilerleme.
 if (ey == 3) {
  float v = fract(f), ters = mod(floor(f), 2.0);
  float kur = gec(0.0, .26, v) * (1.0 - gec(.28, .4, v)), vur = gec(.28, .4, v) * (1.0 - gec(.56, .95, v));
  vec4 kol = vec4(.95, 1.75, .1, 0.0);
  vec4 kr = ters < .5 ? vec4(2.35, 1.45, .3, -.25) : vec4(1.55, 1.5, 0.0, 1.0);
  vec4 vr = ters < .5 ? vec4(.72, .22, -.05, .5) : vec4(.95, .15, .1, -.4);
  kol = mix(mix(kol, kr, kur), vr, vur);
  k.y = kol.x; d.y = kol.y; k.w = kol.z; y.y = kol.w;
  g.x = mix(-.2, ters < .5 ? -.65 : .5, kur); g.x = mix(g.x, ters < .5 ? .5 : -.45, vur); g.y = -g.x*.8;
  g.w = kur*.35 + vur*.3;
  k.x = mix(1.2, .55, vur); d.x = mix(.75, 1.5, vur); k.z = .12;
  d.z = mix(.3, .7, vur); d.w = mix(-.32, -.55, vur); b.x = mix(.3, .6, vur); b.y = .15 + vur*.1; b.z = .1 - kur*.14 + vur*.3; b.w = -.05 - vur*.09;
 }
 if (ey == 4 || ey == 25) { float gt = ey == 25 ? exp(-f*7.0) * step(0.0, f) : 0.0; k.x = 1.2 + gt*.25; k.z = .5; d.x = .4; k.y = .95 + gt*.3; d.y = .7 + gt*.2; k.w = .1; d.z = .3; d.w = -.3 - gt*.1; b.x = .25; b.y = gt*.15; b.z = .08 - gt*.24 + (ey == 4 ? sn*.012 : 0.0); g.x = -.15 - gt*.18; b.w = -.04; y.z = .08; }
 if (ey == 5) { k.x = 2.75 + sn*.06; k.y = 2.75 - sn*.06; k.z = -.3; k.w = .3; d.x = .35; d.y = .35; }
 if (ey == 6) { k.x = 1.15 + sn*.22; k.y = 1.15 + sin(f + 1.2)*.22; d.x = .45; d.y = .45; k.z = .15; k.w = -.15; d.z = .12; d.w = -.12; g.y = sn*.2; b.z = .06; }
 if (ey == 7) { b.w = -.42; d.z = 1.45; b.x = 1.6; d.w = -.15; b.y = 1.55; b.z = .55 + sn*.05; k.x = 1.0 + sn*.2; k.y = 1.0 + sn*.2; d.x = .15; d.y = .15; k.z = .3; k.w = -.3; y.z = .3; }
 if (ey == 8) { float v = clamp(f, 0.0, 1.0); k.y = v < .5 ? mix(-.4, 2.9, v*2.0) : mix(2.9, .5, (v - .5)*2.0); d.y = v < .5 ? 1.3 : mix(1.3, .2, (v - .5)*2.0); k.x = mix(1.5, .3, v); d.x = .3; d.z = .75*gec(.2, .6, v); b.x = .35; d.w = -.45; b.y = .2; b.z = mix(-.25, .4, v); g.x = mix(-.6, .5, v); b.w = -.05; }
 if (ey == 9 || ey == 14) { float a = sin(f*1.3), c = sin(f*1.3 + 3.14); a = max(0.0, a)*max(0.0, a); c = max(0.0, c)*max(0.0, c); k.x = .9 + a*.75; d.x = 1.75 - a*1.65; k.y = .9 + c*.75; d.y = 1.75 - c*1.65; k.z = .2; k.w = -.2; d.z = .35 + a*.15; d.w = -.3; b.x = .3; b.y = .2; g.x = (c - a)*.4; b.z = .12 + max(a, c)*.12; b.w = -.05 + sin(f*2.6)*.015; g.y = -g.x*.7; y.z = .12; }
 if (ey == 14) { k.x = 2.6 + sn*.35; k.y = .3 + sin(f*.6)*.3; d.x = .3; d.y = .5; k.z = .2; k.w = 0.0; g.x = sin(f*.8)*.15; d.z = sin(f*.8)*.4; d.w = -d.z; b.x = .1; b.y = .1; b.w = abs(sin(f*.8))*.04; b.z = -.06; y.z = -.2; }
 if (ey == 10) { g.z = 1.0; k.x = .2; k.y = .3; k.z = -.55; k.w = .5; d.x = .5; d.y = .3; d.z = .12; d.w = -.04; b.x = .3; y.x = 0.0; g.y = .35; }
 if (ey == 11) { b.w = -.46; d.z = .1; b.x = 1.65; d.w = .1; b.y = 1.65; k.x = -.55; k.y = -.55; d.x = .9; d.y = .9; k.z = .35; k.w = -.35; b.z = .22 + sn*.02; y.z = .4; }
 if (ey == 12) { k.x = 1.0; k.y = .95; d.x = .5; d.y = .85; k.z = .55; d.z = .4; d.w = -.4; b.x = .3; b.z = .16 + sn*.025; b.w = -.05 + sin(f*3.0)*.006; }
 if (ey == 13) { k.y = 1.9; d.y = 1.5; k.w = -.25; k.x = .8 + sn*.3; d.x = .8; g.y = sn*.12; }
 if (ey == 15) { b.w = -.5; d.z = 1.7; b.x = 2.1; d.w = 1.5; b.y = 2.0; b.z = .7; k.x = 2.5; k.y = 2.5; d.x = 2.0; d.y = 2.0; k.z = .3; k.w = -.3; }
 if (ey == 16) { k.y = 1.5 + sin(f*.8)*1.1; d.y = .35; k.x = 1.5; k.z = -.9; d.x = .1; g.y = sin(f*.5)*.5; }
 // Darbe: gövde geriye ve yana kıvrılır, kollar başı korur, diz çözülür.
 if (ey == 19) { float v = clamp(f, 0.0, 1.0), s = gec(0.0, .18, v) * (1.0 - gec(.5, 1.0, v)); b.z = .15 - s*.5; g.x = .2 + s*.7; k.x = 1.3 + s*.8; k.y = 1.1 + s*.9; d.x = 1.9; d.y = 1.9; y.x = .5; y.y = .5; d.z = .2 + s*.5; b.x = .2 + s*.7; d.w = -.25 - s*.35; b.y = .2 + s*.3; b.w = -.05 - s*.13; y.z = .3 + s*.3; }
 // Göz yakan gaz: eller yüzde, iki büklüm, öksürük nöbetleri ve sendeleme.
 if (ey == 20) { float ok = pow(max(0.0, sin(f*.7)), 4.0) * (.6 + .4*sin(f*3.0)); b.z = .42 + ok*.38; k.x = 1.55 + sn*.06; k.y = 1.45 - sn*.06; d.x = 1.75 + sin(f*2.0)*.1; d.y = 1.85 - sin(f*2.0)*.1; y.x = .62; y.y = .62; y.z = .35 + ok*.3; g.y = sin(f*.6)*.25; g.x = sin(f*.5)*.3; d.z = .35 + sin(f*.8)*.3; d.w = -.1 - sin(f*.8)*.3; b.x = .45 + ok*.25; b.y = .35; b.w = -.09 - ok*.05; }
 // Tazyikli su: kollar yüzü örter, gövde geri itilir, ayaklar kayar.
 if (ey == 21) { b.z = -.32 + sn*.1; k.x = 1.75 + sn*.1; k.y = 1.6 - sn*.1; d.x = 1.35; d.y = 1.5; y.x = .75; y.y = .75; d.z = .75 + sn*.12; b.x = .35; d.w = -.05; b.y = .5; b.w = -.1; g.x = .25; y.z = .45; }
 // Sprey: sağ kol gergin, sol el gardda, yarım dönük duruş.
 if (ey == 22) { k.y = 1.5 + sn*.03; d.y = .06; y.y = .12 + sn*.1; k.x = 1.35; d.x = 1.0; k.z = .1; g.x = .32; g.y = -.3; d.z = .35; d.w = -.4; b.x = .3; b.y = .15; b.z = .1; b.w = -.05; }
 if (ey == 23) { d.z = 1.25; d.w = 1.25; b.x = 1.35; b.y = 1.35; k.x = 1.05; k.y = 1.05; d.x = .35; d.y = .35; b.z = .3; y.z = -.2; k.z = -.1; k.w = .1; }
 if (esya == 3 && (ey == 0 || ey == 1 || ey == 3 || ey == 4 || ey == 6 || ey == 8 || ey == 24 || ey == 25)) { k.x = 1.0 + (ey == 3 ? 0.0 : sn*.04); d.x = .55; k.z = .02; if (ey == 0) { k.y = .3; d.y = .9; } }
}
void vertex(){
 int ey = int(INSTANCE_CUSTOM.x + .5);
 float f = INSTANCE_CUSTOM.y;
 int es = int(INSTANCE_CUSTOM.z + .5);
 int w = int(INSTANCE_CUSTOM.w + .5);
 int esya = es & 15, bas = es >> 4;
 int parca = int(UV.x + .5), tur = int(UV.y + .5), grup = int(UV2.x + .5);
 vec3 p = VERTEX, n = NORMAL;
 bool gor = grup == 0 || grup == esya || grup == bas + 20 || (grup == 1 && esya == 3);
 if (!gor) p = vec3(0.0, .8, 0.0);
 vec4 k, d, b, g, y;
 poz(ey, f, esya, k, d, b, g, y);
 float gc = fract(COLOR.a) / .97;
 if (gc < .99) {
  vec4 k0, d0, b0, g0, y0;
  poz(int(floor(COLOR.a + .001)), f, esya, k0, d0, b0, g0, y0);
  gc = gc * gc * (3.0 - 2.0 * gc);
  k = mix(k0, k, gc); d = mix(d0, d, gc); b = mix(b0, b, gc); g = mix(g0, g, gc); y = mix(y0, y, gc);
 }
 vec3 O = vec3(0.0);
 vec3 oL = vec3(-.3, 1.14, 0.0), oR = vec3(.3, 1.14, 0.0), dL = vec3(-.33, .87, 0.0), dR = vec3(.33, .87, 0.0);
 vec3 kL = vec3(-.13, .66, 0.0), kR = vec3(.13, .66, 0.0), zL = vec3(-.14, .35, 0.0), zR = vec3(.14, .35, 0.0);
 if (grup == 1) { p = dx(p, vec3(.335, .6, 0.0), g.w); n = dx(n, O, g.w); }
 if (parca == 6) { p = dx(p, dL, d.x); n = dx(n, O, d.x); }
 if (parca == 7) { p = dx(p, dR, d.y); n = dx(n, O, d.y); }
 if (parca == 3 || parca == 6) { p = dy(dz(dx(p, oL, k.x), oL, k.z), oL, -y.x); n = dy(dz(dx(n, O, k.x), O, k.z), O, -y.x); }
 if (parca == 4 || parca == 7) { p = dy(dz(dx(p, oR, k.y), oR, k.w), oR, y.y); n = dy(dz(dx(n, O, k.y), O, k.w), O, y.y); }
 if (parca == 8) { p = dx(p, zL, -b.x); n = dx(n, O, -b.x); }
 if (parca == 9) { p = dx(p, zR, -b.y); n = dx(n, O, -b.y); }
 if (parca == 1 || parca == 8) { p = dx(p, kL, d.z); n = dx(n, O, d.z); }
 if (parca == 2 || parca == 9) { p = dx(p, kR, d.w); n = dx(n, O, d.w); }
 if (parca == 5) { p = dy(dx(p, vec3(0.0, 1.27, 0.0), -y.z), O, g.y); n = dy(dx(n, O, -y.z), O, g.y); }
 bool ust = parca == 0 || (parca >= 3 && parca <= 7);
 if (ust) { p = dy(p, O, g.x); n = dy(n, O, g.x); p = dx(p, vec3(0.0, .66, 0.0), -b.z); n = dx(n, O, -b.z); }
 p.y += b.w;
 if (g.z > .001) { float a = g.z * 1.5708; p = dx(p, O, a); n = dx(n, O, a); p.y += .17 * g.z; p.z -= .8 * g.z; }
 VERTEX = p; NORMAL = normalize(n);
 vec3 r = COLOR.rgb;
 if (tur == 1) r *= boya[w & 31];
 if (tur == 2) r *= pant[(w >> 5) & 7];
 if (tur == 3) r *= ten[(w >> 8) & 3];
 renk = pow(r, vec3(1.75));
}
void fragment(){ ALBEDO = renk; ROUGHNESS = .8; SPECULAR = .2; }"""

class Bebek:
	var st := SurfaceTool.new()
	func _init() -> void: st.begin(Mesh.PRIMITIVE_TRIANGLES)
	func dort(a: Vector3, b: Vector3, c: Vector3, d: Vector3, renk: Color, parca: int, tur: int, grup: int) -> void:
		var n := (c - a).cross(b - a).normalized()
		for p in [a, b, c, a, c, d]:
			st.set_uv(Vector2(parca, tur))
			st.set_uv2(Vector2(grup, 0))
			st.set_color(renk)
			st.set_normal(n)
			st.add_vertex(p)
	## Alt ve üst kesiti farklı, n kenarlı hacim. Yuvarlak uzuvlar için.
	func boru(c0: Vector3, c1: Vector3, r0: Vector2, r1: Vector2, renk: Color, parca: int, tur := 0, grup := 0, n := 8) -> void:
		var h := func(c: Vector3, r: Vector2, i: int) -> Vector3:
			var a := TAU * (i + .5) / n
			return c + Vector3(cos(a) * r.x, 0, sin(a) * r.y)
		for i in n:
			var a: Vector3 = h.call(c0, r0, i)
			var b: Vector3 = h.call(c0, r0, i + 1)
			var c: Vector3 = h.call(c1, r1, i + 1)
			var d: Vector3 = h.call(c1, r1, i)
			dort(a, b, c, d, renk, parca, tur, grup)
			dort(d, c, c1, c1, renk, parca, tur, grup)
			dort(b, a, c0, c0, renk, parca, tur, grup)
	func kutu(c: Vector3, b: Vector3, renk: Color, parca: int, tur := 0, grup := 0) -> void:
		var h := b * .5
		for e in [[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.BACK, Vector3.RIGHT], [Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.UP, Vector3.BACK], [Vector3.BACK, Vector3.UP, Vector3.RIGHT], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]:
			var m: Vector3 = c + e[0] * h
			var u: Vector3 = e[1] * h
			var v: Vector3 = e[2] * h
			dort(m - u - v, m + u - v, m + u + v, m - u + v, renk, parca, tur, grup)

static func figur(polis: bool) -> ArrayMesh:
	var ad := "f%d" % int(polis)
	if _bellek.has(ad): return _bellek[ad]
	var b := Bebek.new()
	var ak := Color.WHITE
	var koyu := Color("18202c")
	for s in [-1, 1]:
		var L: int = 1 if s < 0 else 2
		var D: int = 8 if s < 0 else 9
		var K: int = 3 if s < 0 else 4
		var E: int = 6 if s < 0 else 7
		b.boru(Vector3(s * .14, .33, 0), Vector3(s * .125, .7, 0), Vector2(.095, .105), Vector2(.125, .14), ak, L, 2)
		b.boru(Vector3(s * .14, .08, 0), Vector3(s * .14, .37, 0), Vector2(.075, .085), Vector2(.095, .105), ak, D, 2)
		b.kutu(Vector3(s * .14, .055, -.05), Vector3(.17, .11, .34), koyu if polis else Color("3a3f4a"), D)
		if polis:
			b.boru(Vector3(s * .14, .06, .01), Vector3(s * .14, .2, .01), Vector2(.095, .1), Vector2(.09, .1), koyu, D)
			b.kutu(Vector3(s * .14, .37, -.09), Vector3(.15, .15, .06), koyu, D)
		b.boru(Vector3(s * .33, .85, 0), Vector3(s * .29, 1.16, 0), Vector2(.075, .08), Vector2(.1, .11), ak, K, 1)
		b.boru(Vector3(s * .335, .65, 0), Vector3(s * .33, .89, 0), Vector2(.058, .062), Vector2(.075, .08), ak, E, 1 if polis else 3)
		b.boru(Vector3(s * .335, .55, 0), Vector3(s * .335, .67, 0), Vector2(.055, .065), Vector2(.06, .065), koyu if polis else ak, E, 0 if polis else 3)
	# gövde, boyun, baş
	b.boru(Vector3(0, .64, 0), Vector3(0, .95, 0), Vector2(.23, .15), Vector2(.26, .165), ak, 0, 1, 0, 10)
	b.boru(Vector3(0, .95, 0), Vector3(0, 1.19, 0), Vector2(.26, .165), Vector2(.29, .15), ak, 0, 1, 0, 10)
	b.boru(Vector3(0, 1.19, 0), Vector3(0, 1.24, 0), Vector2(.29, .15), Vector2(.12, .1), ak, 0, 1, 0, 10)
	b.boru(Vector3(0, 1.2, 0), Vector3(0, 1.31, 0), Vector2(.075, .075), Vector2(.075, .075), ak, 5, 3)
	b.boru(Vector3(0, 1.27, 0), Vector3(0, 1.4, -.01), Vector2(.11, .12), Vector2(.165, .175), ak, 5, 3, 0, 10)
	b.boru(Vector3(0, 1.4, -.01), Vector3(0, 1.52, 0), Vector2(.165, .175), Vector2(.155, .165), ak, 5, 3, 0, 10)
	b.boru(Vector3(0, 1.52, 0), Vector3(0, 1.6, .01), Vector2(.155, .165), Vector2(.08, .09), ak, 5, 3, 0, 10)
	for s in [-1, 1]: b.kutu(Vector3(s * .06, 1.42, -.18), Vector3(.032, .045, .012), Color("1c2430"), 5)
	b.kutu(Vector3(0, 1.385, -.185), Vector3(.035, .05, .03), ak, 5, 3)
	if polis:
		b.boru(Vector3(0, .8, 0), Vector3(0, 1.17, 0), Vector2(.285, .195), Vector2(.265, .175), Color("1a2636"), 0, 0, 0, 10)
		b.kutu(Vector3(0, 1.03, -.19), Vector3(.3, .085, .03), Color("e9f1f8"), 0)
		b.kutu(Vector3(0, 1.03, .195), Vector3(.34, .1, .03), Color("e9f1f8"), 0)
		for x in [-.13, 0, .13]: b.kutu(Vector3(x, .88, -.2), Vector3(.1, .11, .05), Color("27364a"), 0)
		b.boru(Vector3(0, .665, 0), Vector3(0, .74, 0), Vector2(.255, .175), Vector2(.255, .175), koyu, 0, 0, 0, 10)
		b.kutu(Vector3(.24, .62, 0), Vector3(.07, .2, .13), koyu, 0)
		b.kutu(Vector3(-.17, 1.13, -.16), Vector3(.07, .12, .05), Color("0c1420"), 0)
	else: b.kutu(Vector3(0, 1.0, -.165), Vector3(.03, .36, .01), Color(.8, .8, .8), 0, 1)
	# başlıklar (grup 20 + kimlik)
	var g := func(k: String) -> int: return 20 + BAS[k]
	b.boru(Vector3(0, 1.5, 0), Vector3(0, 1.62, .02), Vector2(.175, .185), Vector2(.19, .2), Color("14264a"), 5, 0, g.call("kep"), 10)
	b.kutu(Vector3(0, 1.51, -.2), Vector3(.26, .025, .13), Color("0c1420"), 5, 0, g.call("kep"))
	b.kutu(Vector3(0, 1.56, -.2), Vector3(.06, .06, .02), Color("ffd257"), 5, 0, g.call("kep"))
	b.boru(Vector3(0, 1.5, 0), Vector3(0, 1.63, .02), Vector2(.18, .19), Vector2(.21, .22), Color("f4f7fb"), 5, 0, g.call("sef"), 10)
	b.kutu(Vector3(0, 1.51, -.21), Vector3(.28, .025, .14), Color("0c1420"), 5, 0, g.call("sef"))
	b.kutu(Vector3(0, 1.57, -.21), Vector3(.1, .08, .02), Color("ffd257"), 5, 0, g.call("sef"))
	b.boru(Vector3(0, 1.38, .02), Vector3(0, 1.55, .01), Vector2(.205, .215), Vector2(.2, .21), Color("16263c"), 5, 0, g.call("kask"), 10)
	b.boru(Vector3(0, 1.55, .01), Vector3(0, 1.67, .02), Vector2(.2, .21), Vector2(.09, .1), Color("1d3350"), 5, 0, g.call("kask"), 10)
	b.kutu(Vector3(0, 1.43, -.215), Vector3(.3, .17, .03), Color("7fc4e6"), 5, 0, g.call("kask"))
	b.boru(Vector3(0, 1.45, .02), Vector3(0, 1.57, .01), Vector2(.19, .2), Vector2(.18, .19), Color("2a3642"), 5, 0, g.call("bere"), 10)
	b.boru(Vector3(0, 1.57, .01), Vector3(0, 1.65, .02), Vector2(.18, .19), Vector2(.09, .1), Color("34424f"), 5, 0, g.call("bere"), 10)
	b.kutu(Vector3(0, 1.44, -.19), Vector3(.24, .07, .04), Color("0b1119"), 5, 0, g.call("bere"))
	b.boru(Vector3(0, 1.48, .03), Vector3(0, 1.51, .03), Vector2(.25, .29), Vector2(.22, .25), Color("e0b61e"), 5, 0, g.call("itfaiye"), 10)
	b.boru(Vector3(0, 1.5, .01), Vector3(0, 1.67, .02), Vector2(.19, .2), Vector2(.1, .12), Color("ffd42e"), 5, 0, g.call("itfaiye"), 10)
	b.kutu(Vector3(0, 1.58, -.18), Vector3(.1, .12, .03), Color("d8232c"), 5, 0, g.call("itfaiye"))
	b.boru(Vector3(0, 1.5, .01), Vector3(0, 1.65, .02), Vector2(.195, .205), Vector2(.12, .13), Color("ff7a2b"), 5, 0, g.call("baret"), 10)
	b.kutu(Vector3(0, 1.57, -.19), Vector3(.09, .07, .04), Color("fff3c4"), 5, 0, g.call("baret"))
	b.boru(Vector3(0, 1.47, .03), Vector3(0, 1.62, .02), Vector2(.175, .17), Vector2(.11, .12), Color("33241d"), 5, 0, g.call("kisa"), 9)
	b.boru(Vector3(0, 1.3, .08), Vector3(0, 1.5, .05), Vector2(.17, .13), Vector2(.18, .17), Color("4a2f22"), 5, 0, g.call("uzun"), 9)
	b.boru(Vector3(0, 1.5, .02), Vector3(0, 1.63, .02), Vector2(.18, .18), Vector2(.1, .11), Color("4a2f22"), 5, 0, g.call("uzun"), 9)
	b.boru(Vector3(0, 1.47, .01), Vector3(0, 1.64, .02), Vector2(.18, .19), Vector2(.1, .11), Color("3b4656"), 5, 0, g.call("bere2"), 9)
	# eldeki eşyalar. Ön kol aşağı bakarken modellenir, kolla birlikte döner.
	b.boru(Vector3(.335, .08, 0), Vector3(.335, .62, 0), Vector2(.026, .026), Vector2(.03, .03), Color("0b0f15"), 7, 0, 1, 6)
	b.kutu(Vector3(.32, .42, -.02), Vector3(.06, .62, .09), Color("12181f"), 7, 0, 2)
	b.kutu(Vector3(.32, .06, -.02), Vector3(.03, .22, .03), Color("2c3947"), 7, 0, 2)
	b.kutu(Vector3(.32, .5, .08), Vector3(.05, .08, .16), Color("0b0f15"), 7, 0, 2)
	b.kutu(Vector3(.32, .4, -.09), Vector3(.04, .16, .05), Color("35424f"), 7, 0, 2)
	b.kutu(Vector3(-.2, .56, .02), Vector3(.72, .05, 1.1), Color("2f4a69"), 6, 0, 3)
	b.kutu(Vector3(-.2, .53, -.2), Vector3(.5, .03, .22), Color("9fd6f2"), 6, 0, 3)
	b.kutu(Vector3(-.2, .525, .18), Vector3(.56, .02, .14), Color("eef4fa"), 6, 0, 3)
	b.boru(Vector3(.335, .42, 0), Vector3(.335, .62, 0), Vector2(.13, .13), Vector2(.05, .05), Color("f4f7fb"), 7, 0, 4)
	b.boru(Vector3(.335, .4, 0), Vector3(.335, .43, 0), Vector2(.14, .14), Vector2(.13, .13), Color("d8232c"), 7, 0, 4)
	b.boru(Vector3(.335, .3, 0), Vector3(.335, .64, 0), Vector2(.035, .035), Vector2(.05, .05), Color("c9d4de"), 7, 0, 5, 6)
	b.boru(Vector3(.335, .62, .02), Vector3(.3, .66, .5), Vector2(.05, .05), Vector2(.05, .05), Color("d9a520"), 7, 0, 5, 6)
	b.kutu(Vector3(.36, .42, 0), Vector3(.16, .26, .36), Color("e8324a"), 7, 0, 6)
	b.kutu(Vector3(.445, .42, 0), Vector3(.01, .05, .16), ak, 7, 0, 6)
	b.kutu(Vector3(.445, .42, 0), Vector3(.01, .16, .05), ak, 7, 0, 6)
	b.boru(Vector3(.335, .5, 0), Vector3(.335, .59, 0), Vector2(.05, .05), Vector2(.045, .045), Color("7b8794"), 7, 0, 7, 6)
	b.boru(Vector3(.335, .3, 0), Vector3(.335, .56, 0), Vector2(.05, .05), Vector2(.03, .03), Color("ff8a2b"), 7, 0, 8, 6)
	b.boru(Vector3(.335, .42, 0), Vector3(.335, .6, 0), Vector2(.05, .05), Vector2(.05, .05), Color("c4331f"), 7, 0, 9, 7)
	b.boru(Vector3(.335, .37, 0), Vector3(.335, .42, 0), Vector2(.022, .022), Vector2(.05, .05), Color("11161d"), 7, 0, 9, 7)
	var m := b.st.commit()
	if not _mat.has("figur"):
		var sh := Shader.new()
		sh.code = FIGUR
		var mt := ShaderMaterial.new()
		mt.shader = sh
		for x in [["boya", BOYA], ["pant", PANTOLON], ["ten", TEN]]:
			var v := PackedVector3Array()
			for c in x[1]: v.append(Vector3(Color(c).r, Color(c).g, Color(c).b))
			mt.set_shader_parameter(x[0], v)
		_mat.figur = mt
	m.surface_set_material(0, _mat.figur)
	_bellek[ad] = m
	return m

## Birim görünüşü: gömlek, pantolon, başlık, varsayılan eşya.
const BIRIM := {"police": [0, 0, "kep", ""], "shield": [1, 1, "kask", "kalkan"], "special": [2, 4, "bere", "tufek"], "yunus": [3, 4, "kask", ""], "traffic": [4, 0, "kep", "isaret"], "liaison": [5, 1, "kep", "megafon"],
	"rapid": [6, 1, "kask", "kalkan"], "soldier": [7, 6, "bere", "tufek"], "gas": [8, 4, "kask", "tufek"], "responder": [9, 1, "kask", "tufek"], "medic": [10, 0, "kisa", "canta"], "warden": [11, 4, "kep", ""],
	"crisis": [12, 1, "kask", "kalkan"], "rescue": [13, 4, "baret", ""], "gendarme": [14, 6, "kep", ""], "chief": [15, 0, "sef", ""], "fire": [31, 5, "itfaiye", "hortum"], "k9": [0, 4, "kep", ""]}

static func ozel(eylem: int, faz: float, esya: String, bas: String, gomlek: int, pantolon: int, ten: int) -> Color:
	return Color(eylem, fposmod(faz, TAU * 10), ESYA[esya] + BAS[bas] * 16, gomlek + pantolon * 32 + ten * 256)

## Tek figürlük düğüm: portre ve karakol avlusu için.
static func figur_dugum(tip: String, eylem := DUR, no := 0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = figur(true)
	mm.instance_count = 1
	mm.set_instance_color(0, Color(1, 1, 1, eylem + .97))
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var b: Array = BIRIM[tip]
	mm.set_instance_custom_data(0, ozel(eylem, no * 1.7, b[3], b[2], b[0], b[1], no % 3))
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
			for i in 3: b.koni(0, .7 + i * .85, 0, 1.25 - i * .28, 1.5, Color("2b7a6d"), 7, Color("f4fbff"))
		else:
			b.koni(0, 1.9, 0, 1.35, 1.5, Color("7cc23c"), 8)
			b.koni(0, 1.9, 0, 1.35, -1.0, Color("4a9c33"), 8)
		_bellek[ad] = b.bitir()
	return _bellek[ad]

static func dag() -> ArrayMesh:
	if not _bellek.has("d"):
		var b := Kurucu.new()
		b.koni(0, 0, 0, 1, 1.5, Color("6c86a3"), 6, Color("f7fcff"))
		_bellek.d = b.bitir()
	return _bellek.d

static func bina(tur: int) -> ArrayMesh:
	var ad := "b%d" % tur
	if _bellek.has(ad): return _bellek[ad]
	var b := Kurucu.new()
	var renk: Color = [Color("f1a93c"), Color("f4f1ea"), Color("4d9ad1"), Color("e4775c"), Color("7fb8a4")][tur % 5]
	var kat: int = [2, 2, 5, 3, 3][tur % 5]
	var h := kat * 1.6 + .4
	b.kutu(0, 0, 0, 8.2, h, 4.4, renk)
	b.kutu(0, h, 0, 8.5, .25, 4.7, Color("dcebf7"))
	b.kutu(-2, h + .25, 0, 2, .6, 1.6, Color("9db2c6"))
	for i in kat:
		for x in 5:
			b.kutu(-3.2 + x * 1.6, .55 + i * 1.6, 0, 1.1, .95, 4.46, Color("2b5f86") if (i + x) % 3 else Color("7cc4e4"))
		b.kutu(0, .95 + i * 1.6, 0, 8.26, .12, 3.2, Color("2b5f86"))
	if tur % 5 == 1:
		for x in 8: b.kutu(-3.5 + x, 1.5, 2.6, 1.0, .1, 1.0, Color("e5484d") if x % 2 else Color("ffffff"))
	_bellek[ad] = b.bitir()
	return _bellek[ad]

static func konteyner(i: int) -> ArrayMesh:
	var ad := "c%d" % i
	if not _bellek.has(ad):
		var b := Kurucu.new()
		var r: Color = [Color("e5484d"), Color("2a86e8"), Color("ffb02e"), Color("18b397")][i % 4]
		b.kutu(0, 0, 0, 5.4, 2.2, 2.4, r)
		for j in 9: b.kutu(-2.4 + j * .6, .1, 0, .12, 2.0, 2.5, r.darkened(.18))
		_bellek[ad] = b.bitir()
	return _bellek[ad]

static func bariyer() -> ArrayMesh:
	if not _bellek.has("w"):
		var b := Kurucu.new()
		for i in 6: b.kutu(-2.5 + i, .35, 0, 1, .75, .22, Color("ffb02e") if i % 2 else Color("ffffff"))
		for x in [-2.6, 0, 2.6]: b.kutu(x, 0, 0, .3, .4, .9, Color("2a3f58"))
		_bellek.w = b.bitir()
	return _bellek.w

static func karakol(gel: Dictionary) -> ArrayMesh:
	var b := Kurucu.new()
	var ak := Color("f3f8fd")
	var mavi := Color("1f6fe0")
	var cam := Color("3f8ebc")
	b.kutu(0, 0, -4, 10.2, 9, 10, ak)
	b.kutu(0, 9, -4, 10.8, .45, 10.6, mavi)
	b.kutu(0, 9.45, -4, 9.6, .1, 9.6, Color("afc7dc"))
	b.kutu(0, 9.5, -5, 5, .7, 3.4, ak)
	for i in 5: b.kutu(-3.66 + i * 1.83, 6.1, 1.0, 1.5, 2.3, .12, cam)
	for s in [-1, 1]:
		b.kutu(s * 7.9, 0, -4, 6.2, 6.3, 7, ak)
		b.kutu(s * 7.9, 6.3, -4, 6.6, .45, 7.4, mavi)
		b.kutu(s * 7.9, 6.75, -4, 5.4, .1, 6.2, Color("557998"))
		for i in 4:
			b.kutu(s * 7.9 - 2.15 + i * 1.43, 4.2, -.5, 1.2, 1.5, .1, cam)
			b.kutu(s * 11.02, 4.2, -6.6 + i * 1.7, .06, 1.5, 1.2, cam)
		b.kutu(s * 7.9, 3.45, -.45, 6.3, .4, .3, mavi)
		b.kutu(s * 7.9, 0, -.5, 5.4, 3.2, .1, Color("7696b1"))
		for i in 6: b.kutu(s * 7.9, .3 + i * .5, -.45, 5.4, .08, .06, Color("4a6783"))
		b.kutu(s * 4.4, 0, 1.4, .9, 4.9, .9, ak)
	b.kutu(0, 0, 1.0, 8.6, 3.9, .14, cam)
	for i in 5: b.kutu(-4 + i * 2, 0, 1.06, .14, 3.9, .1, Color("e4f3ff"))
	b.kutu(0, 3.95, 1.6, 11, 2.2, 1.6, mavi)
	for j in 3: b.kutu(0, 0, 1.7 + j * .4, 8.4 + j * .5, .45 - j * .14, .5, Color("dbe8f4"))
	b.kutu(-3.6, 9.5, -7, .14, 5, .14, Color("465978"))
	b.kutu(-3.6, 14.4, -7, .3, .3, .3, Color("ff3247"))
	b.kutu(3, 9.5, -2, .14, 4.8, .14, Color("8196a9"))
	for i in gel.get("telsiz", 0): b.kutu(4.1 - i * 1.1, 9.5, -7.4, .8, .9, .3, Color("f4fbff"), .6)
	for i in gel.get("mali", 0): b.kutu(-4 + i * 1.1, 9.55, -2, .95, .12, 2.2, Color("1c4a83"))
	if gel.get("revir", 0) > 0:
		b.kutu(8, 6.8, -4, 4, 1.2 + gel.revir * .35, 2.4, ak)
		b.kutu(8, 7.2, -2.76, .8, .26, .05, Color("e0324a"))
		b.kutu(8, 6.93, -2.76, .26, .8, .05, Color("e0324a"))
	for i in gel.get("depo", 0): b.kutu(-10 + i * 1.4, 6.8, -3, 1.2, .8, 1.6, Color("5f8d6c"))
	if gel.get("kriz", 0) > 0: b.kutu(0, 10.2, -5, 4, 1 + gel.kriz * .4, 2.6, Color("63aed2"))
	return b.bitir()

