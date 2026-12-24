class_name Zirh
## Toplumsal olay ve zırhlı araç gövdeleri: TOMA, polis zırhlısı, ağır 4×4.
## Ön taraf -z yönüdür. Yüzey işleri Araclar'daki örgü, cam ve kafes araçlarıyla yapılır.

const SIYAH := Color("0d131b")
const KOYU := Color("1a232e")
const GRI := Color("8d9dac")
const MAVI := Color("1b4fc4")
const ZCAM := Color("28505f")
const TEL := Color("39434e")

## Kamuflaj boyası: rengi gölgelendirici verir, saydamlık desen numarasıdır (Modeller.ARAC_BOYA).
const KAMO := {15: .9, 34: .8, 33: .7}
const JANT := {15: "39424a", 33: "4b5638", 34: "a98a55", 17: "0a5a55", 19: "aab4bd", 23: "1a2f66", 38: "39465a"}

static func boya(k: int, g: Color) -> Color: return Color(.5, .5, .5, KAMO[k]) if KAMO.has(k) else g

static func _p(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)

## İki yanda birden kutu.
static func _cift(b, x: float, y: float, z: float, w: float, h: float, l: float, c: Color, ust := 1.0) -> void:
	for s in [-1, 1]: b.kutu(s * x, y, z, w, h, l, c, ust)

## Tel örgülü pencere: koyu çerçeve, cam, sık tel.
static func _pencere(b, q: Array, u0: float, u1: float, v0: float, v1: float, nu: int, nv: int, iki := true) -> void:
	Araclar.cam(b, q, u0, u1, v0, v1, .05, iki, .03, ZCAM)
	Araclar.kafes(b, q, u0 + .01, u1 - .01, v0 + .02, v1 - .02, nu, nv, iki)

## Köşeli çamurluk: üç düz parçadan geniş davlumbaz, içi karanlık.
static func _davlumbaz(b, W: float, z: float, r: float, ek: float, ust: float, c: Color) -> void:
	var w := W * .5
	var ic := [[-r * 1.38, .62], [-r * .78, ust - .14], [r * .78, ust - .14], [r * 1.38, .62]]
	var dis := [[-r * 1.62, .62], [-r * .92, ust], [r * .92, ust], [r * 1.62, .62]]
	for s in [-1, 1]:
		b.levha([_p(s * (w + .012), .5, z - s * r * 1.36), _p(s * (w + .012), ust - .14, z - s * r * .78), _p(s * (w + .012), ust - .14, z + s * r * .78), _p(s * (w + .012), .5, z + s * r * 1.36)], SIYAH)
		b.levha([_p(s * (w + .012), .5, z + s * r * 1.36), _p(s * (w + .012), ust - .14, z + s * r * .78), _p(s * (w + .012), ust - .14, z - s * r * .78), _p(s * (w + .012), .5, z - s * r * 1.36)], SIYAH)
		for i in 3:
			var a: Array = dis[i]
			var d: Array = dis[i + 1]
			var a2: Array = ic[i]
			var d2: Array = ic[i + 1]
			var yon := Vector3(0, 1, [-.6, 0.0, .6][i])
			# dış yüz, üst yüz, alt dudak
			Araclar._dort(b, [_p(s * (w + ek), a2[1], z + a2[0]), _p(s * (w + ek), d2[1], z + d2[0]), _p(s * (w + ek * .8), d[1] - .03, z + d[0]), _p(s * (w + ek * .8), a[1] - .03, z + a[0])], c, 1, Vector3(s, .1, 0))
			Araclar._dort(b, [_p(s * (w + ek * .8), a[1] - .03, z + a[0]), _p(s * (w + ek * .8), d[1] - .03, z + d[0]), _p(s * (w - .34), d[1] + .05, z + d[0]), _p(s * (w - .34), a[1] + .05, z + a[0])], c.lightened(.06), 1, yon)
			Araclar._dort(b, [_p(s * (w + ek), a2[1], z + a2[0]), _p(s * (w + ek), d2[1], z + d2[0]), _p(s * w, d2[1], z + d2[0]), _p(s * w, a2[1], z + a2[0])], SIYAH, 1, -yon)

static func _tekerler(b, W: float, zs: Array, r: float, jant: Color) -> void:
	b.sac = true
	for i in zs.size():
		for s in [-1, 1]:
			b.jant = [jant, jant.darkened(.35)]
			b.tekerlek(s * (W * .5 - .03), zs[i], r, i == 0, true)
			b.kutu(s * (W * .5 - .1), r * .4, zs[i] + r * 1.42, .24, r * .85, .025, SIYAH)

## Üst üste iki aynalı kalın kol.
static func _ayna(b, x: float, y: float, z: float, c := SIYAH) -> void:
	for s in [-1, 1]:
		b.kutu(s * (x + .1), y - .04, z, .24, .04, .05, c)
		b.kutu(s * (x + .22), y - .12, z, .11, .3, .13, c, .92)
		b.kutu(s * (x + .22), y + .2, z, .11, .16, .13, c, .92)
		b.k = 1
		b.kutu(s * (x + .22), y - .09, z + .068, .08, .23, .012, Color("7fa9c4"))
		b.k = 0

## Kafesli arama ışığı kutusu.
static func _projektor(b, x: float, y: float, z: float, w: float, c: Color) -> void:
	b.kutu(x, y, z, w, .3, .22, c.darkened(.15), .94)
	b.k = 2
	b.kutu(x, y + .05, z - .11, w * .84, .2, .02, Color("fff6cf"))
	b.k = 0
	for i in 5: b.kutu(x + (i - 2) * w * .2, y + .02, z - .14, .016, .26, .016, c)
	for i in 3: b.kutu(x, y + .04 + i * .1, z - .14, w * .92, .016, .016, c)

static func _stepne(b, x: float, y: float, z: float, r: float, dik: bool) -> void:
	if dik:
		Araclar.silindir(b, x, y, z, z + .2, r, Color("20262e"), 14)
		Araclar.silindir(b, x, y, z + .2, z + .26, r * .5, GRI.darkened(.3), 10)
	else:
		b.koni(x, y + .19, z, r, .03, Color("20262e"), 14)
		for i in 14:
			var u := Vector2.from_angle(TAU * i / 14) * r
			var v := Vector2.from_angle(TAU * (i + 1) / 14) * r
			Araclar._dort(b, [_p(x + u.x, y, z + u.y), _p(x + v.x, y, z + v.y), _p(x + v.x, y + .19, z + v.y), _p(x + u.x, y + .19, z + u.y)], Color("20262e"), 1, _p(u.x, 0, u.y))
		b.koni(x, y + .2, z, r * .55, .035, GRI.darkened(.2), 10)


# --- Polis zırhlısı ----------------------------------------------------------

