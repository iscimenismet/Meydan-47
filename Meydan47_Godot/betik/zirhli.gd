class_name Zirhli
## Gerçek araçların oranlarından çıkarılmış zırhlılar. Govde kalıbıyla kurulur; t burundan arkaya metre ölçüsüdür.
## Tasarımlar benzer ama aynısı değildir: üretici adı ve amblemi kullanılmaz.

const SIYAH := Govde.SIYAH
const KAUCUK := Govde.KAUCUK
const KUM := Color("c9a56c")
const DEMIR := Color("4a4f52")

static func _kesit(t: float, l: Array) -> Array: return [t, l]

## Ön cam: tavan ağının t0-t1 arasındaki eğik yüzünde iki parça. en: alt/üst yarım genişlik.
static func _oncam(v: Govde, t0: float, y0: float, t1: float, y1: float, en0: float, en1: float, tel: int, cer := .055, orta := .05, c := Color.TRANSPARENT) -> void:
	var a := Vector3(0, y0, v.z(t0))
	var u := Vector3(0, y1 - y0, t1 - t0)
	var h := u.length()
	u /= h
	var n := Vector3(0, u.z, -u.y)
	var f := Govde.duz(a, Vector3.RIGHT, u)
	for s in [-1.0, 1.0]: v.pencere([[s * orta, .05], [s * en0, .05], [s * en1, h - .04], [s * orta, h - .04]], f, n, cer, .035, c, tel)

## Ön panjur: gövde burnunda düz dikey yüz.
static func _on(v: Govde, zz: float) -> Callable: return Govde.duz(Vector3(0, 0, v.z(zz)), Vector3.RIGHT, Vector3.UP)

## Arka yüz düzlemi.
static func _ar(v: Govde, t: float) -> Callable: return Govde.duz(Vector3(0, 0, v.z(t)), Vector3.RIGHT, Vector3.UP)

static func _stop(v: Govde, xx: float, y: float, t: float) -> void:
	var f := _ar(v, t)
	for s in [-1.0, 1.0]:
		v.levha(Govde.dik(s * xx - .09, y - .16, s * xx + .09, y + .16), f, Vector3.BACK, .05, SIYAH)
		for i in 3: v.lamba(Vector3(s * xx, y - .1 + i * .1, v.z(t) + .04), Vector3.BACK, .036, [Color("e02a2a"), Color("ff9a2a"), Color("e02a2a")][i], SIYAH, 2, i != 1)

static func _plaka(v: Govde, y: float, t: float, yon: float) -> void:
	var f := Govde.duz(Vector3(0, 0, v.z(t)), Vector3.RIGHT, Vector3.UP)
	v.levha(Govde.dik(-.26, y - .06, .26, y + .06), f, Vector3(0, 0, yon), .02, Color("eef0ee"), 0, .004)
	for i in 6: v.levha(Govde.dik(-.19 + i * .07, y - .03, -.155 + i * .07, y + .03), f, Vector3(0, 0, yon), .024, Color("20242a"), 0, 0.0)

## Alt taraf: V taban, şasi kirişi, egzoz.
static func _sasi(v: Govde, y := .48) -> void:
	v.b.kutu(0, y, 0, 1.24, .26, v.L * .84, SIYAH)
	for s in [-1, 1]: v.b.kutu(s * .42, y - .1, 0, .12, .2, v.L * .88, KAUCUK)
	v.boru(Vector3(-.75, y + .05, v.z(v.L * .55)), Vector3(-.75, y + .05, v.z(v.L * .8)), .07, DEMIR, 8)

## Burun iki yanında köşe pahına oturan far kutusu.
static func _farlar(v: Govde, poly: Array, lam: Array, r: float, kafes: int, tel: Color, cer: Color) -> void:
	for s in [-1.0, 1.0]:
		var f := v.yan(s)
		var p := v._y2(poly)
		var n := v.yan_n(s, v.orta(p))
		v.levha(p, f, n, .035, cer)
		v.levha(v.ice(p, .022), f, n, .038, SIYAH, 0, 0.0)
		for q in lam: v.lamba(f.call(Vector2(q[0], q[1])) + n * .04, n, r)
		var a: Vector2 = p[0]
		var u := p[0]
		for q in p:
			a = Vector2(minf(a.x, q.x), minf(a.y, q.y))
			u = Vector2(maxf(u.x, q.x), maxf(u.y, q.y))
		for i in kafes:
			var y := lerpf(a.y, u.y, (i + .7) / (kafes + .4))
			v.boru(f.call(Vector2(a.x, y)) + n * (.06 + r * .5), f.call(Vector2(u.x, y)) + n * (.06 + r * .5), .007, tel, 4)

## Uzaktan komutalı silah kulesi: dönerli kaide, iki yan zırh plakası, ortada silah, solda görüş kutusu, sağda mühimmat.
## bic: 0 açık plakalı (Vuran), 1 kapalı köşeli kutu (PÖH), 2 geniş siperli (Jandarma)
static func kule(b, k: int, g: Color, bic: int) -> void:
	b.agirlikli = true
	b.yum = .97
	var v := Govde.new(b, 0, g)
	var X := func(xx: float) -> Callable: return Govde.duz(Vector3(xx, 0, 0), Vector3.BACK, Vector3.UP)
	for i in 14:
		var a := Vector2.from_angle(TAU * i / 14)
		var c := Vector2.from_angle(TAU * (i + 1) / 14)
		for h in [[.56, -.04, .56, .05, g], [.56, .05, .5, .08, g], [.5, .08, 0.0, .08, g.darkened(.2)]]:
			v.dort(Vector3(a.x * h[0], h[1], a.y * h[0]), Vector3(c.x * h[0], h[1], c.y * h[0]), Vector3(c.x * h[2], h[3], c.y * h[2]), Vector3(a.x * h[2], h[3], a.y * h[2]), h[4], Vector3(a.x, .3 if h[1] < h[3] else 9.0, a.y))
	b.kutu(0, .08, .06, .46, .16, .6, g.darkened(.1), .92)
	b.kutu(0, .24, .1, .26, .34, .42, SIYAH.lightened(.06))
	var pl: Array = [
		[[-.34, .16], [.3, .16], [.46, .36], [.4, .78], [.02, .86], [-.42, .7], [-.5, .42]],
		[[-.5, .14], [.36, .1], [.5, .34], [.44, .8], [-.1, .9], [-.62, .66], [-.66, .36]],
		[[-.44, .12], [.34, .12], [.42, .3], [.42, .84], [-.3, .9], [-.52, .72]]][bic]
	for s in [-1.0, 1.0]:
		var ic: float = .3 if bic != 2 else .34
		var en: float = [.09, .24, .12][bic]
		v.levha(pl, X.call(s * ic), Vector3(s, 0, 0), en, g, 0, .02)
		v.levha(pl, X.call(s * (ic - .01)), Vector3(-s, 0, 0), .012, g.darkened(.35))
		b.kutu(s * .27, .3, .12, .08, .2, .2, SIYAH)
		# ön kanat: dışa kırık siper
		var kn: Array = [Vector3(s * ic, .2, -.36), Vector3(s * (ic + .3), .22, -.2), Vector3(s * (ic + .3), .74, -.16), Vector3(s * ic, .84, -.3)]
		if bic == 1: kn = [Vector3(s * .1, .2, -.72), Vector3(s * (ic + en), .16, -.56), Vector3(s * (ic + en), .68, -.58), Vector3(s * .1, .74, -.7)]
		if bic == 2: kn = [Vector3(s * ic, .14, -.46), Vector3(s * (ic + .42), .16, -.34), Vector3(s * (ic + .42), .92, -.26), Vector3(s * ic, .92, -.4)]
		v.dort(kn[0], kn[1], kn[2], kn[3], g, Vector3(s * .2, 0, -1))
		v.dort(kn[0] + Vector3(0, 0, .035), kn[1] + Vector3(0, 0, .035), kn[2] + Vector3(0, 0, .035), kn[3] + Vector3(0, 0, .035), g.darkened(.25), Vector3(0, 0, 1))
		for i in 4: v.dort(kn[i], kn[(i + 1) % 4], kn[(i + 1) % 4] + Vector3(0, 0, .035), kn[i] + Vector3(0, 0, .035), g.lightened(.12), kn[i] + kn[(i + 1) % 4] - (kn[0] + kn[2]))
		for i in 3: v.lamba(Vector3(s * (ic + en + .004), .3 + i * .19, .1 - i * .04), Vector3(s, 0, 0), .016, SIYAH, g.darkened(.3), 0)
	# silah: gövde, soğutma kılıfı, namlu, alev gizleyen
	b.kutu(0, .4, -.16, .13, .16, .7, SIYAH.lightened(.05))
	b.kutu(0, .55, .02, .1, .05, .34, DEMIR.darkened(.3))
	v.boru(Vector3(0, .48, -.5), Vector3(0, .48, -.92), .042, DEMIR.darkened(.35), 8)
	v.boru(Vector3(0, .48, -.9), Vector3(0, .48, -1.46), .022, SIYAH, 7)
	v.boru(Vector3(0, .48, -1.44), Vector3(0, .48, -1.6), .036, SIYAH.lightened(.08), 7)
	for i in 4: b.kutu(0, .44, -.56 - i * .09, .095, .08, .025, SIYAH)
	# görüş kutusu: termal ve gündüz kamerası, mesafe ölçer
	b.kutu(-.2, .5, -.3, .2, .24, .34, SIYAH.lightened(.08))
	v.lamba(Vector3(-.24, .66, -.475), Vector3.FORWARD, .05, Color("35566a"), SIYAH, 1)
	v.lamba(Vector3(-.15, .57, -.475), Vector3.FORWARD, .034, Color("6b3a46"), SIYAH, 1)
	# mühimmat sandığı ve şerit oluğu
	b.kutu(.2, .3, .02, .18, .3, .42, g.lightened(.03))
	v.hat([Vector3(.2, .6, .02), Vector3(.13, .62, -.1), Vector3(.06, .52, -.16)], .04, DEMIR, 5)
	if bic == 1:
		b.kutu(0, .74, -.1, .5, .07, .66, g, .9)
		v.lamba(Vector3(.0, .9, -.3), Vector3.FORWARD, .07, Color("fff4d2"), SIYAH)
		b.kutu(0, .8, -.24, .06, .08, .06, SIYAH)
	for s in [-1.0, 1.0]:
		var o: float = [.46, .6, .5][bic]
		for i in 3: v.boru(Vector3(s * o, .2 + i * .1, .24), Vector3(s * (o + .1), .28 + i * .1, .04), .036, g.darkened(.12) if bic != 1 else SIYAH, 7)

## Nişancı kulesi: yatay lamelli zırh kutusu, içinde nişancı ve makineli tüfek.
static func kutu_kule(b, g: Color) -> void:
	b.agirlikli = true
	b.yum = .97
	var v := Govde.new(b, 0, g)
	b.kutu(0, -.03, 0, 1.24, .1, 1.5, g.darkened(.15))
	# üç kat lamel: her katın üstü dışa kırık
	for i in 3:
		var y := .08 + i * .155
		for q in [[Vector2(-.62, -.78), Vector2(-.22, -.78)], [Vector2(.22, -.78), Vector2(.62, -.78)], [Vector2(.62, -.78), Vector2(.62, .74)], [Vector2(.62, .74), Vector2(-.62, .74)], [Vector2(-.62, .74), Vector2(-.62, -.78)]]:
			var a: Vector2 = q[0]
			var c: Vector2 = q[1]
			var n := Vector2((c - a).y, -(c - a).x).normalized()
			var A := func(p: Vector2, e: float, yy: float) -> Vector3: return Vector3(p.x + n.x * e, yy, p.y + n.y * e)
			var nn := Vector3(n.x, 0, n.y)
			v.dort(A.call(a, 0, y), A.call(c, 0, y), A.call(c, .05, y + .1), A.call(a, .05, y + .1), g, nn - Vector3(0, .3, 0))
			v.dort(A.call(a, .05, y + .1), A.call(c, .05, y + .1), A.call(c, 0, y + .125), A.call(a, 0, y + .125), g.lightened(.12), Vector3.UP)
			v.dort(A.call(a, -.03, y), A.call(c, -.03, y), A.call(c, -.03, y + .125), A.call(a, -.03, y + .125), SIYAH, -nn)
	for q in [[-.6, -.76], [.6, -.76], [.6, .72], [-.6, .72], [-.24, -.76], [.24, -.76]]: b.kutu(q[0], 0, q[1], .07, .56, .07, g.darkened(.1))
	# nişancı: yelek, omuz, miğfer, gözlük
	var kum := Color("8a7f5e")
	b.kutu(0, .05, .16, .44, .42, .28, Color("5d6242"), .92)
	for s in [-1.0, 1.0]:
		v.boru(Vector3(s * .24, .42, .14), Vector3(s * .22, .4, -.18), .07, kum, 7)
		v.boru(Vector3(s * .22, .4, -.18), Vector3(s * .05, .46, -.36), .055, kum, 7)
	b.kutu(0, .47, .14, .18, .1, .18, Color("c79a76"))
	b.kutu(0, .56, .12, .25, .2, .3, Color("5d6242"), .84)
	b.kutu(0, .55, -.03, .2, .08, .04, SIYAH)
	b.kutu(0, .4, -.42, .12, .14, .62, SIYAH.lightened(.06))
	b.kutu(.15, .36, -.36, .16, .18, .24, kum.darkened(.2))
	v.boru(Vector3(0, .47, -.7), Vector3(0, .47, -1.12), .035, DEMIR.darkened(.35), 8)
	v.boru(Vector3(0, .47, -1.1), Vector3(0, .47, -1.6), .02, SIYAH, 6)
	b.kutu(0, .1, -.5, .08, .3, .08, SIYAH)

