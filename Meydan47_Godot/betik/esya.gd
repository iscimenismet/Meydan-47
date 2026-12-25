class_name Esya
## Sokak eşyaları ve mekânların kenar düzeni. Her ağ bir kez üretilir, sahada toplu çizilir.
## Orta alan (yarıçap 11), kuzey-güney ekseni (|x| < 6) ve güneydeki park yeri boş kalır.

static var _b := {}
const DEMIR := Color("2b3238")
const METAL := Color("8f989f")
const AHSAP := Color("8a5c3a")
const TAS_ := Color("aaa69c")
const CICEK := ["d8483f", "e6b33c", "d77aa0", "e8e0d0", "8a6ac0", "e07a3a"]

static func _al(ad: String, f: Callable) -> ArrayMesh:
	if not _b.has(ad):
		var b := Modeller.Kurucu.new()
		b.agirlikli = true
		b.yum = .75
		f.call(b)
		_b[ad] = b.bitir(0, true)
	return _b[ad]

static func dort(b, p: Vector3, q: Vector3, r: Vector3, s: Vector3, c: Color, dis: Vector3) -> void:
	if (r - p).cross(q - p).dot(dis) >= 0: b.yuz(p, q, r, s, c)
	else: b.yuz(p, s, r, q, c)

## İki nokta arasında kesik koni.
static func sil(b, p: Vector3, q: Vector3, r0: float, r1: float, c: Color, n := 8, kap := true) -> void:
	var e := (q - p).normalized()
	var u := e.cross(Vector3.RIGHT if absf(e.x) < .8 else Vector3.UP).normalized()
	var w := e.cross(u)
	for i in n:
		var a := u * cos(TAU * i / n) + w * sin(TAU * i / n)
		var d := u * cos(TAU * (i + 1) / n) + w * sin(TAU * (i + 1) / n)
		dort(b, p + a * r0, p + d * r0, q + d * r1, q + a * r1, c, a + d)
		if kap and r1 > .01: dort(b, q, q + a * r1, q + d * r1, q + d * r1, c, e)
		if kap and r0 > .01 and p.y > .3: dort(b, p, p + a * r0, p + d * r0, p + d * r0, c, -e)

## Simit; e eksen yönü.
static func simit(b, m: Vector3, e: Vector3, R: float, r: float, c: Color, n := 14, k := 5) -> void:
	var u := e.cross(Vector3.RIGHT if absf(e.x) < .8 else Vector3.UP).normalized()
	var w := e.cross(u)
	for i in n:
		var a := u * cos(TAU * i / n) + w * sin(TAU * i / n)
		var d := u * cos(TAU * (i + 1) / n) + w * sin(TAU * (i + 1) / n)
		for j in k:
			var x := TAU * j / k
			var y := TAU * (j + 1) / k
			dort(b, m + a * (R + cos(x) * r) + e * sin(x) * r, m + d * (R + cos(x) * r) + e * sin(x) * r, m + d * (R + cos(y) * r) + e * sin(y) * r, m + a * (R + cos(y) * r) + e * sin(y) * r, c, a * cos((x + y) * .5) + e * sin((x + y) * .5))

static func hat(b, l: Array, r: float, c: Color, n := 6) -> void:
	for i in l.size() - 1: sil(b, l[i], l[i + 1], r, r, c, n, i == 0 or i == l.size() - 2)

# --- Aydınlatma, oturma, durak ------------------------------------------------

static func lamba(gece := false) -> ArrayMesh:
	return _al("lm%d" % int(gece), func(b):
		var d := Color("3d464d")
		sil(b, Vector3.ZERO, Vector3(0, .5, 0), .16, .12, d, 10)
		sil(b, Vector3(0, .5, 0), Vector3(0, 5.6, 0), .085, .05, d, 10)
		hat(b, [Vector3(0, 5.3, 0), Vector3(0, 5.75, .12), Vector3(0, 6.0, .45), Vector3(0, 6.08, .9)], .035, d)
		b.kutu(0, 6.02, 1.2, .26, .09, .78, d, .8)
		b.kutu(0, .7, .1, .12, .32, .04, d.lightened(.1))
		b.k = 2 if gece else 0
		b.kutu(0, 6.0, 1.22, .19, .025, .6, Color("ffe2a8") if gece else Color("e8e6da"))
		b.k = 0
	)

## Meydan feneri: döküm direk, iki küre.
static func fener(gece := false) -> ArrayMesh:
	return _al("fn%d" % int(gece), func(b):
		var d := Color("27332f")
		sil(b, Vector3.ZERO, Vector3(0, .22, 0), .24, .2, d, 10)
		sil(b, Vector3(0, .22, 0), Vector3(0, .8, 0), .13, .08, d, 10)
		sil(b, Vector3(0, .8, 0), Vector3(0, 3.4, 0), .055, .045, d, 8)
		simit(b, Vector3(0, .85, 0), Vector3.UP, .08, .03, d, 10, 4)
		for s in [-1, 1]:
			hat(b, [Vector3(0, 3.0, 0), Vector3(s * .25, 2.95, 0), Vector3(s * .5, 3.1, 0), Vector3(s * .52, 3.28, 0)], .025, d)
			sil(b, Vector3(s * .52, 3.26, 0), Vector3(s * .52, 3.34, 0), .1, .13, d, 8)
			b.k = 2 if gece else 0
			var c := Color("ffe9bd") if gece else Color("e9e8e0")
			for q in [[3.34, .12, 3.46, .19], [3.46, .19, 3.62, .17], [3.62, .17, 3.72, .05]]: sil(b, Vector3(s * .52, q[0], 0), Vector3(s * .52, q[2], 0), q[1], q[3], c, 10)
			b.k = 0
		sil(b, Vector3(0, 3.4, 0), Vector3(0, 3.62, 0), .05, .0, d, 8)
	)

static func bank() -> ArrayMesh:
	return _al("bn", func(b):
		for i in 5: b.kutu(0, .43 + .012 * absf(i - 2), -.2 + i * .1, 1.8, .035, .08, AHSAP.lightened(.04 * (i % 2)))
		for i in 4: b.kutu(0, .56 + i * .1, -.27 - i * .028, 1.8, .075, .035, AHSAP.lightened(.04 * (i % 2)))
		for x in [-.72, 0, .72]:
			hat(b, [Vector3(x, 0, .24), Vector3(x, .4, .2), Vector3(x, .41, -.2), Vector3(x, .95, -.36)], .025, DEMIR, 5)
			hat(b, [Vector3(x, .4, -.18), Vector3(x, 0, -.32)], .025, DEMIR, 5)
		for x in [-.78, .78]: hat(b, [Vector3(x, .42, .2), Vector3(x, .64, .18), Vector3(x, .66, -.28)], .02, DEMIR, 5)
	)