## Kısa burunlu, eğik yanlı beyaz zırhlı: mazgallı yan camlar, çift arka kapı, tavanda gözcü kulesi, stepne ve ışık direği.
static func polis(b, L: float, W: float, H: float, g: Color, taretli := false) -> void:
	var w := W * .5
	var g2 := g.darkened(.1)
	var serit := Color("f4f8fc") if taretli else MAVI
	var ks := func(z: float, e: float, ya: float, us: float, yb: float) -> Array: return [z * L, [[w * e * .9, .56], [w * e, .78], [w * e, ya], [w * us, yb]]]
	# burun
	var bn := Araclar.orgu(b, [ks.call(-.5, .8, 1.08, .6, 1.16), ks.call(-.47, .88, 1.14, .68, 1.27), ks.call(-.225, .94, 1.22, .76, 1.4)], g)
	# gövde: ön cam eğik, yanlar içe yatık
	var gv := Araclar.orgu(b, [ks.call(-.235, 1.0, 1.26, .9, 1.38), ks.call(-.1, 1.0, 1.42, .75, H - .08), ks.call(-.06, 1.0, 1.42, .74, H), ks.call(.465, 1.0, 1.42, .74, H), ks.call(.5, .97, 1.4, .71, H - .07)], g)
	var on: Array = gv.ust[0]
	for u in [[.05, .485], [.515, .95]]:
		var q := [on[0].lerp(on[3], u[0]), on[0].lerp(on[3], u[1]), on[1].lerp(on[2], u[1]), on[1].lerp(on[2], u[0])]
		_pencere(b, q, .03, .97, .1, .94, 6, 5, false)
	var y: Array = gv.yan[2][2]
	var a: Array = gv.yan[2][1]
	# sürücü kapısı ve camı
	Araclar.yama(b, a, .0, .27, .02, 1.0, .02, g.lightened(.03))
	Araclar.yama(b, y, .0, .27, .0, .93, .02, g.lightened(.03))
	_pencere(b, y, .015, .25, .12, .74, 6, 4)
	# mazgallar: küçük kafesli cam, altında atış deliği
	for i in 3:
		var u := .345 + i * .2
		_pencere(b, y, u, u + .105, .5, .84, 4, 3)
		Araclar.yama(b, y, u + .034, u + .07, .16, .36, .05, SIYAH)
		Araclar.yama(b, y, u + .044, u + .06, .2, .32, .06, GRI)
	for x in [-.055, .083]: _cift(b, w + .012, .72, x * L, .014, .68, .02, KOYU)
	_cift(b, w + .03, 1.14, .05 * L, .03, .045, .2, SIYAH)
	for x in [-.05, .29]: for h in [.95, 1.3]: _cift(b, w + .02, h, x * L, .05, .09, .06, g2)
	# mavi kuşak: yazı için arkada boşluk
	for x in [[-.235, .115], [.405, .468]]:
		var m: float = (x[0] + x[1]) * .5
		_cift(b, w + .006, 1.12, m * L, .03, .24, (x[1] - x[0]) * L, serit)
	var bq: Array = bn.yan[1][1]
	Araclar.yama(b, bq, 0, 1, .5, .98, .02, serit)
	# etek, basamak, egzoz
	_cift(b, w * .86, .46, .0, .12, .14, L * .3, KOYU)
	_cift(b, w - .02, .42, -.02 * L, .2, .05, 1.0, SIYAH)
	b.kutu(w * .62, .36, .5 * L, .09, .09, .3, GRI)
	# burun: ızgara, farlar, kaput mandalları, tampon
	b.kutu(0, .74, -L * .5 - .01, W * .42, .36, .05, SIYAH)
	for i in 7: b.kutu((i - 3) * W * .056, .76, -L * .5 - .04, .03, .32, .02, GRI)
	for s in [-1, 1]:
		b.kutu(s * W * .305, .76, -L * .5 + .0, .32, .32, .08, g2)
		b.k = 2
		b.kutu(s * W * .305, .83, -L * .5 - .045, .18, .18, .03, Color("fff6cf"), .9)
		b.k = 0
		for i in 3: b.kutu(s * W * .305 + (i - 1) * .08, .77, -L * .5 - .08, .014, .3, .014, TEL)
		b.kutu(s * W * .3, 1.0, -L * .5 - .04, .16, .05, .03, Color("ff9a2e"))
		b.kutu(s * w * .3, 1.4, -.235 * L, .5, .02, .03, SIYAH)
	b.kutu(0, .46, -L * .5 - .12, W * .92, .2, .2, KOYU, .96)
	b.kutu(0, .66, -L * .5 - .14, .3, .1, .14, GRI)
	for i in 4: b.kutu(0, 1.335 + i * .022, -.4 * L + i * .24, W * .3, .02, .05, g2)
	Araclar.plaka(b, .49, -L * .5 - .23, -1)
	# hava filtresi borusu: sağ direk boyunca
	b.kutu(w * .93, 1.3, -.215 * L, .12, 1.0, .12, g2, .9)
	b.kutu(w * .93, 2.28, -.215 * L, .22, .16, .22, g, .7)
	_ayna(b, w * .97, 1.56, -.2 * L, g)
	# arka: çift kapı, küçük kafesli camlar, kafesli stoplar
	var z := L * .5
	for t in [-1, 1]:
		b.kutu(t * w * .29, .84, z + .0, w * .55, .62, .05, g.lightened(.03))
		var egri := [_p(t * w * .015, 1.4, z + .035), _p(t * w * .565, 1.4, z + .035), _p(t * w * .5, H - .2, z + .035), _p(t * w * .015, H - .2, z + .035)]
		Araclar._dort(b, egri, g.lightened(.03), 1, Vector3.BACK)
		# kafesli küçük cam ve atış deliği
		b.kutu(t * w * .27, 1.88, z + .03, .28, .2, .05, SIYAH)
		b.k = 1
		b.kutu(t * w * .27, 1.905, z + .045, .23, .15, .04, ZCAM)
		b.k = 0
		for m in 4: b.kutu(t * w * .27 + (m - 1.5) * .06, 1.89, z + .08, .014, .18, .02, GRI)
		for m in 2: b.kutu(t * w * .27, 1.93 + m * .06, z + .08, .25, .014, .02, GRI)
		b.kutu(t * w * .27, 1.66, z + .03, .08, .15, .05, SIYAH)
	b.kutu(0, .84, z + .03, .018, H - 1.05, .02, KOYU)
	for s in [-1, 1]:
		b.kutu(s * w * .8, 1.12, z + .005, w * .36, .24, .03, serit)
		for h in [.86, 1.72]: b.kutu(s * w * .56, h, z + .03, .14, .07, .06, g2)
		for i in 3: b.kutu(s * W * .4 + (i - 1) * .09, .82, z + .08, .014, .24, .014, TEL)
	Araclar.stop(b, W * .4, .84, z + .03, .24, .18)
	b.kutu(.1, 1.22, z + .05, .22, .05, .04, SIYAH)
	b.kutu(0, .46, z + .08, W * .92, .18, .16, KOYU, .96)
	Araclar.plaka(b, .62, z + .06, 1)
	# tavan: gözcü kulesi, arama ışıkları, stepne, ışık direği, anten
	var kz := .02 * L
	if taretli: b.koni(0, H - .02, .1 * L, .6, .12, KOYU, 12)
	else:
		Araclar.orgu(b, [[kz - .62, [[.36, H - .02], [.28, H + .3]]], [kz - .42, [[.5, H - .02], [.38, H + .44]]], [kz + .44, [[.5, H - .02], [.38, H + .44]]], [kz + .56, [[.44, H - .02], [.34, H + .36]]]], g, g.lightened(.05))
		for s in [-1, 1]:
			b.kutu(s * .46, H + .14, kz, .03, .18, .3, SIYAH)
			for i in 3: b.kutu(s * .485, H + .14, kz - .1 + i * .1, .014, .18, .014, GRI)
		b.kutu(0, H + .43, kz, .5, .05, .56, g2)
		_projektor(b, -.4, H, -.19 * L + .32, .34, g)
		_projektor(b, .4, H, -.19 * L + .32, .34, g)
		_stepne(b, .06, H + .0, .29 * L, .44, false)
		b.kutu(-w * .55, H - .03, .42 * L, .09, .95, .09, g2)
		b.kutu(-w * .55, H + .9, .42 * L, .26, .28, .26, g)
		b.k = 2
		b.kutu(-w * .55, H + .95, .42 * L, .29, .16, .16, Color("fff6cf"))
		b.k = 0
		for i in 3: b.kutu(-w * .55, H + .92 + i * .1, .42 * L, .32, .014, .32, TEL)
	b.kutu(w * .56, H - .03, .44 * L, .03, 1.1, .03, SIYAH, .4)
	# köşe çakarları
	for s in [-1, 1]:
		b.k = 2
		b.uv = Vector2(0.0 if s < 0 else 1.0, 1)
		b.kutu(s * w * .6, H - .02, .475 * L, .2, .09, .1, Color("ff3247"))
		b.uv = Vector2.ZERO
		b.k = 0
	Modeller._tepe(b, H, -.075 * L, W * .5, Color("ff3247"), Color("2f8bff"))
	_davlumbaz(b, W, -.335 * L, .47, .1, 1.1, g)
	_davlumbaz(b, W, .29 * L, .47, .1, 1.1, g)
	_tekerler(b, W, [-.335 * L, .29 * L], .47, Color("dbe3ea") if not taretli else Color("39424c"))


