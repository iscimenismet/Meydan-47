class_name Araclar
## Araç gövdeleri. Kesitlerden örülen düz yüzeyli gövdeler, cam, kapı, tampon ve donanım ayrıntıları.
## Ön taraf -z yönüdür. Ölçü ve renkler Modeller.ARAC tablosundadır.

const KOYU := Color("18222f")
const SIYAH := Color("0d131b")
const GRI := Color("8d9dac")
const CAM := Color("234a66")
const ACIK := Color("dfe7ee")

## Yarım kesitleri (x >= 0, alttan üste) z boyunca örer. Yan ve üst yüzeyleri döndürür.
static func orgu(b, ks: Array, renk: Color, tavan := Color.TRANSPARENT) -> Dictionary:
	var c := {"yan": [], "ust": []}
	var t := tavan if tavan.a > 0 else renk.lightened(.05)
	for i in ks.size() - 1:
		var a: Array = ks[i]
		var d: Array = ks[i + 1]
		var ya := []
		for j in a[1].size() - 1:
			var q := [_n(a, j), _n(d, j), _n(d, j + 1), _n(a, j + 1)]
			ya.append(q)
			for s in [1, -1]: _dort(b, q, renk.darkened(.1) if j == 0 else renk, s)
		c.yan.append(ya)
		var m: int = a[1].size() - 1
		var u := [_a(_n(a, m)), _a(_n(d, m)), _n(d, m), _n(a, m)]
		c.ust.append(u)
		_dort(b, u, t, 1, Vector3.UP)
		_dort(b, [_a(_n(a, 0)), _a(_n(d, 0)), _n(d, 0), _n(a, 0)], KOYU, 1, Vector3.DOWN)
	for uc in [[ks[0], Vector3.FORWARD], [ks[-1], Vector3.BACK]]:
		for j in uc[0][1].size() - 1: _dort(b, [_a(_n(uc[0], j)), _n(uc[0], j), _n(uc[0], j + 1), _a(_n(uc[0], j + 1))], renk.darkened(.04), 1, uc[1])
	return c

static func _n(k: Array, j: int) -> Vector3: return Vector3(k[1][j][0], k[1][j][1], k[0])
static func _a(p: Vector3) -> Vector3: return Vector3(-p.x, p.y, p.z)

## Dışa bakan dörtgen. s = -1 karşı yana aynalar.
static func _dort(b, q: Array, renk: Color, s := 1, dis := Vector3.ZERO) -> void:
	var p := q.map(func(v): return v if s > 0 else _a(v))
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if n.length() < .00001: n = (p[3] - p[0]).cross(p[2] - p[0])
	if n.length() < .00001: return
	var o: Vector3 = (p[0] + p[1] + p[2] + p[3]) * .25
	if dis == Vector3.ZERO: dis = Vector3(o.x, (o.y - 1.0) * .4, o.z * .02) if absf(o.x) > .05 else Vector3(0, o.y - .9, o.z * .4)
	if n.dot(dis) < 0: p.reverse()
	b.yuz(p[0], p[1], p[2], p[3], renk)

## Yüzey üstüne kabartma: u boyuna, v yukarı oran. kal dışa taşma.
static func yama(b, q: Array, u0: float, u1: float, v0: float, v1: float, kal: float, renk: Color, kat := 0, iki := true) -> void:
	var f := func(u: float, v: float) -> Vector3: return q[0].lerp(q[1], u).lerp(q[3].lerp(q[2], u), v)
	var p := [f.call(u0, v0), f.call(u1, v0), f.call(u1, v1), f.call(u0, v1)]
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
	var o: Vector3 = (p[0] + p[2]) * .5
	if n.dot(Vector3(o.x, (o.y - 1.0) * .4, 0) if absf(o.x) > .05 else Vector3(0, o.y - .9, o.z * .4)) < 0: n = -n
	var d := p.map(func(v): return v + n * kal)
	b.k = kat
	for s in ([1, -1] if iki else [1]):
		_dort(b, d, renk, s, n if s > 0 else _a(n))
		if kal > .02 and kat == 0:
			for i in 4:
				var w := (i + 1) % 4
				var yon: Vector3 = (p[i] + p[w]) * .5 - o
				_dort(b, [p[i], p[w], d[w], d[i]], renk.darkened(.12), s, yon if s > 0 else _a(yon))
	b.k = 0

## Çerçeveli cam. cer çerçeve kalınlığı (metre).
static func cam(b, q: Array, u0: float, u1: float, v0: float, v1: float, cer := .035, iki := true, kal := .016, renk := CAM) -> void:
	var du: float = cer / maxf(.1, q[0].distance_to(q[1]))
	var dv: float = cer / maxf(.1, q[0].distance_to(q[3]))
	yama(b, q, u0, u1, v0, v1, kal, SIYAH, 0, iki)
	yama(b, q, u0 + du, u1 - du, v0 + dv, v1 - dv, kal + .008, renk, 1, iki)

## Cam önü tel kafes.
static func kafes(b, q: Array, u0: float, u1: float, v0: float, v1: float, nu: int, nv: int, iki := true) -> void:
	var lu: float = q[0].distance_to(q[1])
	var lv: float = maxf(.1, q[0].distance_to(q[3]))
	for i in nu + 1:
		var u := lerpf(u0, u1, float(i) / nu)
		yama(b, q, u - .011 / lu, u + .011 / lu, v0, v1, .05, GRI, 0, iki)
	for i in nv + 1:
		var v := lerpf(v0, v1, float(i) / nv)
		yama(b, q, u0, u1, v - .011 / lv, v + .011 / lv, .05, GRI, 0, iki)

## Far: çerçeve, gündüz ışığı şeridi, iki mercek, sarı sinyal.
static func far(b, x: float, y: float, z: float, w := .3, h := .16) -> void:
	for s in [-1, 1]:
		b.kutu(s * x, y - .03, z + .03, w + .07, h + .06, .1, SIYAH)
		b.kutu(s * x, y, z - .012, w, h, .03, Color("5a6878"))
		b.k = 2
		for i in 2: b.kutu(s * (x + (i - .5) * w * .42), y + h * .2, z - .03, w * .3, h * .62, .03, Color("fff6cf"), .9)
		b.kutu(s * x, y + .004, z - .03, w * .94, h * .13, .025, Color("f4fbff"))
		b.k = 0
		b.kutu(s * (x + w * .5 + .02), y + h * .1, z + .0, .045, h * .75, .07, Color("ff9a2e"))

## Stop: kırmızı fren, sarı sinyal, beyaz geri vites.
static func stop(b, x: float, y: float, z: float, w := .16, h := .3) -> void:
	for s in [-1, 1]: b.kutu(s * x, y - .02, z - .012, w + .04, h + .04, .06, SIYAH)
	b.k = 2
	b.uv = Vector2(5, 0)
	for s in [-1, 1]:
		if h >= w: b.kutu(s * x, y + h * .34, z, w, h * .66, .06, Color("e02330"))
		else: b.kutu(s * (x + w * .17), y, z, w * .66, h, .06, Color("e02330"))
	b.uv = Vector2.ZERO
	b.k = 0
	for s in [-1, 1]:
		if h >= w:
			b.kutu(s * x, y + h * .17, z, w, h * .15, .06, Color("ff9a2e"))
			b.kutu(s * x, y, z, w, h * .15, .06, Color("e9eef2"))
		else:
			b.kutu(s * (x - w * .25), y, z, w * .14, h, .06, Color("ff9a2e"))
			b.kutu(s * (x - w * .42), y, z, w * .14, h, .06, Color("e9eef2"))

## Plaka: mavi bant ve koyu karakter izleri. yon -1 ön, 1 arka.
static func plaka(b, y: float, z: float, yon: int, w := .52) -> void:
	b.kutu(0, y - .012, z, w + .04, .154, .02, SIYAH)
	b.kutu(0, y, z + yon * .008, w, .13, .02, Color("f4f7fa"))
	b.kutu(yon * w * .44, y, z + yon * .011, w * .11, .13, .02, Color("1d4fc0"))
	for i in 7:
		if i in [2, 4]: continue
		b.kutu(yon * (w * .3 - i * w * .11), y + .03, z + yon * .012, w * .07, .07, .02, Color("1a222d"))

static func izgara(b, y: float, z: float, w: float, h: float, n := 4) -> void:
	b.kutu(0, y, z, w, h, .05, SIYAH)
	for i in n: b.kutu(0, y + (i + .5) * h / n - .012, z - .02, w * .94, .024, .04, GRI)

static func ayna(b, x: float, y: float, z: float, h := .17) -> void:
	for s in [-1, 1]:
		b.kutu(s * (x + .06), y + .03, z, .14, .035, .05, SIYAH)
		b.kutu(s * (x + .15), y - .02, z, .09, h, .13, SIYAH, .9)
		b.kutu(s * (x + .15), y - .02 + h * .35, z - .07, .07, .025, .02, Color("ff9a2e"))
		b.k = 1
		b.kutu(s * (x + .15), y, z + .068, .07, h * .78, .012, Color("7fa9c4"))
		b.k = 0

static func teker(b, W: float, zs: Array, r: float, zirh := false, renk := KOYU) -> void:
	for i in zs.size():
		for s in [-1, 1]:
			var z: float = zs[i]
			var x: float = s * (W * .5 + .018)
			var m := []
			for j in 11: m.append(Vector3(x, r + sin(PI * j / 10) * r * 1.2, z + cos(PI * j / 10) * r * 1.2 * -s))
			b.levha(m, SIYAH)
			# çamurluk dudağı
			var n := 4 if zirh else 8
			var ek := .13 if zirh else .045
			for j in n:
				var a := PI * (j + 0.0) / n
				var c := PI * (j + 1.0) / n
				var f := func(aci: float, k: float, dx: float) -> Vector3: return Vector3(s * (W * .5 + dx), r + sin(aci) * r * k, z + cos(aci) * r * k)
				var o := (a + c) * .5
				_dort(b, [f.call(a, 1.2, 0), f.call(c, 1.2, 0), f.call(c, 1.24, ek), f.call(a, 1.24, ek)], renk.darkened(.25), 1, Vector3(0, -sin(o), -cos(o)))
				_dort(b, [f.call(a, 1.24, ek), f.call(c, 1.24, ek), f.call(c, 1.36, ek * .7), f.call(a, 1.36, ek * .7)], renk, 1, Vector3(s, .2, 0))
				_dort(b, [f.call(a, 1.36, ek * .7), f.call(c, 1.36, ek * .7), f.call(c, 1.38, -.34 if zirh else 0.0), f.call(a, 1.38, -.34 if zirh else 0.0)], renk.lightened(.08), 1, Vector3(0, sin(o), cos(o)))
			b.jant = [Color("55606b"), Color("2a323b")] if zirh else [Color("d5dfe8"), Color("4c5a69")]
			b.tekerlek(s * (W * .5 - (.02 if zirh else .06)), z, r, i == 0 or (zs.size() == 4 and i == 1), zirh)
			# paçalık
			b.kutu(s * (W * .5 - .1), r * .35, z + r * 1.3, .22, r * .95, .025, SIYAH)