static func durak() -> ArrayMesh:
	return _al("dr", func(b):
		var d := Color("39444c")
		for x in [-1.9, -.65, .65, 1.9]: b.kutu(x, 0, -.6, .07, 2.35, .07, d)
		for x in [-1.9, 1.9]: b.kutu(x, 0, .1, .07, 2.35, .07, d)
		b.kutu(0, 2.35, -.12, 4.3, .1, 1.7, d, .98)
		b.kutu(0, 2.45, -.12, 4.1, .04, 1.5, Color("c9d0d4"))
		b.kutu(0, 2.3, .74, 4.3, .2, .05, Color("1f5fa8"))
		b.k = 1
		for i in 3: b.kutu(-1.27 + i * 1.27, .25, -.6, 1.16, 1.95, .025, Color("6d8f9c"))
		b.kutu(-1.9, .25, -.25, .025, 1.9, .6, Color("6d8f9c"))
		b.k = 0
		b.kutu(1.9, .2, -.22, .14, 2.0, .92, d)     # ışıklı afiş
		for s in [-1, 1]:
			b.kutu(1.9 + s * .075, .32, -.22, .012, 1.76, .78, Color("e8a13a"))
			b.kutu(1.9 + s * .082, .5, -.22, .012, .5, .6, Color("b2322c"))
			b.kutu(1.9 + s * .082, 1.35, -.22, .012, .34, .56, Color("f3efe2"))
		for i in 4: b.kutu(-.35, .46, -.46 + i * .11, 2.3, .035, .09, AHSAP)
		for x in [-1.3, .6]: b.kutu(x, 0, -.3, .06, .46, .34, d)
		sil(b, Vector3(-2.35, 0, .5), Vector3(-2.35, 2.7, .5), .035, .035, METAL, 6)
		b.kutu(-2.35, 2.25, .5, .5, .5, .04, Color("1f5fa8"))
		b.kutu(-2.35, 2.36, .525, .3, .26, .01, Color("f3f5f6"))
	)

# --- Çöp, geri dönüşüm, dolap -------------------------------------------------

static func cop() -> ArrayMesh:
	return _al("cp", func(b):
		var r := Color("2f6f50")
		b.kutu(0, .2, 0, 1.75, .95, 1.0, r, 1.07)
		b.kutu(0, 1.15, 0, 1.92, .07, 1.14, r.darkened(.3))
		b.kutu(0, 1.22, -.08, 1.8, .15, .9, r.lightened(.06), .8)
		for x in [-.6, -.2, .2, .6]: b.kutu(x, .26, .5, .06, .84, .06, r.darkened(.16))
		for s in [-1, 1]:
			b.kutu(s * .98, .9, 0, .1, .08, .4, METAL)
			for z in [-.36, .36]: sil(b, Vector3(s * .66 - .04, .1, z), Vector3(s * .66 + .04, .1, z), .1, .1, Color("191c1f"), 8)
		b.kutu(0, .5, .535, .34, .34, .01, Color("e9ece6"))
	)

static func kova() -> ArrayMesh:
	return _al("kv", func(b):
		sil(b, Vector3(0, .1, 0), Vector3(0, .82, 0), .21, .25, Color("3b4a45"), 10)
		for i in 10: b.kutu(cos(i * TAU / 10) * .245, .16, sin(i * TAU / 10) * .245, .05, .6, .05, AHSAP, 1.0, i * TAU / 10)
		sil(b, Vector3.ZERO, Vector3(0, .1, 0), .1, .1, DEMIR, 6)
		simit(b, Vector3(0, .83, 0), Vector3.UP, .24, .025, DEMIR, 12, 4)
		sil(b, Vector3(0, 1.02, 0), Vector3(0, 1.1, 0), .27, .12, DEMIR, 10)
		for s in [-1, 1]: b.kutu(s * .23, .8, 0, .03, .25, .05, DEMIR)
	)

static func kumbara(i: int) -> ArrayMesh:
	return _al("km%d" % (i % 3), func(b):
		var r := Color(["2f7fb0", "3f8a4a", "d8a62e"][i % 3])
		for q in [[0, .5, .35, .62], [.35, .62, 1.0, .58], [1.0, .58, 1.35, .38], [1.35, .38, 1.48, .12]]: sil(b, Vector3(0, q[0], 0), Vector3(0, q[2], 0), q[1], q[3], r, 12)
		b.kutu(0, .92, .55, .36, .22, .08, Color("15181b"))
		b.kutu(0, .4, .61, .4, .36, .02, Color("eef1ee"))
		simit(b, Vector3(0, 1.52, 0), Vector3.BACK, .09, .02, METAL, 8, 4)
	)

static func trafo() -> ArrayMesh:
	return _al("tf", func(b):
		var r := Color("7d8a80")
		b.kutu(0, 0, 0, .95, .14, 1.9, TAS_)
		b.kutu(0, .14, 0, .8, 1.4, 1.7, r)
		b.kutu(0, 1.54, 0, .92, .08, 1.84, r.darkened(.15), .9)
		for s in [-1, 1]:
			for z in [-.42, .42]: b.kutu(s * .405, .2, z, .012, 1.26, .78, r.lightened(.07))
			for i in 5: for z in [-.42, .42]: b.kutu(s * .415, 1.0 + i * .06, z, .015, .025, .5, r.darkened(.4))
			b.kutu(s * .415, .55, -.42, .012, .26, .26, Color("e0b83a"))
			b.kutu(s * .42, .7, .06, .02, .2, .03, DEMIR)
	)

static func posta() -> ArrayMesh:
	return _al("ps", func(b):
		sil(b, Vector3.ZERO, Vector3(0, .5, 0), .05, .05, DEMIR, 6)
		b.kutu(0, .5, 0, .46, .62, .36, Color("d9a628"))
		b.kutu(0, 1.12, 0, .5, .1, .4, Color("b9861e"), .7)
		for s in [-1, 1]:
			b.kutu(0, .96, s * .185, .32, .05, .012, Color("22262b"))
			b.kutu(0, .64, s * .185, .26, .2, .01, Color("f3efe0"))
	)

# --- Levha, pano, baba --------------------------------------------------------