# --- Ağır 4×4 ----------------------------------------------------------------

## Yüksek V tabanlı zırhlı: uzun köşeli burun, iki parça kafesli ön cam, dört kapı, geniş davlumbazlar, arkada stepne.
static func agir(b, k: int, L: float, W: float, H: float, g0: Color, ks: Color) -> void:
	var g := boya(k, g0)
	var g2 := g.darkened(.16)
	var w := W * .5
	var r := .66
	var sivri: bool = k in [33, 34]   # yatık burunlu gövde
	var kes := func(z: float, e: float, y0: float, y1: float, us: float, y2: float) -> Array: return [z * L, [[w * e * .4, .66], [w * e * .9, .94], [w * e, y0], [w * e, y1], [w * us, y2]]]
	var kp := 1.74 if not sivri else 1.7
	var bn := Araclar.orgu(b, [kes.call(-.5, .88, 1.04, 1.36, .62, 1.44 if not sivri else 1.3), kes.call(-.455, .97, 1.08, 1.5, .74, 1.62 if not sivri else 1.48), kes.call(-.2, 1.0, 1.12, 1.6, .8, kp)], g, g.lightened(.06))
	var gv := Araclar.orgu(b, [kes.call(-.205, 1.0, 1.12, 1.6, .84, kp), kes.call(-.095, 1.0, 1.12, 1.66, .76, H - .05), kes.call(-.06, 1.0, 1.12, 1.66, .75, H), kes.call(.46, 1.0, 1.12, 1.66, .75, H), kes.call(.5, .97, 1.14, 1.62, .72, H - .12)], g, g.lightened(.08))
	var on: Array = gv.ust[0]
	for u in [[.03, .487], [.513, .97]]:
		var q := [on[0].lerp(on[3], u[0]), on[0].lerp(on[3], u[1]), on[1].lerp(on[2], u[1]), on[1].lerp(on[2], u[0])]
		Araclar.cam(b, q, .02, .98, .06, .94, .07, false, .03, ZCAM)
		if k != 19: Araclar.kafes(b, q, .05, .95, .12, .9, 9, 4, false)
	var y: Array = gv.yan[2][3]
	var a: Array = gv.yan[2][2]
	# iki yan kapı: kalın levha, kafesli cam, kol, menteşe
	for x in [[.01, .225], [.245, .46]]:
		Araclar.yama(b, a, x[0], x[1], .0, 1.0, .045, g.lightened(.03))
		Araclar.yama(b, y, x[0], x[1], .0, .94, .045, g.lightened(.03))
		Araclar.cam(b, y, x[0] + .025, x[1] - .025, .16, .8, .05, true, .06, ZCAM)
		for i in 6:
			var u := lerpf(x[0] + .035, x[1] - .035, i / 5.0)
			Araclar.yama(b, y, u - .003, u + .003, .18, .78, .1, TEL)
		for i in 4: Araclar.yama(b, y, x[0] + .03, x[1] - .03, .2 + i * .18, .22 + i * .18, .1, TEL)
		_cift(b, w + .075, 1.22, lerpf(a[0].z, a[1].z, x[1] - .035), .04, .06, .22, SIYAH)
		for h in [1.2, 1.5]: _cift(b, w + .06, h, lerpf(a[0].z, a[1].z, x[0]), .06, .1, .08, g2)
	# arka bölme camları ve atış delikleri
	for i in 2:
		var u := .53 + i * .22
		_pencere(b, y, u, u + .15, .3, .8, 5, 3)
		Araclar.yama(b, a, u + .05, u + .1, .5, .86, .05, g2)
		Araclar.yama(b, a, u + .065, u + .085, .58, .78, .065, SIYAH)
	for i in 12: Araclar.yama(b, a, .03 + i * .083, .04 + i * .083, .03, .1, .055, g2)
	# marşpiyel sandığı, basamak
	_cift(b, w * .9, .72, .02 * L, .2, .34, L * .27, g2)
	_cift(b, w + .04, .6, .0, .26, .05, L * .27, SIYAH)
	for z in [-.09, .09]: _cift(b, w - .02, .6, z * L, .06, .3, .06, SIYAH)
	# burun: yatay lamalı zırh ızgara, kafesli far yuvası, çelik tampon, vinç
	var zb := -L * .5
	var ih := 1.0
	b.kutu(0, ih - .06, zb + .0, W * .5, .48, .08, SIYAH)
	for i in 6: b.kutu(0, ih - .04 + i * .075, zb - .06, W * .48, .045, .08, g2 if not sivri else g.lightened(.02))
	for s in [-1, 1]:
		b.kutu(s * W * .335, 1.0, zb + .08, .42, .34, .22, g, .96)
		b.kutu(s * W * .335, 1.05, zb - .035, .34, .22, .03, SIYAH)
		b.k = 2
		for i in 2: b.kutu(s * (W * .335 + (i - .5) * .16), 1.08, zb - .055, .12, .13, .03, Color("fff6cf"), .9)
		b.k = 0
		for i in 4: b.kutu(s * W * .335 + (i - 1.5) * .1, 1.03, zb - .1, .014, .26, .014, TEL)
		b.kutu(s * W * .455, 1.06, zb + .06, .1, .14, .16, Color("ff9a2e"))
		b.kutu(s * W * .24, .72, zb - .3, .1, .14, .14, Color("c9a24a") if k == 34 else GRI)
		Araclar._dort(b, [_p(s * w * .55, .5, zb - .26), _p(s * w * 1.0, .62, zb + .1), _p(s * w * 1.0, .98, zb + .14), _p(s * w * .55, .96, zb - .24)], g, 1, _p(s * .5, 0, -1))
	b.kutu(0, .52, zb - .12, W * .56, .44, .28, g, .96)
	b.kutu(0, .66, zb - .3, W * .3, .2, .12, SIYAH)
	Araclar.silindir(b, .0, .76, zb - .4, zb - .34, .08, GRI, 8)
	Araclar.plaka(b, .5, zb - .28, -1, .44)
	# kaput: kabartma ve hava yarıkları, sis havanları
	b.kutu(0, kp - .1, -.3 * L, W * .4, .08, L * .12, g2)
	for i in 5: b.kutu(0, kp - .02, -.35 * L + i * .13, W * .34, .02, .06, SIYAH)
	Araclar.yama(b, bn.yan[1][2], .5, .95, .2, .85, .04, SIYAH)
	for i in 4: Araclar.yama(b, bn.yan[1][2], .52, .93, .24 + i * .15, .31 + i * .15, .06, g2)
	_ayna(b, w * .97, 1.92, -.185 * L)
	# arka: kapı, stepne, bidon, stop
	var z := L * .5
	b.kutu(0, .98, z + .02, W * .5, H - 1.3, .06, g.lightened(.04))
	_stepne(b, W * .08, 1.52, z + .08, .56, true)
	b.kutu(-W * .33, 1.1, z + .12, .22, .5, .22, g2)
	b.kutu(W * .4, 1.42, z + .1, .16, .44, .18, g2)
	for i in 3: b.kutu(-W * .33, .56 + i * .17, z + .08, .36, .035, .08, SIYAH)
	b.kutu(0, .6, z + .08, W * .9, .22, .2, SIYAH, .95)
	Araclar.stop(b, W * .425, .98, z + .03, .13, .3)
	# çatı: korkuluk, sis havanı kümeleri, ışık barı, antenler
	for s in [-1, 1]:
		b.kutu(s * w * .66, H + .12, .2 * L, .05, .05, L * .5, SIYAH)
		for i in 4: b.kutu(s * w * .66, H - .02, (-.03 + i * .155) * L, .05, .16, .05, SIYAH)
		for i in 3: b.kutu(s * (w * .44 + i * .11), H - .01, -.035 * L, .08, .24, .1, g2, .85)
		b.kutu(s * w * .5, H + .0, .4 * L, .24, .12, .3, g2)
	b.kutu(-w * .6, H - .03, .47 * L, .035, 1.5, .035, SIYAH, .4)
	b.kutu(w * .6, H - .03, .44 * L, .035, .95, .035, SIYAH, .4)
	match k:
		15, 33, 34: _nisanci(b, H, (.1 if k != 33 else .08) * L, g, k)
		17, 19, 23, 38: b.koni(0, H - .02, .06 * L, .66, .14, KOYU, 12)
	Modeller._tepe(b, H, -.075 * L, W * .5, Color("ff3247"), Color("2f8bff"))
	if ks.a > 0 and not k in [15, 33]: _cift(b, w + .012, 1.01, .02 * L, .05, .09, .3 * L, ks)
	_davlumbaz(b, W, -.32 * L, r, .17, 1.52, g)
	_davlumbaz(b, W, .31 * L, r, .17, 1.52, g)
	_tekerler(b, W, [-.32 * L, .31 * L], r, Color(JANT.get(k, "55606b")))