## Binek, arazi ve panelvan gövdesi.
static func binek(b, L: float, W: float, H: float, g: Color, o: Dictionary) -> Dictionary:
	var w := W * .5
	var alt: float = o.alt
	var bel: float = o.bel
	var k0: float = o.burun
	var k1: float = o.kaput
	var kes := func(z: float, e: float, y: float) -> Array: return [z * L, [[w * e * .9, alt], [w * e, alt + .16], [w * e, y - .1], [w * e * .9, y]]]
	var arka: float = o.get("bagaj", bel - .03)
	var gv := orgu(b, [kes.call(-.5, .84, k0 - .12), kes.call(-.475, .95, k0), kes.call(o.z[0], 1.0, k1), kes.call(o.z[3], 1.0, bel), kes.call(.475, .985, arka), kes.call(.5, .93, arka - .14)], g)
	var ka := func(z: float, y: float, e: float) -> Array: return [z * L, [[w * .93, bel - .06], [w * .93 * e, y]]]
	var t: float = o.tavan
	var sr := orgu(b, [ka.call(o.z[0], k1 + .01, 1.0), ka.call(o.z[1], H - .05, t * 1.02), ka.call(o.z[1] + .05, H, t), ka.call(o.z[2] - .04, H, t), ka.call(o.z[2], H - .05, t * 1.02), ka.call(o.z[3], bel, 1.0)], g)
	cam(b, sr.ust[0], .1, .93, .05, .95, .04, false)
	if o.get("arka_cam", true): cam(b, sr.ust[4] if o.z[3] - o.z[2] > .03 else [Vector3(-w * .7, bel + .05, o.z[3] * L), Vector3(w * .7, bel + .05, o.z[3] * L), Vector3(w * .66, H - .25, o.z[2] * L), Vector3(-w * .66, H - .25, o.z[2] * L)], .1, .9, .08, .92, .04, false)
	# yan camlar tek düz yüzey üstünde: ön direk eğimiyle birlikte
	var q := [Vector3(w * .93, bel - .04, lerpf(o.z[0], o.z[1], .12) * L), Vector3(w * .93, bel - .04, o.z[3] * L), Vector3(w * .93 * t * 1.01, H - .05, o.z[2] * L), Vector3(w * .93 * t * 1.01, H - .05, o.z[1] * L)]
	for c in o.cam: cam(b, q, c[0], c[1], .12, .88, .035)
	for z in o.kapi:
		b.kutu(w + .004, alt + .1, z * L, .012, bel - alt - .16, .022, KOYU)
		b.kutu(-w - .004, alt + .1, z * L, .012, bel - alt - .16, .022, KOYU)
		for s in [-1, 1]: b.kutu(s * (w + .02), bel - .17, z * L - .16, .03, .035, .17, SIYAH)
	# marşpiyel, tamponlar
	for s in [-1, 1]: b.kutu(s * (w - .03), alt - .03, 0, .1, .13, L * .46, KOYU)
	var kt: Color = o.get("tampon", KOYU)
	b.kutu(0, alt, -L * .5 - .02, W * .94, .24, .18, kt, .95)
	b.kutu(0, alt, L * .5 + .02, W * .94, .24, .16, kt, .95)
	izgara(b, k0 - .3, -L * .5 - .01, W * .42, .16, 3)
	plaka(b, alt + .06, -L * .5 - .12, -1)
	plaka(b, alt + .3, L * .5 + .03, 1)
	far(b, W * .355, k0 - .28, -L * .492, .32, .15)
	stop(b, W * .4, arka - .32, L * .495, .24, .17)
	ayna(b, w * .97, bel + .02, (o.z[0] + .05) * L)
	# omuz ve etek çizgisi, kaput dikişleri, silecekler, su yolu, egzoz, yakıt kapağı
	for s in [-1, 1]:
		b.kutu(s * (w + .002), bel - .135, .0, .016, .018, L * .84, g.darkened(.28))
		b.kutu(s * (w + .002), alt + .13, .0, .018, .03, L * .44, SIYAH)
		var kz: float = (o.z[0] - .47) * .5
		_dort(b, [Vector3(s * w * .5 - .012, k0 + .012, -.465 * L), Vector3(s * w * .5 + .012, k0 + .012, -.465 * L), Vector3(s * w * .62 + .012, k1 + .012, (o.z[0] - .01) * L), Vector3(s * w * .62 - .012, k1 + .012, (o.z[0] - .01) * L)], g.darkened(.3), 1, Vector3.UP)
		b.kutu(s * w * .32, k1 + .035, (o.z[0] + .012) * L, .5, .02, .03, SIYAH, 1.0, s * .12)
		b.kutu(s * w * t * .93, H - .012, (o.z[1] + o.z[2]) * .5 * L, .035, .03, (o.z[2] - o.z[1]) * L * .9, SIYAH)
		b.kutu(s * W * .3, alt + .02, L * .5 + .1, .09, .06, .08, GRI)
		# sis farı ve reflektör
		b.kutu(s * W * .37, alt + .03, -L * .5 - .112, .17, .09, .02, SIYAH)
		b.kutu(s * W * .37, alt + .05, -L * .5 - .124, .09, .05, .012, Color("fff3c4"))
		b.kutu(s * W * .4, alt + .05, L * .5 + .102, .16, .035, .012, Color("d8232c"))
	b.kutu(w + .006, bel - .24, .375 * L, .012, .14, .15, g.darkened(.16))
	b.kutu(0, alt + .02, -L * .5 - .112, W * .4, .05, .02, SIYAH)
	for i in 3: b.kutu(0, k1 - .012 + i * .001, (o.z[0] - .025) * L - i * .05, W * .5, .02, .02, KOYU)
	return {"alt": gv, "sera": sr, "yan": q}

## Koruma demiri: devriye ve arazi araçlarında ön itme çubuğu.
static func demir(b, L: float, y: float, w: float) -> void:
	for s in [-1, 1]: b.kutu(s * w * .3, y, -L * .5 - .2, .07, .5, .09, SIYAH)
	for i in 2: b.kutu(0, y + .1 + i * .3, -L * .5 - .22, w * .74, .06, .07, SIYAH)

## Tavan sepeti ve üstündeki yük.
static func sepet(b, H: float, W: float, z: float, l: float, yuk := []) -> void:
	for s in [-1, 1]:
		b.kutu(s * W * .33, H + .1, z, .05, .06, l, SIYAH)
		for i in 3: b.kutu(s * W * .33, H - .02, z - l * .42 + i * l * .42, .05, .14, .05, SIYAH)
	for i in 6: b.kutu(0, H + .09, z - l * .48 + i * l * .19, W * .68, .035, .05, SIYAH)
	for i in yuk.size(): b.kutu(yuk[i][0], H + .13, z + yuk[i][1], yuk[i][2], yuk[i][3], yuk[i][4], Color(yuk[i][5]), .92)

## Zırhlı 4×4: V taban, kalın küçük camlar, tampon koçu, mazgal, kule.
static func zirhli(b, k: int, L: float, W: float, H: float, g: Color, ks: Color) -> void:
	var w := W * .5
	var g2 := g.darkened(.14)
	var bas := .86            # taban yüksekliği
	var kes := func(z: float, e: float, y0: float, y1: float, y2: float, us: float) -> Array: return [z * L, [[w * e * .34, bas - .22], [w * e * .86, bas + .06], [w * e, y0], [w * e, y1], [w * us, y2]]]
	var kp := 1.62
	var gv := orgu(b, [kes.call(-.5, .8, 1.02, 1.24, 1.36, .66), kes.call(-.46, .92, 1.08, 1.36, 1.5, .74), kes.call(-.23, 1.0, 1.1, 1.5, kp, .82)], g)
	var kb := orgu(b, [kes.call(-.235, 1.0, 1.1, 1.52, kp + .02, .84), kes.call(-.165, 1.0, 1.1, 1.62, H - .04, .74), kes.call(.44, 1.0, 1.1, 1.62, H, .74), kes.call(.5, .97, 1.12, 1.6, H - .22, .74)], g, g.lightened(.1))
	# ön cam: iki parça kalın zırh cam
	var on: Array = kb.ust[0]
	for u in [[.05, .485], [.515, .95]]:
		var q := [on[0].lerp(on[3], u[0]), on[0].lerp(on[3], u[1]), on[1].lerp(on[2], u[1]), on[1].lerp(on[2], u[0])]
		cam(b, q, .02, .98, .1, .92, .07, false, .05, Color("2a5a70"))
	# yan yüzey: kapılar, camlar, mazgallar
	var y: Array = kb.yan[1][3]
	var a: Array = kb.yan[1][2]
	for x in [[.03, .24], [.27, .47]]:
		yama(b, a, x[0], x[1], .04, 1.0, .035, g.lightened(.04))
		yama(b, y, x[0], x[1], 0, .9, .035, g.lightened(.04))
		cam(b, y, x[0] + .025, x[1] - .025, .2, .8, .055, true, .06, Color("2a5a70"))
		for s in [-1, 1]:
			b.kutu(s * (w + .055), 1.42, lerpf(a[0].z, a[1].z, x[1] - .03), .05, .05, .2, SIYAH)
			for h in [1.2, 1.52]: b.kutu(s * (w + .05), h, lerpf(a[0].z, a[1].z, x[0]), .05, .09, .07, KOYU)
	for i in 3:
		var u := .53 + i * .155
		cam(b, y, u, u + .115, .3, .76, .05, true, .035, Color("2a5a70"))
		yama(b, a, u + .035, u + .08, .55, .82, .04, KOYU)
		yama(b, a, u + .048, u + .067, .62, .76, .055, SIYAH)
	# cıvata sıraları
	for i in 13:
		yama(b, a, .02 + i * .077, .03 + i * .077, .02, .08, .03, g2)
		yama(b, y, .02 + i * .077, .03 + i * .077, .93, .98, .03, g2)
	for s in [-1, 1]:
		b.kutu(s * (w - .02), .72, .02 * L, .2, .06, L * .32, SIYAH)
		for z in [-.08, .1]: b.kutu(s * (w - .1), .74, z * L, .06, .3, .06, SIYAH)
		b.kutu(s * (w * .7), kp - .06, -L * .34, .12, .06, L * .16, g2)
	# burun: ızgara zırhı, far kafesi, koç, vinç, çeki halkası
	for i in 5: b.kutu(0, 1.0 + i * .075, -L * .5 - .03, W * .44, .04, .1, KOYU)
	far(b, W * .3, 1.08, -L * .5 - .03, .26, .18)
	for s in [-1, 1]: for i in 3: b.kutu(s * W * .3 + (i - 1) * .09, 1.03, -L * .5 - .1, .02, .28, .02, SIYAH)
	b.kutu(0, .62, -L * .5 - .16, W * .98, .34, .3, SIYAH, .94)
	b.kutu(0, .7, -L * .5 - .34, W * .5, .2, .14, GRI, .9)
	for s in [-1, 1]:
		b.kutu(s * W * .42, .54, -L * .5 - .35, .1, .52, .12, SIYAH)
		b.kutu(s * W * .3, .7, -L * .5 - .33, .08, .1, .08, Color("d8342f"))
	b.kutu(0, kp - .05, -L * .35, W * .42, .05, L * .12, g2)
	for i in 4: b.kutu(0, kp, -L * .39 + i * .12, W * .36, .02, .05, SIYAH)
	# arka: rampa kapı, stepne, merdiven, stop
	b.kutu(0, .95, L * .5 + .02, W * .52, H - 1.35, .06, g.lightened(.05))
	b.koni(0, 0, 0, 0, 0, KOYU, 3)
	b.kutu(W * .1, 1.18, L * .5 + .1, .78, .78, .2, SIYAH, .94)
	b.kutu(W * .1, 1.4, L * .5 + .2, .34, .34, .04, GRI)
	for i in 5: b.kutu(-W * .33, .7 + i * .32, L * .5 + .08, .34, .035, .06, SIYAH)
	for x in [-.17, .17]: b.kutu(-W * .33 + x, .6, L * .5 + .08, .035, 1.62, .06, SIYAH)
	b.kutu(0, .6, L * .5 + .1, W * .94, .2, .2, SIYAH, .95)
	stop(b, W * .43, 1.1, L * .5 + .0, .13, .3)
	ayna(b, w, 1.66, -.2 * L, .3)
	# egzoz bacası, antenler, sis havanları
	b.kutu(w * .8, 1.6, .47 * L, .12, H - 1.2, .12, KOYU)
	b.kutu(-w * .55, H - .05, .4 * L, .035, 1.25, .035, SIYAH, .4)
	b.kutu(w * .5, H - .05, .33 * L, .035, .85, .035, SIYAH, .4)
	for s in [-1, 1]: for i in 3: b.kutu(s * (w * .5 + i * .09), H - .02, -.13 * L, .07, .2, .1, KOYU, .9, s * .3)
	teker(b, W, [-.325 * L, .31 * L], .62, true, g2)
	for s in [-1, 1]:
		b.kutu(s * W * .2, kp - .04, -L * .3, .06, .05, .14, SIYAH)
		b.kutu(s * (w + .03), 1.05, -.25 * L, .05, .06, .5, SIYAH)
		for zz in [.24, .4]: b.kutu(s * w * .72, H - .01, zz * L, .1, .07, .1, KOYU)
		b.kutu(s * (w * .98), H - .16, .2 * L, .03, .05, .46 * L, g2, 1.0)
		b.kutu(s * W * .43, .82, -L * .5 - .33, .12, .1, .05, Color("fff3c4"))
	b.kutu(-w - .06, 1.14, .27 * L, .05, .05, 1.0, Color("8a6a3c"))
	b.kutu(-w - .06, 1.1, .27 * L + .56, .05, .16, .22, GRI)
	b.kutu(w * .62, .95, L * .5 + .14, .2, .5, .26, g2.darkened(.1))
	for i in 4: b.kutu(0, .72, -L * .5 - .42 - i * .0, W * .26 - i * .1, .03 + i * .03, .05, KOYU)
	plaka(b, .88, -L * .5 - .33, -1, .46)
	# çatı donanımı
	match k:
		2, 33: _kulp(b, H, .06 * L, g)
		15:
			# kapı kırma platformu ve arama ışıkları
			b.kutu(0, H + .0, .1 * L, 1.5, .1, 2.0, KOYU)
			for s in [-1, 1]:
				b.kutu(s * .72, H + .32, .1 * L, .05, .05, 2.0, GRI)
				for i in 4: b.kutu(s * .72, H + .08, -.32 + i * .6, .05, .26, .05, GRI)
				for i in 2: b.kutu(s * .5, H + .12 + i * .22, -.16 * L, .24, .18, .16, SIYAH)
				b.k = 2
				for i in 2: b.kutu(s * .5, H + .15 + i * .22, -.16 * L - .09, .18, .12, .02, Color("fff6cf"))
				b.k = 0
			b.kutu(0, H + .02, -.38 * L, .16, .1, 1.5, SIYAH)
			b.kutu(0, H - .05, -.52 * L, .5, .24, .12, SIYAH)
		34:
			_kulp(b, H, 0, g)
			b.kutu(0, H + .02, .33 * L, 1.3, .3, 1.0, Color("6d6a4c"), .85)
			for i in 3: b.kutu(-.4 + i * .4, H + .02, .33 * L, .05, .33, 1.02, Color("3d3b28"))
		17, 19, 23, 38: b.koni(0, H - .02, .06 * L, .66, .14, KOYU, 12)
	Modeller._tepe(b, H + (.0 if k != 34 else .0), -.12 * L, W * .5, Color("ff3247"), Color("2f8bff"))
	if ks.a > 0: for s in [-1, 1]: b.kutu(s * (w + .0), 1.12, .0 * L, .1, .1, .36 * L, ks)

