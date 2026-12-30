class_name Liman
extends RefCounted
## Silahlı baskınların sanayi sahası: konteynerler, tır, forklift, yük, nizamiye, tel örgü, projektör,
## zemin lekeleri ve tabelalar. Depo, fabrika, sanayi, liman, hurdalık ve şantiye mekânlarının hepsinde
## kurulur. Ortadaki koridor (|x| < 9) boş bırakılır: tim ve araçlar oradan ilerler.

const MEKANLAR := ["fabrika", "depo", "sanayi", "konteyner", "rihtim", "hurda", "santiye"]

static func kur(b, ekle: Callable, yazi: Callable, m: String, gece: bool, kar: bool, tohum: int) -> void:
	var rs := RandomNumberGenerator.new()
	rs.seed = 911 + tohum
	_zemin(b, rs, gece)
	var bir := Vector3.ONE
	# Konteyner sıraları: batıda uzun, doğuda kısa; kimi iki kat.
	for x in [[-21.0, [-10.0, -4.2, 1.6, 7.4]], [21.0, [1.6, 7.4]]]:
		for i in x[1].size():
			var p := Vector2(x[0], x[1][i])
			for y in (2 if (i + int(x[0] > 0)) % 2 == 0 else 1):
				_konteyner(b, p, y * 2.24, i * 2 + y + tohum)
	# Park etmiş tırlar ve forklift
	ekle.call(Doga.trafikte(13), Vector2(-15.2, 8.6), .06, bir * 1.1)
	ekle.call(Doga.trafikte(14), Vector2(15.8, -6.4), PI + .1, bir)
	ekle.call(Esya.forklift(), Vector2(-12.6, -3.4), 1.2, bir)
	# Yük adaları: paletli, streç ambalajlı koliler ve paslı variller
	for p in [Vector2(-11.6, -10.6), Vector2(11.4, -2.0), Vector2(-12.2, 2.4), Vector2(16.4, 12.6), Vector2(-17.6, -14.0)]:
		_yuk(b, p, rs)
	for p in [Vector2(12.0, -11.4), Vector2(-10.4, 6.8), Vector2(18.2, -13.2)]:
		for i in 5:
			var q: Vector2 = p + Vector2((i % 3) * .72, (i / 3) * .72) + Vector2(rs.randf_range(-.06, .06), rs.randf_range(-.06, .06))
			_varil(b, q, Color(["7a4a32", "8a5a3a", "35566e", "6d4630", "8a3a30"][(i + tohum) % 5]))
	_transpalet(b, Vector2(10.6, 3.6), .5)
	# Nizamiye kulübesi, kol bariyer ve tel örgü
	_kulube(b, Vector2(-13.6, 17.6), gece)
	for i in 9: b.kutu(-11.4 + i * .5, 1.02, 17.6, .5, .12, .1, Color("d8342f") if i % 2 else Color("f2f2ee"))
	b.kutu(-11.8, 0, 17.6, .24, 1.2, .24, Color("56646e"))
	for s in [-1.0, 1.0]:
		_tel(b, s * 9.8, s * 25.4, 21.2)
		_cop_konteyner(b, Vector2(s * 23.0, 16.2), s)
		_kamera_diregi(b, Vector2(s * 9.4, -18.6), s)
	# Uyarı levhaları
	_levha(b, yazi, Vector2(-9.6, -13.6), "DİKKAT!\nFORKLİFT", Color("e8c02a"), Color("1d2024"))
	_levha(b, yazi, Vector2(9.6, 9.8), "SİGARA\nİÇİLMEZ", Color("c8342f"), Color.WHITE)
	_levha(b, yazi, Vector2(-9.6, 13.0), "HIZ SINIRI\n10 km", Color("e9ece8"), Color("1d2024"))
	for i in 3: _levha(b, yazi, Vector2([-17.0, -10.8, 10.8][i], -20.4), "DEPO %d" % (i + 1), Color("23527a"), Color.WHITE)
	# Projektör direkleri
	for p in [Vector2(-17.4, -12.6), Vector2(17.4, -1.6), Vector2(-17.4, 13.0), Vector2(17.4, 17.4)]:
		_projektor(b, ekle, p, gece)

