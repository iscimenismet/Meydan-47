class_name Agir
## Ağır araçlar: kamyon kabini, kapalı kasa, açık kasa, otobüs. Gövde kalıbıyla örülür (Govde).
## t: burundan arkaya uzaklık (metre).

const SIYAH := Color("14181c")
const PLASTIK := Color("24292e")
const CAM := Color("22343f")
const DEMIR := Color("7d868e")
const JANT := Color("b4bcc3")

static func _hazir(b) -> void:
	b.agirlikli = true
	b.yum = .92

## Tekerlek yuvası eğrisi.
static func _yay(t: float, r: float, dip: float, n := 10) -> Array:
	var y := []
	for i in n + 1:
		var a := PI - PI * i / n
		y.append(Vector2(t + cos(a) * r, .52 + sin(a) * r))
	y[0].y = dip
	y[n].y = dip
	return y

## Öne kabinli kamyon burnu: pahlı köşe, yatık geniş cam, panjurlu yüz, köşeyi dönen plastik tampon, gömme farlar.
static func kabin(b, L: float, W: float, H: float, boy: float, g: Color, zirh := false, aks := 0.0) -> Govde:
	_hazir(b)
	var v := Govde.new(b, L, g)
	var w := W * .5
	if aks == 0.0: aks = .165 * L if L < 7.6 or boy > 2.2 else .14 * L
	v.yuva(_yay(aks, .64, .56), .05, .075, PLASTIK, .5)
	var ys := func(t: float) -> float: return 1.42 + (H - .12 - 1.42) * t / .36
	v.kabuk([
		[0.0, [[w * .82, .5], [w * .89, .56], [w * .9, 1.24], [w * .88, 1.36], [w * .82, 1.42]]],
		[.1, [[w * .9, .5], [w * .985, .56], [w * .99, 1.3], [w * .965, ys.call(.1) - .1], [w * .87, ys.call(.1)]]],
		[.36, [[w * .9, .5], [w, .56], [w, 1.36], [w * .94, H - .32], [w * .85, H - .12]]],
		[.62, [[w * .9, .5], [w, .56], [w, 1.36], [w * .93, H - .2], [w * .8, H]]],
		[boy - .1, [[w * .9, .5], [w, .56], [w, 1.36], [w * .93, H - .2], [w * .8, H]]],
		[boy, [[w * .88, .5], [w * .97, .56], [w * .97, 1.36], [w * .9, H - .24], [w * .76, H - .05]]]])
	v.camurluk_bas()
	var N := Vector3.FORWARD
	# ön cam: siyah kuşak içinde tek parça, üstünde güneşlik, altında silecekler
	var a0 := Vector3(0, 1.43, v.z(.004))
	var u := Vector3(0, H - .13 - 1.43, .35)
	var h := u.length()
	u /= h
	var n := Vector3(0, u.z, -u.y)
	var f := Govde.duz(a0, Vector3.RIGHT, u)
	v.pencere([[-w * .85, .04], [w * .85, .04], [w * .82, h - .03], [-w * .82, h - .03]], f, n, .055, .016, SIYAH, 2 if zirh else 0, CAM if not zirh else Color("55707e"))
	for s in [-1.0, 1.0]:
		v.boru(f.call(Vector2(s * w * .5 - .3, .07)) + n * .03, f.call(Vector2(s * w * .5 + .28, .17)) + n * .03, .011, SIYAH, 4)
		v.boru(f.call(Vector2(s * w * .5 - .3, .03)) + n * .02, f.call(Vector2(s * w * .5 - .02, .12)) + n * .03, .013, SIYAH, 4)
	v.dort(Vector3(-w * .84, H - .1, v.z(.4)), Vector3(w * .84, H - .1, v.z(.4)), Vector3(w * .86, H - .2, v.z(.12)), Vector3(-w * .86, H - .2, v.z(.12)), SIYAH, Vector3(0, 1, -.4))
	v.dort(Vector3(-w * .84, H - .13, v.z(.4)), Vector3(w * .84, H - .13, v.z(.4)), Vector3(w * .86, H - .23, v.z(.12)), Vector3(-w * .86, H - .23, v.z(.12)), SIYAH, Vector3(0, -1, 0))
	v.dort(Vector3(-w * .86, H - .23, v.z(.12)), Vector3(w * .86, H - .23, v.z(.12)), Vector3(w * .86, H - .2, v.z(.12)), Vector3(-w * .86, H - .2, v.z(.12)), PLASTIK, N)
	for i in 3: v.lamba(Vector3((i - 1) * w * .5, H - .06, v.z(.47)), Vector3(0, .5, -1).normalized(), .03, Color("ffb648"), PLASTIK)
	# yüz: geniş panjur, orta çıta, alt kapak derzi
	var on := Govde.duz(Vector3(0, 0, v.z(0)), Vector3.RIGHT, Vector3.UP)
	v.panjur([[-w * .68, .82], [w * .68, .82], [w * .78, 1.28], [-w * .78, 1.28]], on, N, 6, PLASTIK.lightened(.07), .03, .05, .026)
	v.levha(Govde.dik(-w * .74, 1.02, w * .74, 1.055), on, N, .034, Color("c3cad0"), 0, .006)
	v.levha(Govde.dik(-w * .84, 1.345, w * .84, 1.352), on, N, .003, SIYAH, 0, 0.0)
	# tampon: köşeyi dönen koyu plastik, ortası gövde renkli
	var t2 := Govde.new(b, L, PLASTIK if not zirh else SIYAH)
	t2.kabuk([
		[-.13, [[w * .74, .32], [w * .8, .38], [w * .82, .7], [w * .76, .76]]],
		[-.05, [[w * .88, .3], [w * .97, .37], [w * .98, .72], [w * .92, .79]]],
		[.16, [[w * .92, .3], [w * 1.015, .37], [w * 1.02, .74], [w * .96, .81]]],
		[maxf(.3, aks - .68), [[w * .92, .34], [w * 1.015, .4], [w * 1.015, .74], [w * .96, .8]]]])
	var tm := Govde.duz(Vector3(0, 0, v.z(-.13)), Vector3.RIGHT, Vector3.UP)
	v.levha([[-w * .4, .6], [w * .4, .6], [w * .44, .74], [-w * .44, .74]], tm, N, .014, g if not zirh else SIYAH.lightened(.06), 0, .008)
	v.panjur([[-w * .36, .4], [w * .36, .4], [w * .38, .55], [-w * .38, .55]], tm, N, 3, SIYAH, 0.0, .03, .01)
	Zirhli._plaka(v, .48, -.13 - .02, -1)
	var far := [[-.075, .47], [.19, .5], [.19, .7], [-.06, .7]]
	t2.kapla(far, .006, Color("10161a"), 1, .05)
	for s in [-1.0, 1.0]:
		v.levha(Govde.dik(s * w * .6 - w * .17, .46, s * w * .6 + w * .17, .69), tm, N, .008, Color("10161a"), 1, 0.0)
		for i in 2: v.lamba(Vector3(s * w * (.5 + i * .19), .575, v.z(-.138)), N, .062, Color("fff6dc"), Color("59636b"))
		v.isik(Govde.dik(s * w * .6 - w * .16, .665, s * w * .6 + w * .16, .682), tm, N, .014, Color("f4f8ff"))
		var p := Vector2(.05, .6)
		v.isik(Govde.dik(.0, .54, .1, .66), t2.yan(s), t2.yan_n(s, p), .012, Color("ff9a2a"))
		v.halka(Vector3(s * w * .34, .33, v.z(-.12)), Color("c23a2c"), .05)
	# yan: kapı, cam, kol, basamak, sinyal
	var ka := boy - .42 if boy < 2.2 else 1.44
	v.yan_pencere([[.4, 1.47], [ka, 1.47], [ka, H - .34], [.58, H - .34]], .04, .012, SIYAH, 2 if zirh else 0)
	v.derz([[.33, .84], [.33, 1.42], [.55, H - .27], [ka + .08, H - .27], [ka + .08, 1.18]], false, .016)
	v.kol(ka - .08, 1.38, .17)
	if boy > 2.2:
		v.yan_pencere(Govde.dik(ka + .2, 1.47, boy - .22, H - .34), .04, .012, SIYAH, 2 if zirh else 0)
		v.derz([[ka + .13, 1.2], [ka + .13, H - .27], [boy - .13, H - .27], [boy - .13, .66]], false, .016)
		v.kol(boy - .26, 1.38, .17)
	else: v.derz([[boy - .22, .62], [boy - .22, H - .3]], false, .012)
	var bs: float = aks - .7
	if bs > .28:
		v.kab(Govde.dik(.1, .6, bs, 1.08), .004, SIYAH, 0.0)
		for y in [.66, .94]: b.kutu(0, y, v.z((.1 + bs) * .5), W + .06, .04, bs - .08, PLASTIK.lightened(.08))
	for s in [-1.0, 1.0]:
		v.tutamak(Vector3(s * w, 1.0, v.z(ka + .16)), Vector3(s * w * .965, 1.7, v.z(ka + .16)), Vector3(s, 0, 0), SIYAH)
		# çift ayna: kol, kabuk, cam
		var o := Vector3(s * (w + .2), 1.6, v.z(.1))
		v.hat([Vector3(s * w * .96, 1.5, v.z(.3)), o + Vector3(0, -.02, 0), o + Vector3(0, .62, 0), Vector3(s * w * .92, H - .24, v.z(.42))], .016, SIYAH, 5)
		b.pahli(o.x, 1.72, o.z, .2, .46, .13, PLASTIK, .94, 0.0)
		b.pahli(o.x, 1.5, o.z, .19, .19, .12, PLASTIK, .94, 0.0)
		b.k = 1
		b.kutu(o.x, 1.75, o.z + .068, .16, .4, .006, Color("86a3b2"))
		b.kutu(o.x, 1.52, o.z + .063, .15, .15, .006, Color("86a3b2"))
		b.k = 0
	b.kutu(0, .9, v.z(boy) + .04, W * .86, H - 1.1, .06, SIYAH)
	b.kutu(0, H - .02, v.z(boy - .5), W * .3, .05, .4, g.darkened(.1), .9)
	return v