## Mayın korumalı 4×4: küt ve dik panjurlu burun, yükselen kaput, çokgen kapı camı, yanda sıra mazgal, kutu kule.
static func kirpi(b, k: int, L: float, W: float, H: float, g0: Color) -> void:
	var g := Zirh.boya(k, g0)
	var kum := KUM
	b.agirlikli = true
	b.yum = .97
	b.pah = true
	var v := Govde.new(b, L, g)
	var w := W * .5 - .1
	var R := L - .1
	v.yuva([[.84, .72], [1.0, 1.36], [2.1, 1.4], [2.42, .72]], .1, .11)
	v.yuva([[4.98, .72], [5.18, 1.36], [6.24, 1.36], [6.5, .72]], .1, .11)
	var y3 := 1.74
	v.kabuk([
		[0.0, [[.5, .74], [.6, .86], [.64, 1.1], [.66, 1.5], [.62, 1.6], [.5, 1.66]]],
		[.4, [[.62, .7], [1.04, .84], [1.1, 1.1], [1.1, 1.5], [1.0, 1.66], [.82, 1.73]]],
		[.86, [[.7, .7], [w, .86], [w, 1.1], [w, 1.54], [w - .1, 1.74], [.9, 1.8]]],
		[2.24, [[.7, .7], [w, .86], [w, 1.1], [w, y3], [w - .06, 1.94], [w - .16, 2.04]]],
		[2.78, [[.7, .7], [w, .86], [w, 1.1], [w, y3], [w - .16, 2.68], [w - .3, 2.88]]],
		[4.4, [[.7, .7], [w, .86], [w, 1.1], [w, y3], [w - .17, 2.68], [w - .34, 2.9]]],
		[R - .22, [[.7, .7], [w, .9], [w, 1.12], [w, y3], [w - .15, 2.6], [w - .3, 2.78]]],
		[R, [[.66, .82], [w - .12, 1.0], [w - .1, 1.2], [w - .08, y3], [w - .2, 2.46], [w - .38, 2.6]]]])
	v.camurluk_bas()
	# alt gövde: V taban ve şasi
	_sasi(v)
	var on := _on(v, 0)
	var N := Vector3.FORWARD
	# burun: yatay lamelli panjur, çelik tampon, vinç
	v.panjur([[-.5, 1.0], [.5, 1.0], [.48, 1.56], [-.48, 1.56]], on, N, 9, g, .05, .06, .035)
	b.kutu(0, .6, v.z(.06), 1.5, .32, .34, g, .97)
	for s in [-1.0, 1.0]:
		v.levha([[.42, .9], [.86, .9], [.92, 1.12], [.72, 1.3], [.42, 1.12]], v.yan(s), v.yan_n(s, Vector2(.7, 1.0)), .045, SIYAH.lightened(.06))
		# far yuvası: köşe pahında iki yuvarlak lamba ve tel
		var f := v.yan(s)
		var n := v.yan_n(s, Vector2(.22, 1.3))
		v.levha([[.05, 1.16], [.38, 1.16], [.38, 1.42], [.08, 1.42]], f, n, .035, g.darkened(.25))
		v.levha([[.075, 1.185], [.355, 1.185], [.355, 1.395], [.1, 1.395]], f, n, .038, SIYAH, 0, 0.0)
		v.lamba(f.call(Vector2(.15, 1.29)) + n * .04, n, .066)
		v.lamba(f.call(Vector2(.285, 1.29)) + n * .04, n, .066)
		for i in 3: v.hat([f.call(Vector2(.06, 1.21 + i * .08)) + n * .085, f.call(Vector2(.37, 1.21 + i * .08)) + n * .085], .007, kum, 4)
		v.isik([[.46, 1.3], [.58, 1.3], [.58, 1.37], [.46, 1.37]], f, v.yan_n(s, Vector2(.52, 1.3)), .02, Color("ff9a2a"))
		v.halka(Vector3(s * .52, .72, v.z(-.12)), kum, .07)
		# burun ucunda konum çubuğu
		v.boru(Vector3(s * 1.0, 1.0, v.z(.3)), Vector3(s * 1.12, 1.95, v.z(.22)), .012, SIYAH, 4)
	v.vinc(.8, v.z(-.12), .5)
	_plaka(v, .98, -.02, -1)
	# kaput: ortada kapak derzi, menteşe, hava alığı
	var kn := Vector3(0, 1.38, -.24).normalized()
	var kf := Govde.duz(Vector3(0, 1.8, v.z(.86)), Vector3.RIGHT, Vector3(0, .24, 1.38).normalized())
	v.panjur([[-.42, .5], [.42, .5], [.42, 1.0], [-.42, 1.0]], kf, kn, 8, g, .035, .03, .015)
	for s in [-1.0, 1.0]:
		v.levha(Govde.dik(s * .74 - .02, -.35, s * .74 + .02, 1.3), kf, kn, .012, g.darkened(.2))
		for i in 2: v.levha(Govde.dik(s * .74 - .05, .05 + i * .8, s * .74 + .05, .17 + i * .8), kf, kn, .04, g.darkened(.12))
	# ön cam, kalkık tel siperlik, silecek
	_oncam(v, 2.24, 2.04, 2.78, 2.88, w - .24, w - .38, 0, .06)
	for s in [-1.0, 1.0]: v.boru(Vector3(s * .2, 2.1, v.z(2.21)), Vector3(s * .62, 2.42, v.z(2.42)), .012, SIYAH, 4)
	var su := Vector3(0, .22, -.97).normalized()
	var sf := Govde.duz(Vector3(0, 2.9, v.z(2.84)), Vector3.RIGHT, su)
	var sn := su.cross(Vector3.RIGHT)
	for i in 2:
		var nn := sn if i == 0 else -sn
		var kose := PackedVector2Array([Vector2(-.98, .02), Vector2(.98, .02), Vector2(1.06, .74), Vector2(-1.06, .74)])
		v.pencere(kose, sf, nn if nn.y > 0 else nn, .035, .012, kum.darkened(.1), 1, Color("3a3428"))
	for x in [-.9, 0.0, .9]: v.boru(Vector3(x, 2.9, v.z(2.8)), sf.call(Vector2(x * 1.08, .74)), .016, kum.darkened(.15), 5)
	# kapı: çokgen telli cam, derz, menteşe, dikey tutamak
	v.derz([[2.5, 1.98], [2.82, 2.66], [3.52, 2.66], [3.52, .92], [2.62, .92], [2.44, 1.36]])
	v.yan_pencere([[2.66, 2.0], [3.36, 1.92], [3.42, 2.3], [3.28, 2.56], [2.9, 2.58]], .05, .05, Color.TRANSPARENT, 1)
	for y in [1.2, 1.62]: v.mentese(2.52, y)
	v.kol(3.36, 1.5)
	for s in [-1.0, 1.0]:
		v.tutamak(v.yan(s).call(Vector2(3.64, 1.4)), v.yan(s).call(Vector2(3.64, 2.3)), v.yan_n(s, Vector2(3.64, 2.0)))
		v.panjur([[2.0, 1.52], [2.36, 1.56], [2.36, 1.94], [2.0, 1.9]] if s > 0 else [[2.36, 1.56], [2.0, 1.52], [2.0, 1.9], [2.36, 1.94]], v.yan(s), v.yan_n(s, Vector2(2.18, 1.7)), 5, g, .03, .04, .03)
	# yan: dört telli mazgal penceresi, atış delikleri, çıtalar, alt dolap kapakları
	for i in 4:
		var t := 3.92 + i * .66
		v.yan_pencere(Govde.dik(t, 2.18, t + .46, 2.5), .045, .05, Color.TRANSPARENT, 1)
		v.mazgal(t + .23, 1.98)
	for y in [1.78, 1.62]: for s in [-1.0, 1.0]: v.hat([v.yan(s).call(Vector2(3.86, y)) + Vector3(s * .035, 0, 0), v.yan(s).call(Vector2(6.7, y)) + Vector3(s * .035, 0, 0)], .018, g.darkened(.1), 5)
	v.derz(Govde.kirik(3.78, .94, 4.42, 1.5, .05))
	v.derz(Govde.kirik(4.5, .94, 4.94, 1.5, .05))
	for t in [3.9, 4.3, 4.72]: v.kab(Govde.dik(t - .03, 1.46, t + .03, 1.54), .045, g.darkened(.2))
	v.civata(Vector2(3.8, 2.6), Vector2(6.8, 2.52), 14)
	v.civata(Vector2(2.6, 1.02), Vector2(4.8, 1.02), 10)
	for y in [.52, .82]: v.basamak(w - .06, y, 2.66, 3.4, .2 if y < .7 else .14)
	# yangın tüpü ve kazma
	for s in [-1.0, 1.0]: v.boru(Vector3(s * (w + .05), 1.34, v.z(4.72)), Vector3(s * (w + .05), 1.36, v.z(5.1)), .06, Color("c22a22"), 8)
	v.ayna(w - .02, 2.1, 2.36, .38)
	# arka: kapı, basamak, stepne, lambalar
	var ar := _ar(v, R)
	v.levha(Govde.kirik(-.66, .98, .66, 2.42, .1), ar, Vector3.BACK, .05, g)
	for s in [-1.0, 1.0]: v.pencere(Govde.dik(s * .32 - .2, 2.0, s * .32 + .2, 2.28), ar, Vector3.BACK, .045, .08, g, 1)
	v.levha(Govde.dik(-.012, 1.0, .012, 2.4), ar, Vector3.BACK, .056, SIYAH, 0, 0.0)
	v.stepne(Vector3(.3, 1.46, v.z(R) + .24), .55, kum)
	v.boru(Vector3(.3, 1.46, v.z(R)), Vector3(.3, 1.46, v.z(R) + .3), .06, SIYAH)
	_stop(v, w - .24, 1.24, R)
	b.kutu(0, .56, v.z(R) + .08, W * .84, .2, .2, SIYAH)
	b.kutu(-.3, .5, v.z(R) + .3, .7, .05, .3, KAUCUK)
	_plaka(v, .66, R + .19, 1)
	# tavan: kapaklar, ray, sis havanı, projektör, anten
	for i in 2:
		b.kutu(0, H - .16, v.z(4.7 + i * 1.05), .82, .09, .72, g.lightened(.04), .92)
		b.kutu(.3, H - .08, v.z(4.7 + i * 1.05), .06, .05, .3, SIYAH)
	for s in [-1.0, 1.0]:
		v.hat([Vector3(s * .82, 2.84, v.z(4.3)), Vector3(s * .82, 2.98, v.z(4.3)), Vector3(s * .82, 2.9, v.z(6.8)), Vector3(s * .82, 2.76, v.z(6.8))], .02, g.darkened(.15), 5)
		v.sis(Vector3(s * .92, 2.8, v.z(3.05)), s * .7, kum, 3)
		v.lamba(Vector3(s * .7, 3.02, v.z(2.8)), N, .09, Color("fff4d2"), SIYAH)
		b.kutu(s * .7, 2.86, v.z(2.86), .06, .1, .06, SIYAH)
	v.anten(Vector3(.8, 2.72, v.z(6.9)), 1.7)
	v.anten(Vector3(-.8, 2.72, v.z(6.9)), 1.3)
	v.teker([1.56, 5.72], .64, W, kum, 1)