static func _zemin(b, rs: RandomNumberGenerator, gece: bool) -> void:
	for i in 9:       # yağ lekeleri
		var p := Vector2(rs.randf_range(-18, 18), rs.randf_range(-17, 17))
		Mekan._leke(b, p, rs.randf_range(.3, 1.2), rs.randf_range(.25, .8), Color("4c4d50"), .0262 + i * .00005, rs)
	for i in 6:       # su birikintileri: gece ışığı yansıtan soğuk yüzey
		var p := Vector2(rs.randf_range(-17, 17), rs.randf_range(-15, 16))
		b.k = 1
		Mekan._leke(b, p, rs.randf_range(.5, 1.3), rs.randf_range(.3, .7), Color("52647a") if gece else Color("7f929f"), .0285 + i * .00005, rs)
		b.k = 0
	for i in 26:      # beton çatlakları
		var p := Vector2(rs.randf_range(-20, 20), rs.randf_range(-19, 18))
		var a := rs.randf() * PI
		var yol := [p]
		for j in 4:
			a += rs.randf_range(-.7, .7)
			p += Vector2.from_angle(a) * rs.randf_range(.35, .8)
			yol.append(p)
		Mekan._serit(b, yol, .045, Color("45474a"), .0272)
	for s in [-1.0, 1.0]:      # yaya yolu ve park çizgileri
		b.kutu(s * 8.9, 0, 0, .14, .024, 38, Color("d9b23c"))
		for i in 6: b.kutu(s * 15.4, 0, -14.0 + i * 5.6, 6.0, .023, .12, Color("d8d7cd"))

static func _konteyner(b, p: Vector2, y: float, i: int) -> void:
	var r := Color(["8f4a42", "3f6286", "a8834a", "47705f", "757a82", "9a5a34"][posmod(i, 6)])
	b.kutu(p.x, y, p.y, 2.4, 2.2, 5.4, r)
	for j in 11: b.kutu(p.x, y + .12, p.y - 2.45 + j * .49, 2.5, 1.96, .13, r.darkened(.2))
	b.kutu(p.x, y + 2.2, p.y, 2.46, .07, 5.46, r.darkened(.3))
	for s in [-.55, .55]:      # kapı kilit çubukları
		b.kutu(p.x + s, y + .1, p.y + 2.74, .07, 2.0, .05, Color("c9cdd1"))
		b.kutu(p.x + s, y + .9, p.y + 2.78, .24, .08, .05, Color("c9cdd1"))
	b.kutu(p.x, y + 1.3, p.y + 2.73, .9, .34, .02, Color("e9e6dc"))
	for j in 3: b.kutu(p.x - 1.0 + j * .5, y + .1, p.y - 2.73, .3, .5 + (i + j) % 3 * .2, .02, Color("7a4a2e"))      # pas

static func _yuk(b, p: Vector2, rs: RandomNumberGenerator) -> void:
	for i in 3:
		var q: Vector2 = p + [Vector2(0, 0), Vector2(1.55, .1), Vector2(.3, 1.45)][i]
		for j in 3: b.kutu(q.x, 0, q.y - .5 + j * .5, 1.3, .16, .16, Color("7a5a38"))
		b.kutu(q.x, .16, q.y, 1.35, .05, 1.2, Color("a07c50"))
		var kat: int = rs.randi_range(1, 2)
		var streç := rs.randf() < .5
		for y in kat:
			for x in 2: for z in 2:
				var r := Color(["b89563", "a9844f", "c6a875", "9c7a4a"][rs.randi() % 4])
				b.kutu(q.x - .31 + x * .62, .21 + y * .52, q.y - .28 + z * .56, .59, .5, .53, r)
				b.kutu(q.x - .31 + x * .62, .21 + y * .52 + .5, q.y - .28 + z * .56, .12, .012, .53, r.darkened(.3))
		if streç:
			b.k = 1
			b.kutu(q.x, .2, q.y, 1.3, kat * .52 + .06, 1.16, Color("b9cbd6"))
			b.k = 0
			for y in kat: b.kutu(q.x, .45 + y * .52, q.y, 1.32, .05, 1.18, Color("2f7fe0"))

static func _varil(b, p: Vector2, r: Color) -> void:
	Esya.sil(b, Vector3(p.x, 0, p.y), Vector3(p.x, .95, p.y), .3, .3, r, 10)
	for h in [.04, .32, .62, .9]: Esya.sil(b, Vector3(p.x, h, p.y), Vector3(p.x, h + .03, p.y), .315, .315, r.darkened(.28), 10)
	Esya.sil(b, Vector3(p.x, .95, p.y), Vector3(p.x, .962, p.y), .24, .24, r.lightened(.12), 10)

static func _transpalet(b, p: Vector2, a: float) -> void:
	for s in [-.24, .24]:
		var o := p + Vector2(s, .2).rotated(a)
		b.kutu(o.x, .05, o.y, .16, .12, 1.2, Color("e0a824"), 1.0, -a)
	var g := p + Vector2(0, -.55).rotated(a)
	b.kutu(g.x, .1, g.y, .62, .45, .3, Color("e0a824"), 1.0, -a)
	b.kutu(g.x, .55, g.y, .07, .75, .07, Color("262b30"))
	b.kutu(g.x, 1.28, g.y, .44, .07, .07, Color("262b30"), 1.0, -a)