## Şasi: iki kiriş, yakıt deposu, akü sandığı, hava tüpü, arka tampon ve stoplar.
static func sasi(b, v: Govde, W: float, t0: float) -> void:
	var L := v.L
	for s in [-1, 1]:
		b.kutu(s * .42, .56, v.z(L * .5 + .1), .09, .24, L - .3, SIYAH)
	b.kutu(0, .6, v.z(L * .5), .8, .12, L * .9, SIYAH)
	v.boru(Vector3(-W * .5 + .24, .66, v.z(t0 + .1)), Vector3(-W * .5 + .24, .66, v.z(t0 + 1.1)), .23, Color("a9b1b8"), 12)
	for i in 2: v.boru(Vector3(-W * .5 + .24, .66, v.z(t0 + .32 + i * .5)), Vector3(-W * .5 + .24, .66, v.z(t0 + .37 + i * .5)), .24, SIYAH, 12)
	b.kutu(W * .5 - .24, .46, v.z(t0 + .42), .42, .42, .6, PLASTIK, .97)
	v.boru(Vector3(W * .5 - .16, .56, v.z(t0 + .85)), Vector3(W * .5 - .16, .56, v.z(t0 + 1.35)), .1, DEMIR, 8)
	arka(v, W, L)

static func arka(v: Govde, W: float, L: float) -> void:
	var b = v.b
	var B := Vector3.BACK
	b.kutu(0, .44, v.z(L) - .06, W * .96, .16, .14, PLASTIK)
	var fa := Govde.duz(Vector3(0, 0, v.z(L) + .012), Vector3.RIGHT, Vector3.UP)
	for s in [-1.0, 1.0]:
		v.levha(Govde.dik(s * W * .39 - .19, .45, s * W * .39 + .19, .59), fa, B, .02, SIYAH, 0, 0.0)
		v.isik(Govde.dik(s * W * .39 - .17, .465, s * W * .39 + .04, .575), fa, B, .026, Color("a01218"), true)
		v.isik(Govde.dik(s * W * .39 + .05, .465, s * W * .39 + .17, .575), fa, B, .026, Color("ff9a2a"))
	Zirhli._plaka(v, .52, L + .015, 1)

## Açık kasalı kamyonda arka tekerlek çamurluğu ve paçalık.
static func camurluk(v: Govde, t: float, W: float, r: float, c := PLASTIK) -> void:
	var w := W * .5
	for s in [-1.0, 1.0]:
		var P := func(a: float, k: float, xx: float) -> Vector3: return Vector3(s * xx, r - .02 + sin(a) * (r + k), v.z(t - cos(a) * (r + k)))
		for i in 7:
			var a := PI * (.06 + .88 * i / 7.0)
			var d := PI * (.06 + .88 * (i + 1) / 7.0)
			var o := Vector3(0, sin((a + d) * .5), -cos((a + d) * .5))
			v.dort(P.call(a, .1, w + .01), P.call(d, .1, w + .01), P.call(d, .1, w - .36), P.call(a, .1, w - .36), c, o)
			v.dort(P.call(a, .04, w + .01), P.call(d, .04, w + .01), P.call(d, .1, w + .01), P.call(a, .1, w + .01), c.lightened(.06), Vector3(s, 0, 0))
			v.dort(P.call(a, .04, w + .01), P.call(d, .04, w + .01), P.call(d, .04, w - .36), P.call(a, .04, w - .36), SIYAH, -o)
		v.b.kutu(s * (w - .18), .16, v.z(t + r + .12), .32, .44, .025, SIYAH)