## 0 dur, 1 park yasağı, 2 yaya geçidi, 3 hız 50, 4 park, 5 ana yön
static func levha(i: int) -> ArrayMesh:
	return _al("lv%d" % (i % 6), func(b):
		sil(b, Vector3.ZERO, Vector3(0, 2.75, 0), .032, .032, METAL, 6)
		var disk := func(y: float, r: float, c: Color, z: float, n := 14):
			for j in n:
				var u := Vector3(cos(TAU * (j + .5) / n), sin(TAU * (j + .5) / n), 0) * r
				var w := Vector3(cos(TAU * (j + 1.5) / n), sin(TAU * (j + 1.5) / n), 0) * r
				var m := Vector3(0, y, z)
				dort(b, m, m + u, m + w, m + w, c, Vector3.BACK)
				if z < .05: dort(b, m - Vector3(0, 0, .02), m + u - Vector3(0, 0, .02), m + w - Vector3(0, 0, .02), m + w - Vector3(0, 0, .02), METAL, Vector3.FORWARD)
		var ak := Color("f2f4f4")
		var kz := Color("c4262c")
		var mv := Color("1c57a5")
		match i % 6:
			0:
				disk.call(2.45, .36, ak, .04, 8)
				disk.call(2.45, .33, kz, .045, 8)
				b.kutu(0, 2.38, .055, .44, .13, .01, ak)
			1:
				disk.call(2.45, .32, kz, .04)
				disk.call(2.45, .26, mv, .045)
				for q in 7: b.kutu(-.17 + q * .057, 2.6 - q * .057, .052, .085, .06, .008, kz)
			3:
				disk.call(2.45, .32, kz, .04)
				disk.call(2.45, .25, ak, .045)
				for q in [-.09, .09]:
					b.kutu(q, 2.33, .052, .12, .24, .006, Color("15181b"))
					b.kutu(q, 2.38, .056, .05, .14, .006, ak)
			_:
				b.kutu(0, 2.15, .035, .62, .62, .03, ak)
				b.kutu(0, 2.18, .045, .56, .56, .02, mv)
				if i % 6 == 2:
					b.yuz(Vector3(-.2, 2.26, .062), Vector3(0, 2.64, .062), Vector3(.2, 2.26, .062), Vector3(.2, 2.26, .062), ak)
					for q in 3: b.kutu(-.1 + q * .1, 2.27, .064, .045, .1, .004, mv)
				elif i % 6 == 4:
					b.kutu(-.08, 2.25, .06, .08, .42, .01, ak)
					b.kutu(.05, 2.44, .06, .22, .23, .01, ak)
					b.kutu(.05, 2.51, .067, .1, .09, .01, mv)
				else:
					b.kutu(0, 2.24, .06, .09, .34, .01, ak)
					b.yuz(Vector3(-.15, 2.5, .066), Vector3(0, 2.7, .066), Vector3(.15, 2.5, .066), Vector3(.15, 2.5, .066), ak)
	)

## Işıklı reklam panosu; afişler düz renk bloklarla çizilir.
static func pano(i: int) -> ArrayMesh:
	return _al("pn%d" % (i % 4), func(b):
		var d := Color("31393f")
		b.kutu(0, 0, 0, .5, .12, .34, d)
		b.kutu(0, .12, 0, .22, .6, .16, d)
		b.kutu(0, .7, 0, 1.4, 2.0, .2, d)
		for s in [-1, 1]:
			var z: float = s * .105
			var a: Array = [["e8a13a", "b2322c", "fff4dc"], ["1f6fa8", "f2d24a", "eaf4fa"], ["e9e4d8", "2f7a55", "d8483f"], ["3a2f55", "e0567a", "f4e6f0"]][i % 4]
			b.kutu(0, .8, z, 1.26, 1.8, .012, Color(a[0]))
			b.kutu(-.18, .95, z + s * .006, .7, .72, .012, Color(a[1]))
			b.kutu(.34, 1.15, z + s * .006, .3, .95, .012, Color(a[2]))
			for q in 3: b.kutu(-.1 + q * .02, 2.26 - q * .16, z + s * .006, .84 - q * .16, .08, .012, Color(a[2]))
	)

static func baba() -> ArrayMesh:
	return _al("bb", func(b):
		sil(b, Vector3.ZERO, Vector3(0, .08, 0), .13, .12, DEMIR, 8)
		sil(b, Vector3(0, .08, 0), Vector3(0, .78, 0), .075, .06, DEMIR, 8)
		sil(b, Vector3(0, .78, 0), Vector3(0, .92, 0), .085, .03, DEMIR, 8)
		sil(b, Vector3(0, .6, 0), Vector3(0, .69, 0), .072, .07, Color("e6e8e4"), 8, false)
	)

static func hidrant() -> ArrayMesh:
	return _al("hd", func(b):
		var r := Color("c0281f")
		sil(b, Vector3.ZERO, Vector3(0, .1, 0), .18, .18, r.darkened(.2), 8)
		sil(b, Vector3(0, .1, 0), Vector3(0, .72, 0), .11, .11, r, 8)
		sil(b, Vector3(0, .72, 0), Vector3(0, .9, 0), .15, .05, r, 8)
		for s in [-1, 1]: sil(b, Vector3(s * .08, .55, 0), Vector3(s * .24, .55, 0), .065, .07, METAL, 8)
		sil(b, Vector3(0, .42, .08), Vector3(0, .42, .22), .08, .085, METAL, 8)
	)

static func duba() -> ArrayMesh:
	return _al("db", func(b):
		var t := Color("e2622a")
		b.kutu(0, 0, 0, .4, .04, .4, Color("23272b"))
		for q in [[.04, .15, .28, .115, 0], [.28, .115, .42, .09, 1], [.42, .09, .54, .07, 0], [.54, .07, .64, .052, 1], [.64, .052, .74, .035, 0]]: sil(b, Vector3(0, q[0], 0), Vector3(0, q[2], 0), q[1], q[3], t if q[4] == 0 else Color("f0f1ee"), 10)
	)

# --- Bitki, su, anıt ----------------------------------------------------------

static func saksi(i := 0) -> ArrayMesh:
	return _al("sk%d" % (i % 3), func(b):
		sil(b, Vector3.ZERO, Vector3(0, .5, 0), .46, .66, TAS_, 14, false)
		simit(b, Vector3(0, .52, 0), Vector3.UP, .64, .05, TAS_.lightened(.08), 12, 3)
		sil(b, Vector3(0, .42, 0), Vector3(0, .46, 0), .62, .6, Color("4a3a2a"), 12)
		var r := RandomNumberGenerator.new()
		r.seed = i + 3
		for j in 18:
			var p := Vector2.from_angle(j * 2.4) * sqrt(j / 18.0) * .54
			var h := .2 + r.randf() * .16
			b.koni(p.x, .44, p.y, .1, h, Color("3f6b30").lightened(r.randf() * .16), 4)
			if j % 5 < 4:
				var c := Color(CICEK[(i * 2 + j % 2) % CICEK.size()])
				b.koni(p.x, .4 + h, p.y, .075, .07, c, 4)
	)