static func _kulube(b, p: Vector2, gece: bool) -> void:
	b.kutu(p.x, 0, p.y, 2.3, .9, 2.1, Color("c9ccc4"))
	b.k = 2 if gece else 1
	b.kutu(p.x, .9, p.y, 2.2, .95, 2.0, Color("ffd998") if gece else Color("7d99ab"))
	b.k = 0
	for x in [-1.1, 0.0, 1.1]: for z in [-1.0, 1.0]: b.kutu(p.x + x, .9, p.y + z, .12, .95, .12, Color("56646e"))
	b.kutu(p.x, 1.85, p.y, 2.7, .18, 2.5, Color("3f4a55"))
	b.kutu(p.x, 2.03, p.y, 1.6, .26, .08, Color("23527a"))

static func _tel(b, x0: float, x1: float, z: float) -> void:
	var boy := x1 - x0
	var n := int(absf(boy) / 2.6)
	for i in n + 1:
		var x := x0 + boy * i / n
		b.kutu(x, 0, z, .1, 1.7, .1, Color("7f8890"))
		b.kutu(x, 1.7, z - .1, .06, .06, .3, Color("7f8890"))
	for y in [.18, .72, 1.26, 1.62]: b.kutu((x0 + x1) * .5, y, z, absf(boy), .035, .035, Color("9aa3aa"))
	for i in int(absf(boy) / .42): b.kutu(x0 + signf(boy) * (i * .42 + .2), .18, z, .02, 1.46, .02, Color("8b949d"))
	for i in int(absf(boy) / .3): b.kutu(x0 + signf(boy) * i * .3, 1.78 + (i % 2) * .07, z - .2, .3, .03, .03, Color("5a6168"))

static func _cop_konteyner(b, p: Vector2, s: float) -> void:
	b.kutu(p.x, .2, p.y, 1.3, 1.1, 2.0, Color("2f6b4a"))
	b.kutu(p.x - s * .05, 1.3, p.y, 1.42, .1, 2.08, Color("24503a"), 1.0, .0)
	for x in [-.5, .5]: for z in [-.8, .8]: b.kutu(p.x + x, 0, p.y + z, .18, .2, .18, Color("1b1f24"))
	for i in 4: b.kutu(p.x - s * (1.0 + (i % 2) * .4), 0, p.y - .7 + i * .45, .45, .3, .4, Color("2a2d33"))      # poşetler

static func _kamera_diregi(b, p: Vector2, s: float) -> void:
	b.kutu(p.x, 0, p.y, .14, 3.6, .14, Color("56646e"))
	b.kutu(p.x - s * .25, 3.5, p.y, .5, .08, .08, Color("56646e"))
	b.kutu(p.x - s * .55, 3.34, p.y + .1, .28, .2, .5, Color("e9ece8"))
	b.kutu(p.x - s * .55, 3.38, p.y + .38, .12, .12, .06, Color("1b1f24"))
	b.k = 2
	b.kutu(p.x - s * .45, 3.5, p.y + .37, .04, .04, .02, Color("ff3a30"))
	b.k = 0

static func _levha(b, yazi: Callable, p: Vector2, t: String, zemin: Color, renk: Color) -> void:
	b.kutu(p.x, 0, p.y, .09, 1.1, .09, Color("6a737c"))
	b.kutu(p.x, 1.1, p.y, 1.5, .85, .07, zemin)
	yazi.call(t, Vector3(p.x, 1.52, p.y + .06), .005, renk)

static func _projektor(b, ekle: Callable, p: Vector2, gece: bool) -> void:
	var ic := -signf(p.x)
	b.kutu(p.x, 0, p.y, .7, .3, .7, Color("9a978f"))
	b.kutu(p.x, .3, p.y, .18, 6.0, .18, Color("7f8890"))
	b.kutu(p.x + ic * .3, 6.2, p.y, .9, .14, .14, Color("7f8890"))
	b.kutu(p.x + ic * .7, 6.0, p.y, .5, .26, .8, Color("3a414a"))
	if not gece: return
	b.k = 2
	b.kutu(p.x + ic * .7, 5.94, p.y, .42, .07, .72, Color("ffe6ae"))
	b.k = 0
	ekle.call(Sehir.lamba_havuzu(), p + Vector2(ic * 2.6, 0), 0, Vector3(2.0, 1.0, 2.0))