## Kapalı kasa kabuğu: köşesi pahlı, tekerlek yuvası kesik.
static func kasa(b, L: float, W: float, g: Color, t0: float, t1: float, y0: float, y1: float, aks: Array, us := .94, kose := .1) -> Govde:
	_hazir(b)
	var v := Govde.new(b, L, g)
	var w := W * .5
	for t in aks: v.yuva(_yay(t, .63, y0 + .02), .035, .06, PLASTIK, .5)
	var k := [[w * .95, y0], [w, y0 + .06], [w, y1 - .16 if y1 - y0 > .9 else y1 - .1], [w - .02, y1 - kose], [w * us, y1]]
	v.kabuk([[t0, k], [t1, k]])
	v.camurluk_bas()
	return v

## Alüminyum sürgülü dolap kapağı: çerçeve, lameller, tutamak çubuğu, tepe ışığı.
static func dolap(v: Govde, t0: float, y0: float, t1: float, y1: float, c := Color("bcc6ce")) -> void:
	for s in [-1.0, 1.0]:
		var q := [[t0, y0], [t1, y0], [t1, y1], [t0, y1]]
		if s < 0: q = [q[1], q[0], q[3], q[2]]
		var m := Vector2((t0 + t1) * .5, (y0 + y1) * .5)
		v.panjur(q, v.yan(s), v.yan_n(s, m), maxi(4, roundi((y1 - y0) / .1)), c, .03, .03, .008)
		v.boru(v.yan(s).call(Vector2(t0 + .12, y0 + .09)) + Vector3(s * .03, 0, 0), v.yan(s).call(Vector2(t1 - .12, y0 + .09)) + Vector3(s * .03, 0, 0), .014, SIYAH, 5)

## Eğik ikaz bandı: iki renk çapraz dilim, yana ya da arkaya.
static func capraz(v: Govde, f: Callable, n: Vector3, x0: float, x1: float, y0: float, y1: float, a: Color, c: Color, adet: int) -> void:
	v.levha(Govde.dik(x0, y0, x1, y1), f, n, .008, a, 0, 0.0)
	var d := (x1 - x0) / adet
	for i in adet:
		var q := [[x0 + d * i, y0], [x0 + d * (i + .5), y0], [x0 + d * (i + 1.0), y1], [x0 + d * (i + .5), y1]]
		v.levha(q, f, n, .012, c, 0, 0.0)