## Hafif keşif zırhlısı: elmas biçimli telli camlar, telli ön cam, geniş kamuflajlı panjur, arkada stepne.
static func vuran(b, k: int, L: float, W: float, H: float, g0: Color) -> void:
	var g := Zirh.boya(k, g0)
	var kum := KUM
	b.agirlikli = true
	b.yum = .97
	b.pah = true
	var v := Govde.new(b, L, g)
	var w := W * .5 - .09
	v.yuva([[.42, .86], [.66, 1.3], [1.6, 1.3], [1.86, .62]], .09, .13)
	v.yuva([[3.62, .62], [3.94, 1.3], [4.86, 1.3], [5.12, .8]], .09, .2)
	v.kabuk([
		[0.0, [[.44, .72], [.56, .82], [.62, 1.12], [.64, 1.5], [.6, 1.6], [.46, 1.68]]],
		[.42, [[.6, .7], [.98, .84], [1.06, 1.12], [1.08, 1.5], [.96, 1.62], [.7, 1.76]]],
		[.78, [[.6, .66], [w - .02, .84], [w, 1.12], [w, 1.56], [w - .12, 1.7], [.72, 1.82]]],
		[1.94, [[.6, .56], [w - .02, .66], [w, 1.1], [w, 1.84], [w - .06, 1.93], [w - .14, 2.0]]],
		[2.42, [[.6, .52], [w - .02, .56], [w, 1.1], [w, 1.94], [w - .15, 2.52], [w - .26, 2.62]]],
		[4.2, [[.6, .52], [w - .02, .56], [w, 1.1], [w, 1.94], [w - .15, 2.52], [w - .26, 2.63]]],
		[5.7, [[.6, .66], [w - .02, .74], [w, 1.1], [w, 1.94], [w - .14, 2.5], [w - .26, 2.6]]],
		[L - .04, [[.6, .8], [w - .1, .92], [w - .06, 1.1], [w - .06, 1.94], [w - .2, 2.46], [w - .32, 2.54]]]])
	v.camurluk_bas()
	_sasi(v)
	var on := _on(v, 0)
	var N := Vector3.FORWARD
	# burun: on bir lamelli panjur, tutamaklar, tampon dili, vinç, kilitler
	v.panjur([[-.55, .98], [.55, .98], [.53, 1.6], [-.53, 1.6]], on, N, 11, g, .045, .06, .035)
	for s in [-1.0, 1.0]:
		v.hat([Vector3(s * .14, 1.63, v.z(-.02)), Vector3(s * .16, 1.58, v.z(-.1)), Vector3(s * .38, 1.58, v.z(-.1)), Vector3(s * .4, 1.63, v.z(-.02))], .014, g.darkened(.1), 5)
		v.levha([[s * .56, .74], [s * 1.0, .82], [s * 1.0, 1.0], [s * .58, .96]], _on(v, .1), N, .1, g)
		b.kutu(s * .72, .98, v.z(-.02), .15, .15, .1, g.darkened(.2))
		v.lamba(Vector3(s * .72, 1.055, v.z(-.08)), N, .055, Color("fff4d2"), SIYAH)
		v.halka(Vector3(s * .42, .8, v.z(-.08)), kum if s < 0 else Color("5f6e4a"), .085)
		# siyah altıgen köşe plakası, delikli yanak
		v.levha([[.44, 1.0], [.62, .9], [.72, 1.1], [.66, 1.32], [.46, 1.36]], v.yan(s), v.yan_n(s, Vector2(.6, 1.15)), .04, SIYAH.lightened(.08))
		for i in 4: for j in 4: v.levha(Govde.dik(.12 + i * .07, .92 + j * .055, .16 + i * .07, .935 + j * .055), v.yan(s), v.yan_n(s, Vector2(.22, 1.0)), .006, SIYAH, 0, 0.0)
		v.isik([[.86, 1.6], [.94, 1.61], [.94, 1.67], [.86, 1.66]], v.yan(s), v.yan_n(s, Vector2(.9, 1.63)), .03, Color("ff9a2a"))
	b.kutu(0, .66, v.z(.02), .92, .34, .3, g)
	v.vinc(.84, v.z(-.16), .46)
	_farlar(v, [[.06, 1.16], [.36, 1.2], [.38, 1.46], [.08, 1.46]], [[.14, 1.38], [.27, 1.37], [.25, 1.26]], .05, 4, kum.darkened(.1), g.darkened(.1))
	_plaka(v, .92, -.045, -1)
	# kaput: ortada yükselti, yan panjurlar
	var ku := Vector3(0, .18, 1.16).normalized()
	var kf := Govde.duz(Vector3(0, 1.82, v.z(.78)), Vector3.RIGHT, ku)
	var kn := Vector3(0, ku.z, -ku.y)
	v.levha([[-.48, -.6], [.48, -.6], [.56, 1.0], [-.56, 1.0]], kf, kn, .035, g)
	for s in [-1.0, 1.0]:
		v.halka(Vector3(s * .62, 1.95, v.z(1.4)), g.darkened(.15), -.045)
		var p := [[1.24, 1.42], [1.72, 1.46], [1.72, 1.76], [1.24, 1.7]]
		if s < 0: p = [p[1], p[0], p[3], p[2]]
		v.panjur(p, v.yan(s), v.yan_n(s, Vector2(1.5, 1.6)), 7, g, .03, .04, .03)
	# telli ön cam: çerçeve kum renginde
	_oncam(v, 1.94, 2.0, 2.42, 2.62, w - .2, w - .32, 1, .045, .03, kum)
	b.kutu(0, 2.6, v.z(2.44), 1.9, .06, .3, g)
	# yan kapılar ve elmas camlar
	v.derz([[2.08, 1.96], [2.46, 2.5], [3.12, 2.5], [3.12, 1.1], [2.0, 1.1], [2.0, 1.8]])
	v.derz([[3.18, 1.1], [3.18, 2.5], [3.96, 2.5], [3.96, 1.4], [3.8, 1.1]])
	v.yan_pencere([[2.16, 2.1], [2.44, 2.42], [3.04, 2.42], [3.04, 2.2], [2.72, 2.12], [2.28, 2.04]], .04, .05, Color.TRANSPARENT, 1)
	v.yan_pencere([[3.3, 2.26], [3.4, 2.42], [3.84, 2.42], [3.88, 2.26], [3.72, 2.12], [3.4, 2.12]], .04, .05, Color.TRANSPARENT, 1)
	for q in [[4.5, 4.9], [5.08, 5.46]]: v.yan_pencere([[q[0], 2.24], [q[0], 2.42], [q[1], 2.42], [q[1], 2.22], [q[1] - .1, 2.14], [q[0] + .12, 2.14]], .04, .05, Color.TRANSPARENT, 1)
	for t in [2.08, 3.24]: for y in [1.3, 1.76]: v.mentese(t, y)
	for t in [2.98, 3.82]: v.kol(t, 1.66)
	for t in [4.7, 5.27]: v.mazgal(t, 1.92)
	for s in [-1.0, 1.0]:
		var f := v.yan(s)
		var n := v.yan_n(s, Vector2(3.0, 1.6))
		v.hat([f.call(Vector2(2.86, 1.5)) + n * .05, f.call(Vector2(2.5, 1.16)) + n * .05], .022, SIYAH, 6)
		v.hat([f.call(Vector2(4.1, 2.36)) + n * .05, f.call(Vector2(4.1, 1.94)) + n * .06, f.call(Vector2(4.34, 1.6)) + n * .06, f.call(Vector2(5.5, 1.6)) + n * .06], .016, g.darkened(.12), 5)
		for i in 12: v.lamba(f.call(Vector2(2.2 + i * .15, 1.2)) + n * .004, n, .01, g.darkened(.35), g.darkened(.2), 0)
	# yan etek: çıkıntılı kutu, delikli basamak
	for s in [-1.0, 1.0]:
		b.kutu(s * (w + .02), .58, v.z(2.74), .16, .44, 1.62, g)
		for i in 9: b.kutu(s * (w + .105), .72, v.z(2.1 + i * .16), .012, .035, .1, SIYAH)
		for i in 9: b.kutu(s * (w + .105), .9, v.z(2.1 + i * .16), .012, .035, .1, SIYAH)
		b.kutu(s * (w + .06), .54, v.z(2.74), .3, .04, 1.62, KAUCUK)
		# arka alt siyah dolap
		b.kutu(s * (w - .06), .84, v.z(5.56), .24, .4, .74, SIYAH.lightened(.07))
		for i in 2: b.kutu(s * (w + .07), .92, v.z(5.4 + i * .3), .02, .22, .05, DEMIR)
	v.civata(Vector2(2.6, 2.5), Vector2(5.6, 2.47), 16)
	v.ayna(w - .02, 1.94, 1.5, .34, SIYAH, .3)
	# arka
	var R := L - .04
	var ar := _ar(v, R)
	v.levha(Govde.kirik(-.6, .96, .6, 2.3, .1), ar, Vector3.BACK, .045, g)
	v.pencere(Govde.dik(-.44, 1.98, -.08, 2.22), ar, Vector3.BACK, .04, .08, g, 1)
	b.kutu(.34, 1.0, v.z(R) + .08, .1, 1.3, .1, g.darkened(.15))
	v.stepne(Vector3(.3, 1.76, v.z(R) + .28), .56, kum)
	_stop(v, w - .22, 1.3, R)
	b.kutu(0, .62, v.z(R) + .06, W * .7, .2, .2, SIYAH)
	_plaka(v, .72, R + .16, 1)
	for i in 3: b.kutu(-.62, .66 + i * .3, v.z(R) + .16, .34, .035, .05, DEMIR)
	# tavan: rulo örtüler, sis havanları, kapak, antenler, telli projektör
	for s in [-1.0, 1.0]:
		for i in 2: v.boru(Vector3(s * .74, 2.76, v.z(3.0 + i * .66)), Vector3(s * .74, 2.76, v.z(3.52 + i * .66)), .1, Color("5f6e4a") if i else kum, 9)
		v.sis(Vector3(s * .6, 2.64, v.z(4.86)), s * 1.1, kum, 3)
		b.kutu(s * .86, 2.6, v.z(5.66), .16, .2, .16, kum.darkened(.12))
		b.k = 2
		b.uv = Vector2(0.0 if s < 0 else 1.0, 1)
		b.kutu(s * .86, 2.63, v.z(5.66), .175, .12, .12, Color("2f6bff"))
		b.uv = Vector2.ZERO
		b.k = 0
	b.kutu(-.3, 2.6, v.z(5.3), .9, .26, .62, g, .88)
	b.kutu(.5, 2.62, v.z(2.62), .34, .2, .2, SIYAH)
	b.k = 2
	b.kutu(.5, 2.65, v.z(2.51), .28, .13, .02, Color("fff4d2"))
	b.k = 0
	for i in 5: b.kutu(.5, 2.64 + i * .036, v.z(2.48), .32, .008, .012, kum)
	for i in 4: v.anten(Vector3(-.7 + i * .2, 2.6, v.z(5.72)), 1.5 - (i % 2) * .5)
	v.teker([1.12, 4.4], .6, W, kum, 1)

## Dik omuzlu kare camlı ağır 4×4 (PÖH): çift panjur, düz jant kapağı, köşeli geniş çamurluk, tavanda ray.
static func ejder(b, k: int, L: float, W: float, H: float, g0: Color) -> void:
	var g := Zirh.boya(k, g0)
	var ko := Color("3a4240")
	b.agirlikli = true
	b.yum = .97
	b.pah = true
	var v := Govde.new(b, L, g)
	var w := W * .5 - .13
	v.yuva([[.5, .9], [.76, 1.34], [1.72, 1.34], [2.0, .8]], .16, .14)
	v.yuva([[3.74, .8], [4.02, 1.34], [4.98, 1.34], [5.24, .84]], .16, .14)
	v.kabuk([
		[0.0, [[.6, .74], [.74, .84], [.78, 1.1], [.8, 1.52], [.78, 1.62], [.66, 1.7]]],
		[.3, [[.6, .72], [1.0, .86], [1.04, 1.1], [1.04, 1.52], [1.0, 1.66], [.76, 1.78]]],
		[1.96, [[.6, .66], [w, .8], [w, 1.1], [w, 1.76], [w - .04, 1.86], [w - .12, 1.92]]],
		[2.34, [[.6, .62], [w, .72], [w, 1.1], [w, 1.84], [w - .09, 2.5], [w - .2, 2.6]]],
		[4.4, [[.6, .62], [w, .72], [w, 1.1], [w, 1.84], [w - .09, 2.52], [w - .2, 2.62]]],
		[L - .3, [[.6, .8], [w, .92], [w, 1.12], [w, 1.84], [w - .09, 2.5], [w - .2, 2.6]]],
		[L - .06, [[.6, .9], [w - .06, 1.02], [w - .05, 1.2], [w - .05, 1.84], [w - .14, 2.42], [w - .28, 2.52]]]])
	v.camurluk_bas()
	_sasi(v)
	var on := _on(v, 0)
	var N := Vector3.FORWARD
	# üst panjur, altta vinçli tampon panjuru, yan far kutuları
	v.panjur([[-.6, 1.24], [.6, 1.24], [.58, 1.62], [-.58, 1.62]], on, N, 5, g, .05, .06, .045)
	var tf := _on(v, -.14)
	b.kutu(0, .72, v.z(.0), 1.5, .5, .3, g)
	v.panjur([[-.66, .76], [.66, .76], [.66, 1.2], [-.66, 1.2]], tf, N, 5, g, .045, .06, .03)
	v.vinc(1.0, v.z(-.24), .34)
	for s in [-1.0, 1.0]:
		# çamurluktan tampona inen köşeli yanak
		v.levha([[.02, .94], [.5, .94], [.74, 1.36], [.6, 1.48], [.04, 1.3]], v.yan(s), v.yan_n(s, Vector2(.15, 1.1)), .11, g)
		var f := v.yan(s)
		var n := v.yan_n(s, Vector2(.15, 1.4))
		v.isik(Govde.dik(.08, 1.12, .16, 1.17), f, n, .115, Color("ff8a2a"))
		v.lamba(f.call(Vector2(.12, 1.02)) + n * .115, n, .036)
		v.halka(Vector3(s * .7, .72, v.z(-.12)), DEMIR, .07)
	_farlar(v, [[.03, 1.4], [.27, 1.4], [.27, 1.58], [.03, 1.58]], [[.09, 1.49], [.21, 1.49]], .045, 2, g.darkened(.3), g.darkened(.2))
	_plaka(v, .68, -.17, -1)
	# kaput: geniş düz kapak, ortada ızgara, tutamaklar
	var ku := Vector3(0, .16, 1.66).normalized()
	var kf := Govde.duz(Vector3(0, 1.78, v.z(.3)), Vector3.RIGHT, ku)
	var kn := Vector3(0, ku.z, -ku.y)
	v.levha([[-.62, .06], [.62, .06], [.78, 1.5], [-.78, 1.5]], kf, kn, .035, g)
	v.panjur([[-.3, .8], [.3, .8], [.3, 1.3], [-.3, 1.3]], Govde.duz(Vector3(0, 1.815, v.z(.3)), Vector3.RIGHT, ku), kn, 7, g, .03, .03, .015)
	for s in [-1.0, 1.0]: v.hat([kf.call(Vector2(s * .52, .2)) + kn * .03, kf.call(Vector2(s * .52, .24)) + kn * .09, kf.call(Vector2(s * .52, .48)) + kn * .09, kf.call(Vector2(s * .52, .52)) + kn * .03], .012, SIYAH, 4)
	_oncam(v, 1.96, 1.92, 2.34, 2.6, w - .16, w - .24, 0, .06, .05)
	for s in [-1.0, 1.0]: v.boru(Vector3(s * .2, 1.98, v.z(1.93)), Vector3(s * .56, 2.24, v.z(2.08)), .012, SIYAH, 4)
	# yan: iki kapı, dört kare telli cam, tutamak, menteşe, basamak
	v.derz([[2.42, 1.0], [2.42, 2.46], [3.1, 2.46], [3.1, 1.0]])
	v.derz([[3.16, 1.0], [3.16, 2.46], [3.8, 2.46], [3.8, 1.0]])
	for t in [2.54, 3.3]: v.yan_pencere(Govde.kirik(t, 1.98, t + .42, 2.4, .06), .05, .055, Color.TRANSPARENT, 6)
	for t in [4.14, 4.82]: v.yan_pencere(Govde.kirik(t, 2.06, t + .32, 2.38, .05), .045, .055, Color.TRANSPARENT, 6)
	for t in [3.02, 3.72]: v.kol(t, 1.62)
	for t in [2.46, 3.2]: for y in [1.2, 1.72]: v.mentese(t, y)
	for t in [4.3, 4.98]: v.mazgal(t, 1.9)
	for s in [-1.0, 1.0]:
		var f := v.yan(s)
		var n := Vector3(s, 0, 0)
		for t in [2.36, 3.13]: v.tutamak(f.call(Vector2(t, 1.5)), f.call(Vector2(t, 2.1)), n)
		for y in [1.84, 1.52]: v.hat([f.call(Vector2(4.0, y)) + n * .03, f.call(Vector2(5.5, y)) + n * .03], .014, SIYAH.lightened(.05), 4)
		v.levha(Govde.dik(2.24, 1.5, 2.36, 1.72), f, n, .06, SIYAH)
		v.boru(Vector3(s * (w + .2), .66, v.z(2.1)), Vector3(s * (w + .2), .66, v.z(3.7)), .05, SIYAH.lightened(.06), 8)
		for t in [2.3, 3.5]: v.boru(Vector3(s * w, .74, v.z(t)), Vector3(s * (w + .2), .66, v.z(t)), .03, SIYAH, 5)
		b.kutu(s * (w + .02), .8, v.z(2.9), .1, .18, .4, SIYAH.lightened(.05))
	v.civata(Vector2(2.5, 2.52), Vector2(5.6, 2.52), 18)
	v.ayna(w - .02, 1.8, 1.62, .36, SIYAH, .3)
	for s in [-1.0, 1.0]: b.kutu(s * (w + .1), 1.86, v.z(2.12), .24, .4, .05, SIYAH.lightened(.05))
	# arka
	var R := L - .06
	var ar := _ar(v, R)
	v.levha(Govde.kirik(-.62, 1.0, .62, 2.36, .08), ar, Vector3.BACK, .045, g)
	v.levha(Govde.dik(-.012, 1.02, .012, 2.34), ar, Vector3.BACK, .052, SIYAH, 0, 0.0)
	for s in [-1.0, 1.0]: v.pencere(Govde.kirik(s * .32 - .19, 1.96, s * .32 + .19, 2.24, .05), ar, Vector3.BACK, .045, .08, g, 6)
	v.stepne(Vector3(-.26, 1.5, v.z(R) + .26), .56, ko)
	_stop(v, w - .16, 1.4, R)
	b.kutu(0, .66, v.z(R) + .06, W * .74, .2, .2, SIYAH)
	_plaka(v, .76, R + .16, 1)
	# tavan: boydan boya ray, ön projektörler, sis havanı, sandık
	for s in [-1.0, 1.0]:
		v.hat([Vector3(s * .92, 2.58, v.z(2.5)), Vector3(s * .92, 2.72, v.z(2.5)), Vector3(s * .92, 2.72, v.z(5.6)), Vector3(s * .92, 2.58, v.z(5.6))], .026, ko, 6)
		for i in 3: v.boru(Vector3(s * .92, 2.58, v.z(3.1 + i * .7)), Vector3(s * .92, 2.72, v.z(3.1 + i * .7)), .02, ko, 5)
		v.sis(Vector3(s * .62, 2.62, v.z(4.96)), s * .9, SIYAH.lightened(.1), 3)
		v.lamba(Vector3(s * .82, 2.8, v.z(2.44)), N, .085, Color("fff4d2"), SIYAH)
	v.boru(Vector3(-.92, 2.72, v.z(2.5)), Vector3(.92, 2.72, v.z(2.5)), .026, ko, 6)
	b.kutu(0, 2.6, v.z(4.5), .9, .1, .8, g, .9)
	b.kutu(.2, 2.6, v.z(5.4), .9, .22, .44, ko, .94)
	v.anten(Vector3(-.76, 2.6, v.z(5.6)), 1.6)
	v.teker([1.24, 4.5], .6, W + .06, Color("4b524f"), 1, true)