static func cesme(kuru := false) -> ArrayMesh:
	return _al("cs%d" % int(kuru), func(b):
		var t := Color("b7b0a2")
		var su := Color("4f93a8") if not kuru else Color("c9d8e2")
		for q in [[3.1, .16, 3.1], [2.85, .5, 2.75]]: sil(b, Vector3.ZERO, Vector3(0, q[1], 0), q[0], q[2], t, 24, q[1] < .3)
		sil(b, Vector3(0, .5, 0), Vector3(0, .58, 0), 2.86, 2.86, t.lightened(.07), 24, false)
		for i in 24:   # havuz dudağı
			var u := Vector3(cos(TAU * i / 24), 0, sin(TAU * i / 24))
			var w := Vector3(cos(TAU * (i + 1) / 24), 0, sin(TAU * (i + 1) / 24))
			var y := Vector3(0, .58, 0)
			dort(b, y + u * 2.86, y + w * 2.86, y + w * 2.5, y + u * 2.5, t.lightened(.1), Vector3.UP)
			dort(b, y + u * 2.5, y + w * 2.5, w * 2.5 + Vector3(0, .3, 0), u * 2.5 + Vector3(0, .3, 0), t.darkened(.2), -u)
		b.k = 1
		sil(b, Vector3(0, .3, 0), Vector3(0, .42, 0), 2.5, 2.5, su, 24)
		b.k = 0
		sil(b, Vector3(0, .3, 0), Vector3(0, 1.25, 0), .34, .22, t, 12)
		sil(b, Vector3(0, 1.25, 0), Vector3(0, 1.5, 0), .3, 1.15, t, 18)
		sil(b, Vector3(0, 1.5, 0), Vector3(0, 2.2, 0), .18, .12, t, 10)
		sil(b, Vector3(0, 2.2, 0), Vector3(0, 2.38, 0), .16, .56, t, 14)
		b.k = 1
		sil(b, Vector3(0, 1.49, 0), Vector3(0, 1.53, 0), 1.06, 1.06, su, 18)
		sil(b, Vector3(0, 2.36, 0), Vector3(0, 2.41, 0), .5, .5, su, 14)
		b.k = 0
		sil(b, Vector3(0, 2.38, 0), Vector3(0, 2.7, 0), .1, .02, t, 8)
		if not kuru:
			for i in 12:   # tastan dökülen su
				var e := Vector3(cos(TAU * i / 12), 0, sin(TAU * i / 12))
				hat(b, [e * 1.13 + Vector3(0, 1.5, 0), e * 1.26 + Vector3(0, 1.2, 0), e * 1.36 + Vector3(0, .42, 0)], .022, Color("cfe6ee"), 4)
	)

static func anit() -> ArrayMesh:
	return _al("an", func(b):
		var t := Color("a7a093")
		var g := Color("5a5f62")
		for q in [[5.2, .16], [4.4, .32], [3.6, .48]]: b.kutu(0, 0, 0, q[0], q[1], q[0], t)
		b.kutu(0, .48, 0, 1.9, .3, 1.9, g)
		b.kutu(0, .78, 0, 1.6, 2.2, 1.6, g.lightened(.06), .9)
		b.kutu(0, 2.98, 0, 1.75, .2, 1.75, g)
		for s in [-1, 1]:
			b.kutu(0, 1.35, s * .775, .9, .8, .03, Color("a98a4a"))
			for i in 4: b.kutu(0, 1.45 + i * .16, s * .795, .68, .05, .02, Color("6f5828"))
		# bayrak tutan tunç figür
		var z := Color("4d5a45")
		for s in [-1, 1]:
			sil(b, Vector3(s * .16, 3.18, 0), Vector3(s * .13, 4.05, 0), .12, .15, z, 8)
			b.kutu(s * .17, 3.18, .07, .2, .12, .4, z)
		b.kutu(0, 3.95, 0, .56, .95, .36, z, 1.12)
		sil(b, Vector3(0, 4.85, 0), Vector3(0, 5.0, 0), .1, .1, z, 8)
		for q in [[4.95, .1, 5.08, .17], [5.08, .17, 5.22, .16], [5.22, .16, 5.32, .07]]: sil(b, Vector3(0, q[0], 0), Vector3(0, q[2], 0), q[1], q[3], z, 8)
		hat(b, [Vector3(.3, 4.75, 0), Vector3(.55, 4.6, .2), Vector3(.6, 5.1, .35)], .085, z, 6)
		hat(b, [Vector3(-.3, 4.75, 0), Vector3(-.48, 4.3, .05), Vector3(-.4, 3.95, .2)], .085, z, 6)
		sil(b, Vector3(.62, 3.4, .36), Vector3(.62, 6.6, .36), .035, .03, z, 6)
		for i in 5:
			var x0 := .62 + i * .28
			dort(b, Vector3(x0, 6.5 - i * .03, .36 + sin(i * 1.3) * .1), Vector3(x0 + .28, 6.47 - i * .03, .36 + sin(i * 1.3 + 1.3) * .1), Vector3(x0 + .28, 5.6 - i * .03, .36 + sin(i * 1.3 + 1.3) * .1), Vector3(x0, 5.63 - i * .03, .36 + sin(i * 1.3) * .1), z, Vector3.BACK)
			dort(b, Vector3(x0, 6.5 - i * .03, .35 + sin(i * 1.3) * .1), Vector3(x0 + .28, 6.47 - i * .03, .35 + sin(i * 1.3 + 1.3) * .1), Vector3(x0 + .28, 5.6 - i * .03, .35 + sin(i * 1.3 + 1.3) * .1), Vector3(x0, 5.63 - i * .03, .35 + sin(i * 1.3) * .1), z, Vector3.FORWARD)
	)

static func bayrak(r := "c8202b") -> ArrayMesh:
	return _al("by" + r, func(b):
		b.kutu(0, 0, 0, .7, .22, .7, TAS_)
		sil(b, Vector3(0, .2, 0), Vector3(0, 8.6, 0), .07, .04, Color("d5dadd"), 8)
		sil(b, Vector3(0, 8.6, 0), Vector3(0, 8.75, 0), .08, .02, Color("d8b04a"), 8)
		var y := func(i: int) -> Vector3: return Vector3(.05 + i * .24, -.015 * i * i, sin(i * .95) * .16)
		for i in 9:
			for yuz_ in [1, -1]:
				var o := Vector3(0, 0, yuz_ * .006)
				dort(b, y.call(i) + o + Vector3(0, 8.4, 0), y.call(i + 1) + o + Vector3(0, 8.4, 0), y.call(i + 1) + o + Vector3(0, 7.0, 0), y.call(i) + o + Vector3(0, 7.0, 0), Color(r), Vector3(0, 0, yuz_))
	)

# --- Esnaf ---------------------------------------------------------------------

static func masa(i: int) -> ArrayMesh:
	return _al("ms%d" % (i % 3), func(b):
		var t := Color(["b23a34", "2f6f8f", "d9a23a"][i % 3])
		sil(b, Vector3.ZERO, Vector3(0, .05, 0), .3, .28, DEMIR, 10)
		sil(b, Vector3(0, .05, 0), Vector3(0, .72, 0), .04, .04, DEMIR, 6)
		sil(b, Vector3(0, .72, 0), Vector3(0, .76, 0), .46, .46, Color("d9cdb4"), 14)
		for j in 3:
			var p := Vector2.from_angle(j * 2.1 + .5) * .25
			sil(b, Vector3(p.x, .76, p.y), Vector3(p.x, .84, p.y), .025, .035, Color("c8542a"), 6)
		for j in 4:
			var a := TAU * j / 4 + .4 + i
			var m := Vector2.from_angle(a) * .92
			b.kutu(m.x, .43, m.y, .42, .04, .42, AHSAP, 1.0, a)
			var ar := Vector2.from_angle(a) * 1.13
			b.kutu(ar.x, .47, ar.y, .035, .42, .4, AHSAP.darkened(.1), 1.0, a)
			for s in [-1, 1]: for q in [-1, 1]:
				var c := m + Vector2(s * .17, q * .17).rotated(a)
				b.kutu(c.x, 0, c.y, .035, .43, .035, DEMIR, 1.0, a)
		if i % 3 != 2:
			sil(b, Vector3(0, .7, 0), Vector3(0, 2.55, 0), .03, .03, Color("e4ddcc"), 6)
			for j in 8:
				var u := Vector3(cos(TAU * j / 8), 0, sin(TAU * j / 8)) * 1.55
				var w := Vector3(cos(TAU * (j + 1) / 8), 0, sin(TAU * (j + 1) / 8)) * 1.55
				var c := t if j % 2 else Color("eee6d6")
				dort(b, Vector3(0, 2.62, 0), u + Vector3(0, 2.1, 0), w + Vector3(0, 2.1, 0), w + Vector3(0, 2.1, 0), c, Vector3.UP)
				dort(b, u + Vector3(0, 2.1, 0), w + Vector3(0, 2.1, 0), w + Vector3(0, 1.93, 0), u + Vector3(0, 1.93, 0), c, u + w)
	)

