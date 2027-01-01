class_name Konak
extends RefCounted
## Bina baskınlarının çevresi ve oda ayrıntıları. Karlı ilçede dağ oteli olur: eğimli kar çatı, taş
## kaide, ahşap dikmeler, sundurma, kayaklar, kar küreme aracı, çam ormanı ve dağlar.

const AHSAP := Color("7a5134")
const KAR := Color("e9f0f6")

## Binaya yapışık parçalar: içeri girilince bina kabuğuyla birlikte gizlenir.
static func cephe(b, ic: String, gece: bool, kar: bool) -> void:
	var H := Sehir.dis_yukseklik(ic)
	var on := 2.3
	# taş kaide
	for s in [-1.0, 1.0]:
		for i in 16:
			var x: float = s * (3.55 + i * .5)
			for y in 3: b.kutu(x + (y % 2) * .12, .1 + y * .25, on + .14, .46, .22, .1, Color(["8d877c", "a19a8d", "77736b"][(i + y * 2) % 3]))
	if not kar: return
	# ahşap dikmeler ve kat kirişleri
	for s in [-1.0, 1.0]:
		for x in [3.4, 7.3, 11.35]: b.kutu(s * x, .1, on + .2, .24, H - .1, .16, AHSAP)
	for y in range(1, int((H - 1.0) / 1.85) + 1): b.kutu(0, .28 + y * 1.85, on + .17, 22.9, .2, .12, AHSAP.darkened(.15))
	# eğimli kar çatı, saçak buzları ve bacalar
	if not ic in ["ev", "konak"]:
		var A := Vector3(-12.0, H + .1, on + .9)
		var B := Vector3(12.0, H + .1, on + .9)
		var C := Vector3(12.0, H + .1, -8.9)
		var E := Vector3(-12.0, H + .1, -8.9)
		var M := Vector3(-9.0, H + 2.5, -3.2)
		var N := Vector3(9.0, H + 2.5, -3.2)
		b.yuz(M, N, B, A, KAR)
		b.yuz(N, M, E, C, KAR.darkened(.1))
		b.yuz(N, C, B, B, AHSAP)
		b.yuz(M, A, E, E, AHSAP)
		b.kutu(0, H, on + .92, 24.2, .2, .16, AHSAP.darkened(.2))
	for i in 46: b.koni(-11.5 + i * .51, H - .16 - (i * 7 % 4) * .06, on + .98, .05, .18 + (i * 7 % 4) * .06, Color("cfe6f5"), 4)
	for x in [-6.5, 7.0]:
		b.kutu(x, H + .6, -4.6, 1.1, 2.6, 1.1, Color("7d756a"))
		b.kutu(x, H + 3.2, -4.6, 1.34, .2, 1.34, Color("58524a"))
		b.kutu(x, H + 3.4, -4.6, 1.3, .12, 1.3, KAR)
	b.kutu(0, 2.7 + float(Sehir.DIS.get(ic, Sehir.DIS.otel)[1]) * 1.85 + .12, -12.55, 22.3, .14, 7.6, KAR.darkened(.06))      # arka blok damında kar
	# giriş sundurmasının üçgen alınlığı
	var z := on + 2.85
	b.yuz(Vector3(-3.6, 2.8, z), Vector3(0, 4.3, z), Vector3(3.6, 2.8, z), Vector3(3.6, 2.8, z), AHSAP)
	b.yuz(Vector3(-3.9, 2.85, z + .1), Vector3(0, 4.5, z + .1), Vector3(0, 4.5, on + .2), Vector3(-3.9, 2.85, on + .2), KAR)
	b.yuz(Vector3(0, 4.5, z + .1), Vector3(3.9, 2.85, z + .1), Vector3(3.9, 2.85, on + .2), Vector3(0, 4.5, on + .2), KAR.darkened(.07))
	for s in [-1.0, 1.0]: b.kutu(s * 3.45, .1, z - .1, .3, 2.75, .3, AHSAP)