## Kama burunlu ağır 4×4 (Jandarma): eğik üçlü farlar, büyük panjur, telli ön cam, yanda ayak delikleri.
static func hizir(b, k: int, L: float, W: float, H: float, g0: Color) -> void:
	var g := Zirh.boya(k, g0)
	var yes := Color("8b9a63")
	b.agirlikli = true
	b.yum = .97
	b.pah = true
	var v := Govde.new(b, L, g)
	var w := W * .5 - .12
	v.yuva([[.66, .82], [.92, 1.36], [1.96, 1.4], [2.26, .72]], .14, .2)
	v.yuva([[4.0, .72], [4.3, 1.36], [5.26, 1.36], [5.54, .8]], .14, .16)
	v.kabuk([
		[0.0, [[.4, .72], [.54, .8], [.56, 1.0], [.56, 1.74], [.54, 1.82], [.44, 1.88]]],
		[.62, [[.6, .62], [1.0, .8], [w - .02, 1.0], [w - .04, 1.62], [w - .1, 1.78], [.7, 1.98]]],
		[1.0, [[.6, .6], [w - .02, .76], [w, 1.0], [w, 1.7], [w - .06, 1.84], [.74, 2.02]]],
		[2.02, [[.6, .56], [w - .02, .66], [w, 1.0], [w, 1.86], [w - .06, 1.98], [w - .12, 2.06]]],
		[2.44, [[.6, .54], [w - .02, .6], [w, 1.0], [w, 1.92], [w - .14, 2.64], [w - .24, 2.74]]],
		[4.4, [[.6, .54], [w - .02, .6], [w, 1.0], [w, 1.92], [w - .14, 2.64], [w - .24, 2.75]]],
		[L - .3, [[.6, .74], [w - .02, .86], [w, 1.06], [w, 1.92], [w - .14, 2.6], [w - .26, 2.7]]],
		[L - .06, [[.6, .86], [w - .08, .98], [w - .06, 1.16], [w - .06, 1.92], [w - .2, 2.5], [w - .34, 2.6]]]])
	v.camurluk_bas()
	_sasi(v)
	var on := _on(v, 0)
	var N := Vector3.FORWARD
	v.panjur([[-.44, 1.04], [.44, 1.04], [.5, 1.76], [-.5, 1.76]], on, N, 10, g, .04, .06, .05)
	# alt kama tampon, vinç, çeki kancaları
	for s in [-1.0, 1.0]:
		v.dort(Vector3(0, .62, v.z(-.12)), Vector3(s * 1.06, .7, v.z(.5)), Vector3(s * 1.12, .98, v.z(.44)), Vector3(0, .98, v.z(-.14)), g, Vector3(s * .3, 0, -1))
		v.dort(Vector3(0, .98, v.z(-.14)), Vector3(s * 1.12, .98, v.z(.44)), Vector3(s * 1.1, 1.0, v.z(.6)), Vector3(0, 1.0, v.z(.02)), g.lightened(.08), Vector3.UP)
		v.dort(Vector3(0, .62, v.z(-.12)), Vector3(s * 1.06, .7, v.z(.5)), Vector3(s * 1.0, .66, v.z(.8)), Vector3(0, .58, v.z(.3)), SIYAH, Vector3.DOWN)
		v.halka(Vector3(s * .42, .84, v.z(.04)), DEMIR, .075)
		v.lamba(v.yan(s).call(Vector2(.34, 1.16)) + v.yan_n(s, Vector2(.34, 1.16)) * .02, v.yan_n(s, Vector2(.34, 1.16)), .032, Color("ff9a2a"))
	v.vinc(.84, v.z(-.18), .5)
	_farlar(v, [[.06, 1.42], [.54, 1.28], [.56, 1.42], [.52, 1.5], [.06, 1.66]], [[.14, 1.53], [.28, 1.48], [.42, 1.43]], .056, 0, yes, g.darkened(.08))
	_plaka(v, .94, -.17, -1)
	# kaput: ortası yüksek, iki yana kırık
	var ku := Vector3(0, .1, 1.4).normalized()
	var kf := Govde.duz(Vector3(0, 1.98, v.z(.62)), Vector3.RIGHT, ku)
	var kn := Vector3(0, ku.z, -ku.y)
	v.levha([[-.42, -.5], [.42, -.5], [.6, 1.2], [-.6, 1.2]], kf, kn, .04, g)
	for s in [-1.0, 1.0]:
		var p := [[1.3, 1.46], [1.86, 1.5], [1.86, 1.76], [1.3, 1.72]]
		if s < 0: p = [p[1], p[0], p[3], p[2]]
		v.panjur(p, v.yan(s), v.yan_n(s, Vector2(1.6, 1.6)), 4, SIYAH.lightened(.08), .03, .05, .05)
	_oncam(v, 2.02, 2.06, 2.44, 2.74, w - .16, w - .28, 3, .05, .03)
	v.pencere(Govde.dik(-w + .24, 0, w - .24, .24), Govde.duz(Vector3(0, 2.76, v.z(2.4)), Vector3.RIGHT, Vector3(0, .35, -1).normalized()), Vector3(0, 1, .35).normalized(), .03, .012, yes.darkened(.2), 3, Color("30352a"))
	# yan: dört eğik telli cam kutusu, kapılar, ayak delikleri
	v.derz([[2.4, 1.1], [2.5, 2.56], [3.2, 2.56], [3.2, 1.1]])
	v.derz([[3.26, 1.1], [3.26, 2.56], [3.94, 2.56], [3.94, 1.1]])
	for t in [2.58, 3.36, 4.1, 4.8]:
		var e := .52 if t < 4.0 else .44
		v.kab(Govde.dik(t - .04, 2.06, t + e + .04, 2.5), .07, g, .03)
		v.yan_pencere(Govde.dik(t, 2.1, t + e, 2.46), .04, .115, Color.TRANSPARENT, 3)
		v.mazgal(t + e * .5, 1.9)
	for t in [3.1, 3.84]: v.kol(t, 1.6)
	for t in [2.46, 3.32]: for y in [1.26, 1.74]: v.mentese(t, y)
	for s in [-1.0, 1.0]:
		var f := v.yan(s)
		var n := Vector3(s, 0, 0)
		b.kutu(s * (w + .02), .6, v.z(3.1), .2, .44, 1.62, g)
		for i in 2: for j in 2:
			b.kutu(s * (w + .115), .65 + j * .2, v.z(2.78 + i * .66), .02, .15, .36, SIYAH)
			b.kutu(s * (w + .13), .64 + j * .2, v.z(2.78 + i * .66), .05, .025, .4, g.lightened(.06))
		for t in [2.36, 3.23, 3.98]: v.tutamak(f.call(Vector2(t, 1.44)), f.call(Vector2(t, 1.96)), n, yes.darkened(.25))
		v.sis(Vector3(s * .82, 2.72, v.z(3.7)), s * 1.2, Color("7a4a3c"), 3)
		v.lamba(Vector3(s * .8, 2.92, v.z(2.46)), N, .09, Color("fff4d2"), DEMIR)
		b.kutu(s * .8, 2.74, v.z(2.54), .07, .12, .07, SIYAH)
	v.civata(Vector2(2.6, 2.6), Vector2(5.6, 2.57), 16)
	v.ayna(w - .02, 1.92, 1.6, .38, SIYAH, .3)
	var R := L - .06
	var ar := _ar(v, R)
	v.levha(Govde.kirik(-.62, .98, .62, 2.42, .1), ar, Vector3.BACK, .045, g)
	v.levha(Govde.dik(-.012, 1.0, .012, 2.4), ar, Vector3.BACK, .052, SIYAH, 0, 0.0)
	for s in [-1.0, 1.0]: v.pencere(Govde.dik(s * .32 - .19, 2.0, s * .32 + .19, 2.28), ar, Vector3.BACK, .045, .08, g, 3)
	v.stepne(Vector3(.3, 1.5, v.z(R) + .26), .58, Color("4b524a"))
	_stop(v, w - .2, 1.34, R)
	b.kutu(0, .62, v.z(R) + .06, W * .76, .2, .2, SIYAH)
	_plaka(v, .72, R + .16, 1)
	for i in 2: b.kutu(0, 2.72, v.z(4.3 + i * .9), .8, .09, .66, g.lightened(.04), .92)
	v.anten(Vector3(.78, 2.66, v.z(5.7)), 1.7)
	v.teker([1.42, 4.76], .63, W + .04, Color("4b524a"), 1)