const TURUNCU := Color("ff7a1c")
## Dönen taret: araçtaki yeri, namlu ucu (taretin kendi ekseninde).
const TARET := {
	17: [Vector3(0, 2.68, .35), Vector3(0, .62, -.85)], 19: [Vector3(0, 2.78, .38), Vector3(0, .62, -.85)], 23: [Vector3(0, 2.83, .38), Vector3(0, .7, -.85)],
	20: [Vector3(0, 2.42, .78), Vector3(0, .5, -.7)], 38: [Vector3(0, 2.73, .36), Vector3(0, .85, -.9)],
	37: [Vector3(0, 2.52, -.92), Vector3(0, .84, -1.2)], 39: [Vector3(0, 2.48, .78), Vector3(0, .85, -.35)]}

## Yatay silindir: z0'dan z1'e, uçları bombeli.
static func silindir(b, x: float, y: float, z0: float, z1: float, r: float, c: Color, n := 12) -> void:
	var h := [[z0 - r * .22, r * .55], [z0, r], [z1, r], [z1 + r * .22, r * .55]]
	for i in n:
		var a := TAU * i / n
		var a2 := TAU * (i + 1) / n
		var u := Vector3(cos(a), sin(a), 0)
		var v := Vector3(cos(a2), sin(a2), 0)
		var o := Vector3(x, y, 0)
		for j in 3:
			var on := Vector3(0, 0, h[j][0])
			var ar := Vector3(0, 0, h[j + 1][0])
			_dort(b, [o + u * h[j][1] + on, o + v * h[j][1] + on, o + v * h[j + 1][1] + ar, o + u * h[j + 1][1] + ar], c, 1, u + v)
		_dort(b, [o + Vector3(0, 0, h[0][0]), o + u * h[0][1] + Vector3(0, 0, h[0][0]), o + v * h[0][1] + Vector3(0, 0, h[0][0]), o + Vector3(0, 0, h[0][0])], c, 1, Vector3.FORWARD)
		_dort(b, [o + Vector3(0, 0, h[3][0]), o + u * h[3][1] + Vector3(0, 0, h[3][0]), o + v * h[3][1] + Vector3(0, 0, h[3][0]), o + Vector3(0, 0, h[3][0])], c, 1, Vector3.BACK)

## Biber gazı aracı: zırhlı alt gövde, açıkta iki basınçlı tank, koruma kafesi, taret kaidesi.
static func _tanker(b, L: float, W: float, H: float, g: Color, ks: Color) -> void:
	var w := W * .5
	var on := -L * .5
	var ar := L * .5
	var ak := Color("eef3f8")
	var lac := g.darkened(.42)
	# şasi, V taban, yan etek zırhı
	b.kutu(0, .52, 0, W * .46, .3, L * .94, SIYAH)
	# kabin: kırık burun, eğik zırh cam, dar tavan
	var kes := func(z: float, e: float, y1: float, y2: float, us: float) -> Array: return [z, [[w * e * .84, .62], [w * e, .96], [w * e, y1], [w * us, y2]]]
	var kb := orgu(b, [kes.call(on, .8, 1.24, 1.42, .68), kes.call(on + .3, .97, 1.42, 1.66, .84), kes.call(on + .98, 1.0, 1.56, 2.56, .76), kes.call(on + 1.2, 1.0, 1.58, 2.62, .75), kes.call(on + 2.15, 1.0, 1.58, 2.62, .75)], g, ak)
	var oc: Array = kb.ust[1]
	for u in [[.05, .485], [.515, .95]]:
		cam(b, [oc[0].lerp(oc[3], u[0]), oc[0].lerp(oc[3], u[1]), oc[1].lerp(oc[2], u[1]), oc[1].lerp(oc[2], u[0])], .02, .98, .08, .93, .07, false, .05, Color("2f6d8c"))
	var y := [Vector3(w, 1.6, on + .92), Vector3(w, 1.6, on + 2.1), Vector3(w * .76, 2.56, on + 2.1), Vector3(w * .76, 2.56, on + 1.12)]
	yama(b, y, .06, .98, .02, .97, .035, g.lightened(.06))
	cam(b, y, .14, .86, .16, .84, .06, true, .06, Color("2f6d8c"))
	kafes(b, y, .16, .84, .2, .8, 4, 2)
	for s in [-1, 1]:
		b.kutu(s * (w + .012), .74, on + 1.86, .03, .84, .5, g.lightened(.06))
		b.kutu(s * (w + .04), 1.36, on + 1.78, .04, .05, .2, SIYAH)
		for h in [.9, 1.3]: b.kutu(s * (w + .035), h, on + 2.08, .05, .09, .07, SIYAH)
	# burun: panjur, far yuvaları, itme koçu
	izgara(b, .98, on - .02, W * .4, .4, 5)
	b.kutu(0, 1.44, on + .06, W * .42, .06, .1, ks)
	far(b, W * .31, 1.02, on - .03, .3, .2)
	b.kutu(0, .42, on - .1, W * .86, .4, .24, SIYAH, .95)
	for s in [-1, 1]:
		_dort(b, [Vector3(0, .36, on - .52), Vector3(s * w * 1.04, .36, on - .3), Vector3(s * w * 1.04, .9, on - .26), Vector3(0, .9, on - .46)], ak, 1, Vector3.FORWARD)
		_dort(b, [Vector3(0, .9, on - .46), Vector3(s * w * 1.04, .9, on - .26), Vector3(s * w * 1.04, .9, on - .16), Vector3(0, .9, on - .3)], ks, 1, Vector3.UP)
		for i in 3:
			var o := .1 + i * .3
			_dort(b, [Vector3(s * w * o, .38, on - .54 + .22 * o), Vector3(s * w * (o + .15), .38, on - .54 + .22 * (o + .15)), Vector3(s * w * (o + .27), .88, on - .475 + .2 * (o + .27)), Vector3(s * w * (o + .12), .88, on - .475 + .2 * (o + .12))], ks, 1, Vector3.FORWARD)
		b.kutu(s * W * .3, .3, on - .22, .12, .14, .3, SIYAH)
		b.kutu(s * W * .44, .96, on - .08, .06, .5, .06, SIYAH)
	b.kutu(0, 1.44, on - .08, W * .94, .06, .06, SIYAH)
	ayna(b, w, 1.72, on + .82, .42)
	# taret kaidesi: basamaklı, beyaz zırh
	var a0 := on + 2.25
	var a1 := a0 + 1.72
	orgu(b, [[a0, [[w * .84, .62], [w, .96], [w, 1.58]]], [ar - .02, [[w * .84, .62], [w, .96], [w, 1.58]]]], g)
	orgu(b, [[a0, [[w, 1.58], [w * .94, 1.9], [w * .7, 2.42]]], [a1, [[w, 1.58], [w * .94, 1.9], [w * .7, 2.42]]]], ak)
	b.koni(0, 2.4, a0 + .86, .86, .16, SIYAH, 16)
	for s in [-1, 1]:
		b.kutu(s * (w * .97), 1.68, a0 + .86, .05, .5, .52, Color("ffcf3a"), .9, 0)
		b.kutu(s * (w * .97 + .03), 1.84, a0 + .86, .03, .2, .09, SIYAH, .5)
		b.kutu(s * (w * .97 + .03), 1.74, a0 + .86, .03, .06, .08, SIYAH)
		for i in 3: b.kutu(s * (w * .98), 1.64 + i * .1, a0 + .24, .05, .04, .3, lac)
		for i in 3: b.kutu(s * (w * .98), 1.64 + i * .1, a0 + 1.48, .05, .04, .3, lac)
	# iki basınç tankı: yarısı zırh yanağın arkasında
	var ta := a1 + .28
	var tb := ar - .92
	for s in [-1, 1]:
		silindir(b, s * .56, 2.02, ta, tb, .5, ak, 16)
		for i in 3:
			var zz := lerpf(ta + .2, tb - .2, i / 2.0)
			silindir(b, s * .56, 2.02, zz - .06, zz + .06, .525, ks if i == 1 else lac, 16)
		b.kutu(s * .56, 2.52, ta + .42, .14, .18, .14, Color("d8342f"))
		b.kutu(s * .56, 2.68, ta + .42, .3, .05, .06, Color("d8342f"))
		silindir(b, s * .2, 2.5, a1 - .1, tb + .2, .045, Color("c9a24a"), 6)
		# yanak: kaburgalı, içe eğik panel
		var q := [Vector3(w, 1.58, a1), Vector3(w, 1.58, tb + .3), Vector3(w * .9, 2.12, tb + .3), Vector3(w * .9, 2.12, a1)]
		if s > 0:
			yama(b, q, 0, 1, 0, 1, .05, g.lightened(.05))
			for i in 5: yama(b, q, .02 + i * .235, .06 + i * .235, .02, .98, .09, lac)
			yama(b, q, .02, .98, .88, 1, .1, ks)
	# pompa dairesi, panjur, merdiven, hortum makarası
	orgu(b, [[tb + .3, [[w, 1.58], [w * .94, 1.9], [w * .78, 2.5]]], [ar - .02, [[w, 1.58], [w * .94, 1.9], [w * .78, 2.44]]]], ak)
	for s in [-1, 1]:
		for i in 4: b.kutu(s * (w * .97), 1.66 + i * .09, tb + .7, .06, .035, .46, SIYAH)
		b.kutu(s * w * .56, 2.4, tb + .5, .15, .62, .15, SIYAH)
		b.kutu(s * w * .56, 3.0, tb + .54, .17, .05, .2, GRI)
	b.kutu(0, .98, ar, W * .6, 1.24, .05, lac)
	silindir(b, .36, 1.62, ar + .02, ar + .16, .3, ks, 14)
	silindir(b, .36, 1.62, ar + .1, ar + .2, .16, SIYAH, 10)
	for i in 3: silindir(b, .1 + i * .26, 1.12, ar + .02, ar + .14, .08, GRI if i != 1 else ks, 8)
	for i in 6: b.kutu(-W * .3, .62 + i * .31, ar + .1, .4, .04, .06, SIYAH)
	for x in [-.2, .2]: b.kutu(-W * .3 + x, .56, ar + .1, .04, 1.86, .06, SIYAH)
	b.kutu(0, .42, ar + .06, W * .96, .2, .18, SIYAH, .96)
	stop(b, W * .43, .98, ar + .02, .15, .34)
	plaka(b, .46, ar + .17, 1)
	# etek: eğik turuncu ikaz bandı, basamak, yakıt deposu
	for s in [-1, 1]:
		b.kutu(s * (w + .006), 1.4, (a0 + ar) * .5, .024, .15, ar - a0 - .1, ak)
		for i in 9:
			var z := a0 + .3 + i * .6
			if z > ar - .2: break
			_dort(b, [Vector3(s * (w + .026), 1.4, z), Vector3(s * (w + .026), 1.4, z + .26), Vector3(s * (w + .026), 1.55, z + .4), Vector3(s * (w + .026), 1.55, z + .14)], ks, 1, Vector3(s, 0, 0))
		b.kutu(s * (w - .06), .48, a0 + 1.05, .26, .34, 1.1, lac)
		b.kutu(s * (w - .02), .5, a0 + 1.05, .24, .06, 1.2, GRI)
		b.kutu(s * (w - .04), .44, on + 1.92, .24, .06, .42, SIYAH)
		b.kutu(s * w * .6, 2.6, on + 1.6, .05, .1, .9, SIYAH)
	teker(b, W, [on + 1.2, ar - 2.3, ar - .92], .58, true, lac)
	# tavan: tepe lambası, arama ışıkları, anten
	Modeller._tepe(b, 2.64, on + 1.72, W * .56, Color("ff3247"), Color("2f8bff"))
	for i in 4: b.kutu(-.51 + i * .34, 2.6, on + 1.16, .28, .16, .14, SIYAH)
	b.k = 2
	for i in 4: b.kutu(-.51 + i * .34, 2.63, on + 1.085, .22, .1, .02, Color("fff6cf"))
	b.k = 0
	b.kutu(-w * .66, 2.4, ar - .3, .035, 1.2, .035, SIYAH, .4)