static func kasali(b, k: int, L: float, W: float, H: float, g: Color, t: String, ks: Color, k2: Color) -> void:
	var w := W * .5
	var boy := 1.95 if t != "itfaiye" else 2.5
	var kh: float = {"kamyonet": 2.3, "branda": 2.45, "itfaiye": 2.55, "merdiven": 2.4, "komuta": 2.7, "cekici": 2.35, "duvar": 2.4, "platform": 2.5}[t]
	var ak: Array = [.165 * L, .8 * L] if L < 7.6 or t == "itfaiye" else [.14 * L, .7 * L, .84 * L]
	if t == "platform": ak = [.16 * L, .7 * L, .87 * L]
	var v := kabin(b, L, W, kh, boy, g, t in ["duvar", "platform"], ak[0])
	var z0 := v.z(boy + .1)
	var z1 := v.z(L - .04)
	var z := (z0 + z1) * .5
	var bl := z1 - z0
	var on := boy + .1
	var fa := Govde.duz(Vector3(0, 0, v.z(L)), Vector3.RIGHT, Vector3.UP)
	var B := Vector3.BACK
	var sari := Color("e8b52a")
	var DOSEME := Color("565d63")
	sasi(b, v, W, on)
	var acik := t in ["kamyonet", "branda", "cekici", "duvar"]
	if acik:
		for i in range(1, ak.size()): camurluk(v, ak[i], W, .52)
		b.kutu(0, 1.06, z, W, .1, bl, PLASTIK)
		b.kutu(0, 1.16, z, W - .06, .02, bl - .04, DOSEME)
		for i in int(bl / .7): b.kutu(0, .84, z0 + .4 + i * .7, W * .9, .22, .08, SIYAH)
	match t:
		"kamyonet":
			# bariyer taşıyıcı: dik istif panolar, ön duvar, katlanır vinç
			for i in 8:
				var zz := z0 + .95 + i * (bl - 1.25) / 7
				var yy := 1.2
				b.kutu(0, yy, zz, W - .3, .06, .06, DEMIR)
				b.kutu(0, yy + .92, zz, W - .3, .05, .06, DEMIR)
				for s in [-1, 1]: b.kutu(s * (w - .18), yy, zz, .05, .97, .06, DEMIR)
				capraz(v, Govde.duz(Vector3(0, 0, zz + .02), Vector3.RIGHT, Vector3.UP), B, -w + .2, w - .2, yy + .5, yy + .84, Color("eef2f4"), Color("cf2e28"), 7)
				capraz(v, Govde.duz(Vector3(0, 0, zz - .02), Vector3.RIGHT, Vector3.UP), Vector3.FORWARD, -w + .2, w - .2, yy + .5, yy + .84, Color("eef2f4"), Color("cf2e28"), 7)
				for j in 5: b.kutu(-w * .6 + j * w * .3, yy + .05, zz, .025, .45, .025, DEMIR)
			for s in [-1, 1]:
				b.kutu(s * (w - .03), 1.18, z, .05, .3, bl - .08, g)
				for i in 5: b.kutu(s * (w - .01), 1.1, z0 + .1 + i * (bl - .2) / 4, .05, .44, .07, PLASTIK)
			b.kutu(0, 1.18, z1 - .03, W - .1, .3, .05, g)
			b.kutu(0, 1.18, z0 + .06, W - .1, 1.02, .06, g)
			b.kutu(-.3, 1.18, z0 + .42, .34, 1.2, .34, sari, .84)
			v.boru(Vector3(-.3, 2.36, z0 + .42), Vector3(.5, 2.62, z0 + .6), .1, sari, 8)
			v.boru(Vector3(.5, 2.62, z0 + .6), Vector3(-.7, 2.5, z0 + .72), .075, sari, 8)
			v.boru(Vector3(.3, 1.5, z0 + .5), Vector3(.3, 2.5, z0 + .56), .04, Color("c9d0d6"), 6)
			v.halka(Vector3(-.7, 2.36, z0 + .72), SIYAH, .06)
		"branda":
			# branda: çemberler arasında sarkan bez, ipler, perçinli yan kapak
			for s in [-1, 1]:
				b.kutu(s * (w - .03), 1.16, z, .06, .5, bl, g)
				for i in 6: b.kutu(s * (w + .008), 1.12, z0 + .1 + i * (bl - .2) / 5, .035, .56, .07, g.darkened(.22))
				b.kutu(s * (w + .012), 1.62, z, .03, .05, bl, g.darkened(.15))
			var br := Color("77734b")
			var kt := []
			var adet := 5
			for i in adet * 4 + 1:
				var o := i / 4.0
				var sark := .07 * absf(sin(o * PI))
				kt.append([on + .04 + (bl - .08) * i / (adet * 4), [[w - .03 - sark * .3, 1.6], [w - .02 - sark * .5, 1.75], [w - .05 - sark * .6, H - .5], [w * .84 - sark * .4, H - .16 - sark * .5], [w * .5, H - sark]]])
			var bz := Govde.new(b, L, br)
			b.yum = .75
			bz.kabuk(kt, true, true, .05)
			for s in [-1, 1]:
				for i in 11:
					var zz := z0 + .2 + i * (bl - .4) / 10
					v.boru(Vector3(s * (w - .0), 1.72, zz), Vector3(s * (w + .02), 1.52, zz + .06), .009, Color("d8d2b4"), 4)
			b.kutu(0, 1.16, z1 - .01, W * .97, .5, .05, g.darkened(.06))
			for s in [-1, 1]: b.kutu(s * w * .7, 1.2, z1 + .03, .06, .4, .03, SIYAH)
			v.derz([[on + .1, 1.4], [on + bl - .1, 1.4]], false, .01)
		"itfaiye":
			var c := kasa(b, L, W, g, on, L, .56, H - .06, [ak[1]])
			dolap(c, 2.72, .74, 4.02, 1.94)
			dolap(c, 4.12, .74, 5.46, 1.94)
			dolap(c, 5.58, 1.32, 6.92, 1.94)
			dolap(c, 7.0, .74, 7.66, 1.94)
			c.kab(Govde.dik(on + .04, 2.02, L - .06, 2.14), .006, Color("f4e23c"), 0.0)
			c.kab(Govde.dik(on + .04, .6, 5.5, .68), .006, Color("f4e23c"), 0.0)
			v.kapla(Govde.dik(.5, 1.18, boy - .04, 1.29), .005, Color("f4e23c"), 0, .2)
			c.panjur([[-.62, .8], [.62, .8], [.62, 2.0], [-.62, 2.0]], fa, B, 12, Color("bcc6ce"), .03, .03, .008)
			for s in [-1.0, 1.0]:
				capraz(c, fa, B, minf(s * .72, s * 1.14), maxf(s * .72, s * 1.14), .74, 2.0, Color("f4e23c"), Color("c4181e"), 1)
				c.isik(Govde.dik(s * .94 - .13, 2.2, s * .94 + .13, 2.32), fa, B, .01, Color("a01218"), true)
				b.kutu(s * (w - .1), H - .08, z, .1, .14, bl - .1, Color("bcc6ce"))
				v.boru(Vector3(s * .3, H + .1, z0 + .5), Vector3(s * .3, H + .1, z1 - .2), .03, Color("c9d0d6"), 6)
				for i in 4: c.lamba(Vector3(s * (w + .002), 2.5, z0 + .6 + i * 1.4), Vector3(s, 0, 0), .05, Color("fff4d2"), PLASTIK)
			for i in 13: v.boru(Vector3(-.3, H + .1, z0 + .62 + i * .31), Vector3(.3, H + .1, z0 + .62 + i * .31), .018, Color("c9d0d6"), 5)
			for i in 2: v.boru(Vector3(-w * .6 - i * .19, H + .02, z0 + .5), Vector3(-w * .6 - i * .19, H + .02, z1 - .4), .08, SIYAH if i else Color("d9a520"), 8)
			b.kutu(w * .62, H - .08, z + .7, .5, .3, 1.5, Color("bcc6ce"), .97)
		"merdiven":
			var c := kasa(b, L, W, g, on, L, .56, 1.42, [ak[1], ak[2]], .96, .05)
			dolap(c, 2.2, .72, 3.34, 1.28)
			dolap(c, 3.44, .72, 4.5, 1.28)
			dolap(c, 4.6, .72, 5.52, 1.28)
			dolap(c, 8.28, .72, 8.88, 1.28)
			b.kutu(0, 1.42, z, W - .16, .02, bl - .1, DOSEME)
			for s in [-1, 1]:
				b.kutu(s * (w - .05), 1.42, z, .06, .05, bl - .06, Color("bcc6ce"))
				for q in [on + .22, L - .3]:
					b.kutu(s * (w - .1), .34, v.z(q), .26, .5, .3, sari, .96)
					b.kutu(s * (w - .1), .28, v.z(q), .34, .06, .38, SIYAH)
			c.kab(Govde.dik(on + .04, .6, 5.5, .67), .006, Color("f4f8fc"), 0.0)
			v.kapla(Govde.dik(.5, 1.18, boy - .04, 1.29), .005, Color("f4f8fc"), 0, .2)
			var zz := z + bl * .28
			b.koni(0, 1.43, zz, .92, .1, SIYAH, 18)
			b.koni(0, 1.5, zz, .74, .24, DEMIR, 18)
			b.kutu(0, 1.5, zz, 1.2, .46, 1.3, Color("c4181e"), .86)
			for s in [-1, 1]: b.kutu(s * .55, 1.44, v.z(2.6), .12, .76, .12, DEMIR)
			capraz(c, fa, B, -w * .9, w * .9, .74, 1.3, Color("f4f8fc"), Color("c4181e"), 6)
		"komuta":
			var c := kasa(b, L, W, g, on, L, .5, H, [ak[1], ak[2]], .88, .16)
			for i in 3: c.yan_pencere(Govde.dik(on + .5 + i * 1.12, 1.62, on + 1.36 + i * 1.12, 2.3), .035, .012, SIYAH)
			c.derz(Govde.dik(L - 1.02, .62, L - .24, 2.5))
			c.yan_pencere(Govde.dik(L - .86, 1.7, L - .4, 2.26), .035, .012, SIYAH)
			c.kol(L - .92, 1.4, .16)
			Kaporta.kusak(c, .86, .34, ks, k2, on + .06, L - .06)
			Kaporta.kusak(v, .98, .3, ks, k2, .4, boy - .04)
			for x in [-1.0, 1.0]:
				c.levha(Govde.dik(x * .52 - .48, .66, x * .52 + .48, 2.6), fa, B, .015, g.lightened(.04), 0, .008)
				c.pencere(Govde.dik(x * .52 - .28, 1.76, x * .52 + .28, 2.28), fa, B, .03, .024, SIYAH, 0, CAM)
				b.kutu(x * .14, 1.2, v.z(L) + .04, .04, .4, .04, DEMIR)
			for i in 3: b.kutu(w + .16, .3 + i * .14, v.z(L - .63), .34 - i * .1, .04, .66, DEMIR)
			# tente makarası, klima, çanak, direk, jeneratör menfezi
			v.boru(Vector3(-w - .05, H - .2, z0 + .3), Vector3(-w - .05, H - .2, z1 - .4), .07, Color("53b8a8"), 10)
			var kl := Govde.new(b, L, Color("c9d1d7"))
			var q := on + .5
			kl.kabuk([[q, [[.3, H - .03], [.52, H], [.46, H + .1]]], [q + .2, [[.3, H - .03], [.56, H], [.48, H + .22]]], [q + 1.0, [[.3, H - .03], [.56, H], [.48, H + .22]]], [q + 1.1, [[.3, H - .03], [.52, H], [.46, H + .16]]]])
			for i in 3: b.kutu(0, H + .22, v.z(q + .36 + i * .24), .74, .015, .1, SIYAH)
			canak(v, Vector3(.2, H, v.z(L - 1.5)))
			for i in 3: v.boru(Vector3(-.78, H - .05 + i * .7, z - .6), Vector3(-.78, H + .72 + i * .7, z - .6), .06 - i * .015, DEMIR, 7)
			for i in 3: b.kutu(-.78, H + 1.3 + i * .32, z - .6, .56 - i * .12, .03, .03, DEMIR)
			b.kutu(-.78, H - .03, z - .6, .34, .1, .34, SIYAH, .9)
			v.anten(Vector3(.7, H - .02, z0 + .3), 1.0)
		"cekici":
			# kayar kasa, vinç kulesi, gözlük kolu
			for i in 10: b.kutu(0, 1.18, z0 + .7 + i * (bl - .8) / 10, W * .86, .012, .05, PLASTIK)
			for s in [-1, 1]:
				b.kutu(s * (w - .05), 1.12, z + .1, .1, .2, bl, g)
				b.kutu(s * w * .42, 1.18, z + .3, .34, .025, bl - .7, DEMIR)
				capraz(v, Govde.duz(Vector3(s * w, 0, 0), Vector3.BACK, Vector3.UP), Vector3(s, 0, 0), z0 + .1, z1, 1.14, 1.27, Color("eef2f4"), Color("cf2e28"), 12)
				b.kutu(s * (w - .14), 1.16, z0 + .2, .1, 1.5, .1, SIYAH)
				v.boru(Vector3(s * (w - .14), 2.5, z0 + .2), Vector3(s * (w - .14), 1.24, z0 + .8), .035, SIYAH, 6)
			b.kutu(0, 2.56, z0 + .2, W - .2, .1, .1, SIYAH)
			for i in 6: b.kutu(-w * .7 + i * w * .28, 1.2, z0 + .2, .03, 1.36, .03, DEMIR)
			b.kutu(0, 1.18, z0 + .52, .74, .34, .36, sari, .92)
			v.boru(Vector3(-.24, 1.42, z0 + .74), Vector3(.24, 1.42, z0 + .74), .11, DEMIR, 10)
			v.boru(Vector3(0, 1.44, z0 + .85), Vector3(0, 1.24, z1 - .7), .014, Color("c9d0d6"), 4)
			v.halka(Vector3(0, 1.22, z1 - .66), Color("c23a2c"), .06)
			b.kutu(0, .5, v.z(L) + .44, .22, .16, 1.0, SIYAH)
			b.kutu(0, .44, v.z(L) + .94, W * .74, .12, .14, sari)
			for s in [-1, 1]: b.kutu(s * W * .34, .42, v.z(L) + 1.14, .1, .1, .44, SIYAH)
		"duvar":
			for i in 6:
				var zz := z0 + .55 + i * .38
				b.kutu(0, 1.18, zz, W * .86, 1.1, .07, Color("9fb0bf") if i % 2 else Color("8495a5"))
				b.kutu(0, 1.8, zz, W * .82, .16, .09, Color("1557c9"))
				for s in [-1, 1]: b.kutu(s * W * .3, 1.2, zz, .07, 1.06, .1, Color("6b7c8c"))
			for s in [-1, 1]:
				for i in 3: b.kutu(s * (w - .06), 1.16, z0 + .3 + i * (bl - .5) / 2, .08, 1.2, .1, PLASTIK)
				b.kutu(s * (w - .06), 2.34, z, .07, .07, bl - .3, PLASTIK)
			b.kutu(0, 1.16, z1 - .5, .4, 1.1, .4, sari, .85)
			v.boru(Vector3(0, 2.3, z1 - .5), Vector3(0, 2.46, z1 - 2.4), .1, sari, 8)
			Araclar._panel(b, 0, W + .04, -L * .5 - .42, false)
			for s in [-1, 1]: for y in [.6, 1.7]: b.kutu(s * .7, y, -L * .5 - .16, .12, .12, .5, SIYAH)
		"platform":
			var c := kasa(b, L, W, g, on, L, .54, 1.24, [ak[1], ak[2]], .96, .05)
			dolap(c, on + .16, .7, on + 1.0, 1.12, g.darkened(.08))
			dolap(c, on + 1.08, .7, on + 1.94, 1.12, g.darkened(.08))
			b.kutu(0, 1.24, z, W * .95, .025, bl - .06, DOSEME)
			for i in 9: b.kutu(0, 1.262, z0 + .25 + i * (bl - .5) / 8.0, W * .88, .012, .05, PLASTIK)
			b.kutu(0, 1.24, z0 + .34, W * .84, .95, .5, g.darkened(.05), .96)
			v.panjur([[-W * .32, 1.36], [W * .32, 1.36], [W * .32, 2.04], [-W * .32, 2.04]], Govde.duz(Vector3(0, 0, z0 + .59), Vector3.RIGHT, Vector3.UP), B, 7, DEMIR, .03, .03, .012)
			for s in [-1.0, 1.0]:
				var q := []
				for i in 5: q.append(Vector3(s * (w - .06), 1.78, lerpf(z0 + .9, z1 - .1, i / 4.0)))
				v.hat(q, .025, DEMIR, 6)
				v.hat(q.map(func(p): return p - Vector3(0, .26, 0)), .018, DEMIR, 5)
				for p in q: v.boru(p, p - Vector3(0, .54, 0), .025, DEMIR, 6)
				for zz in [z0 + .15, z1 - .2]: b.kutu(s * (w - .1), .26, zz, .28, .46, .26, sari, .96)
			c.kab(Govde.dik(on + .04, 1.14, L - .04, 1.21), .006, ks, 0.0)
			b.koni(0, 1.25, z1 - 1.75, .8, .16, PLASTIK, 18)
			capraz(c, fa, B, -w * .9, w * .9, .7, 1.1, Color("f4f8fc"), ks, 6)
	v.teker(ak, .52, W + .02, JANT if not t in ["platform", "branda"] else (g.darkened(.15) if t == "branda" else Color("69737b")), 1)
	var sari_ := k in [3, 13, 31, 29]
	Modeller._tepe(b, kh + .01, v.z(1.05), W * .64, Color("ffb02e") if sari_ else Color("ff3247"), Color("ffb02e") if sari_ else (Color("ff3247") if k in [25, 26, 91] else Color("2f8bff")))