static func bufe(i := 0) -> ArrayMesh:
	return _al("bf%d" % (i % 2), func(b):
		var r := Color("2d6a58") if i % 2 == 0 else Color("a83a2e")
		b.kutu(0, 0, 0, 3.0, .14, 2.3, TAS_)
		b.kutu(0, .14, -.1, 2.8, .95, 2.0, r)
		b.k = 1
		b.kutu(0, 1.09, -.1, 2.6, 1.15, 1.8, Color("3a5560"))
		b.k = 0
		for x in [-1.35, 1.35]: for z in [-1.05, .85]: b.kutu(x, 1.05, z, .1, 1.25, .1, r.darkened(.2))
		b.kutu(0, 2.24, -.1, 3.2, .34, 2.4, r)
		b.kutu(0, 2.58, -.1, 2.9, .1, 2.1, r.darkened(.25))
		b.kutu(0, 2.3, 1.12, 2.4, .2, .03, Color("f4e9c8"))
		b.kutu(0, 1.02, 1.0, 2.7, .06, .42, Color("cfc7b4"))
		for j in 9: b.kutu(-1.15 + j * .29, .3 + (j % 2) * .02, .93, .22, .5, .04, Color(["d8483f", "e6b33c", "4f8fc0", "eee6d6", "7aa04a"][j % 5]))
		for j in 8: b.kutu(-1.1 + j * .31, 1.08, 1.0, .2, .16, .22, Color(["e07a3a", "c9d04a", "d8483f", "7ac0d0"][j % 4]))
		for j in 7: dort(b, Vector3(-1.5 + j * .43, 2.28, 1.12), Vector3(-1.07 + j * .43, 2.28, 1.12), Vector3(-1.07 + j * .43, 1.95, 1.95), Vector3(-1.5 + j * .43, 1.95, 1.95), r if j % 2 else Color("eee6d6"), Vector3.UP)
		b.kutu(1.75, 0, .4, .55, 1.5, .5, Color("c9d3d8"))      # içecek dolabı
		b.k = 1
		b.kutu(1.75, .3, .66, .45, 1.05, .02, Color("4a7f9a"))
		b.k = 0
	)

static func simitci() -> ArrayMesh:
	return _al("sm", func(b):
		var r := Color("b8322a")
		b.kutu(0, .55, 0, 1.5, .4, .8, r)
		b.kutu(0, .66, .41, 1.2, .14, .02, Color("f0d48a"))
		b.k = 1
		b.kutu(0, .95, 0, 1.42, .55, .74, Color("a9c4c8"))
		b.k = 0
		for j in 10: simit(b, Vector3(-.52 + (j % 5) * .26, 1.0 + (j / 5) * .16, .1 - (j / 5) * .2), Vector3.UP, .085, .03, Color("a8682a"), 8, 4)
		b.kutu(0, 1.5, 0, 1.6, .06, .9, r)
		for x in [-.72, .72]: for z in [-.38, .38]: b.kutu(x, .95, z, .04, .56, .04, Color("d8b04a"))
		for s in [-1, 1]:
			simit(b, Vector3(s * .66, .36, .44), Vector3.BACK, .33, .03, Color("1b1e21"), 14, 4)
			for q in 4: sil(b, Vector3(s * .66, .36, .44) - Vector3(cos(q * PI / 4), sin(q * PI / 4), 0) * .32, Vector3(s * .66, .36, .44) + Vector3(cos(q * PI / 4), sin(q * PI / 4), 0) * .32, .009, .009, METAL, 4, false)
		hat(b, [Vector3(-.75, .8, 0), Vector3(-1.15, .9, 0)], .02, METAL)
	)

# --- İki teker ------------------------------------------------------------------

static func bisiklet(i: int) -> ArrayMesh:
	return _al("bs%d" % (i % 3), func(b):
		var r := Color(["c8382f", "2f6fb0", "2f8a5a"][i % 3])
		for z in [-.52, .52]:
			simit(b, Vector3(0, .34, z), Vector3.RIGHT, .32, .022, Color("17191b"), 14, 4)
			for q in 4: sil(b, Vector3(0, .34, z) - Vector3(0, sin(q * PI / 4), cos(q * PI / 4)) * .31, Vector3(0, .34, z) + Vector3(0, sin(q * PI / 4), cos(q * PI / 4)) * .31, .005, .005, METAL, 3, false)
		for q in [[Vector3(0, .34, .52), Vector3(0, .32, .06)], [Vector3(0, .32, .06), Vector3(0, .82, .2)], [Vector3(0, .32, .06), Vector3(0, .8, -.34)], [Vector3(0, .8, .19), Vector3(0, .84, -.34)], [Vector3(0, .34, .52), Vector3(0, .8, .19)], [Vector3(0, .92, -.32), Vector3(0, .34, -.52)]]: sil(b, q[0], q[1], .018, .018, r, 5)
		hat(b, [Vector3(-.24, .98, -.24), Vector3(-.2, 1.0, -.36), Vector3(.2, 1.0, -.36), Vector3(.24, .98, -.24)], .014, DEMIR, 5)
		b.kutu(0, .86, .22, .12, .06, .26, Color("1b1d1f"), .8)
		simit(b, Vector3(.03, .32, .06), Vector3.RIGHT, .08, .012, METAL, 8, 3)
	)

static func aski() -> ArrayMesh:
	return _al("as", func(b):
		for i in 4: hat(b, [Vector3(-.3, 0, -1.2 + i * .8), Vector3(-.3, .7, -1.2 + i * .8), Vector3(0, .82, -1.2 + i * .8), Vector3(.3, .7, -1.2 + i * .8), Vector3(.3, 0, -1.2 + i * .8)], .025, METAL, 6)
	)