## İçi boş boru: dış ve iç yüzey, iki ağız. Türbin gövdesi için.
static func boru(b, y: float, z0: float, z1: float, r0: float, r1: float, ic: float, c: Color, n := 18) -> void:
	for i in n:
		var u := Vector3(cos(TAU * i / n), sin(TAU * i / n), 0)
		var v := Vector3(cos(TAU * (i + 1) / n), sin(TAU * (i + 1) / n), 0)
		var o0 := Vector3(0, y, z0)
		var o1 := Vector3(0, y, z1)
		_dort(b, [o0 + u * r0, o0 + v * r0, o1 + v * r1, o1 + u * r1], c, 1, u + v)
		_dort(b, [o0 + u * (r0 - ic), o0 + v * (r0 - ic), o1 + v * (r1 - ic), o1 + u * (r1 - ic)], c.darkened(.55), 1, -u - v)
		_dort(b, [o0 + u * r0, o0 + v * r0, o0 + v * (r0 - ic), o0 + u * (r0 - ic)], c.lightened(.1), 1, Vector3.FORWARD)
		_dort(b, [o1 + u * r1, o1 + v * r1, o1 + v * (r1 - ic), o1 + u * (r1 - ic)], c, 1, Vector3.BACK)

## Çelik duvar aracı: önde sabit panel, yanlara katlı kanatlar, kasada yedek paneller.
static func _duvar(b, L: float, W: float, g: Color, z0: float, z1: float) -> void:
	var w := W * .5
	b.kutu(0, .74, (z0 + z1) * .5, W, .14, z1 - z0, GRI)
	var zb := -L * .5 - .42
	_panel(b, 0, W + .04, zb, false)
	for s in [-1, 1]: for y in [.6, 1.7]: b.kutu(s * .7, y, zb + .28, .12, .12, .5, SIYAH)
	for i in 6: b.kutu(0, .88, z0 + .55 + i * .38, W * .86, 1.25, .07, Color("9fb0bf") if i % 2 else Color("8495a5"))
	for i in 6: b.kutu(0, 1.7, z0 + .55 + i * .38, W * .82, .16, .09, Color("1557c9"))
	for s in [-1, 1]:
		for i in 3: b.kutu(s * (w - .05), .88, z0 + .3 + i * (z1 - z0 - .5) / 2, .08, 1.4, .1, g.darkened(.35))
		b.kutu(s * (w - .05), 2.2, (z0 + z1) * .5, .07, .07, z1 - z0 - .3, KOYU)
	b.kutu(0, .85, z1 - .5, .4, 1.3, .4, Color("e8b52a"), .85)
	b.kutu(0, 2.1, z1 - 1.5, .2, .22, 2.2, Color("e8b52a"))

## Tek çelik panel: gözetleme penceresi, kaburga, ikaz şeridi. Yüzü -z yönünde.
static func _panel(b, x: float, en: float, z: float, yazi := true) -> void:
	b.kutu(x, .14, z, en, 2.2, .09, Color("8fa0b0"))
	b.kutu(x, .14, z - .06, en, .2, .05, Color("1b2736"))
	for i in int(en / .3): b.kutu(x - en * .5 + .15 + i * .3, .15, z - .09, .15, .17, .02, Color("ffcf3a"))
	b.kutu(x, 1.05, z - .055, en * .98, .34, .03, Color("1557c9"))
	for i in 3: b.kutu(x + (i - 1) * en * .4, .36, z - .05, .08, 1.9, .06, Color("6b7c8c"))
	for s in [-1, 1]:
		b.kutu(x + s * en * .2, 1.6, z - .06, en * .24, .34, .03, Color("1b2736"))
		b.kutu(x + s * en * .2, 1.64, z - .075, en * .2, .25, .02, Color("4f90ad"))
	b.kutu(x, 2.32, z, en, .1, .14, SIYAH)

## Dönen taretler: gaz bataryaları, biber gazı topu, ses paneli, duvar kanatları. Namlu -z yönünde.
static func taret(b, k: int) -> void:
	match k:
		17, 19, 20, 23:
			var n: Vector2i = {17: Vector2i(3, 2), 19: Vector2i(5, 2), 23: Vector2i(4, 3), 20: Vector2i(4, 1)}[k]
			var g: Color = {17: Color("0d6f69"), 19: Color("dfe6ec"), 20: Color("2557a9"), 23: Color("1e3874")}[k]
			b.kutu(0, .02, .1, .56, .3, .74, g, .9)
			for s in [-1, 1]: b.kutu(s * (n.x * .11 + .08), .1, 0, .07, .3 + n.y * .12, .5, KOYU)
			for i in n.x: for j in n.y:
				var x := (i - (n.x - 1) * .5) * .22
				_boru_egik(b, x, .34 + j * .2, .087, GRI)
			b.kutu(-n.x * .11 - .2, .24, -.2, .2, .2, .24, SIYAH)
		38:
			# iki yanda altışar namlulu salvo kutuları
			b.kutu(0, .0, .1, .62, .5, .8, Color("2f3a46"), .85)
			b.kutu(0, .48, .1, 1.5, .14, .2, KOYU)
			for s in [-1, 1]:
				b.kutu(s * .62, .3, .22, .56, .62, .5, Color("39465a"), .95)
				b.kutu(s * .92, .4, .1, .03, .3, .5, Color("ffcf3a"))
				for i in 2: for j in 3: _boru_egik(b, s * .62 + (i - .5) * .26, .3 + j * .2, .1, Color("55657a"), true)
			b.kutu(0, .5, -.12, .2, .22, .26, SIYAH)
			b.k = 2
			b.kutu(0, .55, -.26, .12, .12, .02, Color("ff5a3c"))
			b.k = 0
		37:
			# türbin püskürtücü: çatal ayak, geniş kovan, ağızda meme halkası. Pervane ayrı parçadır (42).
			var ak := Color("eef3f8")
			b.koni(0, 0, 0, .74, .12, KOYU, 16)
			b.kutu(0, .04, .06, 1.1, .22, .9, Color("2b3b4d"), .9)
			for s in [-1, 1]:
				b.kutu(s * .78, .14, .02, .1, .86, .46, Color("2b3b4d"), .82)
				b.kutu(s * .84, .66, .02, .06, .3, .3, TURUNCU)
				silindir(b, s * .56, .26, .2, .66, .1, Color("c4331f"), 8)
			boru(b, .84, -.86, .5, .66, .56, .06, ak)
			boru(b, .84, -1.06, -.84, .76, .69, .1, TURUNCU)
			boru(b, .84, -.3, -.14, .675, .665, .05, Color("24477f"))
			boru(b, .84, .42, .62, .6, .5, .06, SIYAH)
			for i in 3: b.kutu(0, .5 + i * .32, .56, .96 - absf(i - 1) * .22, .04, .05, SIYAH)
			for i in 12:
				var u := Vector2.from_angle(TAU * i / 12) * .64
				silindir(b, u.x, .84 + u.y, -1.16, -1.02, .045, Color("c9a24a"), 6)
			b.kutu(.5, 1.36, -.3, .22, .2, .34, SIYAH)
			b.k = 2
			b.kutu(.5, 1.4, -.48, .15, .12, .02, Color("fff6cf"))
			b.k = 0
		42:
			for i in 7:
				var u := Vector2.from_angle(TAU * i / 7)
				var v := u.orthogonal()
				var q := [Vector3(u.x * .1 - v.x * .06, u.y * .1 - v.y * .06, -.05), Vector3(u.x * .57 - v.x * .14, u.y * .57 - v.y * .14, -.1), Vector3(u.x * .57 + v.x * .14, u.y * .57 + v.y * .14, .08), Vector3(u.x * .1 + v.x * .06, u.y * .1 + v.y * .06, .05)]
				var c := TURUNCU if i % 7 == 0 else Color("a9b8c6")
				_dort(b, q, c, 1, Vector3.FORWARD)
				_dort(b, q, c.darkened(.2), 1, Vector3.BACK)
			silindir(b, 0, 0, -.2, .12, .14, Color("ffcf3a"), 10)
		39:
			# ses paneli: çatal ayak üstünde sekizgen yayıcı
			b.kutu(0, 0, .1, .4, .3, .4, KOYU)
			for s in [-1, 1]: b.kutu(s * .72, .14, .08, .08, .86, .14, KOYU)
			b.kutu(0, .12, .08, 1.5, .09, .16, KOYU)
			silindir(b, 0, .88, -.12, .16, .66, Color("2b3140"), 8)
			silindir(b, 0, .88, -.17, -.12, .56, Color("7a4be0"), 8)
			silindir(b, 0, .88, -.22, -.17, .48, Color("c9d2dc"), 8)
			for i in 7: for j in 7:
				var q := Vector2(i - 3, j - 3) * .13
				if q.length() < .42: b.kutu(q.x, .855 + q.y, -.335, .07, .07, .03, Color("20283a"))
		40, 41:
			var s := 1.0 if k == 40 else -1.0
			_panel(b, s * 1.12, 2.2, 0)
			for y in [.5, 1.2, 1.9]: b.kutu(0, y, .02, .12, .22, .14, SIYAH)
			b.kutu(s * 2.0, 0, .3, .1, .14, .7, SIYAH)

