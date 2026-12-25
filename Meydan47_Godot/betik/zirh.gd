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
const KAMO := {15: .9, 34: .8, 41: .76, 33: .7, 16: .6}
const JANT := {15: "56604e", 33: "66704c", 34: "77755c", 41: "59626b", 17: "0a5a55", 19: "aab4bd", 23: "1a2f66", 38: "39465a"}

static func boya(k: int, g: Color) -> Color: return Color(.5, .5, .5, KAMO[k]) if KAMO.has(k) else g

static func _p(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)

## İki yanda birden kutu.
static func _cift(b, x: float, y: float, z: float, w: float, h: float, l: float, c: Color, ust := 1.0) -> void:
	for s in [-1, 1]: b.kutu(s * x, y, z, w, h, l, c, ust)

## Tel örgülü pencere: koyu çerçeve, cam, sık tel.
static func _pencere(b, q: Array, u0: float, u1: float, v0: float, v1: float, nu: int, nv: int, iki := true) -> void:
	Araclar.cam(b, q, u0, u1, v0, v1, .05, iki, .03, ZCAM)
	Araclar.kafes(b, q, u0 + .01, u1 - .01, v0 + .02, v1 - .02, nu, nv, iki)

## Çamurluk: tekerleği saran yedi köşeli kemer, dışa taşan dudak, içi karanlık yuva.
static func _davlumbaz(b, W: float, z: float, r: float, ek: float, ust: float, c: Color) -> void:
	var w := W * .5
	var h := ust - r
	var n := 8
	var ic := []
	var dis := []
	for i in n + 1:
		# Kemer: altta tekerin önü ve arkası, üstte yassı.
		var a := lerpf(.1, PI - .1, float(i) / n)
		var e := Vector2(cos(a) * r * 1.26, sin(a))
		var y := r + (h - .1) * minf(1.0, maxf(e.y, -.2) * 1.18)
		ic.append(Vector2(e.x, y))
		dis.append(Vector2(e.x * 1.11, y + .1 * clampf(e.y + .25, 0, 1)))
	for s in [-1, 1]:
		var x: float = s * (w + .012)
		for i in n:
			var a: Vector2 = ic[i]
			var d: Vector2 = ic[i + 1]
			var a2: Vector2 = dis[i]
			var d2: Vector2 = dis[i + 1]
			var yon := Vector3(0, (a.y + d.y) * .5 - r + .1, (a.x + d.x) * .5)
			Araclar._dort(b, [_p(x, r * .8, z + a.x), _p(x, r * .8, z + d.x), _p(x, d.y, z + d.x), _p(x, a.y, z + a.x)], SIYAH, 1, _p(s, 0, 0))
			# dış yüz, üst yüz, kalkık dudak, alt yüz
			Araclar._dort(b, [_p(s * (w + ek), a.y, z + a.x), _p(s * (w + ek), d.y, z + d.x), _p(s * (w + ek * .82), d2.y, z + d2.x), _p(s * (w + ek * .82), a2.y, z + a2.x)], c.lightened(.07), 1, _p(s, .1, 0))
			Araclar._dort(b, [_p(s * (w + ek * .82), a2.y, z + a2.x), _p(s * (w + ek * .82), d2.y, z + d2.x), _p(s * (w - .3), d2.y + .05, z + d2.x), _p(s * (w - .3), a2.y + .05, z + a2.x)], c.lightened(.03), 1, yon)
			Araclar._dort(b, [_p(s * (w + ek), a.y, z + a.x), _p(s * (w + ek), d.y, z + d.x), _p(s * (w - .1), d.y, z + d.x), _p(s * (w - .1), a.y, z + a.x)], SIYAH, 1, -yon)
			if i > 0: b.kutu(s * (w + ek * .9), a.y + .035, z + a.x * 1.05, .03, .022, .022, c.darkened(.4))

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


static func _stepne(b, x: float, y: float, z: float, r: float, dik: bool) -> void:
	if dik:
		Araclar.silindir(b, x, y, z, z + .2, r, Color("2a2e31"), 20)
		Araclar.silindir(b, x, y, z + .2, z + .26, r * .56, GRI.darkened(.42), 14)
	else:
		b.koni(x, y + .19, z, r, .03, Color("20262e"), 14)
		for i in 14:
			var u := Vector2.from_angle(TAU * i / 14) * r
			var v := Vector2.from_angle(TAU * (i + 1) / 14) * r
			Araclar._dort(b, [_p(x + u.x, y, z + u.y), _p(x + v.x, y, z + v.y), _p(x + v.x, y + .19, z + v.y), _p(x + u.x, y + .19, z + u.y)], Color("20262e"), 1, _p(u.x, 0, u.y))
		b.koni(x, y + .2, z, r * .55, .035, GRI.darkened(.2), 10)


# --- Polis zırhlısı ----------------------------------------------------------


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
		15: b.koni(0, H - .03, .1 * L, .7, .06, KOYU, 12)
		17, 19, 23, 38: b.koni(0, H - .02, .06 * L, .66, .14, KOYU, 12)
	Modeller._tepe(b, H, -.075 * L, W * .5, Color("ff3247"), Color("2f8bff"))
	if ks.a > 0 and not k in [15, 33]: _cift(b, w + .012, 1.01, .02 * L, .05, .09, .3 * L, ks)
	_davlumbaz(b, W, -.32 * L, r, .17, 1.52, g)
	_davlumbaz(b, W, .31 * L, r, .17, 1.52, g)
	_tekerler(b, W, [-.32 * L, .31 * L], r, Color(JANT.get(k, "55606b")))


