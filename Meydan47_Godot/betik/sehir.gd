class_name Sehir
## Şehir parçaları: binalar, sokak eşyaları, barikatlar, zemin. Hepsi koddan üretilir ve bellekte tutulur.
## Bina cephesi +z yönüne bakar; taban 8.2 x 4.4 metredir (derin: 8.2 x 8).

static var _b := {}
const CAM := Color("37505f")
const CAM2 := Color("6f8f9c")
const ISIK := Color("ffcf7a")
const DUVAR := ["c79a68", "d8cdb2", "8fa6b4", "b06a50", "93a88c", "d4b36c", "c0a09a", "a9b0a6"]
const PERDE := ["d9d2c2", "a98a7c", "8d9ca6", "c4b48c", "a5aa94", "cbc6cc"]
const TENTE := ["9c3f3c", "3f648c", "4a7a62", "b98440", "6d5a78", "52808a"]
const TABELA := ["FIRIN", "ECZANE", "BAKKAL", "KASAP", "TERZİ", "KIRTASİYE", "ÇAY EVİ", "MANAV", "KUAFÖR", "NALBUR", "LOKANTA", "SAATÇİ", "ÇİÇEKÇİ", "KİTABEVİ", "OPTİK", "TUHAFİYE"]

static func _al(ad: String, f: Callable) -> ArrayMesh:
	if Doga.sade: ad += "s"
	if not _b.has(ad):
		var b := Modeller.Kurucu.new()
		f.call(b)
		_b[ad] = b.bitir()
	return _b[ad]

static func yer(b, x: float, z: float, w: float, l: float, y: float, renk: Color) -> void:
	b.yuz(Vector3(x - w / 2, y, z - l / 2), Vector3(x + w / 2, y, z - l / 2), Vector3(x + w / 2, y, z + l / 2), Vector3(x - w / 2, y, z + l / 2), renk)

## Pencere: çerçeve, cam, denizlik. Gece bir kısmı ışıklıdır.
static func _pen(b, x: float, y: float, z: float, w: float, h: float, yon: int, isik: bool, cerceve: Color) -> void:
	b.kutu(x, y - .06, z, w + .16, h + .14, .06, cerceve)
	b.k = 2 if isik else 1
	b.kutu(x, y, z + yon * .02, w, h, .08, ISIK if isik else CAM)
	b.k = 0
	b.kutu(x, y - .12, z + yon * .06, w + .24, .07, .16, cerceve)
	b.kutu(x, y, z + yon * .06, .05, h, .06, cerceve)
	if Doga.sade: return
	# perde: her pencerede farklı açıklık. Tek yüz yeter, kutu gerekmez.
	var no := absi(int(x * 7.3 + y * 11.7 + z * 3.1))
	var pr := Color(PERDE[no % 6])
	if isik: pr = pr.lerp(ISIK, .45)
	var ac: float = [.16, .28, .22, .34][no % 4] * w
	if no % 5 != 0: _on(b, x - w / 2 + ac / 2, y + .03, z + yon * .07, ac, h - .06, yon, pr)
	if no % 3 != 0: _on(b, x + w / 2 - ac / 2, y + .03, z + yon * .07, ac, h - .06, yon, pr)
	b.kutu(x, y + h * .66, z + yon * .055, w, .045, .05, cerceve)
	b.kutu(x, y + h + .06, z + yon * .05, w + .3, .1, .12, cerceve.darkened(.06))

## Yalnız öne bakan tek yüz.
static func _on(b, x: float, y: float, z: float, w: float, h: float, yon: int, r: Color) -> void:
	var a := x - w / 2 * yon
	var c := x + w / 2 * yon
	b.yuz(Vector3(a, y + h, z), Vector3(c, y + h, z), Vector3(c, y, z), Vector3(a, y, z), r)

## Ahşap panjur çifti.
static func _panjur(b, x: float, y: float, z: float, w: float, h: float, r: Color) -> void:
	for s in [-1, 1]:
		b.kutu(x + s * (w / 2 + .23), y - .04, z + .05, .36, h + .08, .06, r)
		if not Doga.sade: for q in 4: _on(b, x + s * (w / 2 + .23), y + .08 + q * h / 4.2, z + .085, .28, .06, 1, r.darkened(.25))

static func _pen_yan(b, x: float, y: float, z: float, w: float, h: float, yon: int, isik: bool, cerceve: Color) -> void:
	b.kutu(x, y - .06, z, .06, h + .14, w + .16, cerceve)
	b.k = 2 if isik else 1
	b.kutu(x + yon * .02, y, z, .08, h, w, ISIK if isik else CAM)
	b.k = 0

