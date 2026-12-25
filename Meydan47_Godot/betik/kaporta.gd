class_name Kaporta
## Binek, arazi ve panelvan gövdesi: boyuna örneklenen kavisli kaporta, kesik tekerlek yuvası,
## gömük camlar, köşeyi dönen farlar. Ölçüler Araclar.BINEK ve FARK tablolarından gelir.

const SIYAH := Color("14181c")
const PLASTIK := Color("23282d")
const CAM := Color("22343f")

static func _yum(u: float) -> float: return u * u * (3.0 - 2.0 * u)

static func binek(b, L: float, W: float, H: float, g: Color, o: Dictionary, k: int, sade := false) -> Govde:
	b.agirlikli = true
	b.yum = .8
	var v := Govde.new(b, L, g)
	v.yuva_y = .5
	var w := W * .5
	var alt: float = o.alt
	var bel: float = o.bel
	var k0: float = o.burun
	var k1: float = o.kaput
	var arka: float = o.get("bagaj", bel - .03)
	var tA: float = (o.z[0] + .5) * L
	var tB: float = (o.z[1] + .5) * L
	var tC: float = (o.z[2] + .5) * L
	var tD: float = (o.z[3] + .5) * L
	var tv: float = o.tavan
	var kisa: bool = tA < 1.0          # panelvan burnu
	var arazi := alt > .33
	var r := .345 if not arazi else (.43 if H < 2.0 else .4)
	if kisa: r = .37
	var t1 := .175 * L
	var t2 := .81 * L
	# tekerlek yuvaları
	for t in [t1, t2]:
		var y := []
		var R := r + .055
		var ny := 12 if not sade else (8 if not _uzak else 4)
		for i in ny + 1:
			var a := PI - PI * i / ny
			y.append(Vector2(t + cos(a) * R, r + maxf(sin(a) * R, alt - r - .04 if i in [0, ny] else 0.0)))
		y[0].y = alt + .06
		y[ny].y = alt + .06
		v.yuva(y, .035 if arazi else .012, .07 if arazi else .035, PLASTIK if arazi else g, .4)
	# boyuna örnekler
	var ts := [0.0, .025, .07, .14, .24, .36, .5, L - .42, L - .28, L - .17, L - .09, L - .035, L, tA, tA + .05, tB, tB + .05, tC, tD]
	if sade: ts = [0.0, .05, .16, .36, L - .36, L - .14, L - .04, L, tA, tB, tC, tD]
	if _uzak: ts = [0.0, .1, .4, L - .3, L, tA, tB, tC, tD]
	var n := int(L / (.17 if not sade else (.5 if not _uzak else 1.6)))
	for i in range(1, n): ts.append(L * i / n)
	var ca := []
	var q0 := lerpf(tA, tB, .12)
	for c in o.cam:
		var a := maxf(lerpf(q0, tD, c[0]), tA + (tB - tA) * .3)
		var d := minf(lerpf(q0, tD, c[1]), tD - (tD - tC) * (.3 if tD - tC > .2 else 0.0) - .03)
		ca.append([a, d])
		ts.append_array([a, d])
	ts.sort()
	var tt := [0.0]
	for t in ts:
		if t > L + .001: break
		var onemli: bool = false
		for c in ca: onemli = onemli or absf(t - c[0]) < .001 or absf(t - c[1]) < .001
		if t - tt[-1] > .024 or t == L: tt.append(t)
		elif onemli and tt.size() > 1: tt[-1] = t
	var on := .36 if not kisa else .24       # burnun üstten bakınca yuvarlanması
	var uz := .62 if not kisa else .4
	var kes := func(t: float) -> Array:
		var e := 1.0 - on * pow(1.0 - minf(1.0, t / uz), 2.3) - (.2 if tD < L - .3 else .1) * pow(1.0 - minf(1.0, (L - t) / .42), 2.6)
		var ww := w * e
		var yh := lerpf(k0, k1, _yum(clampf(t / tA, 0, 1))) - (.2 if not kisa else .26) * pow(1.0 - minf(1.0, t / .42), 2.4)
		var ya := arka - .13 * pow(1.0 - minf(1.0, (L - t) / .3), 2.2)
		var ust := yh
		if t > tA:
			if t < tB: ust = lerpf(k1, H - .035, pow((t - tA) / (tB - tA), .88))
			elif t <= tC:
				var u := (t - tB) / (tC - tB)
				ust = H - .035 + .035 * sin(PI * clampf(u * .9 + .08, 0, 1)) - .02 * u
			elif t < tD: ust = lerpf(H - .055, arka, pow((t - tC) / (tD - tC), 1.25))
			else: ust = ya
		var yb := yh - .045
		if t > tA: yb = lerpf(k1 - .045, bel, _yum(clampf((t - tA) / .5, 0, 1)))
		if t > tD - .4 and tD < L - .3: yb = lerpf(bel, arka - .045, _yum(clampf((t - tD + .4) / .5, 0, 1)))
		if t > tD: yb = minf(yb, ust - .045)
		yb = minf(yb, ust - .03)
		var h := ust - yb
		var ic := lerpf(.955, tv, clampf(h / (H - bel), 0, 1))
		var dip := alt + (.05 if t < .3 or t > L - .4 else 0.0)
		var a4 := ww * .968
		return [t, [[ww * .8, dip], [ww * .955, dip + .05], [ww * .992, dip + .22], [ww, maxf(dip + .24, yb - .17)], [a4, yb], [lerpf(a4, ww * ic + .035, .86), yb + h * .86], [ww * ic * .965, yb + h * .965], [ww * ic * .55, ust - .008 - h * .004], [0.0, ust]]]
	v.ks = tt.map(func(t): return kes.call(t))
	var kum: Array = v.ks
	var P := func(i: int, j: int) -> Vector3: return Vector3(kum[i][1][j][0], kum[i][1][j][1], v.z(kum[i][0]))
	var acam: bool = o.get("arka_cam", true)
	for i in kum.size() - 1:
		var a: float = kum[i][0]
		var d: float = kum[i + 1][0]
		var m := (a + d) * .5
		var yancam := false
		for c in ca: yancam = yancam or m > c[0] and m < c[1]
		var sera := m > tA + (tB - tA) * .3 and m < tD - (tD - tC) * .3
		var on_cam := m > tA + .035 and m < tB + .01
		var ark_cam := acam and m > tC + .02 and m < tD - .03 and tD - tC > .12
		for j in 8:
			var q := [P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j + 1)]
			if j < 4:
				v._yan_yuz(q, PLASTIK if j == 0 or j == 1 and arazi else g)
				continue
			var c := g
			if j == 4 and yancam or j >= 6 and (on_cam or ark_cam):
				b.k = 1
				c = CAM if j > 4 else CAM.darkened(.15)
			elif j == 4 and sera and not kisa and ca.size() > 0 and m > ca[0][0] and m < ca[-1][1]: c = SIYAH
			var dis: Vector3 = Vector3(1, .3, 0) if j < 6 else Vector3(.02, 1, 0)
			v.dort(q[0], q[1], q[2], q[3], c, dis)
			v.dort(v._ay(q[0]), v._ay(q[1]), v._ay(q[2]), v._ay(q[3]), c, v._ay(dis))
			b.k = 0
	for u in [[0, Vector3.FORWARD], [kum.size() - 1, Vector3.BACK]]:
		for j in 8: v.dort(v._ay(P.call(u[0], j)), P.call(u[0], j), P.call(u[0], j + 1), v._ay(P.call(u[0], j + 1)), g if j > 0 else PLASTIK, u[1])
	b.kutu(0, alt + .02, 0, W * .74, .16, L * .9, SIYAH)
	if sade: return _sade_yuz(v, b, L, w, r, g, [t1, t2], arka if tD < L - .3 else bel, k0 - (.2 if not kisa else .26), alt, on, kisa, kes.call(lerpf(tA, tB, .34))[1][4][1] + .05, lerpf(tA, tB, .34))
	v.camurluk_bas()
	# cam çevresi: siyah fitil, orta direk; ön cam silecekleri
	for c in ca:
		var ym := func(t: float, u: float) -> float:
			var s: Array = kes.call(t)[1]
			return lerpf(s[4][1], s[5][1], u)
		var cer := []
		for i in 7: cer.append([lerpf(c[0], c[1], i / 6.0), ym.call(lerpf(c[0], c[1], i / 6.0), .02)])
		for i in 7: cer.append([lerpf(c[1], c[0], i / 6.0), ym.call(lerpf(c[1], c[0], i / 6.0), .985)])
		v.derz(cer, true, .028)
	var cy: float = kes.call(tA + .07)[1][8][1]
	for s in [-1.0, 1.0]: v.boru(Vector3(s * w * .1, cy + .02, v.z(tA + .06)), Vector3(s * w * .62, cy + .05, v.z(tA + .12)), .009, SIYAH, 4)
	# kapı, kaput ve bagaj derzleri, kollar, etek
	for zz in o.kapi:
		var t: float = (zz + .5) * L
		var yb: float = kes.call(t)[1][4][1]
		if absf(t - t2) > r + .1 and absf(t - t1) > r + .08: v.derz([[t, alt + .1], [t, yb]], false, .014)
		else: v.derz([[t, r * 2 + .12], [t, yb]], false, .014)
		if zz != o.kapi[-1] or kisa:
			for s in [-1.0, 1.0]:
				var n2 := v.yan_n(s, Vector2(t + .2, yb - .13))
				v.levha(Govde.dik(t + .1, yb - .155, t + .3, yb - .105), v.yan(s), n2, .004, SIYAH, 0, 0.0)
				v.levha(Govde.dik(t + .11, yb - .14, t + .29, yb - .115), v.yan(s), n2, .028, g, 0, .008)
	v.derz([[t1 + r + .1, alt + .1], [t2 - r - .1, alt + .1]], false, .012)
	if not kisa:
		for s in [-1.0, 1.0]:
			var on2 := Vector3.INF
			for i in kum.size():
				if kum[i][0] < .2 or kum[i][0] > tA - .02: continue
				var p: Vector3 = P.call(i, 6).lerp(P.call(i, 7), .1)
				p.x *= s
				p.y += .005
				if on2 != Vector3.INF: v.dort(on2 - Vector3(.007, 0, 0), on2 + Vector3(.007, 0, 0), p + Vector3(.007, 0, 0), p - Vector3(.007, 0, 0), SIYAH, Vector3.UP)
				on2 = p
	# yüz: panjur, hava girişi, plaka, köşeyi dönen farlar
	var N := Vector3.FORWARD
	var f := Govde.duz(Vector3(0, 0, v.z(0)), Vector3.RIGHT, Vector3.UP)
	var yn: float = k0 - (.2 if not kisa else .26)
	var en: float = w * (1.0 - on) - .03
	var iz: float = en * (.86 if arazi or kisa else .7)
	v.panjur([[-iz * .92, yn - .2], [iz * .92, yn - .2], [iz, yn - .045], [-iz, yn - .045]], f, N, 4, PLASTIK.lightened(.1), .018, .03, .016)
	v.levha(Govde.dik(-.07, yn - .16, .07, yn - .09), f, N, .03, Color("c9d0d6"), 0, .01)
	v.levha([[-en * .96, alt + .07], [en * .96, alt + .07], [en * .84, yn - .3], [-en * .84, yn - .3]], f, N, .006, SIYAH, 0, 0.0)
	for i in 2: v.levha(Govde.dik(-en * .8, alt + .1 + i * .07, en * .8, alt + .115 + i * .07), f, N, .02, PLASTIK.lightened(.12), 0, 0.0)
	Zirhli._plaka(v, yn - .28, -.0, -1)
	var fy := yn - .02
	var fu := .5 if not kisa else .34
	var fd: float = .155 if not kisa else .24
	var far := [[.012, fy - fd], [fu * .6, fy - fd * .82], [fu, fy + .035], [fu * .55, fy + .03], [.012, fy - .04]]
	v.kapla(far, .006, Color("1a242c"), 1, .05)
	v.kapla([[.03, fy - fd * .84], [fu * .55, fy - fd * .7], [fu * .84, fy + .006], [fu * .76, fy + .006], [fu * .5, fy - fd * .5], [.03, fy - fd * .62]], .011, Color("f4f8ff"), 2, .05)
	for s in [-1.0, 1.0]:
		for i in 2:
			var p := Vector2(.05 + i * .11, fy - fd * .42 + i * .012)
			v.lamba(v.yan(s).call(p) + v.yan_n(s, p) * .008, v.yan_n(s, p), .036, Color("fff6dc"), PLASTIK)
		v.isik([[.2, alt + .16], [.27, alt + .16], [.27, alt + .21], [.2, alt + .21]], v.yan(s), v.yan_n(s, Vector2(.23, alt + .18)), .01, Color("fff0c8"))
	# arka: köşeyi dönen stoplar, orta ışık bandı, plaka, difüzör
	var B := Vector3.BACK
	var fa := Govde.duz(Vector3(0, 0, v.z(L)), Vector3.RIGHT, Vector3.UP)
	var e2 := w * (.8 if tD < L - .3 else .9) - .02
	var ty: float = arka - .17 if tD < L - .3 else bel - .1
	var dik_: bool = kisa or arazi
	var ys := minf(ty + .16, arka - (.05 if kisa else .2))
	var ls := minf(L, tC + .06) if kisa else L
	var st := [[L - .3, ty + .015], [L - .015, ty + .02], [L - .015, ty - .13], [L - .2, ty - .1]] if not dik_ else [[ls - .15, ys], [ls - .03, ys], [ls - .03, ty - .2], [ls - .18, ty - .2]]
	v.kapla(st, .018, Color("8c1218"), 2, .035, true)
	for s in [-1.0, 1.0]:
		if dik_:
			v.isik(Govde.dik(s * (e2 - .07) - .07, ty - .2, s * (e2 - .07) + .07, ys), fa, B, .008, Color("8c1218"), true)
			v.isik(Govde.dik(s * (e2 - .07) - .05, ty - .08, s * (e2 - .07) + .05, ty - .02), fa, B, .012, Color("ffb45a"))
		else:
			v.isik(Govde.dik(s * (e2 - .13) - .13, ty - .12, s * (e2 - .13) + .13, ty + .01), fa, B, .008, Color("8c1218"), true)
			v.isik(Govde.dik(s * (e2 - .22) - .04, ty - .1, s * (e2 - .22) + .04, ty - .06), fa, B, .012, Color("eef2f4"))
	v.levha(Govde.dik(-e2 * .92, alt + .07, e2 * .92, alt + .2), fa, B, .006, SIYAH, 0, 0.0)
	v.levha(Govde.dik(-.34, ty - .26, .34, ty - .12), fa, B, .004, g.darkened(.25), 0, 0.0)
	Zirhli._plaka(v, ty - .19, L, 1)
	if kisa or arazi and tD > L - .3:
		# bagaj ya da çift kanat kapı
		if kisa:
			v.levha(Govde.dik(-.008, alt + .24, .008, H - .16), fa, B, .006, SIYAH, 0, 0.0)
			b.kutu(.09, ty - .02, v.z(L) + .02, .03, .2, .03, SIYAH)
		if acam and tD - tC < .2:
			b.k = 1
			for s in [-1.0, 1.0]: v._doldur(v._y2(Govde.kirik(s * w * .43 - w * .34, bel + .06, s * w * .43 + w * .34, H - .26, .05)), Govde.duz(Vector3(0, 0, v.z(L)), Vector3.RIGHT, Vector3.UP), B, .006, CAM)
			b.k = 0
	for s in [-1.0, 1.0]: v.boru(Vector3(s * w * .55, alt + .06, v.z(L - .2)), Vector3(s * w * .55, alt + .05, v.z(L) + .02), .032, Color("8f989f"), 8)
	# yan aynalar: gövde renkli kabuk, altı siyah
	var ta := lerpf(tA, tB, .34)
	var ay: float = kes.call(ta)[1][4][1] + .05
	for s in [-1.0, 1.0]:
		var ax: float = v.x(ta, ay - .05)
		var h := .15 if not kisa else .3
		b.kutu(s * (ax + .06), ay - .02, v.z(ta + .02), .16, .04, .07, SIYAH)
		b.pahli(s * (ax + .15), ay, v.z(ta), .2, h, .13, g if not kisa else PLASTIK, .92, 0.0)
		b.k = 1
		b.kutu(s * (ax + .15), ay + .02, v.z(ta) + .068, .16, h - .04, .006, Color("7f9fb0"))
		b.k = 0
	if arazi and not kisa:
		for s in [-1.0, 1.0]:
			v.hat([Vector3(s * w * tv * .86, H - .06, v.z(tB + .1)), Vector3(s * w * tv * .86, H + .03, v.z(tB + .22)), Vector3(s * w * tv * .86, H + .025, v.z(minf(tC, L - .5) - .1)), Vector3(s * w * tv * .86, H - .07, v.z(minf(tC, L - .5) + .02))], .016, SIYAH, 5)
	elif not kisa: b.kutu(0, H - .02, v.z(tC - .12), .03, .07, .15, g, .4)
	v.teker([t1, t2], r, W - .03, Color("aeb6bd") if not k in [9, 36] else Color("3c4248"), 1, false, true)
	return v