## Yukarı eğik fırlatma namlusu.
static func _boru_egik(b, x: float, y: float, r: float, c: Color, kutulu := false) -> void:
	var a := Vector3(x, y, .4)
	var o := Vector3(x, y + .3, -.72)
	var yon := (o - a).normalized()
	var ust := Vector3.RIGHT.cross(yon).normalized() * -1.0
	var n := 8
	for i in n:
		var u := (Vector3.RIGHT * cos(TAU * i / n) + ust * sin(TAU * i / n)) * r
		var v := (Vector3.RIGHT * cos(TAU * (i + 1) / n) + ust * sin(TAU * (i + 1) / n)) * r
		_dort(b, [a + u, a + v, o + v, o + u], c, 1, u + v)
		_dort(b, [o + yon * .002, o + u, o + v, o + yon * .002], SIYAH, 1, yon)
		if kutulu: _dort(b, [o + yon * .01, o + u * .62 + yon * .01, o + v * .62 + yon * .01, o + yon * .01], Color("7fd34a"), 1, yon)

## Uzaktan kumandalı nişancı kulesi.
static func _kulp(b, H: float, z: float, g: Color) -> void:
	b.koni(0, H - .02, z, .66, .16, KOYU, 10)
	b.kutu(0, H + .08, z + .1, .7, .34, .8, g.lightened(.05), .82)
	for s in [-1, 1]:
		_dort(b, [Vector3(s * .5, H + .06, z - .5), Vector3(s * .5, H + .06, z + .3), Vector3(s * .56, H + .62, z + .2), Vector3(s * .56, H + .62, z - .35)], g.darkened(.1), 1, Vector3(s, 0, 0))
		_dort(b, [Vector3(s * .47, H + .06, z - .5), Vector3(s * .47, H + .06, z + .3), Vector3(s * .53, H + .62, z + .2), Vector3(s * .53, H + .62, z - .35)], KOYU, 1, Vector3(-s, 0, 0))
	b.kutu(0, H + .3, z - .55, .1, .1, 1.0, SIYAH)
	b.kutu(0, H + .27, z - .1, .2, .2, .4, SIYAH)
	b.kutu(.3, H + .38, z - .2, .18, .18, .22, SIYAH)
	b.k = 1
	b.kutu(.3, H + .41, z - .32, .12, .12, .02, Color("4f9cc4"))
	b.k = 0

## Alçak, kama burunlu keşif zırhlısı.
static func kama(b, L: float, W: float, H: float, g: Color, tekerlek: Array, r: float, top: bool) -> void:
	var w := W * .5
	var g2 := g.darkened(.15)
	var kes := func(z: float, e: float, ya: float, yb: float, yc: float, us: float) -> Array: return [z * L, [[w * e * .5, ya], [w * e, yb], [w * us, yc]]]
	var gv := orgu(b, [kes.call(-.5, .7, .95, 1.1, 1.2, .62), kes.call(-.33, .96, .5, 1.22, 1.62, .72), kes.call(-.2, 1.0, .48, 1.26, H * .87, .72), kes.call(.36, 1.0, .48, 1.26, H * .9, .74), kes.call(.5, .9, .75, 1.2, H * .78, .66)], g, g.lightened(.07))
	var H2 := H * .9
	# sürücü camları ve yan mazgallar
	var on: Array = gv.ust[1] if not top else gv.ust[0]
	for u in [[.1, .47], [.53, .9]]:
		var q := [on[0].lerp(on[3], u[0]), on[0].lerp(on[3], u[1]), on[1].lerp(on[2], u[1]), on[1].lerp(on[2], u[0])]
		cam(b, q, .05, .95, .2 if not top else .55, .9, .06, false, .05, Color("2a5a70"))
	var y: Array = gv.yan[2][1]
	for i in (4 if not top else 5):
		var u := .05 + i * (.235 if not top else .19)
		cam(b, y, u, u + .13, .42, .8, .045, true, .035, Color("2a5a70"))
	for i in 16: yama(b, y, .02 + i * .062, .03 + i * .062, .06, .12, .03, g2)
	if not top:
		yama(b, y, .02, .27, .02, .96, .02, g.lightened(.05))
		cam(b, y, .06, .23, .42, .82, .05, true, .05, Color("2a5a70"))
	for s in [-1, 1]:
		b.kutu(s * (w * .92), 1.3, .3 * L, .22, .3, .16 * L, g2, .95)
		b.kutu(s * (w * .98), 1.16, 0, .1, .07, L * .5, KOYU)
		b.kutu(s * w * .55, H2 - .02, -.22 * L, .3, .08, .26, KOYU)
		for i in 3: b.kutu(s * (w * .5 + i * .1), H2, -.13 * L, .08, .22, .12, KOYU, .9)
	# burun: dalgakıran levhası, far, halka
	b.kutu(0, 1.0, -L * .47, W * .62, .06, .5, g2)
	b.kutu(0, .7, -L * .5 - .02, W * .7, .22, .14, KOYU, .9)
	far(b, W * .3, 1.13, -L * .475, .2, .13)
	for s in [-1, 1]: b.kutu(s * W * .2, .82, -L * .5 - .08, .1, .1, .1, Color("d8342f"))
	b.kutu(0, .85, L * .5 - .02, W * .5, H * .5, .07, g.lightened(.06))
	stop(b, W * .37, 1.05, L * .49, .14, .2)
	b.kutu(w * .6, H2 - .05, .3 * L, .04, 1.3, .04, SIYAH, .4)
	b.kutu(-w * .5, H2 - .03, .3 * L, .9, .14, .8, g2)
	for i in 5: b.kutu(-w * .5, H2 + .11, .3 * L - .3 + i * .15, .8, .02, .06, SIYAH)
	teker(b, W, tekerlek, r, true, g2)
	if top:
		# iki kişilik kule ve top
		b.koni(0, H2 - .03, -.02 * L, .92, .12, KOYU, 12)
		orgu(b, [[-.02 * L - 1.0, [[.3, H2 + .08], [.36, H2 + .22], [.26, H2 + .34]]], [-.02 * L - .3, [[.72, H2 + .06], [.82, H2 + .26], [.56, H2 + .56]]], [-.02 * L + .8, [[.7, H2 + .06], [.78, H2 + .26], [.54, H2 + .52]]]], g.lightened(.05))
		b.kutu(0, H2 + .2, -.02 * L - 1.7, .11, .11, 1.6, KOYU)
		b.kutu(0, H2 + .17, -.02 * L - 2.5, .16, .16, .24, SIYAH)
		b.kutu(.3, H2 + .52, -.02 * L, .42, .1, .42, KOYU)
		b.kutu(-.35, H2 + .5, -.02 * L - .1, .22, .26, .26, SIYAH)
	else: _kulp(b, H2, .02 * L, g)
	Modeller._tepe(b, H2 - .02, -.17 * L, W * .4, Color("ff3247"), Color("2f8bff"))

## Kısa burunlu kamyon kabini. Arka yüzü z0 + boy noktasındadır.
static func kabin(b, L: float, W: float, H: float, boy: float, g: Color, zirh := false) -> Dictionary:
	var w := W * .5
	var z := -L * .5
	var kes := func(dz: float, e: float, y1: float, us: float) -> Array: return [z + dz, [[w * e * .94, .55], [w * e, .75], [w * e, 1.35], [w * us, y1]]]
	var c := orgu(b, [kes.call(0, .93, 1.42, .9), kes.call(.12, 1.0, 1.5, .97), kes.call(.42, 1.0, H - .06, .9), kes.call(.6, 1.0, H, .88), kes.call(boy, 1.0, H, .88)], g)
	var on: Array = c.ust[1]
	cam(b, on, .02, .95, .05, .95, .06, false, .03)
	if zirh: kafes(b, [on[0], on[3], on[2], on[1]], .06, .94, .08, .92, 9, 4, false)
	else: for s in [-1, 1]: b.kutu(s * .3, 1.52, z + .1, .5, .025, .04, SIYAH, 1.0, s * .1)
	var y := [Vector3(w * .99, 1.42, z + .34), Vector3(w * .99, 1.42, z + boy), Vector3(w * .89, H - .08, z + boy), Vector3(w * .89, H - .08, z + .52)]
	cam(b, y, .1, .62, .12, .84, .05)
	if zirh: kafes(b, y, .12, .6, .14, .82, 5, 3)
	for d in [.2, boy * .72]: for s in [-1, 1]: b.kutu(s * (w + .004), .72, z + d + .1, .014, .72, .025, KOYU)
	for s in [-1, 1]:
		b.kutu(s * (w + .025), 1.2, z + boy * .6, .03, .05, .2, SIYAH)
		b.kutu(s * (w - .06), .34, z + boy * .42, .2, .06, .6, SIYAH)
		b.kutu(s * (w - .04), .52, z + boy * .42, .14, .05, .6, GRI)
	izgara(b, .82, z - .01, W * .6, .42, 5)
	b.kutu(0, .36, z - .06, W * .98, .34, .22, KOYU if not zirh else SIYAH, .97)
	far(b, W * .37, .52, z - .15, .34, .16)
	plaka(b, .4, z - .18, -1)
	b.kutu(0, H - .1, z + .42, W * .82, .1, .22, KOYU)
	ayna(b, w, 1.62, z + .28, .42)
	b.kutu(0, .28, z - .1, W * .7, .1, .1, SIYAH)
	for s in [-1, 1]:
		b.kutu(s * W * .22, .44, z - .185, .16, .1, .02, SIYAH)
		b.kutu(s * W * .22, .46, z - .197, .1, .06, .012, Color("fff3c4"))
		b.kutu(s * W * .25, .36, z - .2, .07, .1, .07, Color("d8342f"))
		b.kutu(s * (w * .9), H + .0, z + .75, .05, .1, .05, SIYAH)
		b.kutu(s * (w + .012), 1.38, z + boy * .5, .016, .02, boy * .86, g.darkened(.3))
	return c