## Sekiz tekerlekli taşıyıcı: uzun eğik burun, periskoplu sürücü yeri, kum-gri köşeli kamuflaj, kalın yan levhalar.
static func sekiz(b, k: int, L: float, W: float, H: float, g0: Color) -> void:
	var g := Zirh.boya(k, g0)
	var kum := Color("cfc2a0")
	b.agirlikli = true
	b.yum = .97
	b.pah = true
	var v := Govde.new(b, L, g)
	var w := W * .5 - .02
	# alt tekne: tekerlek boşluklu, dar
	var alt := Govde.new(b, L, g)
	alt.kabuk([
		[.5, [[.4, .56], [.52, .6], [.6, .8], [.66, 1.1], [.66, 1.2]]],
		[1.0, [[.4, .5], [.7, .56], [.74, .8], [.76, 1.1], [.76, 1.2]]],
		[L - .5, [[.4, .5], [.7, .56], [.74, .8], [.76, 1.1], [.76, 1.2]]],
		[L - .12, [[.4, .8], [.7, .86], [.74, 1.0], [.76, 1.1], [.76, 1.2]]]])
	# üst tekne
	v.kabuk([
		[0.0, [[.9, 1.12], [1.1, 1.16], [1.16, 1.24], [1.16, 1.4], [1.06, 1.46]]],
		[.3, [[.9, 1.06], [w - .1, 1.12], [w - .06, 1.24], [w - .06, 1.46], [w - .24, 1.56]]],
		[1.95, [[.9, 1.08], [w - .02, 1.14], [w, 1.24], [w, 1.72], [w - .3, 2.02]]],
		[2.6, [[.9, 1.08], [w - .02, 1.14], [w, 1.24], [w, 2.0], [w - .16, 2.16]]],
		[3.1, [[.9, 1.08], [w - .02, 1.14], [w, 1.24], [w, 2.14], [w - .1, 2.22]]],
		[L - .1, [[.9, 1.08], [w - .02, 1.14], [w, 1.24], [w, 2.14], [w - .1, 2.22]]],
		[L, [[.9, 1.12], [w - .06, 1.18], [w - .04, 1.28], [w - .04, 2.1], [w - .14, 2.18]]]])
	var N := Vector3.FORWARD
	# burun altı: geriye kırılan iki levha, kapaklar, kancalar, boru demiri
	for q in [[Vector3(1.1, 1.18, v.z(.02)), Vector3(.92, .84, v.z(.24)), g], [Vector3(.92, .84, v.z(.24)), Vector3(.62, .54, v.z(.7)), g.darkened(.05)]]:
		var p0: Vector3 = q[0]
		var p1: Vector3 = q[1]
		v.dort(v._ay(p0), p0, p1, v._ay(p1), q[2], Vector3(0, -.6, -1))
		for s in [-1.0, 1.0]: v.dort(Vector3(s * p0.x, p0.y, p0.z), Vector3(s * p1.x, p1.y, p1.z), Vector3(s * p1.x, p1.y + .1, p1.z + .7), Vector3(s * p0.x, p0.y, p0.z + .5), g.darkened(.1), Vector3(s, 0, 0))
	var bu := Vector3(0, .34, -.22).normalized()
	var bf := Govde.duz(Vector3(0, .84, v.z(.24)), Vector3.RIGHT, bu)
	var bn := Vector3(0, bu.z, -bu.y)
	for s in [-1.0, 1.0]:
		v.levha(Govde.kirik(s * .36 - .2, .08, s * .36 + .2, .3, .03), bf, bn, .03, g)
		v.hat([Vector3(s * .56, 1.02, v.z(.12)), Vector3(s * .56, 1.02, v.z(-.12)), Vector3(s * .56, 1.36, v.z(-.12)), Vector3(s * .56, 1.36, v.z(.02))], .034, kum, 8)
		v.hat([Vector3(s * .56, 1.24, v.z(-.12)), Vector3(s * 1.12, 1.28, v.z(-.1)), Vector3(s * 1.2, 1.38, v.z(.14))], .034, kum, 8)
		v.halka(Vector3(s * .76, .98, v.z(.06)), kum.darkened(.2), .085)
	v.levha(Govde.kirik(-.16, 1.2, .16, 1.38, .03), _on(v, .0), N, .05, g.darkened(.1))
	b.kutu(0, 1.24, v.z(-.06), .1, .1, .06, SIYAH)
	_farlar(v, [[.03, 1.24], [.28, 1.24], [.28, 1.42], [.05, 1.39]], [[.1, 1.32], [.21, 1.33]], .045, 0, kum, g.darkened(.12))
	# eğik ön güverte: motor kapakları, delikli hava ızgarası, menteşe
	var du := Vector3(0, .46, 1.65).normalized()
	var df := Govde.duz(Vector3(0, 1.56, v.z(.3)), Vector3.RIGHT, du)
	var dn := Vector3(0, du.z, -du.y)
	v.levha([[-.95, .1], [.1, .1], [.1, .78], [-.9, .78]], df, dn, .035, g)
	v.levha([[.16, .1], [.95, .1], [.9, .78], [.16, .78]], df, dn, .035, g)
	v.panjur([[-.7, .9], [.1, .9], [.1, 1.4], [-.7, 1.4]], df, dn, 12, g, .035, .03, .012)
	v.levha([[.2, .86], [.82, .86], [.8, 1.46], [.2, 1.46]], df, dn, .035, g)
	for s in [-1.0, 1.0]:
		for t in [.2, .66, 1.0, 1.36]: v.levha(Govde.dik(s * .86 - .05, t - .03, s * .86 + .05, t + .03), df, dn, .07, g.darkened(.18))
		v.halka(df.call(Vector2(s * .98, .3)) + dn * .02, kum, -.06)
	# sürücü bölmesi: geniş periskop şeridi, yanlarda örgü
	b.kutu(0, 2.02, v.z(2.5), 1.9, .34, .9, g, .94)
	b.kutu(0, 2.08, v.z(2.03), 1.24, .2, .05, SIYAH)
	b.k = 1
	for i in 3: b.kutu(-.4 + i * .4, 2.11, v.z(2.0), .36, .14, .02, Color("31505c"))
	b.k = 0
	b.kutu(0, 2.32, v.z(2.08), 1.4, .04, .26, g.lightened(.05))
	for s in [-1.0, 1.0]: v.pencere(Govde.dik(s * .8 - .13, 2.06, s * .8 + .13, 2.3), _on(v, 2.04), N, .02, .03, kum.darkened(.2), 2, Color("5e5645"))
	# yan levhalar: derzler, cıvatalar, çamurluk üçgenleri
	for i in 5: v.derz([[2.7 + i * 1.0, 1.26], [2.7 + i * 1.0, 2.12]], false, .018)
	for i in 5: for y in [1.4, 1.98]: v.civata(Vector2(2.84 + i, y), Vector2(3.5 + i, y), 3, Color.TRANSPARENT, .008, .02)
	var ak := [1.5, 2.94, 4.5, 5.94]
	for s in [-1.0, 1.0]:
		for t in [.86, 2.22, 3.72, 5.22, 6.62]:
			var q := [Vector3(s * w, 1.16, v.z(t - .2)), Vector3(s * w, 1.16, v.z(t + .2)), Vector3(s * (w - .5), .72, v.z(t + .03)), Vector3(s * (w - .5), .72, v.z(t - .03))]
			v.dort(q[0], q[1], q[2], q[3], g, Vector3(s, -.4, 0))
			v.uc(q[0], q[3], Vector3(s * (w - .5), 1.16, v.z(t - .2)), g.darkened(.2), Vector3(0, 0, -1))
			v.uc(q[1], q[2], Vector3(s * (w - .5), 1.16, v.z(t + .2)), g.darkened(.2), Vector3(0, 0, 1))
		v.panjur([[1.9, 1.3], [2.36, 1.3], [2.36, 1.62], [1.9, 1.62]] if s > 0 else [[2.36, 1.3], [1.9, 1.3], [1.9, 1.62], [2.36, 1.62]], v.yan(s), Vector3(s, 0, 0), 7, g, .03, .04, .02)
		b.kutu(s * (w + .04), .98, v.z(2.2), .1, .04, .4, KAUCUK)
		v.hat([Vector3(s * (w - .3), 2.24, v.z(5.2)), Vector3(s * (w - .3), 2.36, v.z(5.2)), Vector3(s * (w - .3), 2.36, v.z(7.4)), Vector3(s * (w - .3), 2.24, v.z(7.4))], .02, kum.darkened(.2), 5)
		v.sis(Vector3(s * 1.0, 2.22, v.z(4.9)), s * 1.2, kum, 3)
	# ayna
	for s in [-1.0, 1.0]:
		var o := Vector3(s * (w + .12), 1.7, v.z(1.05))
		v.hat([Vector3(s * (w - .14), 1.5, v.z(1.1)), o, o + Vector3(0, .62, 0)], .017, SIYAH, 5)
		for i in 2:
			b.kutu(o.x, o.y + .06 + i * .24, o.z, .2, .2 + i * .14, .08, Color("22262a"), .94)
			b.k = 1
			b.kutu(o.x, o.y + .08 + i * .24, o.z + .045, .16, .16 + i * .14, .01, Color("7f9fb0"))
			b.k = 0
	# arka: rampa, kapı, lambalar; tavan: kapaklar, yük, antenler
	var ar := _ar(v, L)
	v.levha(Govde.kirik(-.9, 1.2, .9, 2.08, .08), ar, Vector3.BACK, .06, g)
	v.levha(Govde.kirik(-.38, 1.3, .38, 2.0, .06), ar, Vector3.BACK, .085, g)
	v.pencere(Govde.dik(-.14, 1.72, .14, 1.88), ar, Vector3.BACK, .03, .11, g)
	for s in [-1.0, 1.0]: b.kutu(s * .7, 1.1, v.z(L) + .1, .1, .24, .14, kum.darkened(.3))
	_stop(v, w - .2, 1.5, L)
	_plaka(v, 1.02, L + .02, 1)
	for i in 2: for s in [-1.0, 1.0]: b.kutu(s * .5, 2.2, v.z(5.5 + i * 1.1), .8, .08, .9, g, .94)
	b.kutu(0, 2.3, v.z(6.9), 1.5, .2, .4, kum.darkened(.25), .9)
	for i in 3: v.boru(Vector3(-.8, 2.36, v.z(5.3 + i * .22)), Vector3(.8, 2.36, v.z(5.3 + i * .22)), .1, Color("6d6a50") if i != 1 else kum.darkened(.15), 8)
	b.kutu(-.8, 2.2, v.z(4.3), .5, .2, .5, g, .9)
	v.anten(Vector3(1.0, 2.2, v.z(7.5)), 1.9)
	v.anten(Vector3(-1.0, 2.2, v.z(7.5)), 1.6)
	v.teker(ak, .6, W + .04, kum, 2, true)
	b.kutu(0, .5, 0, 1.1, .2, L * .8, SIYAH)

## Toplu kule (8×8): köşeli iki kanat, ortada uzun namlu, branda ve nişangâh.
static func top_kule(b, g: Color) -> void:
	b.agirlikli = true
	b.yum = .97
	var v := Govde.new(b, 0, g)
	var kum := Color("cfc2a0")
	for i in 16:
		var a := Vector2.from_angle(TAU * i / 16) * .92
		var c := Vector2.from_angle(TAU * (i + 1) / 16) * .92
		v.dort(Vector3(a.x, -.04, a.y), Vector3(c.x, -.04, c.y), Vector3(c.x, .06, c.y), Vector3(a.x, .06, a.y), KAUCUK, Vector3(a.x, 0, a.y))
	var yan := Govde.duz(Vector3.ZERO, Vector3.BACK, Vector3.UP)
	# iki yan kütle: üstten bakınca öne daralan altıgen
	for s in [-1.0, 1.0]:
		var F := func(u: float, y: float, t: float) -> Vector3: return Vector3(s * u, y, t)
		var ic := .24
		for q in [[[ic, .06, -.7], [.7, .06, -.62], [.92, .06, -.1], [.92, .06, .7], [.66, .06, 1.0], [ic, .06, 1.0]]]:
			var n: int = q.size()
			var alt: Array = q.map(func(p): return F.call(p[0] * .94, .06, p[2] * .96))
			var ort: Array = q.map(func(p): return F.call(p[0], .36, p[2]))
			var ust: Array = q.map(func(p): return F.call(p[0] * (.8 if p[0] > ic else 1.0), .68, p[2] * .88))
			for i in n:
				var j := (i + 1) % n
				var d: Vector3 = (ort[i] + ort[j]) * .5 - F.call(.55, .36, .15)
				v.dort(alt[i], alt[j], ort[j], ort[i], g, d + Vector3(0, -.2, 0))
				v.dort(ort[i], ort[j], ust[j], ust[i], g, d + Vector3(0, .2, 0))
			for i in range(1, n - 1): v.uc(ust[0], ust[i], ust[i + 1], g, Vector3.UP)
		# yan kapak ve cıvata
		v.levha([[.0, .16], [.46, .16], [.52, .34], [.46, .5], [.06, .5]], Govde.duz(Vector3(s * .86, 0, 0), Vector3.BACK, Vector3(-s * .3, .32, 0).normalized()), Vector3(s, .4, 0).normalized(), .05, g)
	# ortada top yatağı, namlu, alev gizleyen
	b.kutu(0, .06, .3, .5, .56, 1.2, g.darkened(.12))
	b.kutu(0, .16, -.7, .34, .36, .5, g, .9)
	v.boru(Vector3(0, .34, -.92), Vector3(0, .34, -1.24), .12, g.darkened(.1), 10, .07)
	v.boru(Vector3(0, .34, -1.2), Vector3(0, .34, -2.5), .046, Color("2c3032"), 9, .038)
	v.boru(Vector3(0, .34, -2.48), Vector3(0, .34, -2.7), .07, SIYAH, 9)
	# branda, optik, tavan nişangâhı, sis havanı
	for i in 3: b.kutu(-.05 + i * .06, .6, -.3 + i * .34, .62 - i * .06, .14, .4, Color("7d7a5c").darkened(i * .06), .8)
	b.kutu(-.52, .3, -.72, .24, .28, .12, SIYAH)
	for y in [.38, .5]: v.lamba(Vector3(-.52, y, -.785), Vector3.FORWARD, .05, Color("35566a"), KAUCUK, 1)
	b.kutu(.5, .66, .3, .36, .2, .4, g, .9)
	b.k = 1
	b.kutu(.5, .7, .09, .26, .11, .02, Color("35566a"))
	b.k = 0
	for s in [-1.0, 1.0]: for i in 3: v.boru(Vector3(s * .82, .56, .3 + i * .14), Vector3(s * 1.0, .72, .22 + i * .14), .045, kum.darkened(.15), 7)
	v.anten(Vector3(-.6, .66, .7), 1.2)