# --- Destek zırhlıları -------------------------------------------------------


# --- TOMA --------------------------------------------------------------------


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
	var T := func(t: float) -> float: return t - L * .5
	if k == 1:
		for s in [-1, 1]:
			var yan := Vector3(0, s * PI / 2, 0)
			_y(ic, "POLİS", MAVI, .0044, Vector3(s * (w + .0), 1.75, T.call(.9)), yan)
			_y(ic, "T-47", MAVI, .0074, Vector3(s * (w + .012), 2.56, T.call(4.72)), Vector3(-.05, s * PI / 2, 0), false)
			_y(ic, "POLİS İMDAT", MAVI, .0021, Vector3(s * (w + .02), 2.28, T.call(3.29)), yan)
			_y(ic, "155", MAVI, .0044, Vector3(s * (w + .02), 2.04, T.call(3.29)), yan)
			_y(ic, "112", Color.WHITE, .0015, Vector3(s * (w + .004), 2.74, T.call(2.34)), Vector3(-.05, s * PI / 2, 0), false)
		_y(ic, "POLİS", MAVI, .0024, Vector3(-w * .72, 1.5, L * .5 + .03), Vector3.ZERO)
		_y(ic, "155", MAVI, .0028, Vector3(w * .72, 1.5, L * .5 + .03), Vector3.ZERO)
		_y(ic, "TOMA", MAVI, .0085, Vector3(0, 3.225, T.call(5.05)), ust, false)
		return
	if a[6] == "apv":
		var renk := MAVI if k == 2 else Color.WHITE
		var x := w - .1
		for s in [-1, 1]:
			var yan := Vector3(0, s * PI / 2, 0)
			var eg := Vector3(-.23, s * PI / 2, 0)
			_y(ic, "POLİS", renk, .0042, Vector3(s * (x + .014), 1.21, T.call(3.3)), yan)
			_y(ic, "Z-47" if k == 2 else "DOLU", renk, .0036, Vector3(s * (x - .02), 1.62, T.call(4.9)), eg, false)
			_y(ic, "POLİS İMDAT", renk, .0012, Vector3(s * (x - .038), 1.58, T.call(4.1)), eg)
			_y(ic, "155", renk, .0018, Vector3(s * (x - .015), 1.47, T.call(4.1)), eg)
		_y(ic, "POLİS", renk, .0036, Vector3(0, 1.46, L * .5 + .05), Vector3.ZERO)
		_y(ic, "Z-47" if k == 2 else "DOLU", renk, .0028, Vector3(.78 if k == 2 else -.78, 1.58, L * .5 + .012), Vector3.ZERO, false)
		_y(ic, "47-%02d" % (k + 10), renk, .0034, Vector3(.0, H + .0, T.call(4.9)), ust, false)
		return
	var c := Color("ffd21f") if k == 15 else (Color("f2f0e4") if k in Modeller.MAT or Color(a[3]).get_luminance() < .55 else Color("123a86"))
	# yan yazı: yükseklik, boyuna yer, dışa pay, ölçek · tavan numarası: yükseklik, boyuna yer
	var yr: Array = {15: [1.46, .02, -.055, .0042, H + .02, .28], 34: [1.52, .05, -.045, .0046, H - .05, .32], 41: [1.52, .05, .005, .0044, H - .02, .24], 33: [1.44, .075, -.08, .0036, H + .02, .2], 16: [1.7, .1, .03, .0044, H + .02, .37], 12: [1.3, .06, .0, .0036, H + .05, .28], 9: [1.2, .0, -.03, .0036, H + .02, .1], 17: [.98, -.06, .03, .0036, H, .07], 19: [1.36, -.35, .03, .0032, H - .1, -.24], 23: [1.3, .03, .0, .0036, H + .02, .3]}[k]
	for s in [-1, 1]:
		_y(ic, a[7], c, yr[3], Vector3(s * (w + yr[2]), yr[0], yr[1] * L), Vector3(0, s * PI / 2, 0), false)
	var tam: String = Uniforma.TAM.get({15: "special", 34: "joh", 41: "joak", 9: "special"}.get(k, ""), "")
	if tam != "":
		# özel birim: yanda ve tavanda kısa ad, altında tam ad
		for s in [-1, 1]: _y(ic, tam, c, .0019, Vector3(s * (w + yr[2]), yr[0] - .28, yr[1] * L), Vector3(0, s * PI / 2, 0), false)
		_y(ic, a[7], c, .0062, Vector3(0, yr[4] + .05, yr[5] * L - .42), ust, false)
	_y(ic, "47-%02d" % (k + 10), c, .0046 if tam == "" else .0034, Vector3(0, yr[4] + .05, yr[5] * L + (0.0 if tam == "" else .12)), ust, false)
	if KAMO.has(k):
		for l in ic.get_children(): if l is Label3D:
			l.outline_size = 16
			l.outline_modulate = Color("10160f")


# --- Diğer zırhlılar: her araç kendi gövdesini kullanır ----------------------