static func motosiklet(i: int) -> ArrayMesh:
	return _al("mt%d" % (i % 3), func(b):
		var r := Color(["d8d5cc", "b8322a", "3a6f8f"][i % 3])
		for z in [-.62, .62]:
			simit(b, Vector3(0, .25, z), Vector3.RIGHT, .19, .06, Color("17191b"), 12, 5)
			sil(b, Vector3(-.03, .25, z), Vector3(.03, .25, z), .13, .13, METAL, 8)
		b.kutu(0, .3, -.02, .3, .08, .6, DEMIR)
		b.kutu(0, .32, .42, .32, .42, .7, r, .86)
		b.kutu(0, .74, .4, .28, .1, .74, Color("1d1f22"), .9)
		b.kutu(0, .3, -.44, .36, .55, .1, r, .8)
		sil(b, Vector3(0, .25, -.64), Vector3(0, 1.0, -.4), .035, .03, DEMIR, 6)
		b.kutu(0, .84, -.42, .26, .2, .16, r, .8)
		b.kutu(0, .88, -.505, .14, .1, .02, Color("f2efdc"))
		b.kutu(0, .46, -.64, .13, .05, .4, r)
		hat(b, [Vector3(-.32, 1.06, -.26), Vector3(-.12, 1.04, -.38), Vector3(.12, 1.04, -.38), Vector3(.32, 1.06, -.26)], .016, DEMIR, 5)
		for s in [-1, 1]: b.kutu(s * .26, 1.16, -.36, .12, .08, .02, DEMIR)
		b.kutu(0, .84, .84, .36, .3, .34, Color("d8a62e") if i % 3 == 0 else DEMIR)
		b.kutu(0, .56, .79, .16, .08, .02, Color("a81f1c"))
	)

# --- Köy, sanayi, liman ----------------------------------------------------------

## Ahşap elektrik direği; teller komşu direğe L boyunda sarkar.
static func direk(L := 0.0) -> ArrayMesh:
	return _al("dk%d" % int(L), func(b):
		var a := Color("5c4632")
		sil(b, Vector3.ZERO, Vector3(0, 8.0, 0), .15, .1, a, 8)
		for y in [7.1, 7.6]:
			b.kutu(0, y, 0, 1.7, .1, .1, a)
			for x in [-.75, -.3, .3, .75]: sil(b, Vector3(x, y + .1, 0), Vector3(x, y + .24, 0), .04, .05, Color("b9c4c0"), 6)
		sil(b, Vector3(.24, 5.6, 0), Vector3(.24, 6.5, 0), .2, .2, Color("7d868a"), 10)
		if L > 0: for x in [-.75, -.3, .3, .75]:
			for i in 6:
				var y := func(t: float) -> float: return 7.84 - sin(PI * t) * .7
				var p := Vector3(x, y.call(i / 6.0), L * i / 6.0)
				var q := Vector3(x, y.call((i + 1) / 6.0), L * (i + 1) / 6.0)
				sil(b, p, q, .014, .014, Color("1c1f22"), 3, false)
	)

static func varil(i: int) -> ArrayMesh:
	return _al("vr%d" % (i % 3), func(b):
		var r := Color(["2f5f96", "a8382f", "4d6b4a"][i % 3])
		sil(b, Vector3.ZERO, Vector3(0, .9, 0), .3, .3, r, 12)
		for y in [.02, .3, .6, .88]: simit(b, Vector3(0, y, 0), Vector3.UP, .3, .018, r.darkened(.15), 12, 4)
		sil(b, Vector3(.15, .9, 0), Vector3(.15, .94, 0), .05, .05, DEMIR, 6)
	)

static func makara() -> ArrayMesh:
	return _al("mk", func(b):
		for x in [-.42, .42]: sil(b, Vector3(x - .04, .7, 0), Vector3(x + .04, .7, 0), .7, .7, Color("a07c4e"), 16)
		sil(b, Vector3(-.4, .7, 0), Vector3(.4, .7, 0), .42, .42, Color("23272b"), 14, false)
	)

static func forklift() -> ArrayMesh:
	return _al("fk", func(b):
		var s := Color("dca428")
		b.kutu(0, .32, .1, 1.05, .55, 1.6, s, .95)
		b.kutu(0, .3, .95, 1.05, .85, .4, DEMIR, .92)
		b.kutu(0, .87, .35, .55, .3, .55, Color("1d1f22"))
		b.kutu(0, 1.15, .62, .5, .5, .12, Color("1d1f22"))
		for x in [-.46, .46]:
			hat(b, [Vector3(x, .85, -.55), Vector3(x, 2.05, -.3), Vector3(x, 2.1, .7), Vector3(x, 1.1, .95)], .035, DEMIR, 5)
			b.kutu(x * .8, .1, -.85, .1, 2.3, .12, METAL.darkened(.3))
			b.kutu(x * .6, .12, -1.45, .12, .05, 1.1, METAL)
			for z in [-.5, .75]: sil(b, Vector3(x * 1.05 - .1, .3, z), Vector3(x * 1.05 + .1, .3, z), .3, .3, Color("17191b"), 12)
		b.kutu(0, 2.08, .2, .98, .05, 1.1, DEMIR)
		b.kutu(0, .45, -.93, .85, .5, .05, METAL.darkened(.2))
		hat(b, [Vector3(0, .9, -.3), Vector3(0, 1.3, -.1)], .025, DEMIR)
		simit(b, Vector3(0, 1.32, -.08), Vector3(0, .8, .5).normalized(), .15, .02, DEMIR, 10, 4)
	)

static func odun() -> ArrayMesh:
	return _al("od", func(b):
		for j in 5: for i in 7 - j: sil(b, Vector3(-.9 + i * .3 + j * .15, .15 + j * .26, -.55), Vector3(-.9 + i * .3 + j * .15, .15 + j * .26, .55), .145, .145, Color("7a5638").lightened(.06 * ((i + j) % 3)), 8)
	)

# --- Düzen -----------------------------------------------------------------------