## Uydu çanağı: eğik kâse, kol, alıcı.
static func canak(v: Govde, p: Vector3) -> void:
	v.b.koni(p.x, p.y - .02, p.z, .22, .2, SIYAH, 10)
	v.boru(p + Vector3(0, .1, 0), p + Vector3(0, .52, .1), .05, DEMIR, 7)
	var m := p + Vector3(0, .62, .1)
	var n := Vector3(0, .62, -.78).normalized()
	var u := Vector3.RIGHT
	var w := n.cross(u)
	var P := func(r: float, a: float) -> Vector3: return m + (u * cos(a) + w * sin(a)) * r + n * (r * r * .42)
	for i in 16:
		var a := TAU * i / 16
		var d := TAU * (i + 1) / 16
		for j in 3:
			var r0 := .66 * j / 3.0
			var r1 := .66 * (j + 1) / 3.0
			v.dort(P.call(r0, a), P.call(r0, d), P.call(r1, d), P.call(r1, a), Color("e9edf0"), n)
			v.dort(P.call(r0, a) - n * .02, P.call(r0, d) - n * .02, P.call(r1, d) - n * .02, P.call(r1, a) - n * .02, Color("b9c0c6"), -n)
	for a in [PI * .5, PI * 1.2, PI * 1.8]: v.boru(P.call(.6, a), m + n * .62, .012, DEMIR, 4)
	v.boru(m + n * .54, m + n * .68, .05, PLASTIK, 7)

