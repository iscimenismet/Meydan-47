class_name OpYeri
## Silahlı olay mekânları. Hepsi sokağın dışında, kapalı bir avluda ya da arazide geçer.
## Şüpheliler SIPER noktalarındaki eşyaların arkasında durur; güney yarısı tim ve zırhlı için boştur.

const VERI := ["santiye", "hurda", "fabrika", "depo", "otopark", "ciftlik", "dagev", "banka"]
## Olay noktasına göre siper eşyalarının yeri. Şüpheli bir metre arkasında durur.
const SIPER := [Vector2(-4.4, 1.0), Vector2(4.4, 1.0), Vector2(-1.5, 2.6), Vector2(1.7, -1.0), Vector2(-6.4, -1.8), Vector2(6.4, -1.8), Vector2(-3.4, -3.4), Vector2(3.9, -4.2)]

static func _yaz(b, x: float, z: float, w: float, l: float, y: float, r: Color) -> void: Sehir.yer(b, x, z, w, l, y, r)

# --- Zemin -------------------------------------------------------------------

static func zemin(b, m: String, kar: bool) -> void:
	var boya := Doga.renk("d8d7cd", Doga.BOYA)
	var sari := Doga.renk("e0b83a", Doga.BOYA)
	var rs := RandomNumberGenerator.new()
	rs.seed = m.hash()
	match m:
		"santiye", "hurda":
			for i in 26: _yaz(b, rs.randf_range(-22, 22), rs.randf_range(-22, 18), rs.randf_range(1.5, 5), rs.randf_range(1.2, 3.4), .0195 + i * .0002, Doga.renk(["7c6a4c", "93805e", "6d5d45", "8a7a62"][i % 4] if not kar else "a9b0b2", Doga.ASFALT))
			for s in [-1, 1]:      # kamyon izleri
				for i in 20: _yaz(b, s * 1.1 + sin(i * .35) * 1.2, -20 + i * 2.1, .5, 2.2, .026, Doga.renk("5f513b", Doga.ASFALT))
			for i in 5: _yaz(b, rs.randf_range(-18, 18), rs.randf_range(-8, 14), rs.randf_range(1.2, 2.4), rs.randf_range(.8, 1.5), .028, Doga.renk("4c4a47", Doga.ASFALT))
		"fabrika":
			for i in 7: for j in 6: _yaz(b, -22 + i * 7.3, -20 + j * 7.4, 7.1, 7.2, .0195, Doga.renk("84807a" if (i + j) % 2 else "7b7771", Doga.TAS))
			for i in 34: _yaz(b, rs.randf_range(-24, 24), rs.randf_range(-22, 19), rs.randf_range(.3, 1.6), rs.randf_range(.2, .7), .024, Doga.renk("5f7040", Doga.CIM))
			for i in 7: _yaz(b, rs.randf_range(-20, 20), rs.randf_range(-16, 12), rs.randf_range(1.0, 3.0), rs.randf_range(.8, 1.8), .0245, Doga.renk("4a4541", Doga.ASFALT))
			for s in [-1, 1]: _yaz(b, s * .75 + 13, -4, .13, 40, .03, Color("7a5a48"))
			for i in 27: _yaz(b, 13, -23 + i * 1.45, 2.4, .3, .027, Doga.renk("5a4a3a", Doga.TAS))
		"depo":
			for i in 11: _yaz(b, -23 + i * 4.6, -17.6, .16, 7.0, .025, sari)
			for i in 22: _yaz(b, -23 + i * 2.2, -7.0, 1.2, .4, .025, sari if i % 2 else Doga.renk("2a2f34", Doga.BOYA))
			for s in [-1, 1]: _yaz(b, s * 7.4, 6, .18, 24, .025, boya)
			for i in 6: _yaz(b, 0, -4 + i * 4.2, .2, 2.2, .025, boya)
			for i in 6: _yaz(b, rs.randf_range(-20, 20), rs.randf_range(-15, 12), 2.2, 1.6, .0235, Doga.renk("55585a", Doga.ASFALT))
		"otopark":
			for z in [-19.5, -10.5]: for i in 18: _yaz(b, -23.8 + i * 2.8, z, .12, 4.8, .025, boya)
			for z in [-15.2]: for i in 9: _yaz(b, -22 + i * 5.4, z, 2.4, .16, .025, sari)
			for i in 12: _yaz(b, -23.8 + i * 4.3, -7.6, 2.0, .3, .026, sari if i % 2 else Doga.renk("2a2f34", Doga.BOYA))
			for s in [-1, 1]: for i in 6: _yaz(b, s * 18, -2 + i * 2.9, 5.0, .12, .025, boya)
		"ciftlik", "dagev":
			var t := Doga.renk("8d7a5a" if not kar else "aab0b0", Doga.TAS)
			for i in 24: _yaz(b, sin(i * .3) * 1.0, -20 + i * 1.8, 6.0 + sin(i * 1.3) * .8, 1.9, .023 + i * .0001, t)
			_yaz(b, 0, -13, 21, 10, .0225, t)
			for i in 9: if not kar or i % 3 == 0: _yaz(b, -19.5 + (i % 3) * .1, 1 + i * 1.6, 9.0, .5, .024, Doga.renk("6b5a3e", Doga.TAS))
		"banka":
			for i in 17: _yaz(b, -24 + i * 3, -13, .1, 20, .021, Doga.renk("8b8478", Doga.TAS))
			for j in 7: _yaz(b, 0, -22 + j * 3, 51, .1, .022, Doga.renk("8b8478", Doga.TAS))
			_yaz(b, 0, -20.2, 12, 5, .024, Doga.renk("6f6a66", Doga.TAS))
			for s in [-1, 1]: for i in 6: _yaz(b, s * (10 + i * 2.7), 1.2, .12, 5, .025, boya)

# --- Eşya --------------------------------------------------------------------

static func _varil(b, x: float, z: float, r: Color, y := 0.0) -> void:
	for a in 2: b.kutu(x, y, z, .56, .92, .56, r if a else r.darkened(.08), 1.0, a * PI / 4)
	for h in [.28, .62]: for a in 2: b.kutu(x, y + h, z, .6, .05, .6, r.darkened(.3), 1.0, a * PI / 4)

static func _beton(b, x: float, z: float, w := 2.6, aci := 0.0) -> void:
	b.kutu(x, 0, z, w, .28, .8, Color("a8a79f"), 1.0, aci)
	b.kutu(x, .28, z, w, .85, .52, Color("b8b7ae"), .82, aci)