## Uzaktan kumandalı kule: tabla, yan zırhlar, görüş kutusu, namlu, mühimmat kutusu.
static func _nisanci(b, H: float, z: float, g: Color, k: int) -> void:
	b.koni(0, H - .02, z, .62, .16, KOYU, 12)
	b.kutu(0, H + .06, z + .05, .54, .26, .62, g2_(g), .86)
	for s in [-1, 1]:
		var d := [_p(s * .42, H + .16, z - .42), _p(s * .46, H + .16, z + .42), _p(s * .5, H + .78, z + .3), _p(s * .5, H + .84, z - .22)]
		Araclar._dort(b, d, g, 1, _p(s, 0, 0))
		Araclar._dort(b, d.map(func(v): return v - _p(s * .05, 0, 0)), g.darkened(.35), 1, _p(-s, 0, 0))
		Araclar._dort(b, [_p(s * .42, H + .16, z - .42), _p(s * .22, H + .2, z - .56), _p(s * .24, H + .66, z - .42), _p(s * .5, H + .84, z - .22)], g.lightened(.05), 1, _p(s * .3, 0, -1))
	b.kutu(0, H + .7, z + .16, .92, .06, .34, g)
	b.kutu(0, H + .4, z - .1, .18, .2, .6, SIYAH)
	b.kutu(0, H + .47, z - .82, .06, .06, 1.0, SIYAH)
	b.kutu(0, H + .45, z - 1.32, .09, .1, .12, SIYAH)
	b.kutu(.3, H + .34, z - .3, .2, .26, .3, SIYAH)
	b.k = 1
	b.kutu(.3, H + .4, z - .46, .14, .14, .02, Color("4f9cc4"))
	b.k = 0
	b.kutu(-.3, H + .3, z + .02, .2, .26, .4, g.darkened(.2))
	if k == 15: for s in [-1, 1]: _projektor(b, s * .78, H, z - .3, .26, KOYU)

static func g2_(g: Color) -> Color: return g.darkened(.12)


# --- TOMA --------------------------------------------------------------------