## Boyuna kuşak: iki sıra satranç ya da düz şerit, kaportanın kavisini izler ve tekerlek yuvasında kesilir.
static func kusak(v: Govde, y: float, h: float, a: Color, c: Color, t0: float, t1: float) -> void:
	var n := maxi(4, roundi((t1 - t0) / .4))
	for sat in 2:
		for i in n:
			var r := a if (i + sat) % 2 == 0 else c
			if r == v.renk: continue
			v.kapla(Govde.dik(lerpf(t0, t1, float(i) / n), y + sat * h * .5, lerpf(t0, t1, float(i + 1) / n), y + (sat + 1) * h * .5), .007, r, 0, .1)

## Trafikteki araç: aynı kaporta, seyrek kesit, düz lastik, sade ışıklar.
static func _sade_yuz(v: Govde, b, L: float, w: float, r: float, g: Color, ts: Array, ty: float, yn: float, alt: float, on: float, kisa: bool, ay: float, ta: float) -> Govde:
	var L2 := L * .5
	for t in ts:
		for s in [-1.0, 1.0]:
			var m := Vector3(s * (w - .13), r, v.z(t))
			Esya.sil(b, m - Vector3(s * .1, 0, 0), m + Vector3(s * .1, 0, 0), r, r, Color("191b1d"), 14 if not _uzak else 8)
			if _uzak: continue
			var j := m + Vector3(s * .108, 0, 0)
			for i in 14:
				var u := Vector3(0, cos(TAU * i / 14), sin(TAU * i / 14)) * r
				var q := Vector3(0, cos(TAU * (i + 1) / 14), sin(TAU * (i + 1) / 14)) * r
				Esya.dort(b, j + u * .68, j + q * .68, j + q * .6, j + u * .6, Color("aeb6bd"), Vector3(s, 0, 0))
				if i % 14 in [0, 3, 6, 9, 12]: Esya.dort(b, j + u * .62, j + q * .62, j + q * .12, j + u * .12, Color("aeb6bd"), Vector3(s, 0, 0))
	var en: float = w * (1.0 - on) - .03
	b.kutu(0, yn - .2, -L2 - .005, en * 1.5, .15, .03, Color("1b1f23"))
	b.kutu(0, alt + .08, -L2 - .005, en * 1.8, .12, .03, Color("1b1f23"))
	b.kutu(0, alt + .2, -L2 - .02, .46, .1, .02, Color("e6e7e2"))
	b.kutu(0, ty - .3, L2 + .01, .46, .1, .02, Color("e6e7e2"))
	b.kutu(0, alt + .06, L2, w * 1.6, .12, .03, Color("1b1f23"))
	var fy := yn - .03
	var fu := .44 if not kisa else .32
	v.kapla([[.01, fy - .14], [fu * .6, fy - .12], [fu, fy + .03], [.01, fy - .02]], .012, Color("e9e7da"), 0, .2)
	for s in [-1.0, 1.0]:
		b.kutu(s * (w * .8 - .16), ty - .2, L2 + .004, .3, .13, .03, Color("8f1a1c"))
		b.pahli(s * (v.x(ta, ay - .05) + .13), ay, v.z(ta), .2, .14, .13, g if not kisa else PLASTIK, .92, 0.0)
	v.kapla([[L - .22, ty - .06], [L - .02, ty - .06], [L - .02, ty - .19], [L - .16, ty - .19]], .014, Color("8f1a1c"), 0, .2)
	return v