## Mekânın kenarlarını doldurur. ekle(ağ, yer, açı, ölçek) sahanın toplu çizim listesidir.
static func donat(m: String, ekle: Callable, gece: bool, kar: bool) -> void:
	var bir := Vector3.ONE
	var K := func(g: Mesh, x: float, z: float, aci := 0.0, o := 1.0): ekle.call(g, Vector2(x, z), aci, bir * o)
	var kent := m in ["meydan", "carsi", "stadyum", "gar", "avm", "mahalle", "banka", "otopark"]
	var is_ := m in ["sanayi", "konteyner", "depo", "fabrika", "hurda", "santiye", "rihtim"]
	var kir := m in ["koy", "yayla", "ciftlik", "dagev"]
	if not kir and m != "rihtim":
		for s in [-1, 1]:
			K.call(trafo(), s * 24.7, -6.4)
			K.call(posta(), s * 24.4, 15.8, PI / 2)
			K.call(pano(int(s > 0) + m.length()), s * 24.4, 19.0, PI / 2)
			K.call(levha(4), s * 24.6, 8.6, 0.0)
			K.call(hidrant(), s * 24.7, 3.0)
			K.call(levha(2 if s > 0 else 1), s * 6.6, -22.2, 0.0)
			K.call(levha(0 if s > 0 else 3), s * 6.6, 22.6, PI)
			K.call(cop(), s * 23.6, -21.4, 0.0)
	if kent:
		for s in [-1, 1]:
			for i in 9: K.call(baba(), s * 25.25, -20 + i * 2.1)
			for z in [-8.4, 1.8]: K.call(kova(), s * (12.0 if z < 0 else 23.0), z)
			for i in 3: K.call(kumbara(i), s * 24.2, -1.0 - i * 1.5, PI / 2 * -s)
			if m != "avm" and m != "otopark":
				K.call(aski(), s * 21.4, 1.2, PI / 2)
				for i in 4: if (i + int(s > 0)) % 4: K.call(bisiklet(i + int(s > 0)), s * 21.4 + (-1.2 + i * .8), 1.25, .1 * (i % 2))
	match m:
		"meydan":
			K.call(cesme(kar), -15.6, -14.4)
			K.call(anit(), 15.6, -14.4)
			for i in 3: K.call(bayrak("c8202b" if i == 1 else "e9e6dc"), 13.2 + i * 2.4, -18.6)
			for i in 6:
				var a := TAU * i / 6 + .5
				K.call(saksi(i), -15.6 + cos(a) * 4.6, -14.4 + sin(a) * 4.6)
			for s in [-1, 1]:
				for z in [-19.6, -9.0]: for x in [9.4, 21.6]: K.call(fener(gece), s * x, z)
				for i in 3: K.call(bank(), s * (11.6 + i * 4.0), -20.8 if s < 0 else -10.2, 0.0 if s > 0 else 0.0)
				K.call(saksi(1), s * 11.8, 1.6)
			K.call(bufe(0), 21.6, -20.0)
			K.call(simitci(), -9.2, -9.6, .3)
			for i in 3: K.call(masa(i), -21.6 + (i % 2) * 2.6, -20.2 + i * .9 - (i % 2) * .2)
			for i in 3: K.call(motosiklet(i), 23.2, -8.6 + i * 1.0, PI / 2 + .1 * i)
		"carsi":
			for s in [-1, 1]:
				for i in 3: K.call(masa(i + int(s > 0)), s * (13.2 + i * 3.6), -7.8 + (i % 2) * .6, i * .7)
				for z in [-14.8, -20.2]: K.call(fener(gece), s * 10.6, z)
				for i in 4: K.call(saksi(i), s * 8.6, -20.6 + i * 3.4)
				for i in 2: K.call(odun() if false else _sandik(i), s * (23.4 - i * 1.4), -14.8, i * .4)
			K.call(simitci(), 9.4, -8.4, -.3)
			for i in 4: K.call(motosiklet(i), -23.4, -9.6 - i * .95, -PI / 2 + .08 * i)
		"stadyum":
			for s in [-1, 1]:
				K.call(bufe(1), s * 20.6, -20.0)
				K.call(simitci(), s * 9.6, -16.6, s * .4)
				for i in 3: K.call(bayrak(["c8202b", "2a5fa8", "e9e6dc"][i]), s * (10.6 + i * 5.2), -8.6)
				for i in 5: K.call(baba(), s * (7.4 + i * 1.5), -21.9)
				for i in 2: K.call(pano(i + 1), s * (17.4 + i * 3.4), -10.6)
			for i in 6: K.call(duba(), 8.6 + i * .9, -9.2)
		"gar":
			for s in [-1, 1]:
				for i in 3: K.call(bank(), s * (9.8 + i * 4.6), -8.0 if i != 1 else -19.6, PI)
				for x in [8.6, 21.8]: K.call(fener(gece), s * x, -20.4)
				for i in 2: K.call(saksi(i), s * (11.8 + i * 9.4), -20.8)
				K.call(pano(int(s > 0)), s * 18.6, -8.4)
			K.call(bufe(0), -22.6, -9.0)
			K.call(simitci(), 9.0, -8.8, -.2)
			for i in 3: K.call(kumbara(i), 15.6 + i * 1.3, -20.8)
		"avm", "otopark", "banka":
			for s in [-1, 1]:
				for i in range(int(m == "banka"), 4): K.call(saksi(i), s * (9.2 + i * 4.2), -21.9)
				for i in 2: K.call(bank(), s * (11.3 + i * 8.4), -21.8)
				for z in [-9.6, 2.0]: K.call(fener(gece), s * 11.8, z)
			for i in 4: K.call(motosiklet(i), 23.2, -7.6 + i * 1.0, PI / 2)
			K.call(levha(4), -11.6, -10.8)
		"mahalle":
			for s in [-1, 1]:
				K.call(fener(gece), s * 11.4, -9.0)
				K.call(fener(gece), s * 11.4, 2.4)
				for i in 2: K.call(bank(), s * 10.9, -13.4 - i * 4.4, PI / 2 * -s)
				for i in 2: K.call(saksi(i), s * 7.6, -21.4 + i * 3.0)
			for i in 3: K.call(masa(i + 1), -9.0 - (i % 2) * 2.6, -6.0 + i * 1.5, i)
			for i in 3: K.call(motosiklet(i), 13.0 + i * 1.0, -6.8, .1)
			for i in 2: K.call(direk(18.0), -25.0, -20 + i * 18)
			K.call(bufe(1), 22.0, -4.2, -PI / 2)
		"park", "sahne":
			for s in [-1, 1]:
				for z in [-19.4, -8.6, 3.2]: K.call(fener(gece), s * 5.0 if m == "park" else s * 11.6, z)
				for z in [-14.0, 1.0]: K.call(kova(), s * 5.2 if m == "park" else s * 12.2, z)
				for i in 3: K.call(saksi(i), s * 9.4, -8.4 - i * 5.0)
			K.call(simitci(), 6.6, -11.6, -.3)
			if m == "park": K.call(cesme(kar), -16.2, -10.4, 0.0, .8)   # göletin ortasındaki fıskiye
			else: for i in 4: K.call(masa(i), 14.0 + (i % 2) * 3.4, -2.6 + (i / 2) * 3.2)
		"kavsak", "benzinlik":
			for s in [-1, 1]:
				for i in 5: K.call(baba(), s * 11.2, -12.6 - i * 1.5) if m == "kavsak" else null
				K.call(levha(3), s * 11.2, 11.2, PI)
				K.call(levha(5), s * 11.4, -9.4)
				K.call(pano(int(s > 0) + 2), s * 21.6, -10.8 if m == "kavsak" else 5.0)
			for i in 6: K.call(duba(), -9.4 + i * .1, -4.6 + i * 1.7)
			if m == "benzinlik":
				for i in 3: K.call(varil(i), -9.6 - i * .7, -22.4)
				K.call(kova(), -12.0, -12.0)
		"rihtim":
			for s in [-1, 1]:
				for i in 3: K.call(varil(i + int(s > 0)), s * (22.6 + (i % 2) * .7), -4.0 - i * .6)
				for z in [-19.0, -4.0]: K.call(lamba(gece), s * 24.4, z, PI / 2 * -s)
				for i in 2: K.call(bank(), s * (10.0 + i * 4.4), -19.0, PI)
				K.call(cop(), s * 23.8, 4.4, PI / 2)
			K.call(forklift(), 12.6, -7.6, -.7)
			K.call(makara(), -13.0, -13.0, .5)
			for i in 6: K.call(duba(), -9.4, -16.8 + i * 1.8)
			_kasa(K, 21.6, 1.6)
		"konteyner", "depo":
			K.call(forklift(), -10.4, -5.4, .8)
			K.call(forklift(), 21.4, -7.6, -2.2)
			for s in [-1, 1]:
				for i in 4: K.call(varil(i), s * (22.8 + (i % 2) * .7), -4.4 - (i / 2) * .7)
				for z in [-9.6, 4.0]: K.call(lamba(gece), s * 24.6, z, PI / 2 * -s)
				for i in 5: K.call(duba(), s * 8.6, -8.4 - i * 2.4)
			K.call(makara(), 22.8, -10.1, .3)
			_kasa(K, -21.8, -6.6)
		"sanayi", "fabrika", "hurda", "santiye":
			if m == "sanayi": K.call(forklift(), 9.6, -14.4, 2.4)
			for s in [-1, 1]:
				for i in 3: K.call(varil(i + int(s > 0)), s * (23.4 - (i % 2) * .7), 4.2 + i * .62)
				for z in [-9.6, 1.6]: K.call(lamba(gece), s * 24.8, z, PI / 2 * -s)
				K.call(makara(), s * 23.6, -4.8, .4 * s)
			for i in 2: K.call(direk(18.0), -25.4, -20 + i * 18)
			_kasa(K, 20.8, -6.0)
		"koy", "ciftlik", "dagev", "yayla":
			for i in 2: K.call(direk(18.0), 25.6, -20 + i * 18)
			K.call(odun(), -21.6, -5.4, .2)
			K.call(odun(), 20.8, -14.6, -.4)
			for i in 3: K.call(varil(i), 22.4 + (i % 2) * .7, 1.2 + i * .6)
			if m == "koy":
				for i in 3: K.call(masa(2), -11.8 - (i % 2) * 2.4, -4.6 - i * 1.3, i)
				K.call(bayrak(), 11.6, -13.6)
				K.call(saksi(2), 11.8, -6.4)