static func sasi(b, L: float, W: float) -> void:
	b.kutu(0, .5, 0, W * .42, .24, L * .94, SIYAH)
	b.kutu(0, .42, L * .5 - .06, W * .94, .2, .14, KOYU)
	stop(b, W * .4, .46, L * .5 + .02, .3, .13)
	plaka(b, .46, L * .5 + .03, 1)

## Dolap kapakları: panjurlu yan dolaplar.
static func dolap(b, W: float, z0: float, z1: float, y: float, h: float, n: int, renk := Color("b9c6d2")) -> void:
	var l := (z1 - z0) / n
	for s in [-1, 1]:
		for i in n:
			var z := z0 + (i + .5) * l
			b.kutu(s * (W * .5 + .012), y, z, .03, h, l * .92, renk)
			for j in int(h / .13): b.kutu(s * (W * .5 + .03), y + .05 + j * .13, z, .014, .025, l * .84, renk.darkened(.2))
			b.kutu(s * (W * .5 + .04), y + .03, z, .03, .04, l * .3, SIYAH)

static func otobus(b, k: int, L: float, W: float, H: float, g: Color) -> void:
	var w := W * .5
	var kes := func(z: float, e: float, y1: float, us: float) -> Array: return [z, [[w * e * .96, .34], [w * e, .52], [w * e, 1.2], [w * e * .985, H - .24], [w * us, y1]]]
	var h := L * .5
	var c := orgu(b, [kes.call(-h, .9, H - .32, .8), kes.call(-h + .14, .985, H - .06, .84), kes.call(-h + .5, 1.0, H, .86), kes.call(h - .2, 1.0, H, .86), kes.call(h, .95, H - .12, .82)], g)
	var y: Array = c.yan[2][2]
	var zirh := k == 11
	var on := [Vector3(-w * .86, 1.12, -h - .005), Vector3(w * .86, 1.12, -h - .005), Vector3(w * .8, H - .42, -h - .005), Vector3(-w * .8, H - .42, -h - .005)]
	cam(b, on, 0, 1, 0, 1, .05, false, .02)
	b.kutu(0, 1.12, -h - .04, .05, H - 1.55, .03, SIYAH)
	if zirh: kafes(b, on, .02, .98, .03, .97, 10, 5, false)
	else:
		b.k = 2
		b.kutu(0, H - .36, -h - .0, W * .5, .16, .06, Color("ffb02e"))
		b.k = 0
	var n := 6 if L > 8 else 5
	for i in n:
		var u := .045 + i * (.945 / n)
		cam(b, y, u, u + .945 / n - .018, .1, .93, .03)
		if zirh: kafes(b, y, u + .01, u + .945 / n - .028, .14, .9, 4, 3)
	# kapılar yalnız sağ yanda
	for z in [-h + .62, .06 * L]:
		b.kutu(w + .015, .42, z, .03, H - .82, .84, SIYAH)
		b.k = 1
		for x in [-.2, .2]: b.kutu(w + .034, .6, z + x, .012, H - 1.1, .33, CAM)
		b.k = 0
	for s in [-1, 1]:
		for i in 3: b.kutu(s * (w + .005), .42, .14 * L + i * .8, .014, .5, .74, g.darkened(.09))
		b.kutu(s * (w * .86 + .2), H - .7, -h - .2, .16, .4, .1, SIYAH, .9)
		b.kutu(s * (w * .86), H - .32, -h - .1, .36, .05, .08, SIYAH)
	b.kutu(0, .3, -h - .04, W * .95, .34, .16, KOYU if zirh else g.darkened(.2), .95)
	far(b, W * .36, .7, -h - .02, .36, .16)
	plaka(b, .4, -h - .14, -1)
	b.kutu(0, .32, h + .02, W * .93, .3, .14, KOYU)
	izgara(b, .8, h + .01, W * .6, .4, 5)
	cam(b, [Vector3(-w * .8, 1.45, h + .005), Vector3(w * .8, 1.45, h + .005), Vector3(w * .74, H - .4, h + .005), Vector3(-w * .74, H - .4, h + .005)], 0, 1, 0, 1, .05, false)
	stop(b, W * .42, .72, h + .0, .14, .42)
	for s in [-1, 1]:
		b.kutu(s * (w + .004), 1.2, 0, .016, .03, L * .94, g.darkened(.3))
		b.kutu(s * w * .8, H - .02, 0, .04, .05, L * .84, g.darkened(.2))
		b.kutu(s * .32, 1.13, -h - .05, .5, .025, .03, SIYAH, 1.0, s * .1)
		for zz in [-.2, .08, .4]: b.kutu(s * (w + .012), .62, zz * L, .012, .05, .1, Color("ff9a2e"))
	orgu(b, [[.02 * L, [[w * .5, H - .02], [w * .42, H + .02]]], [.06 * L, [[w * .58, H - .02], [w * .5, H + .22]]], [.3 * L, [[w * .58, H - .02], [w * .5, H + .22]]], [.34 * L, [[w * .5, H - .02], [w * .42, H + .02]]]], ACIK if not zirh else GRI)
	for i in 4: b.kutu(0, H + .22, .1 * L + i * .05 * L, w * .8, .02, .1, KOYU)
	b.kutu(0, H - .02, -.16 * L, .7, .07, .7, KOYU)
	if zirh:
		b.kutu(0, .5, -h - .26, W * .9, .1, .1, SIYAH)
		for s in [-1, 1]: b.kutu(s * W * .3, .3, -h - .26, .09, .6, .1, SIYAH)
	teker(b, W, [-.31 * L, .29 * L], .5, false, g.darkened(.12))
	Modeller._tepe(b, H, -.42 * L, W * .55, Color("ff3247"), Color("2f8bff"))

static func toma(b, L: float, W: float, H: float, g: Color) -> void:
	var w := W * .5
	sasi(b, L, W)
	kabin(b, L, W, H * .86, 2.05, g, true)
	var z0 := -L * .5 + 2.12
	var z1 := L * .5 - .05
	# su tankı: eğik omuzlu zırh gövde
	var c := orgu(b, [[z0, [[w * .9, .62], [w, .85], [w, 1.75], [w * .72, H]]], [z1 - .5, [[w * .9, .62], [w, .85], [w, 1.75], [w * .72, H]]], [z1, [[w * .86, .75], [w * .95, .95], [w * .95, 1.6], [w * .64, H - .4]]]], g, g.darkened(.04))
	var y: Array = c.yan[0][1]
	var u: Array = c.yan[0][2]
	for i in 4:
		yama(b, y, .02 + i * .245, .235 + i * .245, .5, .97, .025, g.darkened(.06))
		yama(b, u, .02 + i * .245, .235 + i * .245, .06, .92, .025, g.lightened(.03))
		for s in [-1, 1]: b.kutu(s * (w + .035), 1.36, lerpf(y[0].z, y[1].z, .13 + i * .245), .02, .05, .16, SIYAH)
	for i in 14: yama(b, u, .02 + i * .073, .03 + i * .073, .94, .99, .03, GRI)
	for s in [-1, 1]:
		b.kutu(s * w * .66, H + .1, (z0 + z1) * .5, .05, .05, (z1 - z0) * .8, GRI)
		for i in 4: b.kutu(s * w * .66, H - .02, lerpf(z0, z1, .12 + i * .25), .05, .14, .05, GRI)
		b.kutu(s * (w * .9), .42, .02 * L, .16, .34, 1.3, KOYU)
		# yan su püskürtücüler ve kameralar
		for i in 3: b.kutu(s * (w + .03), .7, z0 + .5 + i * 1.2, .08, .08, .12, SIYAH)
		b.kutu(s * w * .5, H, z0 + .1, .16, .2, .2, SIYAH)
		b.k = 2
		b.kutu(s * .7, H * .86 + .02, -L * .5 + 1.4, .26, .16, .1, Color("fff6cf"))
		b.k = 0
	b.kutu(0, H - .03, .3 * L, 1.0, .12, 1.0, KOYU, .9)
	b.kutu(0, H + .07, .3 * L, .5, .08, .5, GRI)
	# arka: yangın hortumu makarası, merdiven, pompa dolabı; yanda söndürme nozulları ve ikaz levhası
	b.kutu(0, .95, L * .5 - .02, W * .5, .8, .06, g.darkened(.1))
	for i in 5: b.kutu(0, 1.03 + i * .14, L * .5 + .02, W * .46, .03, .02, GRI)
	for i in 6: b.kutu(-W * .34, .75 + i * .33, L * .5 + .07, .36, .035, .06, KOYU)
	for x in [-.18, .18]: b.kutu(-W * .34 + x, .65, L * .5 + .07, .035, 2.0, .06, KOYU)
	b.kutu(W * .33, .95, L * .5 + .02, .42, .5, .1, Color("d8342f"))
	b.kutu(W * .33, 1.05, L * .5 + .09, .26, .28, .06, GRI)
	for s in [-1, 1]:
		for i in 6: b.kutu(s * (w + .02), .92, z0 + .3 + i * .22, .02, .1, .11, Color("e8b52a") if i % 2 else SIYAH)
		b.kutu(s * w * .5, H - .02, .43 * L, .06, .75, .06, SIYAH, .4)
		b.kutu(s * (w * .98), 1.9, z0 - .02, .1, .5, .06, KOYU)
	# dozer bıçağı: ortası öne çıkık, bacaklarla şasiye bağlı
	var zb := -L * .5 - .62
	for s in [-1, 1]:
		_dort(b, [Vector3(0, .2, zb), Vector3(s * w * 1.12, .2, zb + .34), Vector3(s * w * 1.12, 1.18, zb + .42), Vector3(0, 1.18, zb + .1)], Color("e6ecf2"), 1, Vector3(0, 0, -1))
		_dort(b, [Vector3(0, .2, zb + .06), Vector3(s * w * 1.12, .2, zb + .4), Vector3(s * w * 1.12, 1.18, zb + .48), Vector3(0, 1.18, zb + .16)], KOYU, 1, Vector3(0, 0, 1))
		_dort(b, [Vector3(0, 1.18, zb + .1), Vector3(s * w * 1.12, 1.18, zb + .42), Vector3(s * w * 1.12, 1.18, zb + .48), Vector3(0, 1.18, zb + .16)], Color("e8b52a"), 1, Vector3.UP)
		for i in 4:
			var o := .14 + i * .24
			_dort(b, [Vector3(s * w * o, .24, zb + .3 * o - .015), Vector3(s * w * (o + .12), .24, zb + .3 * (o + .12) - .015), Vector3(s * w * (o + .2), .5, zb + .03 + .3 * (o + .2) - .015), Vector3(s * w * (o + .08), .5, zb + .03 + .3 * (o + .08) - .015)], Color("e8b52a") if i % 2 == 0 else SIYAH, 1, Vector3(0, 0, -1))
		b.kutu(s * .75, .42, zb + .5, .14, .16, .8, SIYAH)
	teker(b, W, [-.29 * L, .27 * L], .62, true, g.darkened(.2))
	Modeller._tepe(b, H * .86 + .01, -L * .5 + .95, W * .6, Color("ff3247"), Color("2f8bff"))