## Dik burunlu kabin, önde koyu tel siper, siyah küreme bıçağı, düz ve yüksek su tankı gövdesi, boydan mavi şerit.
static func toma(b, L: float, W: float, H: float, g: Color) -> void:
	var w := W * .5
	var g2 := g.darkened(.08)
	var cizgi := g.darkened(.34)
	var o := -L * .5
	var kh := H - .3          # kabin yüksekliği
	var boy := 1.78
	b.kutu(0, .46, 0, W * .42, .26, L * .94, SIYAH)
	# kabin
	var ks := func(dz: float, e: float, us: float, y1: float) -> Array: return [o + dz, [[w * e * .95, .6], [w * e, .8], [w * e, 1.72], [w * us, y1]]]
	var kb := Araclar.orgu(b, [ks.call(0, .94, .92, 1.78), ks.call(.24, .98, .93, kh - .06), ks.call(.42, 1.0, .92, kh), ks.call(boy, 1.0, .92, kh)], g)
	# ön siper: camın önünde, üstü öne taşan iki kanatlı koyu tel panel
	var on: Array = kb.ust[0]
	Araclar.cam(b, on, .04, .96, .04, .96, .05, false, .02)
	for s in [-1, 1]:
		var q := [_p(s * .02, 1.74, o - .2), _p(s * w * 1.02, 1.74, o - .1), _p(s * w * .94, kh + .04, o - .02), _p(s * .02, kh + .04, o - .12)]
		Araclar._dort(b, q, Color("20272f"), 1, _p(0, 0, -1))
		Araclar._dort(b, q.map(func(v): return v + _p(0, 0, .04)), SIYAH, 1, _p(0, 0, 1))
		for i in 11: Araclar.yama(b, q, .03 + i * .092, .042 + i * .092, .03, .97, .02, Color("4a555f"), 0, false)
		for i in 8: Araclar.yama(b, q, .03, .97, .04 + i * .125, .055 + i * .125, .02, Color("4a555f"), 0, false)
		# siper yan kanadı
		Araclar._dort(b, [_p(s * w * 1.02, 1.74, o - .1), _p(s * w * 1.04, 1.8, o + .22), _p(s * w * .97, kh, o + .34), _p(s * w * .94, kh + .04, o - .02)], Color("2a323b"), 1, _p(s, 0, 0))
	b.kutu(0, kh + .02, o + .12, W * .94, .06, .34, SIYAH)
	# burun panjuru: siperin altındaki gri lamalı kapak
	b.kutu(0, 1.06, o - .03, W * .76, .62, .07, g2)
	for i in 8: b.kutu(0, 1.12 + i * .066, o - .075, W * .66, .03, .025, GRI)
	for i in 3: b.kutu((i - 1) * W * .22, 1.1, o - .08, .02, .54, .03, g)
	# tampon ve farlar
	b.kutu(0, .4, o - .04, W * .97, .56, .24, KOYU, .97)
	Araclar.far(b, W * .37, .66, o - .16, .38, .18)
	for s in [-1, 1]: for i in 4: b.kutu(s * W * .37 + (i - 1.5) * .11, .6, o - .24, .014, .28, .014, TEL)
	Araclar.plaka(b, .5, o - .17, -1)
	# kapı: büyük kafesli cam, dikişler, kol
	var y := [_p(w * 1.0, 1.72, o + .4), _p(w * 1.0, 1.72, o + boy - .1), _p(w * .92, kh - .02, o + boy - .1), _p(w * .92, kh - .02, o + .46)]
	Araclar.cam(b, y, .03, .8, .24, .9, .07, true, .03, ZCAM)
	Araclar.kafes(b, y, .06, .77, .29, .86, 7, 3)
	for z in [.38, boy - .06]: _cift(b, w + .006, .8, o + z, .014, 1.7, .024, cizgi)
	_cift(b, w + .03, 1.62, o + boy - .2, .03, .05, .2, SIYAH)
	# büyük dış ayna
	for s in [-1, 1]:
		b.kutu(s * (w + .12), kh - .24, o + .2, .3, .05, .06, SIYAH)
		b.kutu(s * (w + .24), 1.86, o + .18, .12, .74, .2, SIYAH, .95)
		b.k = 1
		b.kutu(s * (w + .24), 1.92, o + .285, .09, .6, .012, Color("7fa9c4"))
		b.k = 0
	# gövde: düz yan yüz, arkada pahlı köşe
	var z0 := o + boy + .06
	var z1 := L * .5
	var gs := func(z: float, e: float, y0: float, yt: float) -> Array: return [z, [[w * e * .97, y0], [w * e, y0 + .1], [w * e, yt - .1], [w * e * .93, yt]]]
	var gv := Araclar.orgu(b, [gs.call(z0, 1.0, .66, H), gs.call(z1 - .95, 1.0, .66, H - .03), gs.call(z1, .985, .84, H - .62)], g, g.darkened(.05))
	b.kutu(0, .7, z0 - .03, W * .9, kh - .75, .08, SIYAH)
	# mavi şerit boydan boya
	var sb := z1 - z0
	_cift(b, w + .004, 1.62, z0 + sb * .5, .022, .24, sb * .985, MAVI)
	# servis kapakları: ince dikişli büyük paneller
	var kapak := func(za: float, zb: float, ya: float, yb: float):
		for yy in [ya, yb]: _cift(b, w + .006, yy, (za + zb) * .5, .016, .018, zb - za, cizgi)
		for zz in [za, zb]: _cift(b, w + .006, ya, zz, .016, yb - ya, .018, cizgi)
		_cift(b, w + .02, ya + .1, (za + zb) * .5, .03, .05, .14, SIYAH)
	kapak.call(z0 + .3, z0 + 1.15, 1.9, 2.8)
	kapak.call(z0 + 1.35, z0 + 2.5, 1.9, 2.8)
	kapak.call(z0 + 1.25, z0 + 1.95, .86, 1.52)
	kapak.call(z0 + .1, z0 + .72, .86, 1.52)
	# arka yan panjur
	for s in [-1, 1]:
		b.kutu(s * (w + .008), 1.92, z1 - 1.3, .03, .74, .92, g2)
		for i in 9: b.kutu(s * (w + .026), 1.97 + i * .075, z1 - 1.3, .016, .03, .84, GRI)
	# kırmızı ilk yardım/söndürücü levhası, yan püskürtme memeleri
	_cift(b, w + .012, 2.5, z0 + .14, .02, .2, .2, Color("d8342f"))
	for i in 4: _cift(b, w + .03, .72, z0 + .3 + i * 1.1, .07, .07, .1, SIYAH)
	_cift(b, w * .86, .42, .06 * L, .2, .32, 1.5, KOYU)
	# arka yüz: büyük panjur, şerit, merdiven, stoplar
	b.kutu(0, 1.24, z1 - .0, W * .52, .92, .06, g2)
	for i in 11: b.kutu(0, 1.29 + i * .078, z1 + .035, W * .47, .032, .02, GRI)
	for s in [-1, 1]: b.kutu(s * W * .37, 1.62, z1 + .0, W * .2, .24, .03, MAVI)
	for i in 5: b.kutu(-W * .4, .66 + i * .3, z1 + .09, .3, .035, .06, KOYU)
	for x in [-.15, .15]: b.kutu(-W * .4 + x, .6, z1 + .09, .035, 1.5, .06, KOYU)
	b.kutu(0, .46, z1 - .02, W * .94, .24, .16, KOYU)
	Araclar.stop(b, W * .36, .54, z1 + .07, .34, .14)
	Araclar.plaka(b, .52, z1 + .07, 1)
	# tavan: korkuluk, bakım kapağı, dolum ağzı, kameralar
	for s in [-1, 1]:
		b.kutu(s * w * .84, H + .1, z0 + sb * .42, .045, .045, sb * .7, GRI)
		for i in 5: b.kutu(s * w * .84, H - .02, z0 + sb * (.08 + i * .17), .045, .14, .045, GRI)
		b.kutu(s * w * .72, H, z0 + .16, .16, .22, .22, SIYAH)
		b.k = 2
		b.kutu(s * w * .72, kh + .1, o + .5, .3, .16, .1, Color("fff6cf"))
		b.k = 0
		b.kutu(s * w * .72, kh, o + .56, .34, .28, .1, SIYAH)
	b.kutu(0, H - .03, z0 + .72, 1.0, .1, .8, g2, .9)
	b.koni(0, H - .02, z1 - 1.5, .36, .12, GRI, 12)
	for i in 8: b.kutu(0, H - .03, z1 - 2.6 + i * .1, W * .6, .025, .05, GRI)
	b.kutu(w * .6, H - .02, z1 - 1.05, .05, .9, .05, SIYAH, .4)
	# top kaidesi: kabin tavanının arkasında
	b.koni(0, kh - .02, o + 1.32, .62, .1, KOYU, 14)
	b.kutu(0, kh, o + 1.32, .74, .3, .74, g2, .86)
	# küreme bıçağı: iki kanat, üstü geriye kıvrık, siyah
	var zb := o - .66
	var bc := Color("2b323a")
	for s in [-1, 1]:
		var alt := [_p(0, .16, zb), _p(s * w * 1.08, .16, zb + .26)]
		var ort := [_p(0, .72, zb + .1), _p(s * w * 1.08, .72, zb + .36)]
		var ust := [_p(0, 1.06, zb - .02), _p(s * w * 1.08, 1.06, zb + .24)]
		Araclar._dort(b, [alt[0], alt[1], ort[1], ort[0]], bc, 1, _p(0, .1, -1))
		Araclar._dort(b, [ort[0], ort[1], ust[1], ust[0]], bc.lightened(.08), 1, _p(0, -.1, -1))
		var ge := _p(0, 0, .07)
		Araclar._dort(b, [alt[0] + ge, alt[1] + ge, ust[1] + ge * 2, ust[0] + ge * 2], SIYAH, 1, _p(0, 0, 1))
		Araclar._dort(b, [ust[0], ust[1], ust[1] + ge * 2, ust[0] + ge * 2], bc.lightened(.2), 1, Vector3.UP)
		Araclar._dort(b, [alt[0] - ge * .2, alt[1] - ge * .2, alt[1] + _p(0, .1, -.01), alt[0] + _p(0, .1, -.01)], GRI, 1, _p(0, 0, -1))
		b.kutu(s * .72, .4, zb + .66, .16, .16, .7, SIYAH)
		b.kutu(s * .72, .62, zb + .66, .1, .1, .5, Color("e8b52a"))
	Modeller._tepe(b, kh + .05, o + .84, W * .62, Color("ff3247"), Color("2f8bff"))
	_davlumbaz(b, W, -.26 * L, .62, .07, 1.44, g)
	_davlumbaz(b, W, .27 * L, .62, .07, 1.44, g)
	_tekerler(b, W, [-.26 * L, .27 * L], .62, Color("aeb9c3"))