static func baca_yerleri(ic: String) -> Array:
	var H := Sehir.dis_yukseklik(ic)
	return [Vector3(-6.5, H + 3.7, -4.6), Vector3(7.0, H + 3.7, -4.6)]

## Bahçe ve uzak çevre: içerideyken de durur.
static func cevre(s, kar: bool, gece: bool, tohum: int) -> void:
	var b := Modeller.Kurucu.new()
	var rs := RandomNumberGenerator.new()
	rs.seed = 77 + tohum
	if kar:
		# kayak askıları, bavullar, kızak ve kar yığınları
		for x in [-9.6, 8.4]:
			b.kutu(x + .9, .65, 5.6, 2.3, .09, .12, AHSAP)
			for q in [0.0, 1.8]: b.kutu(x + q, 0, 5.6, .12, .72, .12, AHSAP)
			for i in 7:
				var r := Color(["d8342f", "2f7fe0", "e3c42a", "2f9c68", "8a4ac0"][(i + tohum) % 5])
				b.kutu(x + .15 + i * .26, .05, 5.72, .09, 1.55, .04, r)
				b.kutu(x + .15 + i * .26, 1.58, 5.66, .09, .14, .05, r)
		for i in 5: b.kutu(3.9 + i * .42, .08, 3.6 + (i % 2) * .3, .34, .26, .22, Color(["5a3a2a", "23527a", "8a2f34", "2a2d33", "6f7d4a"][i]))
		for i in 60:
			var p := Vector2(rs.randf_range(4.6, 23.0) * (1.0 if i % 2 else -1.0), [9.9, 3.9, -18.6][i % 3] + rs.randf_range(-.4, .4))
			b.koni(p.x, -.05, p.y, rs.randf_range(.45, 1.0), rs.randf_range(.25, .55), KAR.darkened(rs.randf() * .06), 7)
		_kureme(b, Vector2(-25.5, 8.0))
		# ahşap yön tabelaları
		for l in [[Vector2(7.6, 10.4), "OTOPARK"], [Vector2(-7.6, 10.4), "PİSTLER"]]:
			var p: Vector2 = l[0]
			b.kutu(p.x, 0, p.y, .12, 1.3, .12, AHSAP.darkened(.2))
			b.kutu(p.x, 1.05, p.y, 1.5, .42, .08, AHSAP)
			var y := Modeller._yazi(l[1], Color("fff0c9"), .005)
			y.position = Vector3(p.x, 1.26, p.y + .06)
			s.add_child(y)
		# arabaların üstünde kar
		for a in [[-22.8, -12.0], [-22.8, -3.0], [22.8, -11.0], [22.8, -1.5]]:
			b.kutu(a[0], 1.52, a[1], 2.1, .14, 1.5, KAR, .82)
			b.kutu(a[0] - signf(a[0]) * 1.65, 1.02, a[1], .9, .08, 1.55, KAR, .9)
	else:
		for x in [-9.0, 9.0]:
			for i in 3:
				b.kutu(x + i * .55 - .55, 0, 5.8, .42, .28, .42, Color("6d655a"))
				b.koni(x + i * .55 - .55, .28, 5.8, .24, .4, Color("4f8a3c"), 6)
		for s_ in [-1.0, 1.0]:
			b.kutu(s_ * 8.6, .3, 10.4, 1.6, .12, .45, AHSAP)
			b.kutu(s_ * 8.6, .42, 10.6, 1.6, .5, .08, AHSAP.darkened(.1))
			for q in [-.7, .7]: b.kutu(s_ * 8.6 + q, 0, 10.4, .1, .3, .4, Color("2f3a44"))
	var n := MeshInstance3D.new()
	n.mesh = b.bitir()
	s.add_child(n)
	if not kar: return
	var liste := {}
	var ekle := func(m: Mesh, p: Vector2, a: float, o: float):
		if not liste.has(m): liste[m] = []
		liste[m].append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * o), Vector3(p.x, 0, p.y)))
	for i in 130:      # otelin arkasında ve yanlarında çam ormanı
		var p := Vector2(rs.randf_range(-70, 70), rs.randf_range(-62, 30))
		if absf(p.x) < 34 and p.y > -27: continue
		ekle.call(Modeller.agac(true), p, rs.randf() * TAU, rs.randf_range(1.2, 2.2))
	for i in 7:        # uzaktaki karlı dağlar
		ekle.call(Modeller.dag(), Vector2(-84 + i * 28 + rs.randf_range(-6, 6), -96 - (i % 2) * 14), rs.randf() * TAU, rs.randf_range(9, 15))
	s._serp(liste)