## TOMA: basık burunlu kamyon kabini, siyah tel perde, önde çelik bıçak, arkaya kırılan kasa, mavi ince şerit.
static func toma(b, L: float, W: float, H: float, g: Color) -> void:
	var mavi := Color("1c55c8")
	var gri := Color("c9d0d6")
	b.agirlikli = true
	b.yum = .97
	b.pah = true
	var N := Vector3.FORWARD
	var w := W * .5
	# kabin
	var v := Govde.new(b, L, g)
	v.yuva([[1.0, 1.02], [1.12, 1.34], [1.36, 1.52], [2.0, 1.54]], .0, .1)
	v.kabuk([
		[0.0, [[.9, .98], [1.1, 1.0], [1.12, 1.4], [1.12, 1.8], [1.08, 2.9], [.98, 3.0]]],
		[.24, [[.9, .98], [w - .04, 1.0], [w - .03, 1.4], [w - .03, 1.84], [w - .08, 3.02], [w - .2, 3.14]]],
		[1.96, [[.9, .98], [w - .04, 1.0], [w - .03, 1.4], [w - .03, 1.84], [w - .08, 3.04], [w - .2, 3.16]]]], true, false)
	var kab := v
	# kasa: yanı düz, üstü arkada alçalır, altı arkada yükselir
	var c := Govde.new(b, L, g)
	c.yuva([[1.98, 1.54], [2.24, 1.5], [2.46, 1.3], [2.56, .9]], .0, .1)
	c.kabuk([
		[2.02, [[.9, .82], [w - .02, .84], [w, .96], [w, 2.0], [w - .06, 3.1], [w - .2, 3.2]]],
		[5.5, [[.9, .82], [w - .02, .84], [w, .96], [w, 2.0], [w - .06, 3.1], [w - .2, 3.2]]],
		[L - .08, [[.9, 1.0], [w - .02, 1.02], [w, 1.12], [w, 2.0], [w - .06, 2.56], [w - .2, 2.68]]],
		[L, [[.86, 1.04], [w - .08, 1.06], [w - .06, 1.14], [w - .06, 2.0], [w - .12, 2.5], [w - .26, 2.62]]]])
	b.kutu(0, .56, 0, 1.0, .3, L * .92, SIYAH)
	b.kutu(0, .9, v.z(1.98), W * .92, 2.1, .1, SIYAH)
	# taret kaidesi: kabin arkasında kasaya binen yükselti
	var kk := Govde.new(b, L, g)
	kk.kabuk([[1.5, [[.3, 3.05], [.62, 3.05], [.56, 3.12]]], [1.86, [[.3, 3.05], [.66, 3.05], [.56, 3.36]]], [2.6, [[.3, 3.1], [.66, 3.1], [.56, 3.36]]], [4.2, [[.3, 3.1], [.66, 3.1], [.6, 3.21]]]])
	for q in [Vector2(-.7, .5), Vector2(.0, .5), Vector2(.7, .5)]:
		b.kutu(q.x, 3.12, v.z(q.y), .2, .13, .16, gri.darkened(.1))
		v.lamba(Vector3(q.x, 3.19, v.z(q.y - .085)), N, .05)
	# ön: siyah delikli perde (ön cam), panjur, tampon, farlar
	var on := _on(v, 0)
	var cam := [[-1.04, 1.86], [1.04, 1.86], [1.0, 2.86], [-1.0, 2.86]]
	v.levha(cam, on, N, .02, SIYAH)
	for s in [-1.0, 1.0]:
		v.pencere([[s * .03, 1.9], [s * 1.0, 1.9], [s * .97, 2.8], [s * .03, 2.8]], _on(v, -.12), N, .035, .02, SIYAH.lightened(.05), 2, Color("33404a"))
		v.dort(Vector3(s * 1.0, 1.9, v.z(-.12)), Vector3(s * .97, 2.8, v.z(-.12)), Vector3(s * 1.1, 2.86, v.z(.12)), Vector3(s * 1.14, 1.88, v.z(.12)), SIYAH.lightened(.04), Vector3(s, 0, -.6))
		b.kutu(s * .72, .74, v.z(.0), .68, .42, .4, SIYAH.lightened(.05))
		v.levha(Govde.dik(s * .82 - .19, .84, s * .82 + .19, 1.06), _on(v, -.2), N, .02, KAUCUK)
		v.lamba(Vector3(s * .74, .95, v.z(-.225)), N, .07)
		v.lamba(Vector3(s * .92, .95, v.z(-.225)), N, .06, Color("ff9a2a"))
		for i in 3: v.boru(Vector3(s * .64, .87 + i * .08, v.z(-.26)), Vector3(s * 1.0, .87 + i * .08, v.z(-.26)), .008, DEMIR, 4)
	v.dort(Vector3(-1.0, 2.82, v.z(-.12)), Vector3(1.0, 2.82, v.z(-.12)), Vector3(1.08, 2.92, v.z(.1)), Vector3(-1.08, 2.92, v.z(.1)), SIYAH.lightened(.06), Vector3.UP)
	v.levha([[-.98, 1.2], [.98, 1.2], [.98, 1.78], [-.98, 1.78]], on, N, .03, g)
	v.panjur([[-.8, 1.24], [.8, 1.24], [.86, 1.7], [-.86, 1.7]], Govde.duz(Vector3(0, 0, v.z(-.03)), Vector3.RIGHT, Vector3.UP), N, 10, gri.darkened(.1), .04, .05, .012)
	b.kutu(0, .78, v.z(.06), .8, .34, .3, SIYAH)
	_plaka(v, 1.1, -.02, -1)
	# bıçak: ortası öne kırık, altı eğik
	for s in [-1.0, 1.0]:
		var bic := [[0.0, -1.0, .3], [0.0, -.92, .46], [0.0, -.86, 1.04]]
		for i in 2:
			var a := Vector3(0, bic[i][2], v.z(bic[i][1]))
			var d := Vector3(0, bic[i + 1][2], v.z(bic[i + 1][1]))
			var e := Vector3(s * 1.34, 0, .16)
			v.dort(a, a + e, d + e, d, SIYAH.lightened(.09 if i else .14), Vector3(s * .1, .1, -1))
			v.dort(a + Vector3(0, 0, .05), a + e + Vector3(0, 0, .05), d + e + Vector3(0, 0, .05), d + Vector3(0, 0, .05), SIYAH, Vector3.BACK)
		v.boru(Vector3(0, 1.05, v.z(-.84)), Vector3(s * 1.34, 1.05, v.z(-.68)), .03, KAUCUK, 6)
		v.boru(Vector3(s * 1.34, .32, v.z(-.8)), Vector3(s * 1.34, 1.05, v.z(-.68)), .03, KAUCUK, 6)
		v.boru(Vector3(s * .52, .7, v.z(-.8)), Vector3(s * .46, .74, v.z(.1)), .06, KAUCUK, 7)
		v.boru(Vector3(s * .3, .94, v.z(-.76)), Vector3(s * .3, .82, v.z(.0)), .04, DEMIR, 7)
	# kapı: telli cam, siyah çerçeve, derz, tutamak, basamak, ayna
	kab.yan_pencere([[.42, 1.98], [1.5, 1.98], [1.5, 2.84], [.54, 2.84]], .07, .06, SIYAH.lightened(.06), 2)
	kab.derz([[.36, 1.06], [.36, 2.94], [1.62, 2.94], [1.62, 1.6]], false)
	kab.kol(1.42, 1.72, .2)
	for s in [-1.0, 1.0]:
		v.tutamak(Vector3(s * (w - .03), 1.2, v.z(1.78)), Vector3(s * (w - .06), 2.7, v.z(1.78)), Vector3(s, 0, 0), gri.darkened(.15))
		v.levha([[.1, .62], [.92, .62], [.92, 1.12], [.1, 1.12]], Govde.duz(Vector3(s * (w - .02), 0, -L * .5), Vector3.BACK, Vector3.UP), Vector3(s, 0, 0), .03, g)
		b.kutu(s * (w - .1), .5, v.z(.56), .3, .05, .5, KAUCUK)
		b.kutu(s * (w + .22), 1.96, v.z(.06), .24, .74, .1, Color("22262a"), .95)
		b.k = 1
		b.kutu(s * (w + .22), 2.02, v.z(.12), .19, .6, .01, Color("7f9fb0"))
		b.k = 0
		for y in [2.06, 2.6]: v.boru(Vector3(s * (w - .06), y, v.z(.3)), Vector3(s * (w + .22), y, v.z(.06)), .018, SIYAH, 5)
		# çamurluk pervazı
		var ps := []
		for i in 9:
			var a := PI * i / 8.0
			ps.append(Vector2(1.72 - cos(a) * .82, .74 + sin(a) * .8))
		for i in 8:
			var p0: Vector2 = ps[i]
			var p1: Vector2 = ps[i + 1]
			var o := Vector2(1.72, .74)
			var q0 := p0 + (p0 - o).normalized() * .1
			var q1 := p1 + (p1 - o).normalized() * .1
			var P := func(p: Vector2, e: float) -> Vector3: return Vector3(s * (w + e), p.y, v.z(p.x))
			v.dort(P.call(p0, .05), P.call(p1, .05), P.call(q1, .05), P.call(q0, .05), g.darkened(.04), Vector3(s, 0, 0))
			v.dort(P.call(q0, -.04), P.call(q1, -.04), P.call(q1, .05), P.call(q0, .05), g, Vector3(0, q0.y - o.y, q0.x - o.x))
			v.dort(P.call(p0, -.5), P.call(p1, -.5), P.call(p1, .05), P.call(p0, .05), SIYAH, Vector3(0, o.y - p0.y, o.x - p0.x))
	# kasa yanı: mavi şerit, kapaklar, panjurlar, arka tekerlek panosu
	c.kab(Govde.dik(2.1, 1.66, 6.1, 1.88), .006, mavi, 0.0)
	c.derz(Govde.dik(2.72, 1.62, 3.86, 2.5))
	c.derz(Govde.dik(2.76, .94, 3.4, 1.54))
	c.derz(Govde.dik(4.4, .96, 4.86, 1.5))
	c.derz([[2.3, 2.86], [6.0, 2.86]], false, .014)
	for q in [[2.86, 2.46], [3.72, 2.46], [2.86, 1.5], [3.3, 1.5], [4.5, 1.46], [4.76, 1.46]]: c.kab(Govde.dik(q[0] - .06, q[1] - .02, q[0] + .06, q[1] + .03), .03, SIYAH)
	c.kab([[4.96, .94], [5.24, 1.5], [6.36, 1.5], [6.66, 1.04]], .05, g)
	c.kab(Govde.dik(6.2, 1.36, 7.12, 2.36), .035, g)
	for s in [-1.0, 1.0]:
		var p := [[6.3, 1.46], [7.02, 1.46], [7.02, 2.26], [6.3, 2.26]]
		if s < 0: p = [p[1], p[0], p[3], p[2]]
		c.panjur(p, Govde.duz(Vector3(s * (w + .035), 0, -L * .5), Vector3.BACK, Vector3.UP), Vector3(s, 0, 0), 12, gri, .025, .05, .016)
		b.kutu(s * (w - .03), 2.98, v.z(2.5), .08, .06, .34, gri.darkened(.3))
		b.kutu(s * (w - .03), 2.98, v.z(5.0), .08, .06, .34, gri.darkened(.3))
		b.kutu(s * (w - .12), .62, v.z(6.7), .3, .5, .03, KAUCUK)
		b.kutu(s * (w - .14), .56, v.z(3.6), .34, .3, 1.7, SIYAH.lightened(.06))
		v.levha(Govde.dik(2.22, 2.62, 2.46, 2.86), Govde.duz(Vector3(s * (w - .025), 0, -L * .5), Vector3.BACK, Vector3.UP), Vector3(s, .05, 0).normalized(), .012, Color("d8303a"), 0, 0.0)
	c.civata(Vector2(2.2, 2.94), Vector2(5.4, 2.94), 14, gri.darkened(.2), .004)
	# arka: büyük panjur, telli lambalar, hortum bağlantıları
	var ar := _ar(v, L)
	v.levha(Govde.dik(-.72, 1.34, .72, 2.44), ar, Vector3.BACK, .04, g)
	v.panjur([[-.62, 1.42], [.62, 1.42], [.62, 2.36], [-.62, 2.36]], Govde.duz(Vector3(0, 0, v.z(L) + .04), Vector3.RIGHT, Vector3.UP), Vector3.BACK, 14, gri, .03, .05, .016)
	for s in [-1.0, 1.0]:
		v.levha(Govde.dik(s * .97 - .22, 1.66, s * .97 + .22, 1.88), ar, Vector3.BACK, .008, mavi, 0, 0.0)
		v.pencere(Govde.dik(s * .92 - .2, 1.12, s * .92 + .2, 1.32), ar, Vector3.BACK, .025, .04, g, 4, Color("a33030"))
		v.isik(Govde.dik(s * .92 - .16, 1.16, s * .92 + .16, 1.28), ar, Vector3.BACK, .046, Color("d8282e"), true)
		v.levha(Govde.dik(s * .96 - .1, 2.06, s * .96 + .1, 2.3), ar, Vector3.BACK, .02, gri.darkened(.25))
	b.kutu(0, .66, v.z(L) - .1, W * .8, .24, .3, SIYAH)
	_plaka(v, .96, L + .02, 1)
	# tavan: panjurlu havalandırma, kapaklar, tepe lambası
	var eu := Vector3(0, -.52, 1.82).normalized()
	v.panjur([[-.5, .3], [.5, .3], [.5, 1.0], [-.5, 1.0]], Govde.duz(Vector3(0, 3.2, v.z(5.5)), Vector3.RIGHT, eu), Vector3(0, eu.z, -eu.y), 9, gri.darkened(.1), .05, .06, .05)
	b.kutu(0, 3.2, v.z(4.2), .74, .08, .5, gri.lightened(.2), .94)
	Modeller._tepe(b, 3.18, v.z(1.16), W * .62, Color("2f6bff"), Color("2f6bff"))
	v.anten(Vector3(1.0, 3.18, v.z(2.3)), 1.1)
	v.teker([1.72, 5.8], .6, W + .02, Color("b9c0c6"), 1)

## TOMA kulesi: ortada kamera kutusu, iki yanda çift su topu.
static func su_kule(b) -> void:
	b.agirlikli = true
	b.yum = .97
	var v := Govde.new(b, 0, Color("2b3136"))
	var ko := Color("33393e")
	for i in 14:
		var a := Vector2.from_angle(TAU * i / 14) * .46
		var c := Vector2.from_angle(TAU * (i + 1) / 14) * .46
		v.dort(Vector3(a.x, -.04, a.y), Vector3(c.x, -.04, c.y), Vector3(c.x, .07, c.y), Vector3(a.x, .07, a.y), ko, Vector3(a.x, 0, a.y))
		v.uc(Vector3(0, .07, 0), Vector3(a.x, .07, a.y), Vector3(c.x, .07, c.y), ko, Vector3.UP)
	b.kutu(0, .06, .1, .5, .5, .56, ko, .92)
	for i in 4: b.kutu(0, .14 + i * .1, .1, .52, .03, .5, SIYAH)
	for s in [-1.0, 1.0]:
		b.kutu(s * .3, .1, -.1, .08, .36, .34, Govde.CELIK.darkened(.3))
		v.boru(Vector3(s * .22, .32, .0), Vector3(s * .22, .32, -.34), .1, Govde.CELIK.darkened(.15), 9)
		v.boru(Vector3(s * .22, .32, -.34), Vector3(s * .22, .32, -1.28), .07, Govde.CELIK, 9, .058)
		v.boru(Vector3(s * .22, .32, -1.26), Vector3(s * .22, .32, -1.56), .085, SIYAH.lightened(.06), 9, .1)
		v.boru(Vector3(s * .22, .32, -.62), Vector3(s * .22, .32, -.72), .1, SIYAH.lightened(.1), 9)
		v.hat([Vector3(s * .22, .4, .0), Vector3(s * .26, .56, .16), Vector3(s * .2, .4, .36)], .03, SIYAH, 6)
	b.kutu(0, .26, -.68, .44, .09, .1, Govde.CELIK.darkened(.35))
	b.kutu(0, .54, -.02, .24, .2, .3, SIYAH.lightened(.05))
	v.lamba(Vector3(0, .64, -.18), Vector3.FORWARD, .06, Color("35566a"), KAUCUK, 1)
	v.lamba(Vector3(.3, .62, .02), Vector3.FORWARD, .07)