static func _lastik(b, x: float, z: float, n: int) -> void:
	for y in n:
		for a in 2: b.kutu(x, y * .26, z, .74, .25, .74, Color("1d2024") if y % 2 else Color("26292e"), .94, a * PI / 4 + y * .2)
	b.kutu(x, n * .26, z, .36, .01, .36, Color("0d0f12"))

static func _kasa(b, x: float, z: float, o: float, y := 0.0, aci := 0.0) -> void:
	b.kutu(x, y, z, o, o * .8, o, Color("a07a4a"), 1.0, aci)
	for h in [0.0, .66]: b.kutu(x, y + h * o, z, o + .05, o * .14, o + .05, Color("7d5c35"), 1.0, aci)

static func _balya(b, x: float, z: float, y := 0.0, aci := 0.0) -> void:
	b.kutu(x, y, z, 1.25, .58, .72, Color("cfae5e") if int(x * 10 + y * 7) % 2 else Color("c29f50"), 1.0, aci)
	for s in [-.3, .3]: b.kutu(x + s * cos(aci), y, z + s * sin(aci), .05, .6, .74, Color("8a6a34"), 1.0, aci)

static func _ezik(b, x: float, y: float, z: float, r: Color, aci := 0.0) -> void:
	b.kutu(x, y, z, 2.9, .34, 1.6, r.darkened(.25), 1.0, aci)
	b.kutu(x, y + .3, z, 2.7, .3, 1.5, r, .95, aci)
	b.kutu(x, y + .58, z, 1.6, .1, 1.3, Color("2a2f34"), .9, aci)

static func _hurda_araba(b, x: float, z: float, r: Color) -> void:
	b.kutu(x, .12, z, 4.0, .62, 1.7, r)
	b.kutu(x + .2, .74, z, 2.1, .46, 1.5, Color("1b2026"), .82)
	b.kutu(x - 1.5, .74, z, .9, .06, 1.4, Color("5b3a2a"))
	for s in [-1.2, 1.25]: b.kutu(x + s, 0, z, .5, .4, 1.74, Color("14171b"))
	b.kutu(x + .9, .3, z + .86, .9, .3, .03, Color("6d4630"))

## Olay noktasındaki siperler. Mekâna göre eşya değişir, boy ve yer aynı kalır.
static func siperler(b, m: String, o: Vector2) -> void:
	for i in SIPER.size():
		var x: float = o.x + SIPER[i].x
		var z: float = o.y + SIPER[i].y
		match m:
			"santiye":
				match i % 4:
					0: # tuğla paleti
						b.kutu(x, 0, z, 2.3, .14, 1.0, Color("9a7348"))
						for y in 4: for k in 4: b.kutu(x - .84 + k * .56, .14 + y * .25, z, .53, .23, .95, Color("b5593c") if (k + y) % 2 else Color("a34c32"))
					1: _beton(b, x, z)
					2: # çimento torbaları
						for y in 4: for k in 3: b.kutu(x - .8 + k * .8 + (.12 if y % 2 else 0.0), y * .27, z, .76, .25, .85, Color("c9c5b8") if (k + y) % 2 else Color("b7b2a4"), .94)
					3: # beton boru
						for k in 2:
							for a in 2: b.kutu(x - .6 + k * 1.2, 0, z, 1.05, 1.15, 1.05, Color("a3a29b"), 1.0, a * PI / 4)
							b.kutu(x - .6 + k * 1.2, 1.15, z, .62, .01, .62, Color("2c2d2f"), 1.0, PI / 8)
			"hurda":
				match i % 4:
					0: for y in 2: _ezik(b, x, y * .62, z, Color(["8c4a3a", "4c6a7c", "8a7a48", "6a6f74"][(i + y) % 4]), .05 * (y * 2 - 1))
					1: _hurda_araba(b, x, z, Color("6d4f43"))
					2: for k in 3: _lastik(b, x - .8 + k * .8, z, 4 + (k + 1) % 2)
					3: for k in 3: _varil(b, x - .68 + k * .68, z + (k % 2) * .12, Color(["8a4a2c", "3f6a86", "7a7f45"][k]))
			"ciftlik", "dagev":
				match i % 4:
					0: 
						for k in 2: _balya(b, x - .64 + k * 1.28, z)
						for k in 2: _balya(b, x - .5 + k * 1.1, z, .58, .06)
					1: for k in 9: for y in 3: b.koni(x - 1.2 + k * .3, y * .34, z, .22, .34, Color("8d8a80").darkened(.06 * ((k + y) % 4)), 5)
					2: # odun istifi
						for y in 4: for k in 6 - y % 2: b.kutu(x - .95 + k * .38 + (.19 if y % 2 else 0.0), y * .27, z, .32, .26, 1.0, Color("7a5638") if (k + y) % 2 else Color("8f6a45"))
						for s in [-1, 1]: b.kutu(x + s * 1.2, 0, z, .1, 1.3, .1, Color("5a3f28"))
					3: # su yalağı ve çuvallar
						b.kutu(x, 0, z, 2.2, .75, .8, Color("9a978d"))
						b.kutu(x, .75, z, 1.9, .02, .55, Color("4d6f7c"))
						b.kutu(x + .6, .76, z, .8, .3, .6, Color("b7a27a"), .85)
				if i % 4 == 1: b.kutu(x, 0, z, 2.6, 1.02, .55, Color("85827a"), .95)
			"otopark":
				if i % 4 == 2:
					b.kutu(x, 0, z, 1.0, 3.0, 1.0, Color("b9b8b0"))
					b.kutu(x, 0, z, 1.04, 1.0, 1.04, Color("e0b83a"))
					for k in 2: b.kutu(x, .2 + k * .4, z, 1.06, .16, 1.06, Color("22262b"))
				elif i % 4 == 3: _beton(b, x, z)
				else: Mekan._araba(b, Vector3(x, 0, z + .15), Color(["a33a34", "e4e6e8", "2f4f74", "5e6468", "c9a23a"][i % 5]))
			"banka":
				match i % 4:
					0: # beton çiçeklik
						b.kutu(x, 0, z, 2.5, .8, 1.0, Color("b3ac9e"))
						b.kutu(x, .8, z, 2.2, .3, .75, Color("5f7a3f"), .85)
					1: _beton(b, x, z)
					2: Mekan._araba(b, Vector3(x, 0, z + .15), Color("2f4f74") if i > 3 else Color("e4e6e8"))
					3: # gazete büfesi tezgâhı
						b.kutu(x, 0, z, 2.3, 1.1, .9, Color("2b5a4a"))
						b.kutu(x, 1.1, z, 2.5, .08, 1.1, Color("e9edf0"))
						for k in 5: b.kutu(x - .9 + k * .45, .25, z + .47, .36, .6, .03, Color(["f4f7fb", "e0b83a", "d8342f"][k % 3]))
			_:
				match i % 4:
					0: for k in 2: Mekan._palet(b, Vector2(x - .78 + k * 1.56, z), 2, i + k)
					1: _beton(b, x, z)
					2:
						_kasa(b, x - .62, z, 1.15)
						_kasa(b, x + .6, z, 1.05, 0.0, .12)
						_kasa(b, x - .1, z, .7, .9, .3)
					3: for k in 3: _varil(b, x - .7 + k * .7, z + (k % 2) * .1, Color("3f6a86") if k % 2 else Color("b0532e"))