## tur: 0-7 apartman ve dükkân çeşitleri. derin: sokak görevindeki kalın gövde.
## Kamera hep güneyden baktığı için arka cephe çizilmez. uzak: çerçevesiz, sade sürüm.
static func bina(tur: int, gece := false, kar := false, derin := false, uzak := false) -> ArrayMesh:
	tur = posmod(tur, 8)
	return _al("b%d%d%d%d%d" % [tur, int(gece), int(kar), int(derin), int(uzak)], func(b):
		var renk := Color(DUVAR[tur])
		var sove := Color("d9d4c6") if tur != 1 else Color("7d6a55")
		var kat: int = [3, 2, 3, 3, 2, 1, 3, 2][tur]
		var D := 8.0 if derin else 4.4
		var on := D / 2
		var W := 8.2
		var z0 := 2.55
		var h := z0 + kat * 1.75
		var is_ := func(i: int) -> bool: return gece and (i * 7 + tur * 3) % 5 < 2
		b.kutu(0, 0, 0, W, h, D, renk)
		b.kutu(0, 0, 0, W + .06, .35, D + .06, renk.darkened(.35))
		b.kutu(0, z0 - .12, 0, W + .16, .16, D + .16, sove)
		if not uzak and not Doga.sade:
			# taş kaplı zemin kat, köşe taşları, yağmur borusu
			var tas := renk.lerp(Color("8d877c"), .6)
			b.kutu(0, .35, 0, W + .05, z0 - .5, D + .05, tas)
			for q in 5: b.kutu(0, .7 + q * .4, 0, W + .07, .03, D + .07, tas.darkened(.28))
			for s in [-1, 1]:
				for q in int((h - z0) / .5): b.kutu(s * (W / 2 - .02), z0 + .1 + q * .5, on - .02, .5 if q % 2 else .34, .4, .12, sove.darkened(.04 * (q % 2)))
			b.kutu(W / 2 - .52, .2, on + .08, .1, h - .2, .1, Color("5b6770"))
			for q in kat + 1: b.kutu(W / 2 - .52, 1.4 + q * 1.75, on + .08, .16, .07, .16, Color("48525a"))
		if uzak:
			for i in kat:
				for j in 4:
					b.k = 2 if is_.call(i * 4 + j + 1) else 1
					b.kutu(-2.95 + j * 1.97, z0 + .5 + i * 1.75, on, .95, 1.0, .06, ISIK if is_.call(i * 4 + j + 1) else CAM)
			b.k = 1
			for s in [-1, 1]: b.kutu(s * 2.45, .4, on, 2.8, 1.5, .1, CAM2)
			b.k = 0
			b.kutu(0, h, 0, W + .3, .4, D + .3, Color("bccad4") if kar else (Color(Color("a0634c"), .9) if tur in [1, 4, 7] else sove.darkened(.2)), .9)
			return
		# zemin kat: iki dükkân, ortada apartman kapısı
		for s in [-1, 1]:
			for y in [1]:
				var z: float = y * on
				b.kutu(s * 2.45, .3, z, 2.9, 1.75, .1, Color("33404c"))
				b.k = 2 if gece and (tur + s) % 3 else 1
				b.kutu(s * 2.45 - .5, .5, z + y * .03, 1.65, 1.4, .1, Color("ffd48a") if gece and (tur + s) % 3 else CAM2)
				b.kutu(s * 2.45 + .95, .32, z + y * .03, .7, 1.6, .1, Color("ffd48a") if gece and (tur + s) % 3 else CAM)
				b.k = 0
				if not Doga.sade: for q in 5: _on(b, s * 2.45 - 1.14 + q * .32, .56, z + .1, .24, .22 + (q * 7 + tur) % 3 * .14, 1, Color(PERDE[(q + tur + s + 1) % 6]).lerp(Color(TENTE[(q * 3 + tur) % 6]), .5))
				b.kutu(s * 2.45 - .5, .5, z + .09, 1.65, .05, .03, Color("2a333c"))
				b.kutu(s * 2.45 - .5, 1.16, z + .09, .05, .74, .02, Color("2a333c"))
				b.kutu(s * 2.45 + 1.2, 1.0, z + .1, .05, .3, .04, Color("d9c27a"))
				var t := Color(TENTE[(tur * 2 + s + 1) % 6])
				b.kutu(s * 2.45, 2.02, z + y * .06, 3.0, .4, .14, t.darkened(.25))
				# eğik çizgili tente
				if (tur + s) % 4 != 0:
					for i in 6:
						var x: float = s * 2.45 - 1.5 + i * .5
						var r: Color = t if i % 2 else Color("e6e0d2")
						var p := [Vector3(x, 1.98, z), Vector3(x + .5, 1.98, z), Vector3(x + .5, 1.55, z + y * 1.0), Vector3(x, 1.55, z + y * 1.0)]
						if y < 0: p.reverse()
						b.yuz(p[0], p[1], p[2], p[3], r)
						p = p.map(func(v): return v - Vector3(0, .02, 0))
						b.yuz(p[3], p[2], p[1], p[0], r.darkened(.3))
						b.kutu(x + .25, 1.42, z + y * 1.0, .5, .14, .03, r)
		for y in [1]:
			b.kutu(0, 0, y * on, 1.15, 2.2, .12, sove)
			b.kutu(0, .05, y * on + y * .03, .85, 1.95, .12, Color("5a3a2a"))
			for q in 2: b.kutu(-.2 + q * .4, .25, on + .1, .3, .7, .02, Color("6d4833"))
			b.k = 2 if gece else 1
			b.kutu(0, 1.5, on + .1, .66, .38, .02, ISIK if gece else CAM)
			b.k = 0
			b.kutu(0, 2.24, on + .45, 1.7, .1, .95, sove.darkened(.12))
			b.kutu(0, 0, on + .35, 1.5, .1, .6, Color("9a958a"))
			b.kutu(.72, 1.1, on + .08, .14, .26, .04, Color("c3c9cd"))
		for i in kat:
			var y0 := z0 + .5 + i * 1.75
			for j in 4:
				var x := -2.95 + j * 1.97
				for y in [1]: _pen(b, x, y0, y * on, .95, 1.0, y, is_.call(i * 4 + j + y), sove)
				if tur in [1, 7]: _panjur(b, x, y0, on, .95, 1.0, Color("4f7466") if tur == 1 else Color("6a4a3a"))
				# cumba: ortadaki iki pencere öne çıkar
				if tur in [2, 5] and j == 1:
					b.kutu(0, y0 - .42, on + .3, 3.5, 1.68 if i < kat - 1 else 1.6, .66, renk.lightened(.1))
					b.kutu(0, y0 - .5, on + .32, 3.7, .12, .76, sove)
					b.kutu(0, y0 + 1.2, on + .32, 3.7, .1, .76, sove)
					for s in [-1, 1]:
						_pen(b, s * .86, y0, on + .64, 1.05, 1.0, 1, is_.call(i * 3 + j + s), sove)
						_pen_yan(b, s * 1.75, y0, on + .34, .36, .95, s, false, sove)
				if tur in [2, 5] and i == 0 and j == 1: for s in [-1, 1]: b.kutu(s * 1.4, z0 - .1, on + .25, .2, .3, .5, sove.darkened(.15), 1.1)
				if tur in [2, 5] and j in [1, 2]: continue
				# balkon
				if tur in [0, 3, 6] and j in [0, 3] or tur == 4 and j in [1, 2]:
					b.kutu(x, y0 - .32, on + .42, 1.6, .1, .85, sove)
					b.kutu(x, y0 - .22, on + .82, 1.6, .5, .05, renk.darkened(.3) if tur != 6 else Color("44525e"))
					for s in [-1, 1]: b.kutu(x + s * .78, y0 - .22, on + .42, .05, .5, .85, renk.darkened(.3) if tur != 6 else Color("44525e"))
					if (i + j) % 3 == 0:
						for q in 4: b.kutu(x - .5 + q * .32, y0 + .02, on + .84, .24, .42, .02, [Color("d9d4c6"), Color("b5483f"), Color("3d6f9c"), Color("cfae4e")][q])
				elif (i * 3 + j + tur) % 5 == 0:
					b.kutu(x + .85, y0 + .05, on + .18, .5, .36, .3, Color("c3c9cd"))
					b.kutu(x + .8, y0 + .1, on + .335, .28, .26, .01, Color("59646d"))
				if (i * 5 + j * 3 + tur) % 11 == 4 and not tur in [0, 3, 6]: b.kutu(x - .82, y0 + .7, on + .2, .42, .42, .06, Color("e4e6e4"), .8)
			for s in [-1, 1]:
				for j in (3 if derin else 2): _pen_yan(b, s * W / 2, y0, -on + D * (j + 1) / (4.0 if derin else 3.0), .85, 1.0, s, is_.call(i * 3 + j + s), sove)
			if tur in [1, 3, 7]: b.kutu(0, y0 + 1.18, 0, W + .1, .08, D + .1, sove)
		# çatı
		if tur in [1, 4, 7]:
			var r := Color(Color({1: "a8614a", 4: "97604c", 7: "a26a50"}[tur]), .9) if not kar else Color("bccad4")
			var u := 1.5
			var e := .4
			var A := Vector3(-W / 2 - e, h, on + e)
			var B := Vector3(W / 2 + e, h, on + e)
			var C := Vector3(W / 2 + e, h, -on - e)
			var E := Vector3(-W / 2 - e, h, -on - e)
			var M := Vector3(-W / 2 + 1.4, h + u, 0)
			var N := Vector3(W / 2 - 1.4, h + u, 0)
			b.yuz(M, N, B, A, r)
			b.yuz(N, M, E, C, r.darkened(.12))
			b.yuz(N, C, B, B, r.darkened(.06))
			b.yuz(M, A, E, E, r.darkened(.06))
			b.kutu(0, h - .12, 0, W + .8, .14, D + .8, sove)
			b.kutu(2.2, h + .5, -.6, .6, 1.5, .6, Color("8c5a45"))
			b.kutu(2.2, h + 2.0, -.6, .74, .1, .74, Color("6f4636"))
			b.kutu(0, h - .02, on + .44, W + .8, .12, .12, Color("5b6770"))
			for q in 2:   # mahya ve saçak kiremidi
				var yk := h + (u + .02 if q == 0 else .03)
				b.kutu(0, yk, 0.0 if q == 0 else on + e - .06, (W - 2.8) if q == 0 else W + .78, .09, .2, Color(r.darkened(.2), 1.0))
			for s in [-1, 1]:
				b.kutu(s * 1.7 - .3, h + .25, on - .75, 1.0, .85, 1.0, renk.lightened(.08))
				b.k = 2 if gece and s > 0 else 1
				b.kutu(s * 1.7 - .3, h + .45, on - .24, .7, .5, .04, ISIK if gece and s > 0 else CAM)
				b.k = 0
				b.kutu(s * 1.7 - .3, h + 1.1, on - .7, 1.2, .1, 1.2, r.darkened(.15))
		else:
			b.kutu(0, h, 0, W + .3, .14, D + .3, sove)
			if not Doga.sade: for q in 12: b.kutu(-3.85 + q * .7, h - .16, on + .09, .22, .17, .16, sove.darkened(.1))
			if tur in [0, 3, 6]:
				# çekme kat ve teras
				b.kutu(0, h + .2, -.35, W - 1.7, 1.75, D - 1.6, renk.lightened(.14))
				b.kutu(0, h + 1.95, -.35, W - 1.3, .14, D - 1.2, sove)
				for q in 3: _pen(b, -2.0 + q * 2.0, h + .55, on - 1.15, 1.2, 1.0, 1, is_.call(q + 5), sove)
				yer(b, 0, -.35, W - 1.4, D - 1.3, h + 2.1, Color("bccad4") if kar else Color("94908a"))
				b.kutu(1.6, h + 2.1, -.6, 1.3, .42, .42, Color("cfd6da"))
				b.kutu(1.6, h + 2.1, -.1, 1.2, .08, .9, Color("24476a"))
				b.kutu(-2.2, h + 2.1, -.7, .7, .8, .7, renk.darkened(.25))
				if not kar: for q in 3: b.koni(-3.4 + q * 3.3, h + .25, on - .45, .22, .5, Color("4f7a3c"), 6)
			for s in [-1, 1]:
				b.kutu(s * (W / 2 + .05), h + .14, 0, .18, .4, D + .28, renk.darkened(.12))
				b.kutu(0, h + .14, s * (on + .05), W + .28, .4, .18, renk.darkened(.12))
			yer(b, 0, 0, W - .2, D - .2, h + .2, Color("bccad4") if kar else Color("8d8982"))
			if tur in [0, 3, 6]: return
			b.kutu(-2.2, h + .2, 0, 1.8, 1.0, 1.4, renk.darkened(.2))
			# güneş enerjisi ve su deposu
			for i in 2:
				var x := .9 + i * 1.7
				b.kutu(x, h + .2, .1, 1.2, .1, 1.1, Color("35404a"))
				b.kutu(x, h + .34, .2, 1.2, .07, 1.0, Color("24476a"))
				b.kutu(x, h + .5, -.55, 1.3, .42, .42, Color("cfd6da"))
			b.kutu(3.6, h + .2, -on + .6, .06, 1.8, .06, Color("6a7680"))
			b.kutu(3.6, h + 1.6, -on + .6, .9, .05, .05, Color("6a7680"))
	)