static func agir(b, k: int, L: float, W: float, H: float, g: Color, t: String) -> void:
	var w := W * .5
	var boy := 1.95 if t != "itfaiye" else 2.5
	var kh := {"kamyonet": 2.25, "branda": 2.45, "itfaiye": 2.55, "merdiven": 2.4, "komuta": 2.7, "cekici": 2.35, "duvar": 2.4}[t] as float
	sasi(b, L, W)
	kabin(b, L, W, kh, boy, g, t == "duvar")
	var z0 := -L * .5 + boy + .1
	var z1 := L * .5 - .04
	var z := (z0 + z1) * .5
	var bl := z1 - z0
	match t:
		"duvar": _duvar(b, L, W, g, z0, z1)
		"kamyonet":
			# bariyer taşıyıcı: dikey panolar, vinç kolu
			b.kutu(0, .74, z, W, .14, bl, GRI)
			for i in 7:
				var zz := z0 + .5 + i * (bl - .9) / 6
				b.kutu(0, .9, zz, W - .24, .95, .07, Color("ffb02e") if i % 2 else ACIK)
				for x in 4: b.kutu(-W * .33 + x * W * .22, 1.1, zz, .28, .5, .09, Color("d8342f") if i % 2 == 0 else SIYAH)
			for s in [-1, 1]:
				b.kutu(s * (w - .04), .88, z, .06, .3, bl, g)
				for i in 4: b.kutu(s * (w - .04), .86, z0 + .1 + i * (bl - .2) / 3, .08, .85, .08, KOYU)
			b.kutu(0, .85, z0 + .12, .34, 1.45, .3, Color("e8b52a"), .8)
			b.kutu(0, 2.2, z0 + .9, .18, .2, 1.9, Color("e8b52a"))
		"branda":
			b.kutu(0, .74, z, W, .12, bl, KOYU)
			for s in [-1, 1]:
				b.kutu(s * (w - .03), .84, z, .06, .55, bl, g)
				for i in 5: b.kutu(s * (w + .01), .82, z0 + .12 + i * (bl - .24) / 4, .05, .6, .08, g.darkened(.2))
			var br := Color("7f7b4e")
			var ks := []
			for i in 9: ks.append([z0 + .05 + i * (bl - .1) / 8, [[w - .05, 1.36], [w - .03, H - .5], [w * .72, H - (.06 if i % 2 else 0.0)]]])
			orgu(b, ks, br)
			for i in 5: for s in [-1, 1]: b.kutu(s * (w - .01), 1.42, z0 + .3 + i * (bl - .6) / 4, .03, .28, .03, Color("4f4c2e"))
			b.kutu(0, .95, L * .5 - .0, W * .9, .5, .05, g.darkened(.1))
		"itfaiye":
			b.kutu(0, .7, z, W, H - .95, bl, g)
			dolap(b, W, z0 + .1, z1 - .1, .86, 1.02, 3)
			for s in [-1, 1]:
				b.kutu(s * (w + .015), 1.95, z, .03, .16, bl * .96, Color("f6e23a"))
				b.kutu(s * (w - .12), H - .26, z, .16, .18, bl, KOYU)
				b.kutu(s * .28, H - .12, z + .2, .07, .1, bl * .86, ACIK)
			for i in 10: b.kutu(0, H - .1, z0 + .5 + i * (bl - .7) / 10, .56, .05, .05, ACIK)
			b.kutu(-w * .62, H - .16, z + .2, .2, .2, bl * .8, Color("d9a520"))
			b.kutu(0, .82, L * .5 - .01, W * .78, 1.25, .06, Color("b9c6d2"))
			for i in 9: b.kutu(0, .88 + i * .13, L * .5 + .03, W * .74, .025, .02, GRI)
			for x in [-.5, .5]: b.koni(x, 1.0, L * .5 + .08, .1, .12, Color("e8b52a"), 6)
		"merdiven":
			b.kutu(0, .7, z, W, .72, bl, g)
			dolap(b, W, z0 + .1, z1 - .1, .78, .58, 4)
			b.kutu(0, 1.42, z, W - .1, .05, bl - .1, GRI)
			b.koni(0, 1.44, z + bl * .28, .85, .3, KOYU, 12)
			b.kutu(0, 1.45, z + bl * .28, 1.3, .4, 1.4, Color("d8232c"), .85)
			for s in [-1, 1]:
				b.kutu(s * .55, 1.45, -L * .5 + 2.6, .14, .72, .14, GRI)
				for zz in [z0 + .3, z1 - .5]: b.kutu(s * (w - .06), .3, zz, .28, .4, .3, Color("e8b52a"))
		"komuta":
			var c := orgu(b, [[z0, [[w * .97, .62], [w, .8], [w, H - .35], [w * .9, H]]], [z1, [[w * .97, .62], [w, .8], [w, H - .35], [w * .9, H]]]], g)
			var y: Array = c.yan[0][1]
			for i in 3: cam(b, y, .08 + i * .22, .24 + i * .22, .5, .88, .04)
			b.kutu(w + .015, .7, z1 - .7, .03, 1.7, .78, g.lightened(.12))
			b.kutu(w + .04, .4, z1 - .7, .3, .06, .7, GRI)
			# tente, uydu çanağı, direk
			b.kutu(-w - .03, H - .45, z, .14, .14, bl * .7, Color("53e6cc"))
			b.koni(0, H + .85, z + 1, .8, -.7, Color("eef3f7"), 12)
			b.kutu(0, H + .3, z + .85, .06, .55, .06, GRI)
			b.kutu(-.8, H - .05, z - 1.2, .12, 1.9, .12, GRI, .5)
			for i in 3: b.kutu(-.8, H + .6 + i * .4, z - 1.2, .7 - i * .16, .04, .04, GRI)
			b.kutu(.5, H - .02, z - 1.3, .9, .26, .8, ACIK, .9)
		"cekici":
			# kayar kasa ve kepçe
			b.kutu(0, .76, z, W, .13, bl + .3, GRI)
			for i in 9: b.kutu(0, .89, z0 + .3 + i * bl / 9, W * .9, .02, .1, KOYU)
			for s in [-1, 1]:
				b.kutu(s * (w - .04), .88, z, .08, .16, bl + .2, g)
				for i in 6: b.kutu(s * (w + .005), .79, z0 + .3 + i * bl / 6, .02, .1, .2, Color("d8342f") if i % 2 else ACIK)
			b.kutu(0, .88, z0 + .1, W * .9, 1.35, .1, KOYU)
			for x in [-.6, 0, .6]: b.kutu(x, .9, z0 + .1, .06, 1.6, .12, GRI)
			b.kutu(0, .92, z0 + .45, .7, .36, .4, Color("e8b52a"))
			b.kutu(0, .42, L * .5 + .5, .3, .14, 1.0, KOYU)
			b.kutu(0, .32, L * .5 + 1.0, W * .8, .14, .16, KOYU)
	var ak: Array = [-.335 * L, .3 * L] if L < 7.6 or t == "itfaiye" else [-.36 * L, .2 * L, .34 * L]
	teker(b, W, ak, .52, false, g.darkened(.15))
	var sari := k in [3, 13, 31, 29]
	Modeller._tepe(b, kh + .01, -L * .5 + 1.0, W * .64, Color("ffb02e") if sari else Color("ff3247"), Color("ffb02e") if sari else (Color("ff3247") if k in [25, 26, 91] else Color("2f8bff")))

static func heli(b, asker: bool) -> void:
	var g := Color("1c56b4") if not asker else Color("5d7036")
	var ak := Color("f4f8fc") if not asker else Color("8a9a5c")
	var kes := func(z: float, w: float, y0: float, y1: float) -> Array: return [z, [[w * .55, y0], [w, lerpf(y0, y1, .35)], [w, lerpf(y0, y1, .6)], [w * .6, y1]]]
	var c := orgu(b, [kes.call(-2.9, .25, .85, 1.1), kes.call(-2.5, .68, .5, 1.4), kes.call(-1.5, .96, .32, 2.12), kes.call(-.9, 1.02, .3, 2.32), kes.call(1.0, 1.02, .3, 2.34), kes.call(1.9, .72, .62, 2.14), kes.call(2.6, .34, 1.3, 2.0), kes.call(5.4, .17, 1.72, 2.0)], g)
	for i in [0, 1]:
		for j in [2]: cam(b, c.yan[i][j], .08, .94, .08, .9, .04)
	cam(b, c.ust[1], .05, .92, .1, .9, .05, false)
	cam(b, c.yan[1][1], .3, .95, .1, .9, .04)
	var y := [Vector3(1.03, .95, -.9), Vector3(1.03, .95, 1.0), Vector3(.98, 1.85, 1.0), Vector3(.98, 1.85, -.9)]
	cam(b, y, .04, .36, .1, .95, .04)
	yama(b, y, .4, .97, -.55, 1.05, .03, g.lightened(.08))
	cam(b, y, .47, .9, .3, .92, .04, true, .04)
	for s in [-1, 1]:
		b.kutu(s * 1.045, .62, .5, .02, .2, 3.0, ak)
		b.kutu(s * .36, 1.84, 3.9, .02, .16, 2.4, ak, 1.0, s * .02)
		b.kutu(s * 1.08, .0, -.2, .12, .1, 3.9, GRI)
		b.kutu(s * 1.08, .05, -2.2, .1, .1, .3, GRI, .7)
		for z in [-1.2, .9]: b.kutu(s * .95, .05, z, .09, .5, .1, GRI)
		b.kutu(s * .62, 2.24, .9, .34, .34, 1.3, KOYU, .8)
		b.kutu(s * .62, 2.32, 1.62, .22, .2, .2, SIYAH)
	b.kutu(0, 2.28, .2, .9, .4, 1.9, g.darkened(.15), .7)
	b.kutu(0, 2.62, .1, .2, .42, .2, GRI)
	orgu(b, [[4.7, [[.09, 1.8], [.06, 2.0]]], [5.2, [[.09, 1.8], [.05, 3.0]]], [5.75, [[.08, 1.8], [.04, 3.1]]]], ak)
	b.kutu(0, 2.0, 4.7, 1.9, .07, .45, g, .9)
	b.kutu(0, 1.3, 5.3, .07, .5, .4, g, 1.2)
	# burun kamerası ve projektör
	b.kutu(0, .3, -2.3, .32, .3, .32, SIYAH, .8)
	b.k = 2
	b.kutu(0, .24, -1.7, .26, .08, .26, Color("fff6cf"))
	b.uv = Vector2(0, 1)
	b.kutu(0, .22, 1.6, .2, .1, .2, Color("ff3247"))
	b.k = 0
	b.uv = Vector2.ZERO