## Oluklu sac çit; kapı açıklığı ortada kalır.
static func _sac(b, x0: float, x1: float, z: float, r: Color, h := 2.3) -> void:
	var n := int(absf(x1 - x0) / .62)
	for i in n:
		var x := x0 + (i + .5) * (x1 - x0) / n
		b.kutu(x, .08, z, .6, h, .08 if i % 2 else .15, r.darkened(.05 * (i % 3)))
		if i % 4 == 0: b.kutu(x, 0, z - .15, .12, h + .2, .12, Color("5a5f64"))
static func _sac_yan(b, x: float, z0: float, z1: float, r: Color, h := 2.3) -> void:
	var n := int(absf(z1 - z0) / .62)
	for i in n: b.kutu(x, .08, z0 + (i + .5) * (z1 - z0) / n, .08 if i % 2 else .15, h, .6, r.darkened(.05 * (i % 3)))

static func _forklift(b, x: float, z: float) -> void:
	b.kutu(x, .25, z, 1.2, .75, 1.9, Color("e0a52a"))
	b.kutu(x, 1.0, z + .55, 1.1, .5, .7, Color("33383d"))
	for s in [-1, 1]:
		b.kutu(x + s * .52, 1.0, z + .3, .08, 1.2, .08, Color("22262b"))
		b.kutu(x + s * .3, 0, z - 1.1, .1, 2.5, .12, Color("4a5056"))
		b.kutu(x + s * .3, .1, z - 1.7, .14, .06, 1.1, Color("7d858b"))
		for k in [-.6, .65]: b.kutu(x + s * .6, 0, z + k, .22, .5, .5, Color("16191e"))
	b.kutu(x, 2.2, z + .1, 1.2, .08, 1.3, Color("22262b"))

static func _tir(b, x: float, z: float, r: Color) -> void:
	b.kutu(x, 1.05, z, 2.5, 2.7, 9.0, r)
	for i in 14: b.kutu(x, 1.15, z - 4.2 + i * .64, 2.56, 2.5, .08, r.darkened(.1))
	b.kutu(x, .7, z, 1.1, .35, 8.6, Color("2a2f34"))
	for s in [-1, 1]: for k in [2.2, 3.4]: b.kutu(x + s * .95, 0, z - k, .45, .95, .95, Color("16191e"))
	for s in [-1, 1]: b.kutu(x + s * .8, 0, z + 3.2, .14, 1.0, .14, Color("4a5056"))

static func _pencere(b, x: float, y: float, z: float, w: float, h: float, gece: bool, i: int) -> void:
	b.kutu(x, y - .12, z, w + .3, h + .24, .1, Color("5a5148"))
	for p in 3: for q in 2:
		var kirik: bool = (i * 5 + p * 3 + q) % 4 == 0
		b.k = 1 if not kirik else 0
		b.kutu(x - w / 2 + (p + .5) * w / 3, y + q * h / 2, z + .06, w / 3 - .08, h / 2 - .08, .03, Color("16191c") if kirik else Color("5d7780") if not gece else Color("33434c"))
	b.k = 0

# --- Yapılar -----------------------------------------------------------------