static func _kureme(b, p: Vector2) -> void:
	var sari := Color("e0a21c")
	b.kutu(p.x, .55, p.y, 2.0, .7, 4.0, sari.darkened(.1))
	b.kutu(p.x, 1.25, p.y - .9, 1.95, 1.15, 1.5, sari)
	b.k = 1
	b.kutu(p.x, 1.6, p.y - .9, 2.0, .6, 1.52, Color("52788f"))
	b.k = 0
	b.kutu(p.x, 2.4, p.y - .9, 1.7, .1, 1.3, KAR)
	b.kutu(p.x, 1.25, p.y + .9, 1.9, .55, 1.9, Color("6d5a44"))
	b.kutu(p.x, .2, p.y - 2.55, 2.9, .95, .22, Color("c23a2e"), 1.0, .22)
	b.kutu(p.x, 1.15, p.y - 2.5, 2.9, .08, .3, KAR, 1.0, .22)
	for x in [-1.0, 1.0]: for z in [-1.3, 1.3]: Esya.sil(b, Vector3(p.x + x * .78, .46, p.y + z), Vector3(p.x + x * 1.12, .46, p.y + z), .48, .48, Color("1b1f24"), 10)

## Odayı yaşanmış gösteren ayrıntılar. Yürüyüşü kapatmasın diye ya yassıdır ya da duvarda, yukarıdadır.
static func oda(b, ic: String, ad: String, p: Vector2, no: int) -> void:
	var s := signf(p.x)
	var arka := p.y - 4.05
	var var_ := func(l: Array) -> bool: return l.any(func(x): return ad.contains(x))
	var bavul := func(q: Vector2, r: Color, acik: bool):
		b.kutu(q.x, .12, q.y, .62, .2, .42, r)
		if acik:
			b.kutu(q.x, .12, q.y - .4, .62, .08, .4, r.darkened(.2))
			for i in 4: b.kutu(q.x - .2 + i * .13, .32, q.y + (i % 2) * .12 - .06, .16, .05, .2, Color(["e8e2d2", "d8584a", "4f7fae", "e0b23a"][(i + no) % 4]))
	# dış duvarda perdeler
	if ic in ["otel", "konak", "ev"]:
		for z in [-2.6, 1.7]:
			for q in [-1.0, 1.0]: b.kutu(p.x + s * 4.18, .42, p.y + z + q, .14, .95, .34, Color(["9a3f3a", "3f5f7a", "7a6a3a", "5a4a6a"][no % 4]))
	if var_.call(["mutfak", "kafe", "kiler"]):
		for i in 6:
			b.kutu(p.x - 2.6 + i * .9, .9, arka + .05, .06, .4, .06, Color("5a6470"))
			Esya.sil(b, Vector3(p.x - 2.6 + i * .9, .72, arka + .14), Vector3(p.x - 2.6 + i * .9, .9, arka + .14), .16, .16, Color("9aa5ad" if i % 2 else "c4703a"), 8)
		if ic == "otel":
			for i in 2:
				var q := p + Vector2(-1.7 + i * 3.4, .9)
				Esya.sil(b, Vector3(q.x, .62, q.y), Vector3(q.x, .68, q.y), .7, .7, Color("e9e6dc"), 14)
				Esya.sil(b, Vector3(q.x, .12, q.y), Vector3(q.x, .62, q.y), .08, .08, Color("5a4030"), 6)
				for j in 4: Esya.sil(b, Vector3(q.x + [-.3, .3, 0, 0][j], .68, q.y + [0, 0, -.3, .3][j]), Vector3(q.x + [-.3, .3, 0, 0][j], .7, q.y + [0, 0, -.3, .3][j]), .16, .16, Color("ffffff"), 8)
	elif var_.call(["ofis", "gişe", "danışma", "kontrol", "müdür", "radyo", "kasa"]):
		for i in 8: b.kutu(p.x - 2.8 + i * .34, .86 + (i % 2) * .02, arka, .26, .42, .1, Color(["8a3a30", "2f5a7a", "c9a84a", "3f7a52"][i % 4]))
		b.kutu(p.x + 1.8, .9, arka, .5, .5, .06, Color("f0ece0"))
		for i in 5: b.kutu(p.x + .3 + (i * 13 % 7) * .2, .125, p.y + .4 + (i * 29 % 9) * .17, .3, .01, .22, Color("f0ece0"), 1.0, i * .9)
	elif var_.call(["salon", "lobi", "bekleme", "oturma", "süit"]):
		# şömine: tabanı yassı, gövdesi yukarıda
		var x := p.x - s * 2.6
		b.kutu(x, .12, arka + .35, 1.7, .18, .8, Color("6d655a"))
		b.kutu(x, .3, arka + .12, 1.6, .9, .34, Color("8d877c"))
		b.kutu(x, .34, arka + .31, .8, .48, .03, Color("1b1410"))
		b.k = 2
		for i in 4: b.koni(x - .24 + i * .16, .34, arka + .34, .09, .2 + (i % 2) * .14, Color("ffb040" if i % 2 else "ff6a20"), 5)
		b.k = 0
		b.kutu(x, 1.2, arka + .16, 1.85, .1, .46, AHSAP)
		bavul.call(p + Vector2(s * .8, 1.3), Color("5a3a2a"), false)
		bavul.call(p + Vector2(s * 1.6, 1.7), Color("23527a"), no % 2 == 0)
		if ad.contains("lobi"):      # resepsiyon bankosunun üstü ve anahtar dolabı
			b.kutu(p.x + s * 1.9, .78, arka + .02, 1.5, .62, .1, AHSAP.darkened(.2))
			for i in 12: b.kutu(p.x + s * 1.9 - .58 + (i % 6) * .23, .9 + (i / 6) * .24, arka + .09, .08, .12, .02, Color("e0b23a"))
	elif not var_.call(["depo", "bagaj", "arşiv", "ambar", "sevkiyat", "soğuk", "ahır", "teras"]):
		# yatak odası: televizyon, açık bavul, yerde giysi, banyo köşesi
		b.kutu(p.x, .72, arka, 1.25, .66, .07, Color("12161b"))
		b.k = 2
		b.kutu(p.x, .77, arka + .045, 1.1, .54, .01, Color("7fb4e0" if no % 2 else "a8c8a0"))
		b.k = 0
		bavul.call(p + Vector2(-1.6 + (no % 3) * .7, .9), Color(["23527a", "8a2f34", "2a2d33", "6f7d4a"][no % 4]), true)
		for i in 4: b.kutu(p.x - .4 + (i * 17 % 7) * .25, .12, p.y - 1.4 + (i * 31 % 5) * .35, .42, .05, .26, Color(["d8584a", "e8e2d2", "3f4f66", "c9a84a"][(i + no) % 4]), 1.0, i * 1.3)
		var k := p + Vector2(s * 2.9, 1.5)      # banyo: fayans, klozet ve lavabo
		for i in 12: b.kutu(k.x - .45 + (i % 4) * .3, .118, k.y - .3 + (i / 4) * .3, .29, .012, .29, Color("dfe6ea" if (i + i / 4) % 2 else "a9c4d0"))
		b.kutu(k.x, .13, k.y, .42, .26, .55, Color("f4f7fb"))
		b.kutu(k.x, .39, k.y - .24, .46, .3, .14, Color("f4f7fb"))