## Yanan bina: pencereler alev noktalarıyla aynı hizadadır (x 1,75 m, y 1,9 m aralık; yangin.gd _bina_kur).
## tur: 0 dükkânlı ev, 1 apartman, 2 antrepo, 3 otel
static func yanan(tur: int) -> ArrayMesh:
	return _al("yanan%d" % tur, func(b):
		var a: Array = [["b98a5e", "ded4bf", 2], ["a9b0a2", "dcd8cc", 3], ["8f5a45", "b9aa95", 2], ["cdb58c", "efe6d2", 4]][tur]
		var renk := Color(a[0])
		var sove := Color(a[1])
		var kat: int = a[2]
		var W := 10.6
		var D := 8.4
		var on := 2.3
		var oz := on - D / 2
		var h := 2.15 + (kat - 1) * 1.9 + .25
		var kara := Color("15130f")
		var taban := renk.lerp(Color("8d877c"), .55)
		b.kutu(0, 0, oz, W, h, D, renk)
		b.kutu(0, 0, oz, W + .1, .4, D + .1, taban.darkened(.35))
		b.kutu(0, .4, oz, W + .06, 1.6, D + .06, taban)
		for i in 4: b.kutu(0, .72 + i * .36, oz, W + .08, .03, D + .08, taban.darkened(.3))
		for i in range(1, kat): b.kutu(0, .1 + i * 1.9, oz, W + .2, .16, D + .2, sove)
		for s in [-1, 1]:
			for i in int((h - 2.1) / .5): b.kutu(s * (W / 2 - .06), 2.2 + i * .5, on - .04, .54 if i % 2 else .36, .42, .14, sove.darkened(.05 * (i % 2)))
		for i in kat:
			for j in 5:
				var x := (j - 2) * 1.75
				var y := .5 + i * 1.9
				var no := i * 5 + j
				var yanik := no * 7 % 5 != 2
				if i == 0 and tur != 1:
					# zemin: vitrin, antrepoda kepenk
					if tur == 2:
						b.kutu(x, .12, on + .02, 1.5, 1.72, .1, Color("5d6a70"))
						for q in 8: b.kutu(x, .2 + q * .2, on + .08, 1.44, .04, .03, Color("414c52"))
						b.kutu(x, .12, on + .09, 1.0 if j % 2 else .7, .5 + .4 * (j % 3), .03, kara)
					else:
						b.kutu(x, .1, on + .02, 1.6, 1.8, .12, Color("2b2f33"))
						b.k = 1
						b.kutu(x, .34 if j != 2 else .1, on + .06, 1.36, 1.44 if j != 2 else 1.7, .08, Color("1c2329"))
						b.k = 0
						b.kutu(x, 1.05, on + .12, 1.4, .05, .04, Color("3a4046"))
						if j == 2: b.kutu(x, .1, on + .12, .06, 1.7, .05, Color("4a5157"))
				else:
					b.kutu(x, y - .02, on + .02, 1.24, 1.36, .1, sove)
					b.k = 1
					b.kutu(x, y + .05, on + .05, 1.04, 1.22, .08, Color("141619") if yanik else CAM)
					b.k = 0
					b.kutu(x, y - .1, on + .1, 1.4, .1, .24, sove.darkened(.1))
					if yanik:
						# kırık çerçeve ve içerideki kor
						b.kutu(x - .2, y + .05, on + .1, .05, 1.22, .05, Color("241c16"))
						b.kutu(x + .22, y + .7, on + .1, .6, .05, .05, Color("241c16"), 1.0, .2)
						b.k = 2
						b.kutu(x + .1 * (no % 3 - 1), y + .1, on + .07, .7, .14 + .05 * (no % 3), .06, Color("c8481c"))
						b.k = 0
					else:
						b.kutu(x, y + .05, on + .1, .05, 1.22, .05, sove)
						b.kutu(x, y + .78, on + .1, 1.04, .05, .05, sove)
						_on(b, x - .36, y + .08, on + .1, .3, 1.16, 1, Color(PERDE[no % 6]))
				if yanik:
					# pencere üstünde is: yukarı doğru daralan üç kat
					var ty := y + 1.3 if i > 0 or tur == 1 else 1.95
					for q in 3:
						var w := 1.3 - q * .22
						var yk: float = .16 + q * .22 + .1 * (no % 3)
						var tepe := minf(ty + yk, h - .02)
						if tepe > ty: _on(b, x + .05 * (no % 3 - 1), ty, on + .062 - q * .012 + (.05 if i < kat - 1 else 0.0), w, tepe - ty, 1, renk.lerp(kara, .82 - q * .22))
		# yan cephe pencereleri
		for s in [-1, 1]:
			for i in range(1, kat):
				for j in 3: _pen_yan(b, s * W / 2, .55 + i * 1.9, oz - 2.4 + j * 2.4, 1.0, 1.2, s, false, sove)
		if tur == 0 or tur == 3:
			b.kutu(0, 1.98, on + .16, W - .5, .5, .16, Color("6d2f2a") if tur == 0 else Color("23415c"))
			for s in [-1, 1]:
				for q in 5: b.kutu(s * 3.6 - 1.2 + q * .6, 1.86, on + .62, .6, .07, .95, Color("e9e2d2") if q % 2 else (Color("9c3f3c") if tur == 0 else Color("3f648c")), 1.0)
		if tur == 1:
			b.kutu(0, .06, on + .08, 1.5, 1.9, .16, Color("4a3426"))
			b.kutu(0, 1.96, on + .5, 2.2, .14, 1.1, sove)
			for i in range(1, kat):
				for s in [-1, 1]:
					b.kutu(s * 3.5, .28 + i * 1.9, on + .5, 1.7, .12, 1.0, sove.darkened(.1))
					for q in 8: b.kutu(s * 3.5 - .77 + q * .22, .4 + i * 1.9, on + .96, .03, .6, .03, Color("2f353b"))
					b.kutu(s * 3.5, 1.0 + i * 1.9, on + .96, 1.7, .05, .06, Color("2f353b"))
		# yangın merdiveni
		for i in range(1, kat):
			b.kutu(W / 2 + .6, .1 + i * 1.9, oz + .4, 1.2, .08, 3.0, Color("4b4f52"))
			for q in 6: b.kutu(W / 2 + 1.18, .18 + i * 1.9, oz - 1.0 + q * .56, .04, .8, .04, Color("3c4144"))
			b.kutu(W / 2 + 1.18, .95 + i * 1.9, oz + .4, .05, .05, 3.0, Color("3c4144"))
			for q in 7: b.kutu(W / 2 + .7, .2 + (i - 1) * 1.9 + q * .27, oz - 1.0 + q * .4, .8, .05, .26, Color("5a5f62"))
		# çatı
		if tur == 2:
			var r := Color(Color("8f5743"), .9)
			b.yuz(Vector3(-W / 2 - .3, h + 1.7, oz), Vector3(W / 2 + .3, h + 1.7, oz), Vector3(W / 2 + .3, h - .1, on + .4), Vector3(-W / 2 - .3, h - .1, on + .4), r)
			b.yuz(Vector3(W / 2 + .3, h + 1.7, oz), Vector3(-W / 2 - .3, h + 1.7, oz), Vector3(-W / 2 - .3, h - .1, on - D - .4), Vector3(W / 2 + .3, h - .1, on - D - .4), r.darkened(.15))
			for s in [-1, 1]: b.yuz(Vector3(s * W / 2, h + 1.6, oz), Vector3(s * W / 2, h + 1.6, oz), Vector3(s * W / 2, h - .1, oz + s * D / 2), Vector3(s * W / 2, h - .1, oz - s * D / 2), renk)
			# çöken bölüm ve kömürleşmiş mertekler
			var e := func(x: float, t: float, y := .03) -> Vector3: return Vector3(x, lerpf(h + 1.7, h - .1, t) + y, lerpf(oz, on + .4, t))
			b.yuz(e.call(-2.6, .16), e.call(.9, .1), e.call(1.7, .74), e.call(-3.1, .82), kara)
			for q in 5: b.yuz(e.call(-2.7 + q * .95, .12, .1), e.call(-2.55 + q * .95, .12, .1), e.call(-2.6 + q * 1.0, .84, .1), e.call(-2.75 + q * 1.0, .84, .1), Color("3a2a1e"))
		else:
			var cy := h + .02
			b.kutu(0, h - .06, oz, W + .5, .2, D + .5, sove)
			b.kutu(0, h + .14, oz, W + .1, .02, D + .1, Color("77736a"))
			for s in [-1, 1]:
				b.kutu(s * (W / 2 - .02), h + .1, oz, .24, .45, D + .26, sove.darkened(.06))
				b.kutu(0, h + .1, oz + s * (D / 2 + .02), W + .2, .45, .24, sove.darkened(.06))
			b.kutu(-3.4, cy, oz - 2.2, 2.0, 1.5, 1.8, renk.darkened(.08))
			b.kutu(-3.4, cy + 1.5, oz - 2.2, 2.3, .14, 2.1, sove.darkened(.1))
			b.kutu(-3.4, cy, oz - 1.28, .7, 1.2, .05, Color("5a3b2c"))
			for q in 3:
				b.kutu(3.6, cy + .12, oz - 2.6 + q * 1.4, 1.0, .62, .8, Color("a9adab"))
				b.koni(3.6, cy + .74, oz - 2.6 + q * 1.4, .3, .04, Color("4b5053"), 10)
			for q in 2: b.kutu(.4 + q * 1.1, cy, oz - 3.0, .55, 1.1 + q * .2, .55, Color("8f5743"))
			# yanık örtü ve delik
			b.kutu(-.7, h + .15, oz + 1.9, 4.6, .015, 3.0, Color("38332c"), 1.0, .12)
			b.kutu(-.5, h + .16, oz + 2.0, 2.7, .02, 1.8, kara, 1.0, -.2)
			for q in 4: b.kutu(-1.4 + q * .6, h + .18, oz + 2.0, .1, .07, 2.1, Color("3a2a1e"), 1.0, .08 * (q - 1.5))
		# önüne düşen moloz
		for q in 9:
			var m := (q * 37 % 100) / 100.0
			b.kutu(-4.6 + q * 1.15, 0, on + .5 + m * .7, .2 + m * .25, .08 + m * .1, .16 + m * .2, [kara, Color("4a4038"), taban][q % 3], .8, m * 3.0)
	)