static func kur(s, m: String, b, ekle: Callable, yazi: Callable, gece: bool, kar: bool) -> void:
	var tek: bool = not s.q.has("parts")
	var agac := func(i: int, x: float, z: float, o := 1.0): ekle.call(Modeller.agac(true) if kar else Doga.agac(i), Vector2(x, z), i * 1.7, Vector3.ONE * o)
	match m:
		"santiye":
			var bt := Color("b0aea6")
			for kat in 4:       # kaba inşaat: döşeme, kolon, tuğla dolgu
				var y := kat * 2.9
				b.kutu(-9, y + 2.65, -25.4, 21, .28, 8.4, bt)
				for i in 6: for z in [-28.8, -25.4, -21.9]:
					b.kutu(-18.6 + i * 3.84, y, z, .42, 2.65, .42, bt.darkened(.12))
					if kat == 3: for q in 3: b.kutu(-18.7 + i * 3.84 + q * .1, 11.8, z, .035, .9, .035, Color("6b4a38"))
				if kat < 3: for i in 5: if (i + kat) % 2 == 0: b.kutu(-16.68 + i * 3.84, y, -22.0, 3.4, 1.0 + ((i + kat) % 3) * .75, .2, Color("b5593c"))
				if kat > 0: for i in 8: b.kutu(-19 + i * 2.85, y, -21.4, .06, 1.0, .06, Color("d8a33a"))
				if kat > 0: b.kutu(-9, y + .9, -21.4, 20.6, .06, .06, Color("d8a33a"))
			for i in 8:         # iskele
				b.kutu(-19.2 + i * 1.45, 0, -20.5, .07, 9.4, .07, Color("8f9aa2"))
				b.kutu(-19.2 + i * 1.45, 0, -21.3, .07, 9.4, .07, Color("8f9aa2"))
			for y in [2.4, 4.8, 7.2, 9.2]:
				b.kutu(-14.1, y, -20.9, 10.4, .07, .85, Color("a5814f"))
				b.kutu(-14.1, y + .9, -20.45, 10.4, .05, .05, Color("8f9aa2"))
			b.yuz(Vector3(-13.9, 9.2, -20.38), Vector3(-9.2, 9.2, -20.38), Vector3(-9.2, 4.9, -20.38), Vector3(-13.9, 4.9, -20.38), Color("3f8a5a"))
			# kule vinç
			for y in 13:
				for q in [[-.6, -.6], [.6, -.6], [.6, .6], [-.6, .6]]: b.kutu(14.5 + q[0], y * 1.4, -24.5 + q[1], .14, 1.4, .14, Color("e0a52a"))
				b.kutu(14.5, y * 1.4, -23.9, 1.3, .1, .1, Color("e0a52a"))
				b.kutu(14.5, y * 1.4 + .7, -23.9, 1.5, .08, .08, Color("c98f1e"))
			b.kutu(6.5, 18.2, -24.5, 24, .3, .9, Color("e0a52a"))
			for i in 16: b.kutu(-4.5 + i * 1.5, 18.5, -24.5, .1, .9, .1, Color("c98f1e"))
			b.kutu(5.5, 19.3, -24.5, 21, .12, .2, Color("e0a52a"))
			b.kutu(14.5, 17.6, -23.6, 1.4, 1.5, 1.2, Color("e6ebee"))
			b.kutu(18.4, 16.6, -24.5, 2.4, 1.6, 1.4, Color("8b8f92"))
			b.kutu(-1.0, 9.6, -24.5, .05, 8.6, .05, Color("22262b"))
			b.kutu(-1.0, 9.0, -24.5, 2.6, .6, .9, Color("b5593c"))
			b.kutu(14.5, 0, -24.5, 3.2, .7, 3.2, bt)
			# kum, çakıl, şantiye ofisi, mikser
			for p in [[7.6, -22, 2.6, 1.7, "c9ad72"], [10.5, -20.2, 1.8, 1.2, "9a9790"], [21.5, -19.5, 2.4, 1.5, "c9ad72"]]: b.koni(p[0], 0, p[1], p[2], p[3], Color(p[4]) if not kar else Color("d5dce0"), 11)
			for y in 2:
				b.kutu(20.8, y * 2.5, -25.6, 7.4, 2.4, 3.2, Color("e4e6e2") if y else Color("3f78a8"))
				b.k = 2 if gece else 1
				for i in 3: b.kutu(18.6 + i * 2.2, y * 2.5 + 1.0, -23.96, 1.2, .8, .06, Sehir.ISIK if gece else Sehir.CAM)
				b.k = 0
			yazi.call("ŞANTİYE", Vector3(20.8, 4.75, -23.9), .012, Color("ffb02e"))
			if tek:
				for sx in [-1, 1]:
					for i in 5: b.kutu(sx * 17.5 + i * .24 - .5, .12 + (i % 2) * .12, -11, .12, .12, 7.0, Color("7a4a34"))     # demir demeti
					for z in [-13, -9]: b.kutu(sx * 17.5, 0, z, 1.6, .12, .2, Color("9a7348"))
				for i in 4: b.kutu(-20.5 + (i % 2) * .1, i * .3, -5.0, 3.2, .26, 1.2, Color("b98f55") if i % 2 else Color("a57c4c"))
				b.kutu(20.5, .5, -5.5, 1.2, .9, 1.2, Color("e0822a"), .8)     # betoniyer
				b.kutu(20.5, 1.3, -5.5, .8, .5, .8, Color("c96f1e"), .7)
				for q in [-.5, .5]: b.kutu(20.5 + q, 0, -5.2, .2, .6, .5, Color("16191e"))
			_sac(b, -24.6, -7.5, 21.9, Color("3f78a8"))
			_sac(b, 24.6, 7.5, 21.9, Color("3f78a8"))
			for sx in [-1, 1]: _sac_yan(b, sx * 24.9, -20, -1, Color("3f78a8"))
		"hurda":
			var rs := RandomNumberGenerator.new()
			rs.seed = 9
			var rl := ["8c4a3a", "4c6a7c", "8a7a48", "6a6f74", "7a3a34", "3f5a4a", "a3a6a3"]
			for x in 13: for y in 3 + (x * 5) % 4:       # ezilmiş araç duvarı
				if absi(x - 6) > 1: _ezik(b, -21.6 + x * 3.6 + rs.randf_range(-.15, .15), y * .7, -24.6 + rs.randf_range(-.2, .2), Color(rl[(x * 3 + y) % 7]), rs.randf_range(-.07, .07))
			for sx in [-1, 1]:
				for z in 4: for y in 2 + (z + int(sx)) % 3: _ezik(b, sx * 22.6, y * .7, -19 + z * 3.4, Color(rl[(z * 2 + y + 3) % 7]), PI / 2 + rs.randf_range(-.07, .07))
				for i in 5: _lastik(b, sx * (15.6 + (i % 3) * .9), -17.4 + (i / 3) * .9, 5 - i % 3)
			# kepçeli vinç
			b.kutu(13.2, .2, -20.4, 3.4, .8, 3.0, Color("22262b"))
			b.kutu(13.2, 1.0, -20.4, 2.8, 1.8, 2.6, Color("d8932a"))
			b.kutu(12.4, 1.7, -19.0, 1.1, 1.6, 1.2, Color("33444e"))
			for i in 9: b.kutu(12.2 - i * .8, 2.6 + i * .55, -20.8, .95, .6, .5, Color("d8932a"))
			for i in 5: b.kutu(5.0 - i * .35, 6.9 - i * .5, -20.8, .45, .6, .4, Color("c07f1e"))
			b.kutu(3.5, 3.6, -20.8, .08, 1.3, .08, Color("22262b"))
			for a in 4: b.kutu(3.5 + cos(a * PI / 2) * .5, 2.7, -20.8 + sin(a * PI / 2) * .5, .3, 1.0, .3, Color("3a3f45"), .6)
			# baraka
			b.kutu(-13.4, 0, -20.6, 5.2, 2.6, 2.8, Color("8f9a8a"))
			for i in 9: b.kutu(-15.8 + i * .6, .1, -19.18, .08, 2.4, .06, Color("76806f"))
			b.kutu(-13.4, 2.6, -20.4, 5.8, .16, 3.6, Color("6d4630"))
			b.k = 2 if gece else 1
			b.kutu(-14.4, 1.1, -19.14, 1.4, .9, .06, Sehir.ISIK if gece else Sehir.CAM)
			b.k = 0
			b.kutu(-12.0, 0, -19.14, .9, 2.0, .08, Color("4a3426"))
			yazi.call("HURDACI", Vector3(-13.4, 3.1, -18.9), .013, Color("ffd257"))
			for p in [[-15.2, -8.5, "7a5a48"], [15.6, -7.0, "56686f"], [-17.8, -3.5, "8a8260"]]: _hurda_araba(b, p[0], p[1], Color(p[2]))
			for i in 7: b.koni(-9.5 + i * .5, 0, -18.6 + (i % 3) * .5, .7, .5 + (i % 3) * .3, Color(["6d4630", "7d858b", "5b6a70"][i % 3]), 5)
			_sac(b, -24.6, -7.5, 21.9, Color("7a5a44"))
			_sac(b, 24.6, 7.5, 21.9, Color("6f6a5f"))
		"fabrika":
			var tg := Color("93513c")
			for sx in [-1, 1]:
				var x0: float = sx * 15.2
				b.kutu(x0, 0, -26.4, 19.5, 7.2, 7.6, tg)
				b.kutu(x0, 0, -22.5, 19.7, .9, .2, Color("7d7a72"))
				b.kutu(x0, 6.7, -22.5, 19.8, .5, .3, tg.darkened(.25))
				for i in 5: b.kutu(x0 - 9.4 + i * 4.7, 0, -22.45, .5, 7.2, .35, tg.darkened(.15))
				for i in 4:
					_pencere(b, x0 - 7.05 + i * 4.7, 3.9, -22.5, 2.9, 2.0, gece, i + int(sx))
					if i != 1: _pencere(b, x0 - 7.05 + i * 4.7, 1.3, -22.5, 2.9, 1.6, gece, i * 3 + 1)
					else:
						b.kutu(x0 - 2.35, 0, -22.4, 3.2, 3.0, .12, Color("4a4038"))
						for q in 6: b.kutu(x0 - 2.35, .1 + q * .48, -22.32, 3.1, .07, .06, Color("6d5a4a"))
				for i in 5:       # testere dişi çatı
					var tx := x0 - 7.8 + i * 3.9
					b.yuz(Vector3(tx - 1.95, 9.0, -30.2), Vector3(tx + 1.95, 7.2, -30.2), Vector3(tx + 1.95, 7.2, -22.6), Vector3(tx - 1.95, 9.0, -22.6), Color("7a6a5e") if i % 2 else Color("6f6054"))
					b.yuz(Vector3(tx - 1.95, 9.0, -22.6), Vector3(tx + 1.95, 7.2, -22.6), Vector3(tx - 1.95, 7.2, -22.6), Vector3(tx - 1.95, 7.2, -22.6), tg.darkened(.1))
					b.k = 1
					b.yuz(Vector3(tx - 1.96, 9.0, -30.2), Vector3(tx - 1.96, 9.0, -22.6), Vector3(tx - 1.96, 7.2, -22.6), Vector3(tx - 1.96, 7.2, -30.2), Color("5d7780"))
					b.k = 0
			b.kutu(0, 4.4, -26, 11, 1.6, 1.6, Color("7d858b"))       # köprü ve borular
			for i in 3: b.kutu(0, 6.1 + i * .01, -26.4 + i * .5, 11, .3, .3, Color(["a35a34", "8d9499", "6f7d4a"][i]))
			for a in 2: b.kutu(6.6, 0, -29, 2.6, 17, 2.6, Color("8a4a36"), .68, a * PI / 4)      # baca
			for a in 2: b.kutu(6.6, 15.4, -29, 1.95, .8, 1.95, Color("d6d2c6"), .97, a * PI / 4)
			for sx in ([-1, 1] if tek else []):
				for a in 3: b.kutu(sx * 20.6, .6, -16.4, 3.5, 4.4, 3.5, Color("a8703f").lightened(.04 * a), 1.0, a * PI / 6)      # tank
				b.koni(sx * 20.6, 5.0, -16.4, 2.4, .9, Color("8a5a34"), 12)
				for q in [-1.2, 1.2]: b.kutu(sx * 20.6 + q, 0, -15.2, .25, .7, .25, Color("4a5056"))
				for i in 9: b.kutu(sx * 18.6, .4 + i * .5, -14.9, .5, .05, .05, Color("3a3f45"))
			if tek:
				b.kutu(13, .75, -8.0, 2.6, 1.9, 6.4, Color("7a4632"))       # pasık vagon
				b.kutu(13, .4, -8.0, 2.0, .4, 6.8, Color("2a2522"))
				for z in [-10.2, -5.8]: for sx in [-1, 1]: b.kutu(13 + sx * .75, 0, z, .2, .7, .9, Color("3a332f"))
				for i in 6: b.kutu(13, .8, -10.8 + i * 1.12, 2.7, 1.8, .1, Color("5e3526"))
				for p in [[-16, -8], [-15.2, -8.5], [-15.8, -9.2]]: _varil(b, p[0], p[1], Color("8a4a2c"))
				for a in 3: b.kutu(-19.5, 0, -5.0, 1.8, 1.0, 1.0, Color("9a7348"), 1.0, a * PI / 3)      # kablo makarası
			for i in 12: b.koni(-11 + i * 2.0, 0, -21.3 + (i % 3) * .3, .5, .3 + (i % 3) * .14, Color("93513c") if i % 2 else Color("8b8881"), 5)
			yazi.call("ÇELİKTAŞ DOKUMA", Vector3(15.2, 7.55, -22.1), .012, Color("d9cdb8"))
			for i in 4: agac.call(i, [-23.2, 23.4, -21.8, 22.2][i], [-9.5, -10.5, 4.5, 6.0][i], .8)
			_beton(b, -12.0, 21.6, 7)
			_beton(b, 12.0, 21.6, 7)
		"depo":
			var sc := Color("6d8794")
			b.kutu(0, 0, -26.6, 49, 7.6, 7.4, sc)
			for i in 80: b.kutu(-24.3 + i * .615, 1.2, -22.86, .12, 6.2, .08, sc.darkened(.12))
			b.kutu(0, 7.6, -26.6, 49.6, .4, 7.9, Color("d3dade"))
			b.kutu(0, 0, -22.5, 49, 1.15, .8, Color("8d8c86"))
			b.kutu(0, 5.0, -21.8, 49, .16, 2.3, Color("c9d0d4"))
			for i in 8:        # yükleme kapıları
				var x := -21.0 + i * 6.0
				b.kutu(x, 1.15, -22.75, 3.4, 3.2, .2, Color("22282d"))
				if i % 3 != 1: for q in 7: b.kutu(x, 1.2 + q * .44, -22.6, 3.1, .4, .08, Color("e8ebec") if q % 2 else Color("d6dadc"))
				else:
					b.k = 2 if gece else 0
					b.kutu(x, 1.2, -22.62, 3.0, 2.9, .04, Color("ffdf9a") if gece else Color("3a4046"))
					b.k = 0
				for q in [-1.5, 1.5]: b.kutu(x + q, .3, -22.0, .3, .7, .25, Color("16191e"))
				b.kutu(x, 4.45, -22.55, 1.1, .5, .06, Color("e0b83a"))
				yazi.call(str(i + 1), Vector3(x, 4.7, -22.48), .008, Color("22262b"))
				if gece:
					b.k = 2
					b.kutu(x + 3.0, 4.7, -21.0, .7, .12, .3, Color("fff0c0"))
					b.k = 0
			yazi.call("LOJİSTİK DEPO", Vector3(0, 6.6, -22.6), .018)
			for a in [[-15, "e9ecee"], [9, "35638a"], [21, "c0442e"]]: _tir(b, a[0], -17.0 if tek else -18.3, Color(a[1])) if tek else null
			if tek:
				_forklift(b, 14.2, -8.4)
				for i in 5: Mekan._palet(b, Vector2(-14 - (i % 3) * 1.9, -8 - (i / 3) * 1.8), 1 + i % 3, i)
				for sx in [-1, 1]: for y in 2: Mekan._kont(b, Vector3(sx * 21.4, y * 2.24, -5.4), y + int(sx) + 2)
			for sx in [-1, 1]:
				for i in 11: b.kutu(sx * 24.9, 0, -20 + i * 4.2, .1, 2.6, .1, Color("7d858b"))
				for y in [.4, 1.2, 2.0, 2.55]: b.kutu(sx * 24.9, y, 1, .04, .05, 42, Color("9aa3aa"))
				b.kutu(sx * 23.6, 0, 9.6, .25, 9.5, .25, Color("7d858b"))
				b.k = 2 if gece else 0
				b.kutu(sx * 23.2, 9.4, 9.4, 1.2, .3, .6, Color("fff6cf"))
				b.k = 0
		"otopark":
			var bt := Color("bdbcb4")
			for kat in 4:
				var y := kat * 3.0
				if kat > 0:
					b.kutu(0, y - .3, -26.6, 49, .35, 8.4, bt)
					b.kutu(0, y, -22.5, 49, .95, .18, bt.lightened(.12))
					b.kutu(0, y + .34, -22.38, 49, .22, .04, [Color("2f7fe0"), Color("d8342f"), Color("3a9c5a")][kat - 1])
				if kat < 3: for i in 9: b.kutu(-24 + i * 6, y, -23.2, .55, 2.75, .7, bt.darkened(.14))
				if kat < 3: b.kutu(0, y, -30.4, 49, 2.8, .3, Color("5a5d5f"))
				for i in 14:
					if (i * 5 + kat * 3) % 4 and not i in [6, 7]:
						var r := Color(["a33a34", "e4e6e8", "2f4f74", "5e6468", "c9a23a", "3f6a4a"][(i + kat * 2) % 6])
						var cx := -22.4 + i * 3.45
						b.kutu(cx, y + .3, -26.0, 1.75, .7, 4.0, r)
						b.kutu(cx, y + .98, -26.2, 1.55, .55, 2.0, Color("22303c"), .85)
						b.k = 2
						for q in [-.6, .6]: b.kutu(cx + q, y + .55, -23.98, .3, .16, .04, Color("fff6d8"))
						b.k = 0
				if kat < 3:
					b.k = 2
					for i in 8: b.kutu(-21 + i * 6, y + 2.6, -25.5, 1.8, .06, .2, Color("eaf4ff"))
					b.k = 0
			b.kutu(0, 9.0, -27.5, 5.6, 3.4, 4.6, Color("5a86a8"))
			yazi.call("OTOPARK", Vector3(0, 10.9, -25.1), .016)
			b.kutu(0, 9.9, -25.3, 0.01, .01, .01, bt)
			for x in [-17.6, 17.6]:      # park etmiş araçlar ve kolonlar
				for i in 3:
					var r := Color(["d9dcde", "394a5c", "8a2f2f"][i])
					var cx: float = x - 2.8 + i * 2.8
					if tek:
						b.kutu(cx, .25, -19.4, 1.8, .7, 4.0, r)
						b.kutu(cx, .92, -19.2, 1.6, .55, 2.0, Color("22303c"), .85)
						b.kutu(cx, 0, -19.4, 1.86, .5, 2.9, Color("16191e"))
			if tek:
				for x in [-20.4, 14.8]:
					b.kutu(x, .25, -10.4, 1.8, .7, 4.0, Color("6a7f8c"))
					b.kutu(x, .92, -10.6, 1.6, .55, 2.0, Color("22303c"), .85)
					b.kutu(x, 0, -10.4, 1.86, .5, 2.9, Color("16191e"))
				for sx in [-1, 1]:         # alışveriş arabaları
					for i in 5: b.kutu(sx * 12.6, .35, -14.6 + i * .38, .55, .5, .34, Color("9aa3aa"))
					for q in [-.6, .6]: b.kutu(sx * 12.6 + q, 0, -13.9, .06, 1.1, 2.6, Color("2f7fe0"))
			for sx in [-1, 1]:              # gişe ve bariyer
				b.kutu(sx * 9.4, 0, 19.6, 1.7, 2.4, 1.7, Color("e0b83a") if sx > 0 else Color("5a86a8"))
				b.kutu(sx * 9.4, 2.4, 19.6, 2.1, .14, 2.1, Color("e9edf0"))
				b.k = 1
				b.kutu(sx * 9.4, 1.1, 18.72, 1.2, .8, .05, Sehir.CAM)
				b.k = 0
		"ciftlik", "dagev":
			var ku := Color("dfe6ea") if kar else Color("9a4a34")
			# ev: taş zemin, ahşap üst kat, veranda
			b.kutu(-9.5, 0, -23.6, 11, 2.6, 6.4, Color("98938a"))
			for i in 30: b.kutu(-14.6 + (i % 10) * 1.13, .2 + (i / 10) * .8, -20.38, .8, .5, .08, Color("a9a398") if i % 2 else Color("807b72"))
			b.kutu(-9.5, 2.6, -23.6, 11.3, 2.4, 6.7, Color("8a5a38"))
			for j in 6: b.kutu(-9.5, 2.8 + j * .38, -23.6, 11.36, .06, 6.76, Color("6a4228"))
			for x in [-13.2, -10.7, -7.0]:
				b.k = 2 if gece and x < -8 else 1
				b.kutu(x, 3.3, -20.2, 1.1, 1.1, .08, Sehir.ISIK if gece else Sehir.CAM)
				b.k = 0
				for q in [-.85, .85]: b.kutu(x + q, 3.2, -20.18, .5, 1.3, .1, Color("3f6a4a"))
			b.kutu(-9.0, 0, -20.3, 1.2, 2.0, .14, Color("4a3020"))
			for i in 5: b.kutu(-14.6 + i * 2.6, 0, -18.6, .18, 2.5, .18, Color("6a4228"))
			b.kutu(-9.5, 2.5, -19.4, 11.4, .14, 2.2, Color("7a5236"))
			b.yuz(Vector3(-15.8, 7.4, -23.6), Vector3(-3.2, 7.4, -23.6), Vector3(-3.2, 4.8, -19.6), Vector3(-15.8, 4.8, -19.6), ku)
			b.yuz(Vector3(-3.2, 7.4, -23.6), Vector3(-15.8, 7.4, -23.6), Vector3(-15.8, 4.8, -27.6), Vector3(-3.2, 4.8, -27.6), ku.darkened(.12))
			for x in [-15.15, -3.85]: for t in [1, -1]: b.yuz(Vector3(x, 7.2, -23.6), Vector3(x, 5.0, -23.6 + t * 3.3), Vector3(x, 5.0, -23.6 - t * 3.3), Vector3(x, 5.0, -23.6 - t * 3.3), Color("7a4e30"))
			b.kutu(-6.2, 6.0, -24.6, .9, 2.2, .9, Color("8a847a"))
			# ahır ve silo
			var ah := Color("96402f") if not kar else Color("7a5236")
			b.kutu(10.5, 0, -24.4, 12, 4.4, 7.6, ah)
			for i in 20: b.kutu(4.8 + i * .6, 0, -20.56, .07, 4.4, .06, ah.darkened(.2))
			b.kutu(10.5, 0, -20.5, 3.8, 3.4, .14, Color("e4ddd0"))
			b.kutu(10.5, .12, -20.42, 3.5, 3.1, .1, ah.darkened(.35))
			for t in [-1, 1]: for i in 8: b.kutu(10.5 + t * (-1.5 + i * .43), .25 + i * .4, -20.34, .4, .3, .06, Color("e4ddd0"))
			b.yuz(Vector3(4.0, 7.6, -24.4), Vector3(17.0, 7.6, -24.4), Vector3(17.0, 4.2, -19.9), Vector3(4.0, 4.2, -19.9), ku if kar else Color("5f666a"))
			b.yuz(Vector3(17.0, 7.6, -24.4), Vector3(4.0, 7.6, -24.4), Vector3(4.0, 4.2, -28.9), Vector3(17.0, 4.2, -28.9), ku.darkened(.12) if kar else Color("50575b"))
			for x in [4.6, 16.4]: for t in [1, -1]: b.yuz(Vector3(x, 7.4, -24.4), Vector3(x, 4.4, -24.4 + t * 3.7), Vector3(x, 4.4, -24.4 - t * 3.7), Vector3(x, 4.4, -24.4 - t * 3.7), ah.darkened(.1))
			for a in 3: b.kutu(20.4, 0, -23.4, 3.0, 8.4, 3.0, Color("b9c0c4").darkened(.04 * a), 1.0, a * PI / 6)
			for i in 8: for a in 3: b.kutu(20.4, i * 1.05, -23.4, 3.06, .08, 3.06, Color("8d969b"), 1.0, a * PI / 6)
			b.koni(20.4, 8.4, -23.4, 2.1, 1.4, ku if kar else Color("9aa3a8"), 12)
			# traktör, römork, kuyu, çit, balya yığını
			b.kutu(14.5, .7, -10.2, 1.2, .9, 2.8, Color("c0392e"))
			b.kutu(14.5, 1.5, -9.2, 1.3, 1.3, 1.2, Color("33444e"))
			b.kutu(14.5, 2.8, -9.2, 1.5, .1, 1.5, Color("c0392e"))
			for q in [-.85, .85]:
				for a in 2: b.kutu(14.5 + q, 0, -8.9, .4, 1.5, 1.5 if a else 1.1, Color("16191e"), 1.0 if a else .7)
				b.kutu(14.5 + q * .85, 0, -11.2, .3, .85, .85, Color("16191e"))
			b.kutu(14.5, .7, -5.6, 2.0, .7, 3.4, Color("5a7a8a"))
			for q in [-.95, .95]: b.kutu(14.5 + q, 0, -5.6, .25, .8, .8, Color("16191e"))
			for i in 9: _balya(b, -14.2 - (i % 3) * 1.3, -13.6, (i / 3) * .58, .04 * (i % 2))
			for i in 6: _balya(b, -14.6 - (i % 3) * 1.3, -12.8, (i / 3) * .58)
			for a in 3: b.kutu(-15.4, 0, -6.4, 1.7, .9, 1.7, Color("8d8a80"), 1.0, a * PI / 6)
			for q in [-.8, .8]: b.kutu(-15.4 + q, .9, -6.4, .12, 1.5, .12, Color("6a4228"))
			b.kutu(-15.4, 2.4, -6.4, 2.3, .12, 1.7, Color("6a4228"))
			for sx in [-1, 1]:
				for i in 10:
					b.kutu(sx * 22.8, 0, -17 + i * 2.6, .16, 1.25, .16, Color("6a4a30"))
					for y in [.45, .95]: b.kutu(sx * 22.8, y, -15.7 + i * 2.6, .08, .12, 2.6, Color("7d5a3a"))
				for i in 6: b.kutu(sx * (9 + i * 2.6), 0, 21.4, .16, 1.25, .16, Color("6a4a30"))
				for y in [.45, .95]: b.kutu(sx * 15.5, y, 21.4, 13.2, .12, .08, Color("7d5a3a"))
			for i in 9: agac.call(i, [-23.8, -21.5, 23.9, 24.2, -24.0, 23.4, -20.6, 0.5, 24.0][i], [-20.5, -17.0, -15.5, -7.0, -8.0, 2.5, 4.4, -28.8, 9.0][i], 1.0 + (i % 3) * .15)
		"banka":
			var ts := Color("cfc8b8")
			b.kutu(0, 0, -26.6, 30, 9.0, 7.4, ts)
			b.kutu(0, 9.0, -26.6, 30.8, .6, 8.0, ts.lightened(.2))
			b.kutu(0, 3.9, -22.75, 30.2, .5, .4, Color("2b5a4a"))
			for i in 7: if i != 3:
				var x := -12.9 + i * 4.3
				b.kutu(x, .5, -22.85, 3.0, 3.0, .16, Color("4a5056"))
				b.k = 2 if gece else 1
				b.kutu(x, .6, -22.76, 2.8, 2.8, .06, Sehir.ISIK if gece else Sehir.CAM)
				b.k = 0
				b.kutu(x, .6, -22.7, .07, 2.8, .06, Color("4a5056"))
			for i in 7: 
				b.k = 1
				b.kutu(-12.9 + i * 4.3, 5.2, -22.85, 2.0, 2.4, .1, Sehir.CAM)
				b.k = 0
				b.kutu(-12.9 + i * 4.3, 5.0, -22.8, 2.4, .16, .3, ts.lightened(.25))
			for x in [-2.6, 2.6]:
				b.kutu(x, 0, -21.4, .8, 4.4, .8, ts.lightened(.15), .9)
				b.kutu(x, 0, -21.4, 1.1, .3, 1.1, ts.darkened(.1))
			b.kutu(0, 4.4, -21.9, 6.8, .7, 2.6, ts.lightened(.1))
			b.kutu(0, 0, -22.7, 3.2, 3.2, .14, Color("22303c"))
			for i in 3: b.kutu(0, 0, -20.4 + i * .4, 6.4 + i * .5, .36 - i * .12, .5, Color("b3ac9e"))
			yazi.call("KENT BANKASI", Vector3(0, 4.76, -20.55), .013, Color("f0d890"))
			for sx in [-1, 1]:
				b.kutu(sx * 9.0, 0, -22.2, 1.0, 2.0, .7, Color("2b5a4a"))          # bankamatik
				b.k = 2
				b.kutu(sx * 9.0, 1.1, -21.82, .6, .45, .04, Color("8fd0ff"))
				b.k = 0
				for i in 3: agac.call(i + 2, sx * (18.6 + (i % 2) * 3.4), -23.5 + i * 5.2, .85)
				b.kutu(sx * 18.6, 0, -27.4, 5.6, 6.2, 5.6, Color("b9826a") if sx > 0 else Color("a9a294"))
				for i in 2: _cam(b, sx * 18.6 - 1.2 + i * 2.4, 3.6, -24.55, gece)
				for i in 3: b.kutu(sx * 13.0, .0, -16.5 + i * 3.6, 1.7, .6, 1.7, Color("a19c92"))
				for i in 3: b.koni(sx * 13.0, .6, -16.5 + i * 3.6, .85, .8, Color("5f7a3f") if not kar else Color("dbe3e6"), 8)
			# para nakil aracı
			b.kutu(17.0, .5, -9.5, 2.3, 2.3, 5.0, Color("dfe3e4"))
			b.kutu(17.0, 1.2, -9.5, 2.36, .5, 5.04, Color("2b5a4a"))
			b.kutu(17.0, .5, -6.4, 2.2, 1.7, 1.5, Color("dfe3e4"))
			b.kutu(17.0, 1.5, -6.1, 1.9, .6, 1.0, Color("22303c"))
			for q in [-1.0, 1.0]: for z in [-11, -6.8]: b.kutu(17.0 + q, 0, z, .35, .95, .95, Color("16191e"))
			for x in range(-4, 5): if absi(x) > 1: b.kutu(x * 2.4, 0, -4.4, .2, .85, .2, Color("33383d"))