# --- Yazılar -----------------------------------------------------------------

static var _egik: FontVariation

static func _y(ic: Node3D, t: String, c: Color, olcek: float, p: Vector3, aci: Vector3, egik := true) -> void:
	var l := Modeller._yazi(t, c, olcek)
	if egik:
		if _egik == null:
			_egik = FontVariation.new()
			_egik.base_font = Arayuz.baslik_font
			_egik.variation_transform = Transform2D(Vector2(1.12, 0), Vector2(.2, 1), Vector2.ZERO)
		l.font = _egik
	l.position = p
	l.rotation = aci
	ic.add_child(l)

## Kapı, yan ve tavan yazıları.
static func yazilar(ic: Node3D, k: int, a: Array) -> void:
	var L: float = a[0]
	var w: float = a[1] * .5
	var H: float = a[2]
	var ust := Vector3(-PI / 2, 0, 0)
	if k == 1:
		for s in [-1, 1]:
			var yan := Vector3(0, s * PI / 2, 0)
			_y(ic, "POLİS", MAVI, .0044, Vector3(s * (w + .03), 1.68, -L * .5 + .98), yan)
			_y(ic, "T-47", MAVI, .0062, Vector3(s * (w + .03), 2.36, -L * .5 + 3.75), yan, false)
			_y(ic, "POLİS İMDAT", MAVI, .0019, Vector3(s * (w + .03), 2.52, -L * .5 + 2.56), yan)
			_y(ic, "155", MAVI, .0042, Vector3(s * (w + .03), 2.27, -L * .5 + 2.56), yan)
		_y(ic, "POLİS", MAVI, .0026, Vector3(w * .74, 1.12, L * .5 + .04), Vector3.ZERO)
		_y(ic, "TOMA", MAVI, .0085, Vector3(0, H + .015, L * .5 - 3.2), ust, false)
		return
	if a[6] == "apv":
		var renk := MAVI if k == 2 else Color.WHITE
		for s in [-1, 1]:
			var yan := Vector3(0, s * PI / 2, 0)
			_y(ic, "POLİS", renk, .0046, Vector3(s * (w + .035), 1.27, .262 * L), yan)
			var eg := atan2(w * .26, H - 1.42)
			var yn := Basis(Vector3.UP, s * PI / 2) * Basis(Vector3.RIGHT, -eg)
			_y(ic, "Z-47" if k == 2 else "DOLU", renk, .0042, Vector3(s * (w * .925 + .035), 1.62, .425 * L), yn.get_euler(), false)
		_y(ic, "POLİS", renk, .0044, Vector3(0, 1.46, L * .5 + .07), Vector3.ZERO)
		_y(ic, "47-%02d" % (k + 10), renk, .0036, Vector3(0, 1.43, -.31 * L), ust, false)
		return
	var c := Color("ffd21f") if k == 15 else (Color.WHITE if Color(a[3]).get_luminance() < .55 else Color("123a86"))
	# yan yazı: yükseklik, boyuna yer, dışa pay, ölçek · tavan numarası: yükseklik, boyuna yer
	var yr: Array = {15: [1.46, .11, .1, .0034, H, .32], 34: [1.36, -.05, .09, .0046, H, .3], 33: [1.42, .075, .07, .0036, H, .22], 17: [.98, -.06, .03, .0036, H, .07], 19: [1.44, -.36, .03, .0034, H, -.24], 23: [.98, -.135, .06, .0034, H * .9, .4]}[k]
	for s in [-1, 1]:
		_y(ic, a[7], c, yr[3], Vector3(s * (w + yr[2]), yr[0], yr[1] * L), Vector3(0, s * PI / 2, 0), false)
	_y(ic, "47-%02d" % (k + 10), c, .0046, Vector3(0, yr[4] + .05, yr[5] * L), ust, false)
	if KAMO.has(k):
		for l in ic.get_children(): if l is Label3D:
			l.outline_size = 16
			l.outline_modulate = Color("10160f")



# --- Diğer zırhlılar: her araç kendi gövdesini kullanır ----------------------

## Uzun ve basık burunlu sınır devriye aracı (JÖH): yüksek bel, çokgen tel camlar, dolgun ızgara, yuvarlak davlumbaz.
static func akinci(b, k: int, L: float, W: float, H: float, g0: Color) -> void:
	var g := boya(k, g0)
	var g2 := g.darkened(.16)
	var w := W * .5
	var kes := func(z: float, e: float, ya: float, us: float, yb: float) -> Array: return [z * L, [[w * e * .8, .62], [w * e, .92], [w * e, ya], [w * us, yb]]]
	var bn := Araclar.orgu(b, [kes.call(-.5, .82, 1.26, .7, 1.38), kes.call(-.47, .92, 1.42, .78, 1.58), kes.call(-.34, .96, 1.54, .82, 1.74), kes.call(-.17, .98, 1.58, .84, 1.86)], g, g.lightened(.06))
	var gv := Araclar.orgu(b, [kes.call(-.175, 1.0, 1.58, .88, 1.84), kes.call(-.02, 1.0, 1.56, .74, H - .04), kes.call(.02, 1.0, 1.56, .73, H), kes.call(.42, 1.0, 1.56, .73, H), kes.call(.5, 1.0, 1.5, .8, H - .42)], g, g.lightened(.07))
	var on: Array = gv.ust[0]
	for u in [[.03, .49], [.51, .97]]:
		var q := [on[0].lerp(on[3], u[0]), on[0].lerp(on[3], u[1]), on[1].lerp(on[2], u[1]), on[1].lerp(on[2], u[0])]
		_pencere(b, q, .02, .98, .05, .95, 11, 8, false)
	# tek büyük kapı ve altıgen tel camlar
	var y: Array = gv.yan[2][2]
	var a: Array = gv.yan[2][1]
	for x in [[.02, .36]]:
		Araclar.yama(b, a, x[0], x[1], .02, 1.0, .05, g.lightened(.03))
		Araclar.yama(b, y, x[0], x[1], .0, .93, .05, g.lightened(.03))
	for c in [[.04, .33, .11], [.42, .66, .09], [.71, .95, .09]]:
		var f := func(u: float, v: float) -> Vector3: return y[0].lerp(y[1], u).lerp(y[3].lerp(y[2], u), v)
		var n: Vector3 = (y[2] - y[0]).cross(y[1] - y[0]).normalized()
		if n.x < 0: n = -n
		for kt in [[0.0, SIYAH, .058], [.018, Color("8f7a52") if k == 34 else TEL, .066]]:
			var o: float = kt[0]
			var p := [f.call(c[0] + o, .2 + o * 2), f.call(c[1] - c[2] * .4, .2 + o * 2), f.call(c[1] - o, .42), f.call(c[1] - o, .82 - o * 2), f.call(c[0] + c[2] * .8, .82 - o * 2), f.call(c[0] + o, .56)].map(func(v): return v + n * kt[2])
			for s in [-1, 1]:
				var q := p.map(func(v): return v if s > 0 else _p(-v.x, v.y, v.z))
				if (q[2] - q[0]).cross(q[1] - q[0]).x * s < 0: q.reverse()
				b.levha(q, kt[1])
		for i in 7: Araclar.yama(b, y, lerpf(c[0] + .03, c[1] - .035, i / 6.0) - .002, lerpf(c[0] + .03, c[1] - .035, i / 6.0) + .002, .42, .7, .072, SIYAH)
	_cift(b, w + .07, 1.34, .1 * L, .04, .24, .05, SIYAH)
	_cift(b, w * .92, .56, .0, .2, .3, L * .26, g2)
	# burun: boydan boya yatay lamalar, köşede siyah delikli far zırhı, halkalar
	var zb := -L * .5
	b.kutu(0, .82, zb + .02, W * .62, .56, .08, SIYAH)
	for i in 8: b.kutu(0, .84 + i * .066, zb - .035, W * .6, .036, .07, g.lightened(.04))
	for s in [-1, 1]:
		Araclar._dort(b, [_p(s * W * .33, .7, zb - .02), _p(s * w * .97, .74, zb + .3), _p(s * w * .97, 1.36, zb + .32), _p(s * W * .33, 1.3, zb + .0)], g, 1, _p(s * .5, 0, -1))
		Araclar._dort(b, [_p(s * W * .35, 1.02, zb - .035), _p(s * w * .94, 1.06, zb + .27), _p(s * w * .94, 1.3, zb + .28), _p(s * W * .35, 1.24, zb - .02)], SIYAH, 1, _p(s * .5, 0, -1))
		b.k = 2
		for i in 2: b.kutu(s * (W * .375 + i * .13), 1.1, zb + .02 + i * .09, .1, .11, .06, Color("fff6cf"), .9)
		b.k = 0
		b.kutu(s * W * .27, .6, zb - .16, .12, .16, .12, Color("c9a24a"))
	b.kutu(0, .56, zb - .02, W * .7, .26, .2, g, .97)
	Araclar.plaka(b, .56, zb - .14, -1, .44)
	Araclar.yama(b, bn.yan[2][1], .3, .85, .45, .9, .04, SIYAH)
	for i in 4: Araclar.yama(b, bn.yan[2][1], .32, .83, .49 + i * .1, .54 + i * .1, .06, g)
	_ayna(b, w * .96, 2.02, -.14 * L)
	# arka: eğik sırt, ortada büyük stepne, bidonlar
	var z := L * .5
	_stepne(b, 0, 1.42, z + .1, .62, true)
	_cift(b, W * .37, .95, z + .12, .3, .5, .24, SIYAH)
	b.kutu(0, .56, z + .06, W * .92, .22, .18, SIYAH, .95)
	Araclar.stop(b, W * .45, 1.5, z + .03, .1, .28)
	for s in [-1, 1]:
		for i in 4: b.kutu(s * w * .56, H - .02, (.3 + i * .03) * L, .09, .3, .1, g.lightened(.1), .8)
		b.kutu(s * w * .5, H, .2 * L, .3, .16, .8, g2)
	b.kutu(-w * .6, H - .1, .45 * L, .035, 1.8, .035, SIYAH, .4)
	_nisanci(b, H, .08 * L, g, k)
	Modeller._tepe(b, H, -.0 * L, W * .44, Color("ff3247"), Color("2f8bff"))
	Araclar.teker(b, W, [-.315 * L, .3 * L], .64, true, g2, Color(JANT.get(k, "55606b")))