static func motor(b) -> void:
	var ak := Color("f4f8fc")
	var kr := Color("d8342f")
	orgu(b, [[-.95, [[.05, .78], [.13, .92], [.08, 1.04]]], [-.62, [[.14, .55], [.25, .92], [.17, 1.16]]], [-.3, [[.18, .42], [.24, .8], [.15, 1.04]]]], ak)
	b.k = 1
	_dort(b, [Vector3(-.14, 1.12, -.72), Vector3(.14, 1.12, -.72), Vector3(.1, 1.44, -.5), Vector3(-.1, 1.44, -.5)], Color("6fb3d2"), 1, Vector3(0, .3, -1))
	b.k = 0
	orgu(b, [[-.36, [[.13, .72], [.19, .86], [.1, 1.03]]], [.1, [[.14, .68], [.18, .82], [.1, .96]]]], kr)
	b.kutu(0, .4, -.05, .34, .36, .6, KOYU)
	for i in 4: b.kutu(0, .44 + i * .07, -.05, .4, .025, .4, GRI)
	b.kutu(0, .8, .42, .3, .12, .74, SIYAH, .85)
	b.kutu(0, .62, .5, .24, .2, .7, ak, .9)
	for s in [-1, 1]:
		b.kutu(s * .33, .52, .62, .24, .38, .56, ak, .92)
		b.kutu(s * .455, .62, .62, .01, .1, .5, kr)
		b.kutu(s * .2, .34, .5, .09, .1, .9, GRI)
		b.kutu(s * .33, 1.06, -.46, .26, .04, .05, SIYAH, 1.0, s * .3)
		b.kutu(s * .33, 1.18, -.58, .13, .09, .04, SIYAH)
		b.kutu(s * .11, .36, -.72, .045, .62, .06, GRI)
	b.kutu(0, .88, .8, .5, .36, .4, ak, .9)
	b.kutu(0, .7, -.79, .16, .05, .6, kr)
	far(b, .0, .93, -.93, .18, .12)
	stop(b, .0, .8, 1.02, .26, .08)
	Modeller._tepe(b, 1.24, .8, .34, Color("ff3247"), Color("2f8bff"))
	for z in [-.78, .78]:
		b.tekerlek(.05, z, .38, z < 0)
		b.tekerlek(-.05, z, .38, z < 0)

## Biçim ölçüleri: camın alt/üst başlangıcı ve bitişi z oranı, yan cam dilimleri, kapı çizgileri.
const BINEK := {
	"sedan": {"alt": .22, "burun": .84, "kaput": .97, "bel": .99, "bagaj": 1.03, "z": [-.25, -.075, .2, .41], "tavan": .84, "cam": [[.07, .46], [.49, .82]], "kapi": [-.15, .05, .22]},
	"suv": {"alt": .36, "burun": .98, "kaput": 1.14, "bel": 1.16, "z": [-.22, -.11, .44, .485], "tavan": .86, "cam": [[.04, .33], [.36, .64], [.67, .97]], "kapi": [-.14, .06, .25]},
	"pikap": {"alt": .4, "burun": 1.0, "kaput": 1.15, "bel": 1.17, "bagaj": 1.12, "z": [-.22, -.11, .1, .14], "tavan": .86, "cam": [[.06, .48], [.52, .94]], "kapi": [-.14, -.0, .12]},
	"minibus": {"alt": .3, "burun": .98, "kaput": 1.18, "bel": 1.24, "z": [-.41, -.27, .485, .5], "tavan": .92, "cam": [[.03, .22], [.26, .48], [.52, .73], [.77, .97]], "kapi": [-.29, -.11, .12]}}

static func yap(b, k: int) -> void:
	if k in [5, 14]: return heli(b, k == 14)
	if k == 7: return motor(b)
	var a: Array = Modeller.ARAC[k]
	var L: float = a[0]
	var W: float = a[1]
	var H: float = a[2]
	var g := Color(a[3])
	var t: String = a[6]
	var ks := Color(a[4]) if a[4] != "" else Color.TRANSPARENT
	var k2 := Color(a[5]) if a[5] != "" else g
	match t:
		"zirh": return zirhli(b, k, L, W, H, g, ks)
		"kama": return kama(b, L, W, H, g, [-.31 * L, .3 * L] if k == 12 else [-.35 * L, -.13 * L, .12 * L, .34 * L], .56 if k == 12 else .54, k == 16)
		"otobus":
			otobus(b, k, L, W, H, g)
			if ks.a > 0: Modeller._kusak(b, L * .97, W, .6, .36, ks, k2)
			return
		"kamyon":
			toma(b, L, W, H, g)
			Modeller._kusak(b, L * .62, W + .02, 1.0, .24, ks, k2, L * .15)
			return
		"tanker": return _tanker(b, L, W, H, g, ks)
		"kamyonet", "branda", "itfaiye", "merdiven", "komuta", "cekici", "duvar":
			agir(b, k, L, W, H, g, t)
			if t == "duvar": Modeller._kusak(b, 1.7, W + .02, .86, .2, ks, k2, -L * .5 + 1.05)
			if t in ["kamyonet", "komuta", "merdiven"]: Modeller._kusak(b, 1.7, W + .02, .86, .26, ks, k2, -L * .5 + 1.05)
			if t == "komuta": Modeller._kusak(b, L * .66, W + .03, .84, .34, ks, k2, L * .15)
			return
	var o: Dictionary = BINEK[t].duplicate()
	var hizmet := k in [20, 21, 27, 28, 39, 90]
	if hizmet:
		o.cam = [[.03, .22]] if k in [20, 28, 39] else [[.03, .22], [.3, .5]]
		o.arka_cam = k in [21, 27, 90]
	if k in [10]: o.cam = [[.03, .22], [.55, .95]]
	if k in [9, 18, 34]: o.tampon = SIYAH
	var c := binek(b, L, W, H, g, o)
	var r := {"sedan": .34, "suv": .41, "pikap": .43, "minibus": .38}[t] as float
	teker(b, W, [-.325 * L, .31 * L], r, false, g.darkened(.1) if t in ["sedan", "minibus"] else KOYU)
	if ks.a > 0 and k != 36: Modeller._kusak(b, L * .92, W, {"sedan": .43, "minibus": .62}.get(t, .54) as float, .24 if t == "sedan" else .32, ks, k2)
	if k >= 93: return
	var tz := {"sedan": .06, "suv": -.02, "pikap": -.02, "minibus": -.2}[t] as float
	if k == 36:
		# sivil ekip: tavana mıknatıslı tek tepe lambası
		b.kutu(-.3, H, -.02 * L, .24, .04, .24, SIYAH)
		b.k = 2
		b.uv = Vector2(1, 1)
		b.kutu(-.3, H + .04, -.02 * L, .17, .13, .17, Color("2f8bff"), .8)
		b.uv = Vector2.ZERO
		b.k = 0
	else:
		var kir := k in [21, 24]
		Modeller._tepe(b, H + .01, tz * L, W * .62, Color("ff3247"), Color("ff3247") if kir else Color("2f8bff"))
	if t != "minibus" and k != 36: demir(b, L, o.alt - .02, W)
	match k:
		0, 8: b.kutu(0, H - .01, .3 * L, .03, .6, .03, SIYAH, .4)
		9:
			sepet(b, H, W, .16 * L, 2.0, [[-.3, -.4, .5, .3, .9, "2f3b2c"], [.4, .2, .42, .36, .6, "1d2630"]])
			for s in [-1, 1]:
				b.kutu(s * (W * .5 + .13), .42, .02 * L, .24, .06, L * .5, SIYAH)
				b.kutu(s * W * .43, H - .1, .08 * L, .05, .05, 1.8, SIYAH)
			b.kutu(0, 1.0, L * .5 + .13, .74, .74, .2, SIYAH, .94)
		18: b.kutu(.55, H - .01, .4 * L, .035, .4, .3, SIYAH, .4)
		22: sepet(b, H, W, .16 * L, 1.8, [[0, 0, .9, .16, 1.1, "4a5a48"]])
		24:
			b.kutu(0, 1.0, .33 * L, W * .92, .55, L * .3, g)
			dolap(b, W * .96, .19 * L, .47 * L, 1.1, .42, 2, ACIK)
			b.kutu(0, 1.55, .33 * L, W * .8, .3, L * .26, KOYU, .9)
			sepet(b, H, W, 0, 1.3, [[0, 0, .3, .12, 1.5, "ffd257"]])
			b.kutu(-.5, 1.85, .33 * L, .3, .3, 1.2, Color("ffd257"))
			b.kutu(.4, 1.85, .33 * L, .5, .26, 1.0, Color("d8342f"))
		32:
			sepet(b, H, W, .18 * L, 1.8, [[-.3, 0, .55, .22, 1.0, "41513a"]])
			b.kutu(0, 1.02, L * .5 + .12, .72, .72, .18, SIYAH, .94)
		35:
			b.kutu(0, H, .12 * L, 1.2, .16, 2.4, KOYU)
			for s in [-1, 1]: b.kutu(s * (W * .5 + .02), 1.35, .16 * L, .03, .74, 2.1, Color("ffb02e"))
			for i in 6: for s in [-1, 1]: b.kutu(s * (W * .5 + .04), 1.35, .16 * L - .9 + i * .36, .01, .74, .15, SIYAH)
			# açık arkada robot rampası
			b.kutu(0, .32, L * .5 + .7, 1.0, .06, 1.3, GRI)
		20, 39:
			b.koni(0, H - .02, .14 * L, .6, .12, KOYU, 12)
			if k == 39:
				for x in [-.7, .7]: b.kutu(x, H, .32 * L, .3, .3, .7, KOYU, .9)
				b.kutu(0, H - .02, .38 * L, .9, .22, .5, GRI, .9)
		21, 27, 90:
			b.kutu(0, H + .01, .2 * L, .34, .05, 1.2, Color("e8324a"))
			b.kutu(0, H + .01, .2 * L, 1.2, .05, .34, Color("e8324a"))
			for s in [-1, 1]:
				b.kutu(s * (W * .5 - .02), H - .22, .16 * L, .05, .12, .4 * L, Color("e8324a"))
				b.kutu(s * (W * .5 - .02), 1.6, .33 * L, .06, .5, .16, Color("e8324a"))
				b.kutu(s * (W * .5 - .02), 1.77, .33 * L, .06, .16, .5, Color("e8324a"))
				b.k = 2
				b.uv = Vector2(0 if s < 0 else 1, 1)
				b.kutu(s * (W * .5 - .1), H - .08, .47 * L, .16, .12, .12, Color("2f8bff"))
				b.uv = Vector2.ZERO
				b.k = 0
		28: for s in [-1, 1]: for i in 5: b.kutu(s * (W * .5 - .0), 1.45, .02 * L + i * .32, .05, .5, .2, KOYU)
		10: for s in [-1, 1]:
			b.koni(s * .42, H + .18, -.02 * L, .2, .3, KOYU, 8)
			b.kutu(s * .42, H, .12 * L, .4, .3, .5, KOYU, .8)
		6: for s in [-1, 1]: b.kutu(s * (W * .5 + .01), 1.12, .02 * L, .03, .04, .44 * L, SIYAH)