## Polis panzeri: arazi aracı burunlu, içe eğik yanlı kısa zırhlı. Tavanda kutu kule, telli ışıldaklar, kafesli lamba direği.
static func panzer(b, L: float, W: float, H: float, g: Color, dolu: bool) -> void:
	var mavi := Color("1f4fb8") if not dolu else Color("e9edf2")
	var tel := 4 if not dolu else 5
	b.agirlikli = true
	b.yum = .97
	b.pah = true
	var v := Govde.new(b, L, g)
	var w := W * .5 - .1
	var N := Vector3.FORWARD
	v.yuva([[.42, .64], [.5, .9], [.72, 1.03], [1.32, 1.03], [1.54, .9], [1.66, .56]], .1, .1)
	v.yuva([[3.62, .56], [3.74, .9], [3.96, 1.05], [4.6, 1.05], [4.82, .9], [4.92, .62]], .1, .1)
	v.kabuk([
		[0.0, [[.7, .56], [.92, .6], [.96, .8], [.96, 1.18], [.92, 1.24], [.8, 1.28]]],
		[.12, [[.7, .54], [.98, .58], [1.0, .8], [1.0, 1.2], [.95, 1.28], [.8, 1.33]]],
		[1.5, [[.7, .5], [w, .54], [w, .8], [w, 1.34], [w - .04, 1.4], [w - .14, 1.44]]],
		[2.14, [[.7, .5], [w, .54], [w, .8], [w, 1.4], [w - .2, 2.16], [w - .32, 2.24]]],
		[2.5, [[.7, .5], [w, .54], [w, .8], [w, 1.4], [w - .22, 2.32], [w - .33, 2.42]]],
		[L - .12, [[.7, .56], [w, .6], [w, .8], [w, 1.4], [w - .22, 2.38], [w - .33, 2.46]]],
		[L, [[.68, .6], [w - .05, .64], [w - .05, .84], [w - .05, 1.4], [w - .26, 2.34], [w - .38, 2.42]]]])
	v.camurluk_bas()
	_sasi(v, .42)
	var on := _on(v, 0)
	# burun: yatay panjur, yuvarlak farlar, siyah tampon, vinç
	v.panjur([[-.5, .8], [.5, .8], [.5, 1.16], [-.5, 1.16]], on, N, 8, g.lightened(.1) if dolu else Color("c3ccd4"), .03, .05, .025)
	for s in [-1.0, 1.0]:
		v.levha(Govde.dik(s * .73 - .19, .78, s * .73 + .19, 1.18), on, N, .02, g.darkened(.06))
		v.lamba(Vector3(s * .72, 1.03, v.z(-.03)), N, .1)
		v.lamba(Vector3(s * .86, .85, v.z(-.03)), N, .04, Color("ff9a2a"))
		v.lamba(Vector3(s * .64, .84, v.z(-.03)), N, .035, Color("e8ecef"))
	b.kutu(0, .54, v.z(-.12), W * .92, .15, .16, SIYAH.lightened(.05))
	v.vinc(.72, v.z(-.2), .36)
	_plaka(v, .5, -.2, -1)
	# kaput: kabartma, menteşe
	var ku := Vector3(0, .11, 1.38).normalized()
	var kf := Govde.duz(Vector3(0, 1.33, v.z(.12)), Vector3.RIGHT, ku)
	var kn := Vector3(0, ku.z, -ku.y)
	v.levha([[-.5, .08], [.5, .08], [.62, 1.24], [-.62, 1.24]], kf, kn, .035, g)
	v.panjur([[-.24, .86], [.24, .86], [.24, 1.12], [-.24, 1.12]], Govde.duz(Vector3(0, 1.362, v.z(.12)), Vector3.RIGHT, ku), kn, 5, g, .025, .03, .012)
	_oncam(v, 1.5, 1.44, 2.14, 2.24, w - .2, w - .4, tel, .05, .03)
	for s in [-1.0, 1.0]: v.boru(Vector3(s * .16, 1.5, v.z(1.5)), Vector3(s * .5, 1.78, v.z(1.72)), .011, SIYAH, 4)
	# mavi kuşak ve kapı
	for q in [[.2, 1.5], [1.56, 2.9]]: v.kab(Govde.dik(q[0], 1.12, q[1], 1.3), .005, mavi, 0.0)
	v.kab([[3.7, 1.12], [4.9, 1.12], [4.9, 1.3], [3.76, 1.3]], .005, mavi, 0.0)
	v.derz([[1.62, 1.42], [2.2, 2.12], [2.86, 2.12], [2.86, .86], [2.7, .66], [1.7, .66], [1.62, .8]])
	v.yan_pencere([[1.86, 1.54], [2.74, 1.54], [2.74, 1.98], [2.24, 1.98]], .055, .05, Color.TRANSPARENT, tel)
	for y in [.86, 1.36]: v.mentese(1.66, y)
	v.kol(2.66, 1.22, .17)
	for i in 3:
		var t := 3.08 + i * .66
		v.yan_pencere(Govde.kirik(t, 1.94, t + .36, 2.16, .04), .035, .04, Color.TRANSPARENT, tel)
		for q in [[t - .04, 2.05], [t + .4, 2.05]]: v.kab(Govde.dik(q[0] - .03, q[1] - .05, q[0] + .03, q[1] + .05), .035, g.darkened(.08))
		v.kab(Govde.kirik(t + .11, 1.72, t + .25, 1.88, .03), .03, SIYAH.lightened(.1))
	v.derz([[1.7, .74], [4.9, .74]], false, .012)
	v.ayna(w - .06, 1.5, 1.4, .3, Color("e4e8ec") if not dolu else g, .16)
	# arka: çift kanat kapı, telli küçük camlar, telli stoplar
	var ar := _ar(v, L)
	v.levha([[-.56, .8], [-.44, .66], [.44, .66], [.56, .8], [.56, 2.16], [.48, 2.24], [-.48, 2.24], [-.56, 2.16]], ar, Vector3.BACK, .035, g)
	v.levha(Govde.dik(-.01, .68, .01, 2.22), ar, Vector3.BACK, .042, SIYAH, 0, 0.0)
	for s in [-1.0, 1.0]:
		v.pencere(Govde.kirik(s * .28 - .15, 1.9, s * .28 + .15, 2.08, .03), ar, Vector3.BACK, .03, .07, g, tel)
		v.levha(Govde.kirik(s * .28 - .05, 1.62, s * .28 + .05, 1.78, .02), ar, Vector3.BACK, .055, SIYAH.lightened(.1))
		v.levha(Govde.dik(s * .8 - .17, 1.12, s * .8 + .17, 1.3), ar, Vector3.BACK, .008, mavi, 0, 0.0)
		for y in [.86, 1.96]: b.kutu(s * .58, y, v.z(L) + .04, .16, .09, .07, g.darkened(.1))
		v.isik(Govde.dik(s * .84 - .12, .84, s * .84 + .12, 1.02), ar, Vector3.BACK, .03, Color("e23030"), true)
		v.levha(Govde.dik(s * .84 - .15, .81, s * .84 + .15, 1.05), ar, Vector3.BACK, .022, g.darkened(.12))
		for i in 4: v.boru(Vector3(s * .84 - .15, .85 + i * .055, v.z(L) + .06), Vector3(s * .84 + .15, .85 + i * .055, v.z(L) + .06), .008, Color("e8ecef") if not dolu else g, 4)
		v.isik(Govde.dik(s * .66 - .1, 2.28, s * .66 + .1, 2.35), ar, Vector3.BACK, .03, Color("ff4a3a"), true)
	v.levha(Govde.dik(-.2, 1.26, .0, 1.31), ar, Vector3.BACK, .06, SIYAH)
	b.kutu(0, .5, v.z(L) + .06, W * .8, .13, .16, SIYAH.lightened(.05))
	v.boru(Vector3(.5, .48, v.z(L - .5)), Vector3(.62, .4, v.z(L) + .14), .045, DEMIR, 8)
	_plaka(v, .56, L + .13, 1)
	# tavan: yatık stepne, telli kutu projektör, telli tepe lambası, kafesli direk, megafon
	v.stepne(Vector3(-.28, 2.56, v.z(4.0)), .44, Color("aeb6bd"), true)
	b.kutu(.52, 2.44, v.z(3.7), .4, .14, .5, g.darkened(.05))
	for i in 2:
		b.kutu(.4 + i * .27, 2.58, v.z(3.72), .24, .24, .16, Color("dfe4e8") if not dolu else g)
		b.k = 2
		b.kutu(.4 + i * .27, 2.61, v.z(3.63), .19, .18, .02, Color("fff4d2"))
		b.k = 0
		for j in 4: v.boru(Vector3(.3 + i * .27, 2.62 + j * .05, v.z(3.6)), Vector3(.5 + i * .27, 2.62 + j * .05, v.z(3.6)), .006, Color("e8ecef"), 4)
	for s in [-1.0, 1.0]:
		var o := Vector3(s * .62, 2.4, v.z(2.5))
		b.k = 2
		b.uv = Vector2(0.0 if s < 0 else 1.0, 1)
		b.kutu(o.x, o.y + .05, o.z, .15, .16, .15, Color("2f6bff"), .8)
		b.uv = Vector2.ZERO
		b.k = 0
		_kafes(v, o, .13, .26, Color("dfe4e8") if not dolu else g.lightened(.1))
	var dir := Vector3(w - .3, 2.44, v.z(L - .24))
	v.boru(dir, dir + Vector3(0, .5, 0), .055, Color("dfe4e8") if not dolu else g, 8)
	v.boru(dir + Vector3(0, .5, 0), dir + Vector3(0, .9, 0), .036, Color("c9d0d6"), 8)
	b.k = 2
	b.kutu(dir.x, dir.y + .98, dir.z, .2, .2, .2, Color("fff4d2"), .9)
	b.k = 0
	_kafes(v, dir + Vector3(0, .92, 0), .17, .36, Color("dfe4e8") if not dolu else g.lightened(.1))
	for s in [-1.0, 1.0]: v.halka(Vector3(s * .5, 2.52, v.z(L - .5)), g.darkened(.1), -.05)
	v.anten(Vector3(-w + .34, 2.44, v.z(L - .2)), 1.2)
	v.teker([1.02, 4.28], .47, W + .02, Color("dfe3e6") if not dolu else Color("3a3f45"), 1)

## Silindir tel kafes: ışıldak koruması.
static func _kafes(v: Govde, o: Vector3, r: float, h: float, c: Color) -> void:
	for i in 8:
		var a := Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8)) * r
		var d := Vector3(cos(TAU * (i + 1) / 8), 0, sin(TAU * (i + 1) / 8)) * r
		v.boru(o + a, o + a + Vector3(0, h, 0), .008, c, 4)
		for y in [0.0, .33, .66, 1.0]: v.boru(o + a + Vector3(0, h * y, 0), o + d + Vector3(0, h * y, 0), .007, c, 4)
		if i % 2 == 0: v.boru(o + a + Vector3(0, h, 0), o - a + Vector3(0, h, 0), .007, c, 4)

## Panzer kulesi: eğik yanlı küçük kutu, telli mazgal, önde top atan namlu.
static func panzer_kule(b, g: Color, dolu: bool) -> void:
	b.agirlikli = true
	b.yum = .97
	b.pah = true
	b.kutu(0, -.04, .06, 1.04, .08, 1.1, g.darkened(.08))
	var v := Govde.new(b, 1.1, g)
	v.kabuk([[0.0, [[.4, 0], [.5, .02], [.4, .4], [.34, .44]]], [.24, [[.4, 0], [.5, .02], [.36, .54], [.3, .58]]], [1.02, [[.4, 0], [.5, .02], [.36, .54], [.3, .58]]], [1.1, [[.38, 0], [.46, .02], [.34, .5], [.28, .54]]]])
	v.yan_pencere(Govde.kirik(.42, .22, .74, .42, .03), .03, .03, Color.TRANSPARENT, 5 if dolu else 4)
	for s in [-1.0, 1.0]:
		var p := [Vector3(s * .1, .06, -.66), Vector3(s * .5, .06, -.52), Vector3(s * .44, .6, -.42), Vector3(s * .1, .6, -.54)]
		v.dort(p[0], p[1], p[2], p[3], g, Vector3(s * .2, .1, -1))
		v.dort(p[0] + Vector3(0, 0, .03), p[1] + Vector3(0, 0, .03), p[2] + Vector3(0, 0, .03), p[3] + Vector3(0, 0, .03), g.darkened(.3), Vector3.BACK)
	b.kutu(0, .24, -.5, .15, .18, .4, SIYAH)
	v.boru(Vector3(0, .34, -.6), Vector3(0, .34, -.98), .04, SIYAH.lightened(.08), 8)
	b.kutu(0, .56, .1, .5, .06, .5, g, .9)
	v.lamba(Vector3(.26, .68, -.3), Vector3.FORWARD, .07)
	b.kutu(.26, .56, -.24, .06, .1, .06, SIYAH)

