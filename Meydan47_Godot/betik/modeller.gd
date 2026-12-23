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

## 0 boya, 1 cam, 2 ışık
static func malzeme(tur := 0) -> ShaderMaterial:
	if not _mat.has(tur):
		var sh := Shader.new()
		sh.code = ISIK if tur == 2 else GENEL
		var m := ShaderMaterial.new()
		m.shader = sh
		if tur == 1:
			m.set_shader_parameter("puruz", .12)
			m.set_shader_parameter("parlak", .8)
		_mat[tur] = m
	return _mat[tur]

class Kurucu:
	var katman := [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
	var dolu := [false, false, false]
	var k := 0           # etkin yüzey: 0 boya, 1 cam, 2 ışık
	var uv := Vector2.ZERO
	func _init() -> void: for s in katman: s.begin(Mesh.PRIMITIVE_TRIANGLES)
	func yuz(a: Vector3, b: Vector3, c: Vector3, d: Vector3, renk: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		var st: SurfaceTool = katman[k]
		dolu[k] = true
		for p in [a, b, c, a, c, d]:
			st.set_uv(uv)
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
	func tekerlek(x: float, z: float, r: float) -> void:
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
			var g := Color("c9d4de") if i % 2 else Color("6f8090")
			if s > 0:
				yuz(y[0], y[1], y[2], y[3], Color("10161e"))
				yuz(j[0], j[1], j[2], j[3], g)
			else:
				yuz(y[3], y[2], y[1], y[0], Color("10161e"))
				yuz(j[3], j[2], j[1], j[0], g)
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
	func bitir() -> ArrayMesh:
		var m := ArrayMesh.new()
		for i in 3:
			if not dolu[i]: continue
			katman[i].commit(m)
			m.surface_set_material(m.get_surface_count() - 1, Modeller.malzeme(i))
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
				b.kutu(s * .66, .44, z * .66, .72, .03, .72, Color("9fb4c7"), 1.0, .4)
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
		b.tekerlek(.06, -.78, .38)
		b.tekerlek(-.06, -.78, .38)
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
					b.kutu(0, H - .2, z - .4, .8, .35, .9, Color("28476b"), .8)
					b.kutu(0, H + .02, z - 1.5, .2, .2, 1.8, gri)
					b.kutu(0, H - .02, z - 2.4, .3, .28, .3, koyu)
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
					b.kutu(0, 1.45, z + bl * .28, 1.5, .5, 1.5, koyu, .8)
					for s in [-1, 1]:
						b.kutu(s * .42, 2.35, -.2, .1, .28, L * .92, Color("eef3f7"))
						b.kutu(s * .32, 2.6, -.5, .08, .2, L * .85, gri)
					for i in 16: b.kutu(0, 2.42, -L * .44 + i * L * .057, .84, .07, .08, gri)
					b.kutu(0, 2.1, -L * .5 - .1, 1.1, .75, .8, Color("dfe7ee"))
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
				b.tekerlek(s * (W * .5 - .06), z * L, r)
		b.kutu(0, .3, -L * .5 - .04, W * .98, .22, .16, koyu)
		b.kutu(0, .3, L * .5 + .04, W * .98, .22, .16, koyu)
		b.kutu(0, .58, -L * .5 - .01, W * .42, .22, .05, Color("0f1824"))
		b.kutu(0, .36, -L * .5 - .13, .52, .13, .02, Color("eef3f7"))
		b.k = 2
		for s in [-1, 1]:
			b.kutu(s * W * .37, .6, -L * .5 - .02, .34, .17, .06, Color("fff6cf"))
			b.kutu(s * W * .4, .66, L * .5 + .01, .22, .24, .05, Color("e02330"))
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
	_bellek[k] = b.bitir()
	return _bellek[k]

## Araç ağı ve üzerindeki yazılar.
static func arac_dugum(k: int) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	d.mesh = arac(k)
	if not ARAC.has(k) or ARAC[k][7] == "": return d
	var a: Array = ARAC[k]
	var acik := Color(a[3]).get_luminance() > .55
	var sed: bool = a[6] in ["sedan", "suv"]
	for s in [-1, 1]:
		var l := _yazi(a[7], Color("123a86") if acik and not k in [21, 27, 90] else (Color("c81f33") if acik else Color.WHITE), .0048 if sed else .0068)
		l.position = Vector3(s * (a[1] * .5 + .035), 1.24 if not sed and a[6] != "minibus" and a[6] != "zirh" else (.86 if a[6] == "sedan" else 1.14), .55 if not sed else .1)
		if a[6] in ["otobus"]: l.position.y = 1.08
		l.rotation.y = s * PI / 2
		d.add_child(l)
	if a[6] in ["otobus", "minibus", "kamyon", "komuta", "itfaiye"]:
		var l := _yazi(a[7], Color("123a86") if acik else Color.WHITE, .008)
		l.position = Vector3(0, a[2] + (.27 if a[6] == "otobus" else .06), a[0] * (.34 if a[6] == "minibus" else .3))
		l.rotation = Vector3(-PI / 2, 0, 0)
		d.add_child(l)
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

static func pervane() -> ArrayMesh:
	if not _bellek.has("p"):
		var b := Kurucu.new()
		b.kutu(0, 0, 0, 7.6, .06, .3, Color("24364a"))
		b.kutu(0, 0, 0, .3, .06, 7.6, Color("24364a"))
		_bellek.p = b.bitir()
	return _bellek.p

# --- Animasyonlu figür -------------------------------------------------------
# Tek ağ, kemik yerine köşe kimlikleri: UV.x = parça, UV.y = boya türü, UV2.x = takılı eşya grubu.
# Hareketi gölgelendirici hesaplar; bu yüzden yüzlerce kişi tek çizimle canlanır.
enum { DUR, YURU, KALKAN, COP, NISAN, TESLIM, SAKIN, TEDAVI, FIRLAT, KAVGA, YATIS, KELEPCE, HORTUM, ANONS, YUMRUK, COMEL, TRAFIK, TASI, KELEPCE_YURU }
const ESYA := {"": 0, "cop": 1, "tufek": 2, "kalkan": 3, "megafon": 4, "hortum": 5, "canta": 6, "tas": 7, "isaret": 8}
const BAS := {"kep": 1, "kask": 2, "bere": 3, "itfaiye": 4, "kisa": 5, "uzun": 6, "bere2": 7, "baret": 8, "sef": 9}
const BOYA := ["1557c9", "24384f", "2b3a4c", "d8342f", "e3ee35", "12b89d", "2f7fe0", "66793a", "159c86", "f0982a", "f4f7fb", "c9d92a", "37c79f", "ff7a2b", "3d6fa8", "16305c",
	"e23a38", "f08a24", "c22e50", "4f7fae", "f2b632", "7a5bc0", "3f9b6c", "d9dee6", "8a4b3a", "2d3446", "5b2333", "e06a9a", "b8c94a", "6b7f93", "9a2f3a", "f6c531"]
const PANTOLON := ["16294a", "23324a", "3b4a63", "5a4a3c", "2b2f38", "c2a878", "55702f", "2a2a2e"]
const TEN := ["ffd3a0", "e8b07c", "c68a58", "8d5a3a"]

const FIGUR := """shader_type spatial;
uniform vec3 boya[32];
uniform vec3 pant[8];
uniform vec3 ten[4];
varying vec3 renk;
vec3 dx(vec3 p, vec3 o, float a){ p -= o; float c = cos(a), s = sin(a); return vec3(p.x, c*p.y - s*p.z, s*p.y + c*p.z) + o; }
vec3 dz(vec3 p, vec3 o, float a){ p -= o; float c = cos(a), s = sin(a); return vec3(c*p.x - s*p.y, s*p.x + c*p.y, p.z) + o; }
vec3 dy(vec3 p, float a){ float c = cos(a), s = sin(a); return vec3(c*p.x + s*p.z, p.y, -s*p.x + c*p.z); }
void vertex(){
 int ey = int(INSTANCE_CUSTOM.x + .5);
 float f = INSTANCE_CUSTOM.y;
 int es = int(INSTANCE_CUSTOM.z + .5);
 int w = int(INSTANCE_CUSTOM.w + .5);
 int esya = es & 15, bas = es >> 4;
 int parca = int(UV.x + .5), tur = int(UV.y + .5), grup = int(UV2.x + .5);
 vec3 p = VERTEX, n = NORMAL;
 if (grup > 0 && grup < 20 && grup != esya) p = vec3(0.0, .8, 0.0);
 if (grup >= 20 && grup - 20 != bas) p = vec3(0.0, .8, 0.0);
 float sn = sin(f), kl = .06, kr = .06, ka = -.12, kb = .12, el = .25, er = .25, ll = 0.0, lr = 0.0, dl = 0.0, dr = 0.0, eg = 0.0, alt = 0.0, don = 0.0, ks = 0.0;
 if (ey == 0) { kl = .05 + sn*.03; kr = .05 - sn*.03; ks = sin(f*.37)*.35; }
 if (ey == 1 || ey == 17 || ey == 18) { ll = sn*.75; lr = -sn*.75; dl = max(0.0, -cos(f))*.9; dr = max(0.0, cos(f))*.9; kl = -sn*.7; kr = sn*.7; el = .7; er = .7; eg = .08; alt = -abs(sn)*.03; }
 if (ey == 17) { kl = .9; kr = .9; el = .9; er = .9; }
 if (ey == 18) { kl = -.55; kr = -.55; el = .9; er = .9; ka = .35; kb = -.35; eg = .25; }
 if (esya == 2 && (ey == 1 || ey == 0)) { kl = .95; ka = .5; el = .7; kr = .55; er = 1.2; }
 if (ey == 2) { kl = 1.05 + sn*.12; el = .5; ka = .25; kr = .5; er = 1.1; ll = .35; lr = -.4; dl = .35; dr = .3; eg = .16 + sn*.05; alt = -.07; }
 if (ey == 3) { float v = fract(f*.22); float h = v < .55 ? smoothstep(0.0, .55, v) : 1.0 - smoothstep(.55, .75, v); kr = .6 + h*2.1; er = .5 + h*.7; kl = .7; el = 1.0; ll = .4; lr = -.35; dl = .3; eg = .22 - h*.25; don = .3 - h*.6; alt = -.05; }
 if (ey == 4) { kl = 1.2; ka = .5; el = .4; kr = .95; er = .7; kb = .1; ll = .3; lr = -.3; dl = .25; eg = .06; don = -.15; alt = -.04; }
 if (ey == 5) { kl = 2.75 + sn*.06; kr = 2.75 - sn*.06; ka = -.3; kb = .3; el = .35; er = .35; }
 if (ey == 6) { kl = 1.15 + sn*.22; kr = 1.15 + sin(f + 1.2)*.22; el = .45; er = .45; ka = .15; kb = -.15; ll = .12; lr = -.12; ks = sn*.2; }
 if (ey == 7) { alt = -.42; ll = 1.45; dl = 1.6; lr = -.15; dr = 1.55; eg = .55; kl = 1.0 + sn*.16; kr = 1.0 + sn*.16; el = .15; er = .15; ka = .3; kb = -.3; }
 if (ey == 8) { float v = clamp(f, 0.0, 1.0); kr = v < .5 ? mix(-.4, 2.9, v*2.0) : mix(2.9, .5, (v - .5)*2.0); er = .5; kl = .9; el = .3; ll = .5*v; lr = -.45; eg = mix(-.2, .3, v); don = mix(.5, -.4, v); }
 if (ey == 9 || ey == 14) { float a = sin(f*1.3), b = sin(f*1.3 + 3.14); kl = 1.0 + max(0.0, a)*.7; el = 1.5 - max(0.0, a)*1.4; kr = 1.0 + max(0.0, b)*.7; er = 1.5 - max(0.0, b)*1.4; ka = .2; kb = -.2; ll = .35; lr = -.3; dl = .3; dr = .2; don = a*.28; eg = .12; alt = -.05 + abs(a)*.02; }
 if (ey == 14) { kl = 2.6 + sn*.35; kr = .3; el = .3; er = .5; don = 0.0; ll = sin(f*.8)*.5; lr = -ll; }
 if (ey == 11) { alt = -.46; ll = .1; dl = 1.65; lr = .1; dr = 1.65; kl = -.55; kr = -.55; el = .9; er = .9; ka = .35; kb = -.35; eg = .2; ks = .0; }
 if (ey == 12) { kl = 1.0; kr = .95; el = .5; er = .85; ka = .55; ll = .4; lr = -.4; dl = .3; eg = .12 + sn*.02; alt = -.05; }
 if (ey == 13) { kr = 1.9; er = 1.5; kb = -.25; kl = .8 + sn*.3; el = .8; ks = sn*.12; }
 if (ey == 15) { alt = -.5; ll = 1.7; dl = 2.1; lr = 1.5; dr = 2.0; eg = .7; kl = 2.5; kr = 2.5; el = 2.0; er = 2.0; ka = .3; kb = -.3; }
 if (ey == 16) { kr = 1.5 + sin(f*.8)*1.1; er = .35; kl = 1.5; ka = -.9; el = .1; ks = sin(f*.5)*.5; }
 if (esya == 3 && (ey < 5 || ey == 6 || ey == 8)) { kl = 1.0 + sn*.04; el = .55; ka = .02; }
 vec3 oL = vec3(-.3, 1.14, 0.0), oR = vec3(.3, 1.14, 0.0), dL = vec3(-.33, .87, 0.0), dR = vec3(.33, .87, 0.0);
 vec3 kL = vec3(-.13, .66, 0.0), kR = vec3(.13, .66, 0.0), zL = vec3(-.14, .35, 0.0), zR = vec3(.14, .35, 0.0);
 if (parca == 6) { p = dx(p, dL, el); n = dx(n, vec3(0.0), el); }
 if (parca == 7) { p = dx(p, dR, er); n = dx(n, vec3(0.0), er); }
 if (parca == 3 || parca == 6) { p = dz(dx(p, oL, kl), oL, ka); n = dz(dx(n, vec3(0.0), kl), vec3(0.0), ka); }
 if (parca == 4 || parca == 7) { p = dz(dx(p, oR, kr), oR, kb); n = dz(dx(n, vec3(0.0), kr), vec3(0.0), kb); }
 if (parca == 8) { p = dx(p, zL, -dl); n = dx(n, vec3(0.0), -dl); }
 if (parca == 9) { p = dx(p, zR, -dr); n = dx(n, vec3(0.0), -dr); }
 if (parca == 1 || parca == 8) { p = dx(p, kL, ll); n = dx(n, vec3(0.0), ll); }
 if (parca == 2 || parca == 9) { p = dx(p, kR, lr); n = dx(n, vec3(0.0), lr); }
 if (parca == 5) { p = dy(p, ks); n = dy(n, ks); }
 bool ust = parca == 0 || (parca >= 3 && parca <= 7);
 if (ust) { p = dy(p, don); n = dy(n, don); p = dx(p, vec3(0.0, .66, 0.0), eg*-1.0); n = dx(n, vec3(0.0), -eg); }
 p.y += alt;
 if (ey == 10) { p = vec3(p.x, .16 - p.z*.8, -(p.y - .8)); n = vec3(n.x, -n.z, -n.y); }
 VERTEX = p; NORMAL = normalize(n);
 vec3 k = COLOR.rgb;
 if (tur == 1) k *= boya[w & 31];
 if (tur == 2) k *= pant[(w >> 5) & 7];
 if (tur == 3) k *= ten[(w >> 8) & 3];
 renk = pow(k, vec3(1.75));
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
	return Color(eylem, faz, ESYA[esya] + BAS[bas] * 16, gomlek + pantolon * 32 + ten * 256)

## Tek figürlük düğüm: portre ve karakol avlusu için.
static func figur_dugum(tip: String, eylem := DUR, no := 0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = figur(true)
	mm.instance_count = 1
	mm.set_instance_color(0, Color.WHITE)
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var b: Array = BIRIM[tip]
	mm.set_instance_custom_data(0, ozel(eylem, no * 1.7, b[3], b[2], b[0], b[1], no % 3))
	var d := MultiMeshInstance3D.new()
	d.multimesh = mm
	return d

static func kopek() -> ArrayMesh:
	if not _bellek.has("k9"):
		var b := Kurucu.new()
		var g := Color("7a5230")
		var s := Color("2a1d14")
		b.kutu(0, .36, 0, .24, .26, .7, g, .85)
		b.kutu(0, .4, .02, .26, .2, .42, Color("1557c9"), .95)
		b.kutu(0, .56, -.4, .2, .22, .24, g, .85)
		b.kutu(0, .56, -.56, .12, .12, .18, s)
		for x in [-1, 1]:
			b.kutu(x * .07, .77, -.36, .06, .13, .05, s, .4)
			for z in [-.26, .26]: b.kutu(x * .08, 0, z, .07, .38, .08, s)
		b.kutu(0, .5, .42, .06, .06, .3, s)
		_bellek.k9 = b.bitir()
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