## Liman deposu: beşik çatı, kepenk.
static func depo(i: int, derin := false) -> ArrayMesh:
	return _al("dp%d%d" % [i % 3, int(derin)], func(b):
		var r: Color = [Color("8a9ba5"), Color("a86a4e"), Color("5f8a8c")][i % 3]
		var D := 8.0 if derin else 4.4
		b.kutu(0, 0, 0, 9.4, 4.2, D, r)
		for j in 19: for s in [1]: b.kutu(-4.5 + j * .5, .3, s * D / 2, .1, 3.8, .08, r.darkened(.14))
		for s in [1]:
			b.kutu(-1.8, 0, s * D / 2, 3.4, 3.1, .16, Color("4a5a66"))
			for j in 7: b.kutu(-1.8, .2 + j * .42, s * (D / 2 + .06), 3.3, .06, .1, Color("667984"))
			b.kutu(2.6, 0, s * D / 2, 1.1, 2.2, .16, Color("3a4753"))
		var u := 1.2
		var W := 4.9
		var on := D / 2 + .3
		var c := Color("70808a")
		b.yuz(Vector3(-W, 4.2 + u, 0), Vector3(W, 4.2 + u, 0), Vector3(W, 4.2, on), Vector3(-W, 4.2, on), c)
		b.yuz(Vector3(W, 4.2 + u, 0), Vector3(-W, 4.2 + u, 0), Vector3(-W, 4.2, -on), Vector3(W, 4.2, -on), c.darkened(.1))
		for s in [-1, 1]:
			var p := [Vector3(s * 4.7, 4.2 + u, 0), Vector3(s * 4.7, 4.2, on - .3), Vector3(s * 4.7, 4.2, .3 - on)]
			b.yuz(p[0], p[1 if s < 0 else 2], p[2 if s < 0 else 1], p[2 if s < 0 else 1], r)
			b.yuz(p[0], p[2 if s < 0 else 1], p[1 if s < 0 else 2], p[1 if s < 0 else 2], r)
	)

## Köy evi: taş zemin, ahşap üst kat, karlı çatı.
static func koyevi(i: int, gece := false, derin := false) -> ArrayMesh:
	return _al("kv%d%d%d" % [i % 3, int(gece), int(derin)], func(b):
		var ah: Color = [Color("8a5a38"), Color("a5774a"), Color("6f4a34")][i % 3]
		var D := 6.4 if derin else 4.4
		var W := 6.6
		var on := D / 2
		b.kutu(0, 0, 0, W, 1.9, D, Color("8f8a80"))
		for j in 14: b.kutu(-3 + (j % 7) * 1.0, .3 + (j / 7) * .8, on, .7, .4, .08, Color("a49d90") if j % 2 else Color("7a756c"))
		b.kutu(0, 1.9, 0, W + .3, 1.9, D + .3, ah)
		for j in 5: b.kutu(0, 2.1 + j * .36, 0, W + .36, .06, D + .36, ah.darkened(.25))
		for s in [1]:
			b.kutu(-1.2, 0, s * on, 1.0, 1.7, .12, Color("5a3a26"))
			_pen(b, 1.3, .6, s * on, .9, .8, s, gece, Color("d8cbb4"))
			for x in [-1.9, 0, 1.9]: _pen(b, x, 2.4, s * (on + .15), .8, .85, s, gece and x != 0, Color("d8cbb4"))
		var u := 1.9
		var A := W / 2 + .7
		var Z := on + .7
		var k := Color("bccad4")
		b.yuz(Vector3(-A, 3.7 + u, 0), Vector3(A, 3.7 + u, 0), Vector3(A, 3.65, Z), Vector3(-A, 3.65, Z), k)
		b.yuz(Vector3(A, 3.7 + u, 0), Vector3(-A, 3.7 + u, 0), Vector3(-A, 3.65, -Z), Vector3(A, 3.65, -Z), k.darkened(.08))
		for s in [-1, 1]:
			b.yuz(Vector3(s * (A - .5), 3.6 + u, 0), Vector3(s * (A - .5), 3.7, -s * on), Vector3(s * (A - .5), 3.7, s * on), Vector3(s * (A - .5), 3.7, s * on), ah.darkened(.1))
			b.kutu(0, 3.5, s * Z, A * 2, .16, .1, ah.darkened(.35))
		b.kutu(1.9, 4.4, -.7, .7, 1.7, .7, Color("7d766c"))
	)