## PÖH 4×4: köşeli kaputlu, çift kabin, arkası açık kasalı koyu gri zırhlı arazi aracı.
static func arazi(b, L: float, W: float, H: float, g: Color) -> void:
	b.agirlikli = true
	b.yum = .97
	b.pah = true
	b.mat = true
	var v := Govde.new(b, L, g)
	var ko := g.darkened(.35)
	var w := W * .5 - .1
	var N := Vector3.FORWARD
	v.yuva([[.42, .8], [.62, 1.14], [1.5, 1.14], [1.78, .66]], .1, .12)
	v.yuva([[3.62, .7], [3.86, 1.14], [4.74, 1.14], [4.96, .74]], .1, .12)
	v.kabuk([
		[0.0, [[.6, .66], [.86, .7], [.9, .86], [.9, 1.16], [.86, 1.22], [.72, 1.28]]],
		[.3, [[.6, .62], [w - .02, .7], [w, .86], [w, 1.2], [w - .08, 1.3], [.66, 1.36]]],
		[1.66, [[.6, .56], [w - .02, .6], [w, .84], [w, 1.44], [w - .06, 1.5], [w - .14, 1.55]]],
		[2.12, [[.6, .56], [w - .02, .6], [w, .84], [w, 1.5], [w - .14, 2.02], [w - .24, 2.12]]],
		[3.5, [[.6, .56], [w - .02, .6], [w, .84], [w, 1.5], [w - .14, 2.02], [w - .24, 2.14]]],
		[3.6, [[.6, .56], [w - .02, .6], [w, .84], [w, 1.48], [w - .16, 1.96], [w - .28, 2.06]]]], true, false)
	var c := Govde.new(b, L, g)
	c.yuva([[3.62, .7], [3.86, 1.14], [4.74, 1.14], [4.96, .74]], 0, .12)
	c.kabuk([[3.62, [[.6, .6], [w - .02, .64], [w, .8], [w, 1.3], [w - .04, 1.36]]], [L - .06, [[.6, .7], [w - .02, .74], [w, .84], [w, 1.3], [w - .04, 1.36]]]], false, true)
	v.camurluk_bas()
	_sasi(v)
	var on := _on(v, 0)
	# yüz: alçak panjur, LED far kutuları, siyah vinçli tampon
	v.panjur([[-.42, .92], [.42, .92], [.46, 1.16], [-.46, 1.16]], on, N, 4, SIYAH.lightened(.08), .03, .05, .03)
	b.kutu(0, .56, v.z(-.08), 1.2, .32, .3, SIYAH.lightened(.05), .95)
	v.vinc(.98, v.z(-.2), .5)
	for s in [-1.0, 1.0]:
		v.levha([[s * .5, .96], [s * .86, .94], [s * .86, 1.14], [s * .5, 1.16]], on, N, .04, ko)
		for i in 2: for j in 2: v.isik(Govde.dik(s * (.58 + i * .15) - .055, .985 + j * .08, s * (.58 + i * .15) + .055, 1.045 + j * .08), on, N, .046, Color("eef6ff"))
		v.levha([[s * .62, .6], [s * .98, .66], [s * .98, .9], [s * .62, .88]], _on(v, -.02), N, .1, g)
		v.lamba(Vector3(s * .72, .74, v.z(-.12)), N, .055)
		v.isik(Govde.dik(s * .87 - .05, .76, s * .87 + .05, .81), _on(v, -.02), N, .105, Color("ff9a2a"))
		v.halka(Vector3(s * .34, .64, v.z(-.24)), Color("d8a52a") if s > 0 else DEMIR, .06)
	_plaka(v, .62, -.23, -1)
	# kaput: iki yanı kırık yükselti, tutamak
	var ku := Vector3(0, .19, 1.36).normalized()
	var kf := Govde.duz(Vector3(0, 1.36, v.z(.3)), Vector3.RIGHT, ku)
	var kn := Vector3(0, ku.z, -ku.y)
	v.levha([[-.4, -.28], [.4, -.28], [.66, .5], [.62, 1.3], [-.62, 1.3], [-.66, .5]], kf, kn, .05, g)
	for s in [-1.0, 1.0]: v.hat([kf.call(Vector2(s * .3, .12)) + kn * .05, kf.call(Vector2(s * .3, .16)) + kn * .11, kf.call(Vector2(s * .3, .4)) + kn * .11, kf.call(Vector2(s * .3, .44)) + kn * .05], .012, SIYAH, 5)
	_oncam(v, 1.66, 1.55, 2.12, 2.12, w - .2, w - .32, 0, .05, .0)
	for s in [-1.0, 1.0]: v.boru(Vector3(s * .12, 1.6, v.z(1.64)), Vector3(s * .5, 1.8, v.z(1.82)), .011, SIYAH, 4)
	# yanlar: iki zırhlı kapı, küçük camlar, menteşe ve cıvata sıraları
	v.derz([[1.9, 1.56], [2.18, 2.0], [2.76, 2.0], [2.76, .76], [1.98, .76], [1.88, 1.0]])
	v.derz([[2.82, .76], [2.82, 2.0], [3.46, 2.0], [3.46, .76]])
	v.yan_pencere([[2.06, 1.6], [2.66, 1.6], [2.66, 1.92], [2.3, 1.92]], .05, .045)
	v.yan_pencere(Govde.kirik(2.92, 1.6, 3.36, 1.92, .05), .05, .045)
	for t in [1.96, 2.86]: for y in [.98, 1.38]: v.mentese(t, y)
	for t in [2.64, 3.36]: v.kol(t, 1.36)
	for t in [2.2, 2.98]: v.kab(Govde.dik(t, 1.0, t + .14, 1.16), .03, ko)
	v.civata(Vector2(2.0, .82), Vector2(3.4, .82), 10)
	v.civata(Vector2(2.24, 2.04), Vector2(3.5, 2.04), 9)
	for s in [-1.0, 1.0]:
		b.kutu(s * (w + .1), .56, v.z(2.7), .24, .07, 1.7, SIYAH.lightened(.05))
		v.hat([Vector3(s * (w - .04), 1.36, v.z(3.7)), Vector3(s * (w - .04), 1.72, v.z(3.74)), Vector3(s * (w - .04), 1.72, v.z(L - .12)), Vector3(s * (w - .04), 1.36, v.z(L - .08))], .03, SIYAH.lightened(.05), 6)
		for i in 2: v.boru(Vector3(s * (w - .04), 1.36, v.z(4.05 + i * .4)), Vector3(s * (w - .04), 1.72, v.z(4.05 + i * .4)), .022, SIYAH, 5)
		b.kutu(s * (w - .2), 1.36, v.z(4.42), .3, .34, 1.36, ko)
	v.ayna(w - .04, 1.48, 1.44, .3, SIYAH.lightened(.04), .2)
	# kasa: sandıklar, stepne, bidon
	b.kutu(0, 1.36, v.z(4.0), 1.1, .42, .6, Color("3a4438"), .96)
	b.kutu(0, 1.36, v.z(4.7), .8, .3, .6, Color("2a3036"), .96)
	var ar := _ar(v, L - .06)
	v.stepne(Vector3(0, 1.2, v.z(L) + .12), .44, Color("4a5056"))
	_stop(v, w - .14, 1.0, L - .06)
	b.kutu(0, .56, v.z(L) + .02, W * .8, .16, .18, SIYAH)
	_plaka(v, .64, L + .11, 1)
	# tavan: silah halkası, projektör çubuğu, sis havanı
	b.kutu(0, 2.13, v.z(2.3), 1.3, .1, .16, SIYAH)
	b.k = 2
	for i in 6: b.kutu(-.5 + i * .2, 2.15, v.z(2.21), .15, .06, .02, Color("f4f8ff"))
	b.k = 0
	for i in 14:
		var a := TAU * i / 14
		var d := TAU * (i + 1) / 14
		v.boru(Vector3(cos(a) * .42, 2.18, v.z(2.92) + sin(a) * .42), Vector3(cos(d) * .42, 2.18, v.z(2.92) + sin(d) * .42), .04, SIYAH.lightened(.05), 5)
	b.kutu(0, 2.12, v.z(2.92), .74, .06, .74, ko)
	for s in [-1.0, 1.0]: v.sis(Vector3(s * .66, 2.12, v.z(3.2)), s * .8, SIYAH.lightened(.1), 2)
	b.k = 2
	for s in [-1, 1]:
		b.uv = Vector2(0.0 if s < 0 else 1.0, 1)
		b.kutu(s * .5, 2.23, v.z(2.32), .24, .08, .12, Color("2f6bff") if s > 0 else Color("ff3247"))
	b.uv = Vector2.ZERO
	b.k = 0
	v.anten(Vector3(-.7, 2.1, v.z(3.4)), 1.3)
	v.teker([1.08, 4.3], .5, W, Color("33383d"), 1)

## Tek parça V gövdeli hafif 4×4 (destek): kısa eğik burun, büyük yatık ön cam, elmas kesitli yanlar, köşesi kırık küçük camlar.
static func kobra(b, L: float, W: float, H: float, g: Color, aks := [1.32, 4.46]) -> void:
	b.agirlikli = true
	b.yum = .97
	b.pah = true
	var v := Govde.new(b, L, g)
	var ko := g.darkened(.3)
	var w := W * .5 - .06
	var N := Vector3.FORWARD
	v.yuva([[.62, 1.0], [.86, 1.32], [1.78, 1.32], [2.02, .8]], .06, .1)
	for i in range(1, aks.size()):
		var t: float = aks[i]
		v.yuva([[t - .7, .8], [t - .5, 1.32], [t + .48, 1.32], [t + .72, .9]], .06, .1)
	v.kabuk([
		[0.0, [[.4, .8], [.62, .86], [.72, 1.0], [.74, 1.16], [.66, 1.26], [.54, 1.3]]],
		[.5, [[.42, .64], [.86, .76], [w - .1, 1.1], [w - .1, 1.32], [w - .22, 1.46], [.7, 1.54]]],
		[1.36, [[.42, .54], [.92, .7], [w, 1.14], [w, 1.46], [w - .1, 1.62], [w - .24, 1.7]]],
		[2.3, [[.42, .5], [.94, .68], [w, 1.14], [w, 1.52], [w - .24, 2.3], [w - .36, 2.4]]],
		[4.3, [[.42, .5], [.94, .68], [w, 1.14], [w, 1.52], [w - .24, 2.3], [w - .36, 2.42]]],
		[L - .4, [[.42, .62], [.94, .8], [w, 1.16], [w, 1.52], [w - .22, 2.24], [w - .36, 2.34]]],
		[L - .05, [[.42, .84], [.84, .96], [w - .14, 1.2], [w - .14, 1.52], [w - .32, 2.1], [w - .46, 2.18]]]])
	v.camurluk_bas()
	b.kutu(0, .5, 0, .8, .2, L * .7, SIYAH)
	var on := _on(v, 0)
	v.panjur([[-.4, .92], [.4, .92], [.38, 1.18], [-.38, 1.18]], on, N, 4, g, .035, .05, .03)
	v.vinc(.72, v.z(.0), .4)
	_farlar(v, [[.1, 1.06], [.4, 1.12], [.4, 1.3], [.12, 1.24]], [[.19, 1.15], [.31, 1.2]], .058, 3, ko, g.darkened(.12))
	for s in [-1.0, 1.0]:
		v.halka(Vector3(s * .46, .84, v.z(-.02)), DEMIR, .075)
		v.isik([[.46, 1.2], [.56, 1.22], [.56, 1.28], [.46, 1.26]], v.yan(s), v.yan_n(s, Vector2(.5, 1.24)), .02, Color("ff9a2a"))
	_plaka(v, .86, -.03, -1)
	var ku := Vector3(0, .16, .86).normalized()
	var kf := Govde.duz(Vector3(0, 1.54, v.z(.5)), Vector3.RIGHT, ku)
	var kn := Vector3(0, ku.z, -ku.y)
	v.levha([[-.56, .06], [.56, .06], [.7, .74], [-.7, .74]], kf, kn, .035, g)
	v.panjur([[-.36, .2], [.36, .2], [.36, .58], [-.36, .58]], Govde.duz(Vector3(0, 1.58, v.z(.5)), Vector3.RIGHT, ku), kn, 6, g, .03, .03, .015)
	_oncam(v, 1.36, 1.7, 2.3, 2.4, w - .3, w - .44, 0, .06, .03)
	for s in [-1.0, 1.0]: v.boru(Vector3(s * .14, 1.76, v.z(1.4)), Vector3(s * .56, 1.96, v.z(1.68)), .012, SIYAH, 4)
	v.derz([[1.86, 1.56], [2.36, 2.26], [3.06, 2.26], [3.06, 1.2], [2.2, 1.2], [1.86, 1.4]])
	v.yan_pencere([[2.14, 1.68], [2.92, 1.68], [2.92, 2.1], [2.86, 2.16], [2.52, 2.16]], .06, .05)
	for t in ([3.24, 3.98, 4.66] if aks.size() < 3 else [3.24, 3.9, 4.56, 5.22]):
		v.yan_pencere(Govde.kirik(t, 1.7, t + .48, 2.12, .1), .055, .05)
		v.mazgal(t + .24, 1.56)
	for y in [1.3, 1.5]: v.mentese(2.0, y)
	v.kol(2.9, 1.42)
	for s in [-1.0, 1.0]:
		v.tutamak(v.yan(s).call(Vector2(3.14, 1.4)), v.yan(s).call(Vector2(3.14, 2.0)), v.yan_n(s, Vector2(3.14, 1.8)))
		b.kutu(s * (w - .1), .66, v.z(2.9), .34, .06, .8, KAUCUK)
		if aks.size() < 3: b.kutu(s * (w - .06), .84, v.z(3.2), .2, .34, .44, ko, .94)
		b.kutu(s * (w - .1), .84, v.z(2.6), .16, .3, .34, SIYAH.lightened(.07), .94)
		v.hat([Vector3(s * .7, 2.38, v.z(3.4)), Vector3(s * .7, 2.5, v.z(3.4)), Vector3(s * .7, 2.48, v.z(L - .6)), Vector3(s * .7, 2.32, v.z(L - .6))], .02, ko, 5)
		v.sis(Vector3(s * .7, 2.4, v.z(2.6)), s * .9, ko, 3)
	v.civata(Vector2(2.5, 2.24), Vector2(L - .7, 2.2), 14)
	v.ayna(w - .14, 1.6, 1.2, .32, SIYAH, .1)
	var R := L - .05
	var ar := _ar(v, R)
	v.levha(Govde.kirik(-.5, .98, .5, 2.06, .1), ar, Vector3.BACK, .045, g)
	v.pencere(Govde.kirik(-.42, 1.68, -.1, 1.9, .04), ar, Vector3.BACK, .045, .08, g)
	v.stepne(Vector3(.22, 1.36, v.z(R) + .26), .5, ko)
	_stop(v, w - .34, 1.24, R)
	b.kutu(0, .74, v.z(R) + .04, W * .6, .16, .18, SIYAH)
	_plaka(v, .82, R + .13, 1)
	b.kutu(0, 2.4, v.z(L - 1.3), .8, .1, .8, g, .92)
	for i in 2: b.kutu(-.3 + i * .6, 2.38, v.z(L - .7), .4, .2, .4, ko, .92)
	v.anten(Vector3(.6, 2.3, v.z(L - .5)), 1.6)
	if aks.size() > 2: Modeller._tepe(b, 2.42, v.z(2.5), W * .56, Color("ff3247"), Color("2f8bff"))
	v.teker(aks, .6, W, ko, 1)