## Dik ve yüksek mayın korumalı araç (Jandarma): kısa kamyon burnu, kutu gövde, sıra sıra küçük cam.
static func kale(b, k: int, L: float, W: float, H: float, g0: Color) -> void:
	var g := boya(k, g0)
	var g2 := g.darkened(.16)
	var w := W * .5
	var kes := func(z: float, e: float, y0: float, us: float, yb: float) -> Array: return [z * L, [[w * e * .42, .66], [w * e, y0], [w * e, yb - .14], [w * us, yb]]]
	Araclar.orgu(b, [kes.call(-.5, .74, 1.0, .62, 1.5), kes.call(-.47, .78, 1.02, .68, 1.6), kes.call(-.29, .84, 1.06, .74, 1.78)], g, g.lightened(.05))
	var gv := Araclar.orgu(b, [kes.call(-.295, .98, 1.08, .92, 1.78), kes.call(-.235, 1.0, 1.08, .94, H - .06), kes.call(-.2, 1.0, 1.08, .93, H), kes.call(.49, 1.0, 1.08, .93, H), kes.call(.5, .99, 1.1, .92, H - .04)], g, g.lightened(.07))
	var on: Array = gv.ust[0]
	for u in [[.04, .485], [.515, .96]]:
		var q := [on[0].lerp(on[3], u[0]), on[0].lerp(on[3], u[1]), on[1].lerp(on[2], u[1]), on[1].lerp(on[2], u[0])]
		Araclar.cam(b, q, .02, .98, .1, .9, .08, false, .04, ZCAM)
	var y: Array = gv.yan[2][1]
	# kapı ve beş küçük cam, altlarında atış deliği
	Araclar.yama(b, y, .02, .2, .02, .98, .035, g.lightened(.03))
	_pencere(b, y, .04, .18, .56, .88, 5, 3)
	for i in 4:
		var u := .27 + i * .18
		_pencere(b, y, u, u + .12, .6, .88, 5, 3)
		Araclar.yama(b, y, u + .04, u + .08, .38, .5, .05, SIYAH)
		Araclar.yama(b, y, u + .155, u + .16, .02, .98, .04, g2)
	for i in 14: Araclar.yama(b, y, .02 + i * .071, .027 + i * .071, .02, .05, .04, g2)
	# yan sandıklar, kürek, merdiven
	_cift(b, w * .84, .74, .02 * L, .32, .36, L * .26, g2)
	for i in 3: _cift(b, w * .84 + .165, .78, (-.07 + i * .085) * L, .015, .28, .36, g.lightened(.02))
	_cift(b, w - .02, .5, -.17 * L, .3, .05, .56, SIYAH)
	b.kutu(-w - .05, 1.24, .1 * L, .05, .05, 1.1, Color("8a6a3c"))
	# burun: dik lamalı ızgara, yuvarlak farlar, boru tampon
	var zb := -L * .5
	b.kutu(0, 1.04, zb - .01, W * .36, .42, .06, SIYAH)
	for i in 9: b.kutu((i - 4) * W * .04, 1.06, zb - .05, .03, .38, .03, g2)
	for s in [-1, 1]:
		b.kutu(s * W * .3, .98, zb + .12, .36, .36, .3, g)
		b.k = 2
		b.kutu(s * W * .3, 1.08, zb - .04, .2, .2, .03, Color("fff6cf"), .85)
		b.k = 0
		b.kutu(s * W * .3, 1.32, zb - .02, .22, .05, .06, Color("ff9a2e"))
		b.kutu(s * W * .28, .56, zb - .22, .1, .74, .1, SIYAH)
		# ayrı ön çamurluk
		b.kutu(s * (w - .2), 1.36, -.36 * L, .44, .1, 1.3, g, .94)
		b.kutu(s * (w - .2), 1.02, -.36 * L - .68, .44, .36, .08, g)
	for h in [.58, 1.22]: b.kutu(0, h, zb - .24, W * .82, .09, .1, SIYAH)
	b.kutu(0, .6, zb - .08, W * .9, .3, .2, KOYU, .96)
	Araclar.plaka(b, .66, zb - .3, -1, .44)
	for i in 4: b.kutu(0, 1.66 + i * .03, -.44 * L + i * .26, W * .3, .03, .06, g2)
	_ayna(b, w, 2.1, -.27 * L)
	# arka: rampa kapı, iki yanda bidon, stepne yan duvarda
	var z := L * .5
	b.kutu(0, .92, z + .02, W * .6, H - 1.2, .07, g.lightened(.03))
	b.kutu(0, 2.1, z + .05, .5, .26, .05, SIYAH)
	b.k = 1
	b.kutu(0, 2.14, z + .07, .42, .18, .03, ZCAM)
	b.k = 0
	for i in 4: b.kutu(0, 1.0 + i * .24, z + .08, W * .5, .05, .04, g2)
	b.kutu(0, .56, z + .08, W * .92, .22, .2, SIYAH, .95)
	Araclar.stop(b, W * .42, 1.1, z + .03, .14, .32)
	_stepne(b, -w * .45, H, .36 * L, .5, false)
	for s in [-1, 1]:
		b.kutu(s * w * .82, H + .12, .16 * L, .05, .05, L * .56, SIYAH)
		for i in 4: b.kutu(s * w * .82, H - .02, (-.1 + i * .17) * L, .05, .16, .05, SIYAH)
	b.kutu(w * .7, H - .03, .46 * L, .035, 1.5, .035, SIYAH, .4)
	_nisanci(b, H, .02 * L, g, k)
	Modeller._tepe(b, H, -.17 * L, W * .5, Color("ff3247"), Color("2f8bff"))
	Araclar.teker(b, W, [-.35 * L, .3 * L], .6, true, g2, Color(JANT.get(k, "55606b")))