static func lamba(gece := false) -> ArrayMesh: return Esya.lamba(gece)

static func durak() -> ArrayMesh: return Esya.durak()

static func bank() -> ArrayMesh: return Esya.bank()

static func cop() -> ArrayMesh: return Esya.cop()


static func saksi() -> ArrayMesh: return Esya.saksi(1)


static func tezgah(i: int) -> ArrayMesh:
	return _al("tz%d" % (i % 3), func(b):
		var t := Color(TENTE[(i * 2) % 6])
		for x in [-1.1, 1.1]: for z in [-.5, .5]: b.kutu(x, 0, z, .07, 2.0 if z < 0 else 1.75, .07, Color("7a5a3c"))
		b.kutu(0, .55, 0, 2.3, .12, 1.1, Color("9a7348"))
		for j in 5: b.kutu(-.95 + j * .475, .67, .05, .42, .2, .8, [Color("c9463a"), Color("e09a34"), Color("5f9a3e"), Color("d8c24a"), Color("8a4a86")][(j + i) % 5])
		for j in 5: b.yuz(Vector3(-1.25 + j * .5, 2.05, -.65), Vector3(-.75 + j * .5, 2.05, -.65), Vector3(-.75 + j * .5, 1.75, .75), Vector3(-1.25 + j * .5, 1.75, .75), t if j % 2 else Color("e6e0d2"))
	)

static func cit() -> ArrayMesh:
	return _al("ct", func(b):
		for y in [.45, .85]: b.kutu(0, y, 0, 3.0, .1, .06, Color("7a5638"))
		for i in 4: b.kutu(-1.4 + i * .93, 0, 0, .12, 1.1, .12, Color("6a4a30"))
	)

static func kaya() -> ArrayMesh:
	return _al("ky", func(b):
		b.koni(0, -.1, 0, 1.0, 1.0, Color("7b868e"), 6, Color("e8f0f4"))
		b.koni(.7, -.1, .3, .6, .6, Color("6b767e"), 5)
	)

static func vinc() -> ArrayMesh:
	return _al("vn", func(b):
		var s := Color("b5854a")
		for x in [-2.2, 2.2]: for z in [-2.2, 2.2]: b.kutu(x, 0, z, .45, 9, .45, s)
		for y in [4.4, 8.8]:
			for z in [-2.2, 2.2]: b.kutu(0, y, z, 4.8, .4, .4, s.darkened(.1))
			for x in [-2.2, 2.2]: b.kutu(x, y, 0, .4, .4, 4.8, s.darkened(.1))
		b.kutu(0, 9.2, -4, 1.2, .8, 18, s)
		b.kutu(0, 9.2, 4.6, 1.8, 1.4, 2, Color("5a6872"))
		b.kutu(.9, 8.0, -1, 1.2, 1.3, 1.4, Color("d9dee2"))
		b.kutu(0, 5.2, -9, .06, 4, .06, Color("333d46"))
		b.kutu(0, 4.8, -9, .7, .5, .7, Color("333d46"))
	)