static func _cam(b, x: float, y: float, z: float, gece: bool) -> void:
	b.k = 2 if gece else 1
	b.kutu(x, y, z, 1.4, 1.4, .08, Sehir.ISIK if gece else Sehir.CAM)
	b.k = 0

# --- Bütün haritalar için küçük ayrıntı --------------------------------------

## Rögar, ızgara, yama, çatlak, yaprak, su birikintisi; kaldırımda ilan panosu, posta kutusu, bisiklet, trafo.
static func detay(b, m: String, kar: bool, tohum: int) -> void:
	var rs := RandomNumberGenerator.new()
	rs.seed = tohum * 31 + m.hash()
	var toprak := m in ["santiye", "hurda", "ciftlik", "dagev", "yayla", "park", "sahne"]
	if not toprak:
		for i in 7:
			var p := Vector2(rs.randf_range(-22, 22), rs.randf_range(-18, 19))
			Mekan._daire(b, p, .42, Color("4a4d50"), .034)
			Mekan._halka(b, p, .46, .38, Color("33363a"))
			for q in 3: _yaz(b, p.x, p.y - .2 + q * .2, .5, .05, .037, Color("33363a"))
		for s in [-1, 1]: for i in 5: for q in 5: _yaz(b, s * 24.2, -16 + i * 8 + q * .16, .7, .07, .034, Color("2a2d30"))
		for i in 10: _yaz(b, rs.randf_range(-23, 23), rs.randf_range(-20, 20), rs.randf_range(.8, 2.6), rs.randf_range(.6, 1.6), .0285, Doga.renk("55585b" if i % 2 else "6d6f6f", Doga.ASFALT))
		for i in 9:
			var p := Vector2(rs.randf_range(-22, 22), rs.randf_range(-18, 18))
			var a := rs.randf() * TAU
			for q in 6:
				b.kutu(p.x, .028, p.y, .5, .003, .035, Color("3a3c3e"), 1.0, a)
				p += Vector2.from_angle(a) * .45
				a += rs.randf_range(-.6, .6)
	if not kar:
		for i in 90:
			var p := Vector2(rs.randf_range(-25, 25), rs.randf_range(-22, 21))
			b.kutu(p.x, .032, p.y, rs.randf_range(.07, .16), .004, .06, Color(["a5813a", "8a5a2c", "6f7a35", "c9c5b8", "d8d7cd"][i % 5]), 1.0, rs.randf() * TAU)
		for i in 4: Mekan._daire(b, Vector2(rs.randf_range(-20, 20), rs.randf_range(-14, 16)), rs.randf_range(.5, 1.1), Color("4a545b") if not toprak else Color("5a5547"), .0325)
	if m in ["santiye", "hurda", "ciftlik", "dagev", "yayla", "rihtim"]: return
	# Kenar eşyaları: doğu ve batı kaldırım sınırında, ekiplerin yolunun dışında
	for s in [-1, 1]:
		var x: float = s * 24.4
		b.kutu(x, 0, 12.4, .7, 1.25, 1.6, Color("5f7466"))                 # trafo kutusu
		b.kutu(x, 1.25, 12.4, .8, .08, 1.7, Color("4a5c50"))
		b.kutu(x - s * .37, .5, 12.4, .03, .5, .5, Color("e0b83a"))
		b.kutu(x, 0, 15.8, .5, .95, .5, Color("d8a32a"))                   # posta kutusu
		b.kutu(x, .95, 15.8, .54, .14, .54, Color("b9861e"))
		for q in [-.95, .95]: b.kutu(x, 0, 18.6 + q, .1, 2.6, .1, Color("4a5056"))      # ilan panosu
		b.kutu(x, 1.0, 18.6, .14, 1.6, 2.1, Color("e9edf0"))
		b.kutu(x - s * .08, 1.1, 18.6, .02, 1.4, 1.9, Color("2f7fe0") if s > 0 else Color("d8622f"))
		b.kutu(x - s * .1, 1.6, 18.6, .02, .3, 1.4, Color("f4f7fb"))
		for i in 3:        # bisiklet askısı ve bisikletler
			var z := 7.4 + i * .8
			b.kutu(x, 0, z, .8, .75, .05, Color("9aa3aa"))
			if i < 2:
				for q in [-.5, .5]: b.kutu(x + q, .02, z + .2, .6, .6, .04, Color("16191e"), .8)
				b.kutu(x, .5, z + .2, 1.0, .06, .05, Color("d8342f") if i else Color("2f7fe0"))
				b.kutu(x + .4, .55, z + .2, .05, .45, .4, Color("33383d"))