## Çift kabinli zırhlı pikap: gaz bataryası açık kasada durur.
static func kasali(b, L: float, W: float, H: float, g: Color, ks: Color) -> void:
	var w := W * .5
	var g2 := g.darkened(.16)
	var kes := func(z: float, e: float, ya: float, us: float, yb: float) -> Array: return [z * L, [[w * e * .92, .58], [w * e, .8], [w * e, ya], [w * us, yb]]]
	Araclar.orgu(b, [kes.call(-.5, .9, 1.06, .78, 1.2), kes.call(-.47, .97, 1.16, .82, 1.32), kes.call(-.24, 1.0, 1.24, .88, 1.44)], g, g.lightened(.05))
	var gv := Araclar.orgu(b, [kes.call(-.245, 1.0, 1.24, .9, 1.43), kes.call(-.13, 1.0, 1.3, .78, H - .04), kes.call(-.1, 1.0, 1.3, .77, H), kes.call(.12, 1.0, 1.3, .77, H), kes.call(.14, 1.0, 1.3, .77, H - .06)], g, g.lightened(.06))
	var on: Array = gv.ust[0]
	Araclar.cam(b, on, .04, .96, .06, .94, .07, false, .03, ZCAM)
	Araclar.kafes(b, on, .07, .93, .12, .9, 12, 4, false)
	var y: Array = gv.yan[2][2]
	for x in [[.03, .47], [.53, .97]]: _pencere(b, y, x[0], x[1], .14, .82, 6, 4)
	for x in [-.13, .01, .135]: _cift(b, w + .006, .8, x * L, .016, .5, .022, KOYU)
	for x in [-.02, .115]: _cift(b, w + .03, 1.14, x * L, .03, .045, .2, SIYAH)
	# açık kasa: yan duvarlar, taban, takla demiri
	var z0 := .145 * L
	var z1 := .5 * L
	var m := (z0 + z1) * .5
	b.kutu(0, .74, m, W * .98, .24, z1 - z0, g2)
	b.kutu(0, .97, m, W * .8, .04, z1 - z0, KOYU)
	_cift(b, w - .07, .78, m, .14, .56, z1 - z0, g)
	_cift(b, w - .07, 1.34, m, .18, .05, z1 - z0, SIYAH)
	b.kutu(0, .8, z1 - .04, W * .9, .52, .08, g.lightened(.04))
	for s in [-1, 1]: b.kutu(s * w * .8, 1.3, z0 + .12, .09, H - 1.0, .09, SIYAH)
	b.kutu(0, H + .22, z0 + .12, W * .84, .09, .09, SIYAH)
	for i in 4: b.kutu((i - 1.5) * .4, H + .3, z0 + .12, .22, .16, .1, SIYAH)
	b.k = 2
	for i in 4: b.kutu((i - 1.5) * .4, H + .33, z0 + .06, .17, .1, .02, Color("fff6cf"))
	b.k = 0
	# burun, itme demiri, şnorkel
	Araclar.izgara(b, .78, -L * .5 - .01, W * .44, .34, 4)
	Araclar.far(b, W * .36, .94, -L * .5 - .0, .3, .18)
	b.kutu(0, .46, -L * .5 - .1, W * .96, .26, .24, KOYU, .96)
	Araclar.demir(b, L + .1, .52, W)
	Araclar.plaka(b, .5, -L * .5 - .23, -1)
	b.kutu(w * .95, 1.3, -.225 * L, .1, .95, .1, SIYAH)
	_ayna(b, w * .97, 1.6, -.2 * L)
	_cift(b, w, .44, .0, .22, .06, L * .3, SIYAH)
	b.kutu(0, .46, z1 + .08, W * .92, .18, .16, KOYU)
	Araclar.stop(b, W * .44, .82, z1 + .02, .13, .3)
	Araclar.plaka(b, .5, z1 + .17, 1)
	_cift(b, w + .012, 1.12, -.36 * L, .02, .08, .2 * L, ks)
	Modeller._tepe(b, H, -.03 * L, W * .6, Color("ff3247"), Color("2f8bff"))
	_davlumbaz(b, W, -.33 * L, .5, .1, 1.16, g2)
	_davlumbaz(b, W, .31 * L, .5, .1, 1.16, g2)
	_tekerler(b, W, [-.33 * L, .31 * L], .5, Color(JANT[17]))

## Kabin üstü motorlu 6×4 fırlatıcı kamyon: düz platform, yan dolaplar, denge ayakları.
static func platform(b, L: float, W: float, H: float, g: Color, ks: Color) -> void:
	var w := W * .5
	Araclar.sasi(b, L, W)
	Araclar.kabin(b, L, W, H, 1.9, g, true)
	var z0 := -L * .5 + 2.05
	var z1 := L * .5 - .04
	var m := (z0 + z1) * .5
	b.kutu(0, .74, m, W, .5, z1 - z0, g)
	Araclar.dolap(b, W, z0 + .1, z0 + 1.5, .8, .4, 2, g.darkened(.08))
	b.kutu(0, 1.24, m, W * .98, .06, z1 - z0, KOYU)
	for i in 9: b.kutu(0, 1.3, z0 + .25 + i * (z1 - z0 - .5) / 8.0, W * .9, .015, .06, GRI)
	b.kutu(0, 1.3, z0 + .3, W * .86, .95, .5, g.darkened(.06), .95)
	for i in 5: b.kutu(0, 1.4 + i * .16, z0 + .03, W * .6, .05, .03, KOYU)
	_cift(b, w - .06, 1.3, z1 - 1.0, .05, .5, .05, GRI)
	_cift(b, w - .06, 1.78, m + .3, .05, .05, (z1 - z0) * .7, GRI)
	_cift(b, w - .06, 1.3, m - .4, .05, .5, .05, GRI)
	for z in [z0 + .15, z1 - .2]: _cift(b, w - .08, .22, z, .3, .5, .24, Color("e8b52a"))
	_cift(b, w + .012, 1.08, m, .02, .12, (z1 - z0) * .96, ks)
	b.koni(0, 1.28, z1 - 1.75, .8, .14, KOYU, 14)
	Modeller._tepe(b, H + .01, -L * .5 + 1.05, W * .64, Color("ff3247"), Color("2f8bff"))
	Araclar.teker(b, W, [-.34 * L, .2 * L, .37 * L], .5, true, g.darkened(.2), Color(JANT[19]))