static func lamba_havuzu() -> Mesh:
	if not _b.has("hv"):
		var p := PlaneMesh.new()
		p.size = Vector2(11, 11)
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
uniform float islak = 0.0;
varying vec3 wp;
varying vec3 orta_;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; orta_ = MODEL_MATRIX[3].xyz; }
void fragment(){
 float d = max(0.0, 1.0 - length(UV - .5) * 2.0);
 vec3 k = vec3(1.0, .72, .36) * d * d * .6;
 if (islak > 0.0) {
  // Lambanın ıslak zemindeki aynası: yansıyan bakış lamba yüksekliğinde nereye varıyor
  vec3 r = reflect(normalize(wp - CAMERA_POSITION_WORLD), vec3(0.0, 1.0, 0.0));
  vec2 v = wp.xz + r.xz / max(r.y, .05) * 4.6 - orta_.xz;
  float a = texture(doku, wp.xz * .017 + .31).g - .5 + (texture(doku, wp.xz * .013 + .31).g - .5) * .5;
  float su = mix(.25, 1.0, smoothstep(.07, .16, a));
  float u = length(v * vec2(1.0, .55));
  k += vec3(1.0, .74, .4) * (exp(-u * u * 9.0) * su * 1.7 + exp(-u * 1.5) * .13) * islak * smoothstep(0.0, .25, d);
 }
 ALBEDO = k;
}"""
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("doku", Doga.doku())
		m.set_shader_parameter("islak", 1.0)
		p.material = m
		_b.hv = p
	return _b.hv

## Barikat: 11 metre. asama 0 sağlam, 1 kırık parçalar (yol ortası açık).
## Meydan zemini: granit plak alan, koyu bordürler, ortada halkalı küp taş göbek.
static func meydan(b, bolge: int, park: bool) -> void:
	var a: Color = [Color("a8a093"), Color("9aa0a1"), Color("a3adb4")][bolge]
	yer(b, 0, 0, 51, 45, .018, Color(a, Doga.PLAK))
	var ko := Color(a.darkened(.36), Doga.TAS)
	var kr := Color(a.lerp(Color("8a5a48"), .45), Doga.KILIT)
	for i in 5: yer(b, -20 + i * 10, 0, .9, 45, .022, ko)
	for j in 5: yer(b, 0, -18 + j * 9, 51, .9, .021, ko)
	for s in [-1, 1]: for z in [-13.5, 13.5]: yer(b, s * 15, z, 9.1, 8.1, .0205, kr)
	var m := Vector2(0, -2)
	Mekan._daire(b, m, 9.8, ko, .026)
	Mekan._daire(b, m, 9.3, Color(a.lightened(.1), Doga.TAS), .029)
	Mekan._daire(b, m, 7.9, ko, .032)
	Mekan._daire(b, m, 7.6, Color(a.darkened(.12), Doga.PARKE), .035)
	Mekan._daire(b, m, 3.3, ko, .038)
	Mekan._daire(b, m, 2.9, Color(a.lerp(Color("8a5a48"), .55), Doga.PARKE), .041)
	for i in 16:
		var u := Vector2.from_angle(i * TAU / 16)
		b.kutu(m.x + u.x * 5.45, .025, m.y + u.y * 5.45, .26, .0155, 4.3, ko, 1.0, u.angle() + PI / 2)
	if bolge != 2: for s in [-1, 1]: for z in [-5.3, 5.3]: Doga.ada(b, s * 17.4, z, 12.4, 2.1)
	if park:
		for s in [-1, 1]:
			for z in [10, 19]: for x in 6: b.kutu(s * (7.2 + x * 3.4), .03, z, .1, .01, 6, Doga.renk("d6d5cb", Doga.BOYA))
	for s in [-1, 1]:
		b.kutu(s * 25.6, 0, 0, .35, .14, 46, Color("c2c2bc"))
		for i in 2: b.kutu(s * 15.8, 0, -23.7 + i * 47.4, 19.4, .14, .35, Color("c2c2bc"))

## Baskın binasının dışı. [ön kat, arka kat, duvar, söve, çatı]. Arka blok alçaktır, arkadaki ekip görünür.
const DIS := {"otel": [4, 1, "d2bd92", "f0e6d0", "7a4a3c"], "terminal": [2, 1, "aeb9c0", "e6ecef", "56646e"], "ev": [1, 1, "9c6a44", "e2d6c0", "7a3f30"], "banka": [2, 1, "c2baa8", "efe9dc", "5e6870"],
	"depo": [2, 1, "7d8f9b", "c9d2d8", "4d5a64"], "klinik": [3, 1, "dfe6e6", "ffffff", "6e8790"], "kule": [6, 1, "7b92a4", "cfdbe4", "44545f"], "konak": [2, 1, "b06f52", "f2e4cc", "6b3a2c"]}
static func dis_yukseklik(ic: String) -> float: return 2.7 + DIS.get(ic, DIS.otel)[0] * 1.85

static func _blok(b, z0: float, z1: float, kat: int, a: Array, gece: bool, on: bool, no: int) -> void:
	var W := 22.8
	var d := Color(a[2])
	var sove := Color(a[3])
	var h := 2.7 + kat * 1.85
	var m := (z0 + z1) / 2
	var D := z1 - z0
	b.kutu(0, 0, m, W, h, D, d)
	b.kutu(0, 0, m, W + .14, .5, D + .14, d.darkened(.35))
	for i in kat + 1: b.kutu(0, 2.55 + i * 1.85, m, W + .2, .14, D + .2, sove)
	b.kutu(0, h, m, W + .3, .55, D + .3, d.darkened(.1))
	yer(b, 0, m, W - .3, D - .3, h + .57, Color(a[4]).lightened(.15))
	for s in [-1, 1]: for i in kat + 1: b.kutu(s * W / 2, .5 + i * 1.85, z1, .34, 1.9, .34, sove)
	if on:
		# taş zemin kat, düşey söve şeritleri, saçak dişleri, korkuluk
		var tas := d.lerp(Color("8a8378"), .55)
		b.kutu(0, .5, m, W + .08, 2.0, D + .08, tas)
		for q in 5: b.kutu(0, .8 + q * .4, m, W + .11, .03, D + .11, tas.darkened(.25))
		for j in 11: b.kutu(-11.22 + j * 2.245, 2.6, z1 + .04, .2, h - 2.6, .14, sove.darkened(.05))
		for j in 32: b.kutu(-11.2 + j * .72, h - .2, z1 + .12, .24, .2, .2, sove.darkened(.1))
		b.kutu(0, h + .5, z1 + .02, W + .5, .12, .5, sove)
		for s in [-1, 1]: b.kutu(s * (W / 2 - .4), h + .55, z1 - .3, .7, .5, .7, sove)
	for i in range(0, kat + 1):
		var y := .75 + i * 1.85 + (.1 if i else 0.0)
		for j in int(D / 2.1): _pen_yan(b, 0 + W / 2, y, z0 + 1.2 + j * 2.1, 1.1, 1.15, 1, gece and (i * 5 + j + no) % 4 < 2, sove)
		for j in int(D / 2.1): _pen_yan(b, -W / 2, y, z0 + 1.2 + j * 2.1, 1.1, 1.15, -1, gece and (i * 3 + j + no) % 4 < 2, sove)
		if on:
			for j in 10:
				var x := -10.1 + j * 2.245
				if i == 0 and absf(x) < 3.6: continue
				_pen(b, x, y, z1, 1.25, 1.2, 1, gece and (i * 7 + j * 3) % 5 < 2, sove)
		if not on or i > 1:
			for j in 10:
				var x := -10.1 + j * 2.245
				if i == 0 and absf(x) < 1.9: continue
				_pen(b, x, y, z0, 1.1, 1.1, -1, gece and (i * 5 + j * 3) % 5 < 2, sove)

static func dis_cephe(b, ic: String, gece: bool, kar: bool) -> void:
	var a: Array = DIS.get(ic, DIS.otel)
	var sove := Color(a[3])
	var kat: int = a[0]
	var H := dis_yukseklik(ic)
	var on := 2.3
	# bahçe ve otopark
	b.kutu(0, 0, -7, 33, .06, 29, Doga.renk("6f7f47", Doga.CIM) if not kar else Color("d5dfe6"))
	b.kutu(0, .01, -7.2, 27.5, .08, 23.6, Doga.renk("a39c90", Doga.TAS))
	b.kutu(0, .01, 8.2, 7.4, .08, 8.6, Doga.renk("a7a093", Doga.TAS))
	for s in [-1, 1]:
		for i in 4: b.kutu(s * 22.6, .02, -14.6 + i * 4.4, 6.2, .02, .14, Color("d8d7cd"))
		for i in 6: b.kutu(s * (4.9 + i * 1.9), .08, 4.6, 1.5, .62, .7, Color("4f6b35") if not kar else Color("e6eef3"), .86)
	_blok(b, -16.4, -8.5, a[1], a, gece, false, 3)
	_blok(b, -8.6, on, kat, a, gece, true, 1)
	# arka çıkış ve yan yangın kapıları
	for k in [[0, -16.45, 0], [-11.45, -7, 1], [11.45, -7, 1]]:
		b.kutu(k[0], .06, k[1], 1.5 if k[2] == 0 else .16, 2.1, .16 if k[2] == 0 else 1.5, Color("8d3a34"))
		b.k = 2
		b.kutu(k[0], 2.3, k[1], .8 if k[2] == 0 else .2, .24, .2 if k[2] == 0 else .8, Color("49d17a"))
		b.k = 0
	# giriş: basamak, cam kapı, saçak
	b.kutu(0, .06, on + 1.2, 6.6, .12, 2.5, sove.darkened(.15))
	b.kutu(0, .18, on + .9, 6.0, .1, 1.8, sove)
	b.kutu(0, .28, on + .02, 6.2, 2.2, .16, sove)
	b.k = 2 if gece else 1
	for i in 4: b.kutu(-2.16 + i * 1.44, .32, on + .1, 1.3, 1.95, .08, ISIK if gece else CAM2)
	b.k = 0
	for i in 5: b.kutu(-2.88 + i * 1.44, .3, on + .15, .09, 2.0, .08, Color("2c3640"))
	b.kutu(0, 2.5, on + 1.4, 7.0, .3, 2.8, Color(a[4]))
	b.kutu(0, 2.45, on + 2.78, 7.1, .5, .1, Color(a[4]).darkened(.25))
	# saçak altı ışıklar, saksılar, yol lambaları, merdiven korkuluğu
	b.k = 2
	for i in 6: b.kutu(-2.75 + i * 1.1, 2.46, on + 1.6, .3, .05, .3, Color("ffe2a8"))
	for s in [-1, 1]: b.kutu(s * 3.42, 1.55, on + .2, .16, .36, .16, Color("ffd890"))
	b.k = 0
	for s in [-1, 1]:
		for z in [on + 2.9, on + 5.4]:
			b.kutu(s * 4.1, .08, z, .75, .55, .75, Color("6d655a"), 1.12)
			b.koni(s * 4.1, .6, z, .46, 1.25, Color("3f6b35") if not kar else Color("dbe6ec"), 7)
		b.kutu(s * 6.3, .05, 9.6, .14, 3.2, .14, Color("2f3a44"))
		b.kutu(s * 6.3, 3.2, 9.6, .5, .1, .5, Color("2f3a44"))
		b.k = 2 if gece else 0
		b.kutu(s * 6.3, 2.85, 9.6, .34, .36, .34, Color("ffe2a8") if gece else Color("e8e6da"))
		b.k = 0
	for s in [-1, 1]:
		b.koni(s * 3.0, .1, on + 2.4, .18, 2.4, sove, 8)
		b.kutu(s * 3.0, .1, on + 2.4, .24, 2.4, .24, sove)
	match ic:
		"otel":
			b.kutu(0, .3, on + 1.6, 1.9, .02, 3.6, Color("9a2c2f"))
			for i in range(1, kat + 1):
				for j in 10:
					if (j + i) % 2: continue
					var x := -10.1 + j * 2.245
					var y := .4 + i * 1.85
					b.kutu(x, y, on + .5, 1.9, .1, 1.0, sove)
					b.k = 1
					b.kutu(x, y + .1, on + .97, 1.9, .52, .05, Color("8fb4c4"))
					b.k = 0
					b.kutu(x, y + .62, on + .97, 1.96, .06, .09, Color("4c5862"))
					for s in [-1, 1]: b.kutu(x + s * .95, y + .1, on + .5, .06, .58, 1.0, Color("4c5862"))
					if (i + j) % 3 == 0:
						b.kutu(x - .5, y + .1, on + .45, .4, .4, .4, Color("a8794c"))
						b.kutu(x + .35, y + .1, on + .4, .55, .3, .5, Color("e6ddca"))
			# dikey ışıklı tabela
			b.kutu(11.75, 4.2, on - .4, .7, H - 5.0, .3, Color("5c2424"))
			b.k = 2
			for i in 5: b.kutu(12.12, 4.6 + i * (H - 6.0) / 5.0, on - .4, .04, .8, .2, Color("ffcf7a"))
			b.k = 0
			for i in 5: b.kutu(-4.4 + i * 2.2, 2.8, on + 2.7, .05, 1.8, .05, Color("cfd6da"))
			for i in 5: b.kutu(-4.4 + i * 2.2 + .42, 3.9, on + 2.7, .8, .55, .03, [Color("d8342f"), Color("2f7fe0"), Color("e0a92f"), Color("2f9c68"), Color("d8342f")][i])
			if not kar:
				b.kutu(-19.6, .02, -14.0, 1.0, .02, 1.0, sove)
		"klinik":
			for w in [[1.7, .5], [.5, 1.7]]: b.kutu(-8.4, H - 1.4 - w[1] / 2, on + .1, w[0], w[1], .1, Color("d8342f"))
		"banka": for i in 6: b.kutu(-10.6 + i * 1.6 + (11.6 if i > 2 else 0.0), .5, on + .3, .5, H - .9, .5, sove)
		"depo": for s in [-1, 1]: for i in 7: b.kutu(s * 7.6, .4 + i * .32, on + .1, 4.6, .24, .1, Color("5d7080") if i % 2 else Color("6c8090"))
		"kule":
			for i in 7: b.kutu(-10.2 + i * 3.4, 2.7, on + .16, .3, H - 2.7, .3, sove)
			b.kutu(0, H + .5, -3, 6, 1.4, 5, Color(a[2]).darkened(.15))
			b.kutu(0, H + 1.9, -3, .12, 3.4, .12, Color("c8332e"))
		"terminal": for i in 3: b.kutu(0, 2.85, on + 3.2 + i * .02, 20, .16, 2.4, Color("dfe6ea"))
	if ic in ["ev", "konak"]:
		var r := Color(a[4]) if not kar else Color("dde7ee")
		for z in [[-8.9, on + .7]]:
			var A := Vector3(-12.2, H + .1, z[1])
			var B := Vector3(12.2, H + .1, z[1])
			var C := Vector3(12.2, H + .1, z[0])
			var E := Vector3(-12.2, H + .1, z[0])
			var M := Vector3(-8.5, H + 2.3, (z[0] + z[1]) / 2)
			var N := Vector3(8.5, H + 2.3, (z[0] + z[1]) / 2)
			b.yuz(M, N, B, A, r)
			b.yuz(N, M, E, C, r.darkened(.12))
			b.yuz(N, C, B, B, r.darkened(.06))
			b.yuz(M, A, E, E, r.darkened(.06))
	else:
		for i in 4: b.kutu(-8.0 + i * 5.2, H + .55, -4.5, 1.7, .8, 1.3, Color("9aa6ae"))
		for i in 3: b.kutu(-7.5 + i * 7, 5.1, -12.5, 1.6, .7, 1.4, Color("9aa6ae"))

## Kat planı: dört oda, koridor, dış duvarlar, oda adına göre eşya.
static func kat_plani(b, ic: String, odalar: Array, delik := [false, false, false, false]) -> void:
	var dis: Color = {"ev": Color("8a5a38"), "banka": Color("b9b2a2"), "depo": Color("7d8c96"), "otel": Color("c4a878"), "klinik": Color("d3dcdc"), "kule": Color("6f8496"), "konak": Color("a8674a")}.get(ic, Color("c4a878"))
	var duvar := Color("d9d3c4")
	var kes := Color("5a6470")
	# bahçe, kaldırım, kapı önü
	b.kutu(0, 0, -7, 31, .05, 27, Color("8c9a86") if ic in ["ev", "otel", "konak"] else Color("8d969b"))
	b.kutu(0, .02, 7.6, 5.2, .05, 9.5, Color("a7a093"))
	b.kutu(0, 0, -7, 24, .1, 20, Color("6d7880"))
	for i in 7: b.kutu(0, .1, -15.4 + i * 2.7, 4.3, .02, 2.6, Color("8f8878") if i % 2 else Color("857e6f"))
	b.kutu(0, .12, -6.6, 1.7, .02, 17.4, Color("8a3f3a") if ic == "otel" else Color("77808a"))
	if ic in ["otel", "konak", "ev"]: for s in [-1, 1]: b.kutu(s * .74, .125, -6.6, .08, .02, 17.2, Color("d0a85a"))
	# koridor sonu: asansör, merdiven, bitki, yangın tüpü
	b.kutu(-1.0, .1, -15.75, 1.5, 1.32, .2, Color("9aa5ad"))
	b.kutu(-1.0, .1, -15.62, .05, 1.2, .06, Color("4a555e"))
	b.k = 2
	b.kutu(-1.0, 1.28, -15.6, .4, .12, .05, Color("ff9a4a"))
	b.kutu(0, 1.3, -15.8, .5, .16, .06, Color("49d17a"))
	b.k = 0
	for q in 5: b.kutu(1.15, .1, -15.55 + q * .32, 1.5, 1.1 - q * .2, .32, Color("b3aa98").darkened(.04 * q))
	for s in [-1, 1]:
		b.kutu(s * 1.95, .1, -7.0, .5, .42, .5, Color("7a6a58"), 1.12)
		b.koni(s * 1.95, .5, -7.0, .4, .95, Color("4f8a3c"), 7)
	b.kutu(2.15, .5, 1.2, .16, .5, .18, Color("c8332e"))
	var zemin := [Color("a5b0a8"), Color("b08a5e"), Color("8fa3a8"), Color("a08a94")]
	for i in 4:
		var p := Vector2(-6.8 if i % 2 == 0 else 6.8, -11.5 if i < 2 else -2.5)
		var s := signf(p.x)
		var z: Color = zemin[i] if ic != "depo" else Color("8b9296")
		b.kutu(p.x, .1, p.y, 8.5, .03, 8.6, z)
		var ad := String(odalar[i]).to_lower()
		if ic in ["otel", "ev", "konak"] and not ["mutfak", "kiler", "depo"].any(func(x): return ad.contains(x)):
			# şaşırtmalı parke
			for j in 14:
				b.kutu(p.x, .115, p.y - 4.05 + j * .62, 8.5, .02, .03, z.darkened(.2))
				for q in 4: b.kutu(p.x - 3.6 + q * 2.1 + (j % 3) * .6, .118, p.y - 3.74 + j * .62, 1.9, .018, .56, z.lightened(.05 * ((j * 3 + q) % 3)))
		else:
			for j in 6: for q in 6: if (j + q) % 2: b.kutu(p.x - 3.54 + q * 1.42, .118, p.y - 3.58 + j * 1.43, 1.42, .018, 1.43, z.darkened(.09))
		# süpürgelik ve duvar şeridi, aplik, tablo
		var arka := -15.86 if i < 2 else -6.83
		b.kutu(p.x, .1, arka, 8.4, .16, .06, Color("6d5a48"))
		b.kutu(p.x, .1, arka - .03, 8.4, 1.3, .04, [Color("c9b48a"), Color("a9bdb5"), Color("c6a69a"), Color("aab6c9")][i])
		for q in 2:
			b.kutu(p.x - 1.7 + q * 3.4, .78, arka + .03, .95, .5, .05, Color("5a3f2a"))
			b.kutu(p.x - 1.7 + q * 3.4, .83, arka + .06, .8, .4, .03, [Color("3f7a8c"), Color("c98a3f"), Color("6f8f4a"), Color("a8504a")][(i + q) % 4])
		b.k = 2
		b.kutu(p.x, 1.0, arka + .05, .22, .26, .14, Color("ffdc98"))
		b.kutu(s * 2.66, 1.0, p.y + 2.2, .1, .24, .2, Color("ffdc98"))
		b.kutu(s * 2.24, 1.0, p.y + 2.2, .1, .24, .2, Color("ffdc98"))
		b.k = 0
		# iç duvarlar, üstlerinde koyu kesit
		for y in [-3.0, 3.0]:
			b.kutu(s * 2.45, .1, p.y + y, .3, 1.35, 2.9, duvar)
			b.kutu(s * 2.45, 1.45, p.y + y, .34, .06, 2.94, kes)
		if i < 2: continue
		b.kutu(s * 6.8, .1, -7.0, 8.7, 1.35, .3, duvar)
		b.kutu(s * 6.8, 1.45, -7.0, 8.7, .06, .34, kes)
	# dış duvar ve pencereler
	for s in [-1, 1]:
		var bas := -16.2
		for i in [0, 2, -1]:
			# patlatılan duvarda iki metrelik gedik ve moloz
			var kr: bool = i >= 0 and delik[i + (1 if s > 0 else 0)]
			if i >= 0 and not kr: continue
			var bit: float = 2.2 if i < 0 else (-11.5 if i == 0 else -2.5) - 1.05
			b.kutu(s * 11.2, .1, (bas + bit) / 2, .45, 1.35, bit - bas, dis)
			b.kutu(s * 11.2, 1.45, (bas + bit) / 2, .5, .07, bit - bas, kes)
			bas = bit + 2.1
			if kr: for j in 9: b.kutu(s * (11.2 - .9 + (j * 37 % 19) * .11), .1, bit + .2 + (j * 53 % 17) * .1, .3 + (j % 3) * .14, .14 + (j % 4) * .08, .3, dis.darkened(.1 + .08 * (j % 3)), 1.0, j * .7)
		for z in [-13.4, -9.7, -4.4, -.8]:
			b.k = 1
			b.kutu(s * 11.2, .7, z, .5, .62, 1.7, Color("5f9dbf"))
			b.k = 0
		b.kutu(s * 6.85, .1, 2.0, 9.0, 1.0, .4, dis)
		b.kutu(s * 6.85, 1.1, 2.0, 9.0, .07, .45, kes)
		for x in [4.6, 8.6]:
			b.k = 1
			b.kutu(s * x, .5, 2.0, 1.8, .5, .46, Color("5f9dbf"))
			b.k = 0
	b.kutu(0, .1, -16.1, 22.8, 1.35, .45, dis)
	b.kutu(0, 1.45, -16.1, 22.9, .07, .5, kes)
	for i in 4:
		var yer_ := Vector2(-6.8 if i % 2 == 0 else 6.8, -11.5 if i < 2 else -2.5)
		_esya(b, String(odalar[i]).to_lower(), yer_, i)
		Konak.oda(b, ic, String(odalar[i]).to_lower(), yer_, i)

static func _esya(b, ad: String, p: Vector2, no: int) -> void:
	var s := signf(p.x)
	var ah := Color("7d5535")
	var var_ := func(l: Array) -> bool: return l.any(func(x): return ad.contains(x))
	var dis: float = p.x + s * 3.3      # dış duvar yanı
	if var_.call(["mutfak", "kafe", "kiler"]):
		b.kutu(p.x, .13, p.y - 3.7, 6.4, .85, .9, Color("c7ccd0"))
		b.kutu(p.x, .98, p.y - 3.7, 6.5, .07, 1.0, Color("5a6470"))
		for j in 3: b.kutu(p.x - 2 + j * 1.9, 1.05, p.y - 3.7, .6, .12, .5, Color("2f3a44"))
		b.kutu(dis, .13, p.y + 2.6, 1.1, 1.4, 1.1, Color("dfe4e6"))
	elif var_.call(["ofis", "gişe", "danışma", "kontrol", "müdür", "radyo", "kasa"]):
		for j in 2:
			b.kutu(p.x - 1.6 + j * 3.2, .13, p.y - 3.4, 2.2, .75, .9, ah)
			b.kutu(p.x - 1.6 + j * 3.2, .88, p.y - 3.5, .8, .5, .08, Color("26313b"))
		b.kutu(dis, .13, p.y + 1.6, .7, 1.3, 3.0, Color("6a7680"))
		if ad.contains("kasa"): b.kutu(dis - s * .3, .13, p.y - 1.4, 1.5, 1.5, 1.5, Color("4a5560"))
	elif var_.call(["depo", "bagaj", "arşiv", "ambar", "sevkiyat", "soğuk", "ahır"]):
		for j in 6: b.kutu(p.x - 3 + (j % 3) * 2.6, .13, p.y - 3.6 + (j / 3) * .3, 1.5, .8 + (j % 2) * .5, 1.2, [Color("a27a4c"), Color("8a6238"), Color("5f7a86")][j % 3], .97, .1 * (j % 3))
		b.kutu(dis, .13, p.y + 2.4, 1.3, 1.0, 1.6, Color("a27a4c"))
	elif var_.call(["salon", "lobi", "bekleme", "oturma"]):
		b.kutu(p.x, .13, p.y - 3.6, 3.6, .45, 1.0, Color("3f6f7a"))
		b.kutu(p.x, .58, p.y - 4.0, 3.6, .45, .25, Color("356069"))
		b.kutu(p.x, .13, p.y - 1.9, 3.8, .02, 2.2, Color("9a4a42"))
		b.kutu(p.x, .15, p.y - 2.1, 1.4, .35, .7, ah)
		for q in [-1, 1]:
			b.kutu(p.x + q * 2.7, .13, p.y - 2.9, 1.0, .42, 1.0, Color("a8794c"))
			b.kutu(p.x + q * 3.1, .55, p.y - 2.9, .2, .4, 1.0, Color("8f653d"))
			b.kutu(p.x + q * 1.0, .58, p.y - 3.65, .5, .26, .3, Color("d9a24a"))
		b.kutu(dis, .13, p.y - .6, .6, .9, 2.2, Color("5a4030"))
		b.kutu(dis - s * .2, 1.03, p.y - .6, .3, .3, .5, Color("2a333c"))
		b.kutu(dis, .13, p.y + 2.6, .8, .5, .8, Color("a39b8c"))
		b.koni(dis, .6, p.y + 2.6, .55, 1.1, Color("4f8a3c"), 6)
	elif var_.call(["teras"]):
		for j in 3:
			b.kutu(p.x - 2.4 + j * 2.4, .13, p.y - 3.2, .9, .6, .9, Color("d8d2c2"))
			b.koni(p.x - 2.4 + j * 2.4, 1.2, p.y - 3.2, 1.0, .5, Color(TENTE[j]), 8)
	else:
		# yatak odası
		for j in 2:
			b.kutu(p.x - 1.9 + j * 3.6, .13, p.y - 3.1, 1.6, .4, 2.1, ah)
			b.kutu(p.x - 1.9 + j * 3.6, .5, p.y - 2.9, 1.5, .16, 1.7, Color("4f7590") if no % 2 else Color("a85a4a"))
			b.kutu(p.x - 1.9 + j * 3.6, .55, p.y - 3.8, 1.2, .16, .5, Color("e2ddd0"))
			b.kutu(p.x - 1.9 + j * 3.6, .13, p.y - 4.18, 1.8, .95, .12, ah.darkened(.2))
			b.kutu(p.x - 1.9 + j * 3.6, .665, p.y - 2.45, 1.52, .02, .5, Color("e8e2d2"))
			b.kutu(p.x - .72 + j * 3.6, .13, p.y - 3.85, .5, .5, .5, ah.darkened(.1))
			b.koni(p.x - .72 + j * 3.6, .85, p.y - 3.85, .2, .28, Color("f0dcae"), 8)
			b.kutu(p.x - .72 + j * 3.6, .63, p.y - 3.85, .06, .24, .06, Color("4a3a2c"))
		b.kutu(p.x + s * .2, .125, p.y - .6, 3.4, .02, 2.0, Color("7a4a52") if no % 2 else Color("4a6274"))
		b.kutu(p.x + s * .2, .13, p.y - .6, 3.0, .02, 1.6, Color("93606a") if no % 2 else Color("5f7a8e"))
		b.kutu(dis, .13, p.y + 2.2, .8, 1.35, 2.0, ah.darkened(.15))