## Otobüs: bombeli yüz, yekpare büyük ön cam, siyah cam kuşağı, sağda kanat kapılar, tavanda klima.
static func otobus(b, k: int, L: float, W: float, H: float, g: Color, ks: Color, k2: Color) -> void:
	_hazir(b)
	var v := Govde.new(b, L, g)
	var w := W * .5
	var zirh := k == 11
	var t1 := .27 * L
	var t2 := .765 * L
	for t in [t1, t2]: v.yuva(_yay(t, .6, .36), .02, .05, PLASTIK if zirh else g.darkened(.1), .45)
	var yc := 1.02                     # ön camın altı
	var ye := H - .26                  # ön camın üstü
	var K := func(t: float, e: float, ust: float) -> Array:
		var h := maxf(ust - yc, .02)
		var o := clampf((ust - yc) / (H - yc), 0, 1)
		return [t, [[w * e * .93, .28], [w * e * .985, .36], [w * e, .9], [w * e, yc - .03 + h * .1], [w * e * lerpf(.99, .965, o), ust - h * .24], [w * e * lerpf(.95, .9, o), ust - h * .07 - .012], [w * e * lerpf(.85, .74, o), ust]]]
	v.kabuk([K.call(0.0, .84, yc), K.call(.07, .945, lerpf(yc, ye, .32)), K.call(.15, .985, lerpf(yc, ye, .7)), K.call(.22, 1.0, ye), K.call(.42, 1.0, H - .05), K.call(.8, 1.0, H), K.call(L - .4, 1.0, H), K.call(L - .12, .985, H - .06), K.call(L, .93, H - .2)])
	v.camurluk_bas()
	var N := Vector3.FORWARD
	var B := Vector3.BACK
	var on := Govde.duz(Vector3(0, 0, v.z(0)), Vector3.RIGHT, Vector3.UP)
	var fa := Govde.duz(Vector3(0, 0, v.z(L)), Vector3.RIGHT, Vector3.UP)
	# ön cam ve yön tabelası
	var a0 := Vector3(0, yc, v.z(0) - .004)
	var u := Vector3(0, ye - yc, .22)
	var h := u.length()
	u /= h
	var n := Vector3(0, u.z, -u.y)
	var f := Govde.duz(a0, Vector3.RIGHT, u)
	if zirh:
		for s in [-1.0, 1.0]: v.pencere([[s * .02, .05], [s * w * .9, .05], [s * w * .88, h - .06], [s * .02, h - .06]], f, n, .04, .035, SIYAH, 2, Color("55707e"))
	else:
		v.pencere([[-w * .92, .03], [w * .92, .03], [w * .9, h + .0], [-w * .9, h + .0]], f, n, .03, .014, SIYAH, 0, CAM)
		v.levha(Govde.dik(-w * .62, h - .3, w * .62, h - .08), f, n, .012, SIYAH, 0, 0.0)
		for i in 9: v.isik(Govde.dik(-w * .5 + i * w * .112, h - .25, -w * .5 + i * w * .112 + w * (.08 if i % 3 else .05), h - .13), f, n, .016, Color("ffb02e"))
	for s in [-1.0, 1.0]: v.boru(f.call(Vector2(s * w * .45 - s * .4, .05)) + n * .04, f.call(Vector2(s * w * .45 + s * .34, .16)) + n * .04, .011, SIYAH, 4)
	# yüz: far grubu, alt tampon, plaka, ince çıta
	v.levha(Govde.dik(-w * .7, .3, w * .7, .5), on, N, .02, PLASTIK, 0, .01)
	v.kapla(Govde.dik(.0, .3, t1 - .62, .46), .008, PLASTIK, 0, .07)
	v.levha(Govde.dik(-w * .56, .72, w * .56, .745), on, N, .01, Color("c3cad0"), 0, 0.0)
	Zirhli._plaka(v, .4, -.022, -1)
	v.kapla([[.012, .58], [.26, .62], [.3, .82], [.012, .82]], .007, Color("10161a"), 1, .04)
	for s in [-1.0, 1.0]:
		v.levha(Govde.dik(s * w * .68 - w * .14, .57, s * w * .68 + w * .14, .82), on, N, .008, Color("10161a"), 1, 0.0)
		for i in 2: v.lamba(Vector3(s * w * (.61 + i * .14), .7, v.z(0) - .01), N, .062, Color("fff6dc"), Color("59636b"))
		v.isik(Govde.dik(s * w * .68 - w * .13, .585, s * w * .68 + w * .13, .6), on, N, .013, Color("f4f8ff"))
		v.isik(Govde.dik(.14, .64, .24, .78), v.yan(s), v.yan_n(s, Vector2(.19, .7)), .012, Color("ff9a2a"))
		# öne sarkan ayna
		var o := Vector3(s * (w + .13), H - .86, v.z(-.2))
		v.hat([Vector3(s * w * .9, H - .24, v.z(.3)), Vector3(s * (w + .02), H - .2, v.z(-.08)), o + Vector3(0, .46, 0)], .022, SIYAH, 6)
		b.pahli(o.x, o.y, o.z, .2, .46, .13, PLASTIK, .92, 0.0)
		b.k = 1
		b.kutu(o.x, o.y + .03, o.z + .068, .16, .39, .006, Color("86a3b2"))
		b.k = 0
	# yan: cam kuşağı
	var y0 := 1.22
	var y1 := H - .52
	var kap := [[.46, t1 - .64], [t1 + .78, t1 + 1.86]] if not zirh else [[.46, t1 - .64], [t2 - 1.7, t2 - .86]]
	var ts := [.46]
	var adet := roundi((L - .8) / 1.18)
	for i in adet: ts.append(.46 + (L - .68) * (i + 1) / adet)
	for s in [-1.0, 1.0]:
		var yn := v.yan_n(s, Vector2(L * .5, 1.6))
		if not zirh: v.levha(Govde.dik(.46, y0 - .04, L - .2, y1 + .05), v.yan(s), yn, .004, SIYAH, 0, 0.0)
		for i in ts.size() - 1:
			var a: float = ts[i] + .03
			var d: float = ts[i + 1] - .03
			if s > 0:
				var dolu := false
				for q in kap: dolu = dolu or (a < q[1] and d > q[0])
				if dolu:
					for q in kap:
						if a < q[1] and d > q[0]:
							if d - q[1] > q[0] - a: a = q[1] + .06
							else: d = q[0] - .06
				if d - a < .25: continue
			if zirh: v.pencere(Govde.dik(a, y0, d, y1), v.yan(s), yn, .04, .035, SIYAH, 2, Color("55707e"))
			else:
				v.levha(Govde.kirik(a, y0, d, y1, .03), v.yan(s), yn, .009, CAM, 1, 0.0)
				v.levha(Govde.dik(a + .02, lerpf(y0, y1, .72), d - .02, lerpf(y0, y1, .735)), v.yan(s), yn, .012, SIYAH, 0, 0.0)
		# bagaj kapakları, menfez
		if s < 0:
			for i in 3: v.levha([[t1 + .8 + i * .8, .4], [t1 + 1.5 + i * .8, .4], [t1 + 1.5 + i * .8, .86], [t1 + .8 + i * .8, .86]], v.yan(s), yn, .008, g.darkened(.05), 0, .006)
	for q in kap:
		var m: float = (q[0] + q[1]) * .5
		var yn := Vector3(1, 0, 0)
		v.levha(Govde.dik(q[0], .32, q[1], y1 + .06), v.yan(1.0), yn, .012, SIYAH, 0, 0.0)
		for e in [[q[0] + .03, m - .012], [m + .012, q[1] - .03]]:
			v.levha(Govde.kirik(e[0], .4, e[1], y1, .03), v.yan(1.0), yn, .02, CAM, 1, 0.0)
			v.levha(Govde.dik(e[0], .84, e[1], .87), v.yan(1.0), yn, .024, PLASTIK, 0, 0.0)
	v.kapla(Govde.dik(t1 + .66, .3, t2 - .66, .37), .006, PLASTIK, 0, .3)
	Kaporta.kusak(v, .84, .3, ks, k2, .3, L - .1)
	for s in [-1.0, 1.0]: for t in [.36, .52, .9]: v.isik(Govde.dik(t * L, .5, t * L + .1, .55), v.yan(s), Vector3(s, 0, 0), .008, Color("ff9a2a"))
	# arka: cam, motor panjuru, dikey stoplar
	v.pencere([[-w * .74, H - 1.12], [w * .74, H - 1.12], [w * .68, H - .44], [-w * .68, H - .44]], fa, B, .035, .012, SIYAH, 2 if zirh else 0, CAM if not zirh else Color("55707e"))
	v.panjur([[-w * .56, .62], [w * .56, .62], [w * .56, 1.16], [-w * .56, 1.16]], fa, B, 7, g.darkened(.12), .02, .04, .012)
	v.levha(Govde.dik(-w * .8, .29, w * .8, .46), fa, B, .05, PLASTIK, 0, .01)
	Zirhli._plaka(v, .53, L + .005, 1)
	for s in [-1.0, 1.0]:
		v.levha(Govde.dik(s * w * .78 - .08, .56, s * w * .78 + .08, 1.3), fa, B, .01, SIYAH, 0, 0.0)
		for i in 4: v.lamba(Vector3(s * w * .78, .66 + i * .17, v.z(L) + .01), B, .058, [Color("a01218"), Color("a01218"), Color("ff9a2a"), Color("e8edf0")][i], SIYAH, 2, i < 2)
		v.isik(Govde.dik(s * w * .6 - .1, H - .36, s * w * .6 + .1, H - .31), fa, B, .01, Color("a01218"), true)
	# tavan: klima, havalandırma kapağı, yağmur oluğu
	var kl := Govde.new(b, L, Color("cfd6db") if not zirh else g.lightened(.12))
	var q0 := .52 * L
	kl.kabuk([[q0, [[w * .4, H - .03], [w * .62, H - .01], [w * .56, H + .06]]], [q0 + .3, [[w * .4, H - .03], [w * .64, H], [w * .56, H + .2]]], [q0 + 1.7, [[w * .4, H - .03], [w * .64, H], [w * .56, H + .2]]], [q0 + 1.95, [[w * .4, H - .03], [w * .62, H - .01], [w * .56, H + .06]]]])
	for i in 5: b.kutu(0, H + .195, v.z(q0 + .5 + i * .24), w * .94, .014, .1, SIYAH)
	b.kutu(0, H - .01, v.z(.36 * L), .74, .07, .62, PLASTIK, .92)
	b.kutu(0, H + .05, v.z(.36 * L), .6, .02, .5, Color("8d979f"), .96)
	for s in [-1.0, 1.0]: v.boru(Vector3(s * w * .82, H - .045, v.z(.7)), Vector3(s * w * .82, H - .045, v.z(L - .5)), .016, g.darkened(.25), 4)
	if zirh:
		for y in [.42, .62]: v.hat([Vector3(-w * .98, y, v.z(.02)), Vector3(-w * .72, y, v.z(-.16)), Vector3(w * .72, y, v.z(-.16)), Vector3(w * .98, y, v.z(.02))], .035, SIYAH, 6)
		for s in [-1, 1]: b.kutu(s * w * .5, .34, v.z(-.12), .08, .38, .1, SIYAH)
	b.kutu(0, .36, 0, W * .7, .2, L * .8, SIYAH)
	v.teker([t1, t2], .5, W - .03, JANT, 1)
	Modeller._tepe(b, H - .02, v.z(.72), W * .55, Color("ff3247"), Color("2f8bff"))