## Sokak kaldırımı: yan -1 batı, 1 doğu; m bina parselinin ortası. Yol (|x| < 6.5) ve yaya şeridi (|x| > 9.6)
## boş kalır. Parselin ortası durak, ağaç ya da tezgâhındır; buradaki eşya kuzey ucuna (u) dizilir.
static func kaldirim(tema: String, ekle: Callable, yan: int, m: float, i: int, gece: bool) -> void:
	var bir := Vector3.ONE
	var aci: float = PI / 2 if yan < 0 else -PI / 2
	var K := func(g: Mesh, x: float, z: float, a := 0.0): ekle.call(g, Vector2(yan * x, z), a, bir)
	if tema in ["cadde", "carsi"]:
		var u := m - 2.8
		var guney := i % 4 != 1 and (tema == "carsi" or i % 3 == 2)
		for q in 3: if (i + q) % 4: K.call(baba(), 6.95, m - 3.0 + q * 2.6)
		if i % 3 == 0: K.call(levha(i / 3 + (1 if yan > 0 else 0)), 7.0, m + 3.6, 0.0)
		if i % 5 == 2: K.call(hidrant(), 7.0, m + 1.2)
		if tema == "cadde" and i % 6 == 0: return
		match (i + (4 if yan > 0 else 0)) % 6:
			0:
				for q in 1 + int(guney and i % 3 > 0): K.call(masa(i + q), 8.0, u + q * 5.6, q * .8)
			1:
				for q in 3: K.call(motosiklet(q + i), 7.9, u - .95 + q * .95, aci + .06 * q)
			2:
				K.call(aski(), 8.2, u)
				for q in 3: K.call(bisiklet(q), 8.2, u - .8 + q * .8, PI / 2)
			3: K.call(bufe(i), 8.3, u, aci)
			4:
				K.call(pano(i), 7.7, u)
				K.call(kova(), 7.7, u + 1.2)
			5:
				K.call(simitci(), 8.0, u, aci + .2)
				if guney: K.call(trafo(), 8.0, u + 5.4)
	elif tema == "liman":
		for q in 2 + i % 3: K.call(varil(i + q), 7.6 + (q % 2) * .66, m - 1.4 + q * .55)
		if i % 3 == 1: K.call(makara(), 8.0, m - 3.0, .4)
		if i % 4 == 2 and yan > 0: K.call(forklift(), 15.0, m + 4.6, 1.2)
		if i % 4 == 3: _kasa(func(g: Mesh, x: float, z: float, a := 0.0): K.call(g, x, z, a), 7.5, m + 3.4)
	elif tema == "koy":
		if i % 3 == 0: K.call(odun(), 8.0, m, aci)
		if i % 4 == 1 and yan > 0: K.call(direk(17.6), 7.4, m)
		if i % 3 == 2: K.call(varil(i), 7.8, m + 1.4)

## Kuşatılan binanın önündeki meydan: kenar boyunca fener, baba, oturma ve iki çeşme.
static func avlu(ekle: Callable, gece: bool, kar: bool) -> void:
	var bir := Vector3.ONE
	var K := func(g: Mesh, x: float, z: float, a := 0.0, o := 1.0): ekle.call(g, Vector2(x, z), a, bir * o)
	for s in [-1, 1]:
		for i in 6: K.call(fener(gece), s * 31.6, -20.0 + i * 8.6)
		for i in 15: if absf(-23.4 + i * 3.3 + .5) > 6: K.call(baba(), s * 33.6, -23.4 + i * 3.3)
		for i in [2]:   # öteki iki takımın yeri araç sırası
			K.call(bank(), s * 30.6, -15.6 + i * 17.2, -PI / 2 * s)
			K.call(saksi(i), s * 30.6, -12.6 + i * 17.2)
			K.call(saksi(i + 1), s * 30.6, -18.6 + i * 17.2)
		K.call(cesme(kar), s * 16.6, -20.0, 0.0, .7)
		K.call(pano(int(s > 0)), s * 29.0, 24.8, .3 * s)
		K.call(kova(), s * 28.2, -8.8)
		K.call(trafo(), s * 32.2, 23.0)
		K.call(durak(), s * 23.0, 25.2, PI)

static func _sandik(i: int) -> ArrayMesh:
	return _al("sd%d" % (i % 2), func(b):
		for j in 3:
			var a := .1 * (j - 1)
			for y in 3: b.kutu(j * .08, j * .34 + y * .1, 0, 1.0, .08, .62, Color("a67c4c").darkened(.05 * ((y + j) % 3)), 1.0, a)
			for q in 6: b.kutu(-.38 + q * .15 + j * .08, j * .34 + .26, -.1 + (q % 2) * .2, .15, .1, .2, Color(["c9463a", "e09a34", "5f9a3e"][(i + j) % 3]), .7, a)
	)

static func _kasa(K: Callable, x: float, z: float) -> void:
	for i in 3: K.call(_al("ks", func(b):
		b.kutu(0, 0, 0, 1.2, .14, 1.0, Color("8a6a44"))
		b.kutu(0, .14, 0, 1.1, .85, .9, Color("a8845a"))
		for s in [-1, 1]: for q in [-.42, .42]: b.kutu(q, .16, s * .46, .12, .82, .03, Color("8a6a44"))
		for s in [-1, 1]: b.kutu(0, .5, s * .47, 1.1, .12, .03, Color("8a6a44"))
	), x + (i % 2) * 1.4, z - i * 1.15, .1 * i)