static var _tr := {}
static var _uzak := false     # uzaktaki trafik: seyrek kesit, sade teker
static func trafik(tur: String, renk: Color, uzak := false) -> ArrayMesh:
	var isaret := Color(.25, .5, .75)
	var ad := tur + str(uzak)
	_uzak = uzak
	if not _tr.has(ad):
		var b := Modeller.Kurucu.new()
		b.uv2 = Vector2.ZERO
		var t: String = {"hb": "sedan", "panel": "minibus", "kasa": "minibus"}.get(tur, tur)
		var o: Dictionary = Araclar.BINEK[t].duplicate()
		match tur:
			"sedan": binek(b, 4.5, 1.8, 1.44, isaret, o, 93, true)
			"hb":
				o.merge({"z": [-.23, -.05, .38, .495], "cam": [[.05, .38], [.41, .72]], "burun": .88, "kaput": 1.02, "bel": 1.05, "alt": .24}, true)
				binek(b, 4.05, 1.76, 1.5, isaret, o, 94, true)
			"suv": binek(b, 4.5, 1.86, 1.68, isaret, o, 95, true)
			"pikap":
				binek(b, 5.1, 1.88, 1.78, isaret, o, 96, true)
				b.kutu(0, 1.1, 1.6, 1.5, .03, 1.7, Color("22262a"))
			"panel":
				o.merge({"burun": 1.0, "kaput": 1.16, "z": [-.38, -.24, .485, .5], "cam": [[.03, .24], [.28, .5]]}, true)
				binek(b, 4.9, 1.9, 2.0, isaret, o, 96, true)
			"kasa":
				o.merge({"burun": 1.02, "kaput": 1.18, "bel": 1.24, "z": [-.36, -.24, .3, .32], "arka_cam": false, "cam": [[.03, .3]]}, true)
				binek(b, 6.0, 1.96, 2.1, isaret, o, 96, true)
				b.agirlikli = false
				b.kutu(0, .72, .98, 2.16, 2.1, 3.95, isaret)
				b.kutu(0, .56, .98, 2.0, .18, 3.9, Color("2a2e32"))
				for s in [-1, 1]:
					b.kutu(s * 1.085, .8, .98, .02, .08, 3.8, Color("8b9196"))
					b.kutu(s * .52, .82, 2.97, 1.0, 1.9, .03, isaret)
					b.kutu(s * .1, 1.2, 3.0, .04, 1.1, .03, Color("5a6066"))
		_tr[ad] = b.bitir(3)
	_uzak = false
	return boya(_tr[ad], isaret, renk)