## Zırhlı gaz pikabı: uzun düz kaput, dik panjurlu yuvarlak farlı yüz, telli camlar, takla demirli açık kasa.
static func poyraz(b, L: float, W: float, H: float, g: Color, ks: Color) -> void:
	b.agirlikli = true
	b.yum = .95
	b.pah = true
	var v := Govde.new(b, L, g)
	var w := W * .5 - .08
	var ak := [1.0, 4.7]
	for t in ak: v.yuva([[t - .66, .72], [t - .46, 1.1], [t + .46, 1.1], [t + .68, .7]], .09, .1, g.darkened(.12))
	v.kabuk([
		[0.0, [[.7, .62], [.9, .68], [.92, .9], [.92, 1.14], [.88, 1.2], [.74, 1.24]]],
		[.16, [[.7, .58], [w - .02, .64], [w, .88], [w, 1.2], [w - .05, 1.27], [w - .2, 1.31]]],
		[1.6, [[.7, .56], [w - .02, .62], [w, .86], [w, 1.28], [w - .05, 1.35], [w - .16, 1.41]]],
		[2.1, [[.7, .56], [w - .02, .62], [w, .86], [w, 1.34], [w - .13, H - .14], [w - .24, H - .03]]],
		[2.3, [[.7, .56], [w - .02, .62], [w, .86], [w, 1.34], [w - .13, H - .12], [w - .24, H]]],
		[3.56, [[.7, .56], [w - .02, .62], [w, .86], [w, 1.34], [w - .13, H - .12], [w - .24, H]]],
		[3.66, [[.7, .56], [w - .02, .62], [w, .86], [w, 1.32], [w - .15, H - .2], [w - .28, H - .08]]]], true, true)
	v.camurluk_bas()
	var c := Govde.new(b, L, g)
	c.yuva([[4.04, .72], [4.24, 1.1], [5.16, 1.1], [5.38, .7]], .09, .1, g.darkened(.12))
	c.kabuk([[3.72, [[.7, .6], [w - .02, .64], [w, .84], [w, 1.24], [w - .03, 1.3]]], [L - .04, [[.7, .7], [w - .02, .72], [w, .86], [w, 1.24], [w - .03, 1.3]]]])
	Zirhli._sasi(v)
	var N := Vector3.FORWARD
	var on := Zirhli._on(v, 0)
	# yüz: dik çubuklu panjur, yuvarlak far, çelik tampon, itme demiri
	v.levha(Govde.dik(-.88, .74, .88, 1.17), on, N, .02, SIYAH, 0, .01)
	for i in 9: v.levha(Govde.dik(-.44 + i * .1, .8, -.38 + i * .1, 1.12), on, N, .045, g.lightened(.05), 0, .008)
	for s in [-1.0, 1.0]:
		v.lamba(Vector3(s * .68, .97, v.z(0) - .02), N, .125, Color("fff6dc"), Color("aeb6bd"))
		v.isik(Govde.dik(s * .68 - .12, .77, s * .68 + .12, .82), on, N, .03, Color("ff9a2a"))
	b.kutu(0, .46, v.z(-.12), W * .92, .24, .24, SIYAH.lightened(.05), .96)
	for s in [-1.0, 1.0]:
		v.hat([Vector3(s * .5, .56, v.z(-.24)), Vector3(s * .5, 1.24, v.z(-.2)), Vector3(s * .3, 1.32, v.z(-.18))], .032, SIYAH, 6)
		v.hat([Vector3(s * .5, .66, v.z(-.24)), Vector3(s * .92, .7, v.z(-.16)), Vector3(s * .92, 1.12, v.z(-.12)), Vector3(s * .5, 1.18, v.z(-.2))], .024, SIYAH, 6)
		v.halka(Vector3(s * .34, .52, v.z(-.26)), Color("c23a2c"), .05)
	v.boru(Vector3(-.3, 1.32, v.z(-.18)), Vector3(.3, 1.32, v.z(-.18)), .032, SIYAH, 6)
	for y in [.82, 1.02]: v.boru(Vector3(-.5, y, v.z(-.23)), Vector3(.5, y, v.z(-.23)), .022, SIYAH, 6)
	Zirhli._plaka(v, .57, -.25, -1)
	# kaput: orta kabartı, mandal, hava menfezi
	var ku := Vector3(0, .1, 1.44).normalized()
	var kf := Govde.duz(Vector3(0, 1.31, v.z(.16)), Vector3.RIGHT, ku)
	var kn := Vector3(0, ku.z, -ku.y)
	v.levha([[-.5, .08], [.5, .08], [.6, 1.34], [-.6, 1.34]], kf, kn, .035, g)
	v.panjur([[-.26, .8], [.26, .8], [.26, 1.16], [-.26, 1.16]], Govde.duz(Vector3(0, 1.31, v.z(.16)) + kn * .035, Vector3.RIGHT, ku), kn, 5, SIYAH.lightened(.08), .0, .03, .012)
	Zirhli._oncam(v, 1.62, 1.42, 2.1, H - .05, w - .2, w - .3, 2, .05, .02, SIYAH)
	# yan: iki kapı, telli cam, şnorkel, basamak borusu
	v.derz([[1.78, 1.3], [2.16, H - .16], [2.76, H - .16], [2.76, .7], [1.84, .7]])
	v.derz([[2.82, .7], [2.82, H - .16], [3.52, H - .16], [3.52, .7]])
	v.yan_pencere([[2.0, 1.42], [2.68, 1.42], [2.68, H - .22], [2.24, H - .22]], .04, .03, SIYAH, 2)
	v.yan_pencere(Govde.dik(2.9, 1.42, 3.46, H - .22), .04, .03, SIYAH, 2)
	for t in [1.92, 2.9]: for y in [.92, 1.24]: v.mentese(t, y)
	for t in [2.62, 3.4]: v.kol(t, 1.22)
	v.kab(Govde.dik(1.9, 1.02, 3.5, 1.1), .006, ks, 0.0)
	c.kab(Govde.dik(5.42, 1.02, L - .08, 1.1), .006, ks, 0.0)
	v.hat([Vector3(w + .04, 1.1, v.z(1.5)), Vector3(w + .04, 1.42, v.z(1.62)), Vector3(w - .06, H + .02, v.z(2.06))], .05, SIYAH, 7)
	b.kutu(w - .06, H, v.z(2.04), .15, .2, .13, SIYAH)
	for s in [-1.0, 1.0]: v.boru(Vector3(s * (w + .07), .54, v.z(1.74)), Vector3(s * (w + .07), .54, v.z(3.94)), .05, SIYAH, 7)
	v.ayna(w - .03, 1.36, 1.7, .3, SIYAH, .06)
	# kasa: zemin, kenar borusu, takla demiri, projektörler, mühimmat sandığı
	b.kutu(0, 1.3, v.z(4.74), W - .36, .02, 1.94, Color("4d5459"))
	for s in [-1.0, 1.0]:
		var x: float = s * (w - .1)
		v.hat([Vector3(x, 1.28, v.z(3.84)), Vector3(x, H + .16, v.z(3.84)), Vector3(x * .84, H + .26, v.z(3.84)), Vector3(0, H + .26, v.z(3.84))], .045, SIYAH, 7)
		v.boru(Vector3(x, H + .02, v.z(3.84)), Vector3(x, 1.32, v.z(4.5)), .035, SIYAH, 7)
		v.hat([Vector3(x, 1.3, v.z(4.5)), Vector3(x, 1.5, v.z(4.56)), Vector3(x, 1.5, v.z(L - .16)), Vector3(x, 1.3, v.z(L - .1))], .028, SIYAH, 6)
		b.kutu(s * .74, 1.32, v.z(4.24), .36, .3, .5, Color("3d4a3a"), .97)
	for i in 4:
		b.kutu((i - 1.5) * .42, H + .3, v.z(3.84), .2, .15, .1, SIYAH)
		v.lamba(Vector3((i - 1.5) * .42, H + .375, v.z(3.785)), N, .06, Color("fff6dc"), SIYAH)
	Zirhli._stop(v, w - .14, .98, L - .04)
	c.levha(Govde.dik(-.74, .84, .74, 1.24), Zirhli._ar(v, L - .04), Vector3.BACK, .025, g)
	b.kutu(0, .5, v.z(L) + .04, W * .86, .16, .18, SIYAH)
	Zirhli._plaka(v, .58, L + .14, 1)
	v.anten(Vector3(-.76, H - .04, v.z(3.3)), 1.2)
	Modeller._tepe(b, H, v.z(2.62), W * .56, Color("ff3247"), Color("2f8bff"))
	v.teker(ak, .5, W, Color("2c3338"), 1)