## Ağın işaret renkli köşelerini yeni renge çevirir.
static func boya(m: ArrayMesh, eski: Color, yeni: Color) -> ArrayMesh:
	var r := ArrayMesh.new()
	for i in m.get_surface_count():
		var d := m.surface_get_arrays(i)
		var c: PackedColorArray = d[Mesh.ARRAY_COLOR]
		for j in c.size():
			var q := c[j]
			if absf(q.r - eski.r) < .02 and absf(q.g - eski.g) < .02 and absf(q.b - eski.b) < .02: c[j] = Color(yeni, q.a)
		d[Mesh.ARRAY_COLOR] = c
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
		r.surface_set_material(i, m.surface_get_material(i))
	return r

## Hazır trafik aracını başka bir ağın içine kopyalar.
static func kopya(b, m: ArrayMesh, p: Vector3, _r: Color, T := Basis.IDENTITY, soluk := 0.0) -> void:
	var nt := T.inverse().transposed()
	for i in m.get_surface_count():
		var d := m.surface_get_arrays(i)
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = d[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = d[Mesh.ARRAY_COLOR]
		var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX] if d[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		b.k = 1 if m.surface_get_material(i) == Modeller.malzeme(4) else 0
		b.dolu[b.k] = true
		var st: SurfaceTool = b.katman[b.k]
		for j in (ix.size() if ix.size() > 0 else v.size()):
			var q := ix[j] if ix.size() > 0 else j
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2.ZERO)
			st.set_color(c[q] if soluk == 0.0 else Color(c[q].lerp(Color("5c4334") if (int(v[q].x * 9.0) + int(v[q].z * 7.0)) % 3 == 0 else Color("6a5a4c"), soluk), c[q].a))
			st.set_normal(n[q] if T == Basis.IDENTITY else (nt * n[q]).normalized())
			st.add_vertex(T * v[q] + p)
	b.k = 0
