class_name HarekatHarita
## Harekât haritaları: Zerkan vadisi, yıkık kasaba ve mağaranın içi. Oyun alanı |x| < 13;
## oraya yalnız yere yapışık ayrıntı konur, yüksek yapılar kenardadır.

var h                                    # Harekat
var s                                    # Saha
var rs := RandomNumberGenerator.new()
var duman: Array = []                    # tüten enkaz ve ocakların yeri

func _init(harekat) -> void:
	h = harekat
	s = harekat.s
	rs.seed = 1453

func _r(a: float, b: float) -> float: return rs.randf_range(a, b)

## Oyun alanının kenarında, iki yandan birinde rastgele yer.
func _kenar(az: float, cok: float, z0 := -56.0, z1 := 48.0) -> Vector2:
	return Vector2(_r(az, cok) * (-1.0 if rs.randi() % 2 else 1.0), _r(z0, z1))

# --- Zemin -------------------------------------------------------------------

func zemin(b) -> void:
	var sehir: bool = h.yer == "sehir"
	var T := Doga.TOPRAK
	if not sehir:
		b.kutu(0, -.2, -20, 250, .2, 320, Doga.renk("b89c6c", T))
		# Toprak yol, tekerlek izleri, kuru dere yatağı ve yamalar
		b.kutu(0, -.012, -5, 8.0, .02, 130, Doga.renk("a18459", T))
		for x in [-1.7, 1.7]: b.kutu(x, -.006, -5, .65, .02, 130, Doga.renk("846a45", T))
		for i in 46:
			var x := -46.0 + i * 2.0
			var z := -20.0 + sin(i * .35) * 3.0
			b.kutu(x, -.004, z, 2.4, .02, _r(2.2, 3.4), Doga.renk("cbb68d", T), 1.0, -cos(i * .35) * .45)
			for j in 3: _tas(b, x + _r(-1, 1), z + _r(-1.6, 1.6), _r(.08, .24), Color("a89a82"))
		for i in 110: b.kutu(_r(-40, 40), -.008 + (i % 5) * .001, _r(-70, 55), _r(1.5, 5.0), .02, _r(1.0, 3.5), Doga.renk(["a98d60", "c4a977", "9a7f56", "b0925f"][i % 4], T), 1.0, _r(0, PI))
	else:
		b.kutu(0, -.2, -20, 250, .2, 320, Doga.renk("a39882", T))
		b.kutu(0, -.012, -5, 11.0, .02, 130, Doga.renk("6c6963", Doga.ASFALT))
		for x in [-7.6, 7.6]:
			b.kutu(x, -.005, -5, 4.2, .04, 130, Doga.renk("a9a294", Doga.KILIT))
			b.kutu(x - signf(x) * 2.15, 0, -5, .2, .09, 130, Color("c6c0b2"))
		for z in range(-52, 44, 6): b.kutu(0, -.004, z, .18, .02, 2.4, Color("b9b4a4"))
		for z in [-22.0, 14.0]:
			b.kutu(0, -.009, z, 90, .02, 6.0, Doga.renk("6c6963", Doga.ASFALT))
			for i in 8: b.kutu(-4.2 + i * 1.2, .0, z + 3.9, .6, .02, 1.6, Color("cfcabb"))
		for i in 90: b.kutu(_r(-30, 30), -.006 + (i % 4) * .001, _r(-70, 55), _r(.8, 3.0), .02, _r(.8, 3.0), Doga.renk(["8f856f", "b4a98f", "7d766a"][i % 3], T), 1.0, _r(0, PI))
	# Krater, yanık izi, taş, moloz, boş kovan
	for p in [Vector2(-9, 24), Vector2(7.5, 1), Vector2(-6, -17), Vector2(10, -24), Vector2(-10.5, -41), Vector2(5, -44), Vector2(11, 31), Vector2(-3.5, 37)]:
		_krater(b, p, _r(1.0, 1.9))
	for i in 700:
		var p := Vector2(_r(-24, 24), _r(-60, 50))
		var k := _r(.05, .2)
		b.kutu(p.x, 0, p.y, k, k * .5, k * _r(.6, 1.8), [Color("8f7b58"), Color("6e5f45"), Color("c9b791"), Color("5d5a52")][i % 4], .8, _r(0, PI))
	for i in 160:
		var z: float = h.SIPER[i % 3] + _r(.2, 1.8)
		b.kutu(_r(-11, 11), .005, z, .04, .03, .1, Color("c9a24a"), 1.0, _r(0, PI))
	if sehir:
		for i in 420:
			var p := _kenar(8.5, 13.5)
			var k := _r(.1, .55)
			b.kutu(p.x, 0, p.y, k, k * _r(.3, .7), k * _r(.6, 1.6), [Color("b9ad98"), Color("837866"), Color("9d6a4b"), Color("6f6a62")][i % 4], .85, _r(0, PI))

func _tas(b, x: float, z: float, r: float, c: Color) -> void:
	b.koni(x, -.02, z, r, r * 1.2, c, 5, c.lightened(.15))

func _krater(b, p: Vector2, r: float) -> void:
	b.koni(p.x, -.01, p.y, r * 1.35, .035, Color("6f5c40"), 11, Color("6f5c40"))
	b.koni(p.x, .0, p.y, r * .85, .05, Color("33291d"), 9, Color("2a2118"))
	for i in 11:
		var a := TAU * i / 11.0 + _r(-.2, .2)
		_tas(b, p.x + cos(a) * r * 1.2, p.y + sin(a) * r * 1.2, _r(.1, .26), Color("9a835c"))

# --- Ortak eşya --------------------------------------------------------------

func _varil(b, x: float, z: float, c: Color) -> void:
	Esya.sil(b, Vector3(x, 0, z), Vector3(x, .95, z), .36, .36, c, 9)
	for y in [.25, .65]: Esya.sil(b, Vector3(x, y, z), Vector3(x, y + .06, z), .39, .39, c.darkened(.3), 9, false)

func _sandik(b, x: float, z: float, aci: float, c := Color("6b6a3c")) -> void:
	b.kutu(x, 0, z, 1.2, .55, .7, c, 1.0, aci)
	b.kutu(x, .55, z, 1.24, .07, .74, c.lightened(.12), 1.0, aci)
	b.kutu(x, .2, z, 1.22, .08, .72, c.darkened(.35), 1.0, aci)

func _torba(b, x: float, z: float, n: int, aci: float) -> void:
	var d := Vector2(cos(aci), -sin(aci))
	for kat in 3:
		for i in n - kat % 2:
			var o := (i - (n - 1) / 2.0 + (kat % 2) * .5) * .62
			b.kutu(x + d.x * o, kat * .26, z + d.y * o, .58, .25, .5, Color("b39d70") if (i + kat) % 2 else Color("9d885e"), .85, aci)

## Tekerlekli makineli tüfek yüklü pikap.
func _pikap(p: Vector2, aci: float, yanik: bool) -> void:
	var b := Modeller.Kurucu.new()
	var c := Color("2b2723") if yanik else Color("8d8266")
	b.kutu(0, .55, -.2, 1.9, .55, 4.3, c)
	b.kutu(0, 1.1, -1.15, 1.8, .75, 1.5, c.lightened(.08), .85)
	b.kutu(0, 1.3, -1.92, 1.5, .4, .04, Color("10151a"))
	for x in [-.92, .92]:
		b.kutu(x, 1.1, 1.0, .08, .35, 1.9, c.darkened(.15))
		for z in [-1.6, 1.35]:
			Esya.sil(b, Vector3(x - .18 * signf(x), .42, z), Vector3(x + .16 * signf(x), .42, z), .44, .44, Color("15130f"), 10)
			Esya.sil(b, Vector3(x + .17 * signf(x), .42, z), Vector3(x + .2 * signf(x), .42, z), .2, .2, Color("6a655a"), 8)
	Esya.sil(b, Vector3(0, 1.1, .9), Vector3(0, 2.0, .9), .09, .09, Color("24261f"), 6)
	b.kutu(0, 1.95, .9, .24, .22, .7, Color("24261f"))
	Esya.sil(b, Vector3(0, 2.06, 1.2), Vector3(0, 2.1, 2.4), .045, .04, Color("191b16"), 6)
	var m: MeshInstance3D = s._dekor(b.bitir(), p, aci)
	if yanik:
		m.rotation.z = .12
		duman.append(Vector3(p.x, 1.4, p.y))

func _hurda(p: Vector2, aci: float, no: int) -> void:
	var m: MeshInstance3D = s._dekor(Doga.trafikte(no), p, aci)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = [Color("2a2420"), Color("4a3326"), Color("3a3936")][no % 3]
	mat.roughness = 1.0
	m.material_override = mat
	m.rotation.z = _r(-.14, .14)
	if no % 2 == 0: duman.append(Vector3(p.x, 1.2, p.y))

func _ocak(b, p: Vector2) -> void:
	for i in 8: _tas(b, p.x + cos(i * .785) * .55, p.y + sin(i * .785) * .55, .18, Color("5a554c"))
	for i in 5: b.koni(p.x + _r(-.25, .25), 0, p.y + _r(-.25, .25), .16, _r(.35, .7), Color("ff8a1e"), 5, Color("ffe27a"))
	duman.append(Vector3(p.x, .7, p.y))

func _direk(b, x: float, z: float) -> void:
	Esya.sil(b, Vector3(x, 0, z), Vector3(x, 6.2, z), .16, .11, Color("4a3a28"), 6)
	b.kutu(x, 5.7, z, 1.6, .12, .12, Color("4a3a28"))

# --- Vadi --------------------------------------------------------------------

func manzara(ekle: Callable, gece: bool) -> void:
	if h.yer == "magara": _vadi(ekle, gece)
	else: _kasaba(ekle, gece)

func _vadi(ekle: Callable, gece: bool) -> void:
	var tepeler: Array = []
	for t in 3:
		var b := Modeller.Kurucu.new()
		var c: Color = [Color("96794f"), Color("a48a5e"), Color("856b47")][t]
		b.koni(0, -.05, 0, 1.0, .85, c, 9, c.lightened(.14))
		b.koni(.55, -.05, .25, .6, .55, c.darkened(.1), 7)
		b.koni(-.5, -.05, -.2, .7, .42, c.lightened(.06), 6)
		b.koni(.15, .28, -.1, .52, .5, c.lightened(.1), 7, c.lightened(.22))
		for i in 9:
			var a := TAU * i / 9.0
			b.koni(cos(a) * .92, -.05, sin(a) * .92, .16 + (i % 3) * .05, .14 + (i % 2) * .08, c.darkened(.18), 5)
		tepeler.append(b.bitir())
	for i in 80:
		var o := _r(3.5, 10)
		ekle.call(tepeler[i % 3], _kenar(27, 60, -95, 45), rs.randf() * TAU, Vector3(o, o * _r(.6, 1.2), o))
	for i in 130:
		var o := _r(.35, 1.2)
		ekle.call(tepeler[i % 3], _kenar(14, 25, -58, 45), rs.randf() * TAU, Vector3(o, o * .8, o))
	# Bitki örtüsü: çalı ve seyrek ağaç
	for i in 150:
		var p := _kenar(9.5, 26, -55, 50)
		var o := _r(.45, 1.0)
		ekle.call(Doga.cali(i % 3, true), p, rs.randf() * TAU, Vector3(o, o * .7, o))
	for i in 26:
		var o := _r(.6, 1.0)
		ekle.call(Doga.agac(i % 4, true), _kenar(15, 26, -40, 50), rs.randf() * TAU, Vector3(o, o, o))
	# Yıkık taş evler
	for x in [[Vector2(-18, 33), .7], [Vector2(19, 24), -.9], [Vector2(-19.5, -9), 1.3]]:
		ekle.call(Sehir.koyevi(int(x[0].x) % 3 + 3, gece), x[0], x[1], Vector3.ONE * .9)
	# Düşman kampı: çadırlar, sandıklar, variller, ocak, torba mevzileri
	var b := Modeller.Kurucu.new()
	for x in [[-16.0, -38.0, .3], [16.5, -44.0, -.4], [-17.0, -53.0, -.2], [15.0, -12.0, .5]]:
		b.koni(x[0], 0, x[1], 2.6, 1.9, Color("5f6340"), 4, Color("77794e"))
		b.kutu(x[0] + .2, 0, x[1] + 1.75, .9, 1.0, .1, Color("20190f"), .4, x[2])
		for k in 4: _sandik(b, x[0] + _r(-3.5, 3.5), x[1] + _r(2.6, 4.2), _r(0, PI))
	for p in [Vector2(-14.5, -33), Vector2(14, -38), Vector2(-14, -48), Vector2(13.8, -17)]:
		for i in 3: _varil(b, p.x + i * .75, p.y + (i % 2) * .5, [Color("6d3b2c"), Color("4a5a3a"), Color("54606a")][i])
	for p in [Vector2(-13.8, -43), Vector2(14.2, -50), Vector2(12.6, -30)]: _ocak(b, p)
	for x in [[-13.2, -7.0, 5], [13.2, -7.0, 5], [-13.4, -29.0, 6], [13.4, -51.0, 6], [-13.2, 9.0, 4], [13.2, -34.0, 4]]:
		_torba(b, x[0], x[1], x[2], PI / 2 * .8 * signf(x[0]))
	# Gözetleme kuleleri
	for p in [Vector2(-15.5, -22), Vector2(15.5, -56)]:
		for dx in [-.9, .9]:
			for dz in [-.9, .9]: Esya.sil(b, Vector3(p.x + dx * 1.2, 0, p.y + dz * 1.2), Vector3(p.x + dx, 3.6, p.y + dz), .1, .08, Color("5a4630"), 5)
		b.kutu(p.x, 3.6, p.y, 2.4, .15, 2.4, Color("6a5338"))
		_torba(b, p.x, p.y + 1.0, 3, 0.0)
		for dx in [-1.1, 1.1]: Esya.sil(b, Vector3(p.x + dx, 3.7, p.y), Vector3(p.x + dx, 5.4, p.y), .06, .06, Color("5a4630"), 5)
		b.koni(p.x, 5.4, p.y, 2.0, .7, Color("4f5436"), 4)
	for z in range(-54, 46, 14): _direk(b, -12.9, z)
	for z in range(-54, 32, 14):
		for dx in [-.7, .7]: Esya.hat(b, [Vector3(-12.9 + dx, 5.8, z), Vector3(-12.9 + dx, 5.3, z + 7), Vector3(-12.9 + dx, 5.8, z + 14)], .02, Color("23201c"), 3)
	# Kayalık yamaç ve mağara ağzı
	for i in 58:
		var x := -44.0 + i * 1.55
		if absf(x) < 5.5: continue
		var o := _r(2.5, 5.0)
		ekle.call(tepeler[i % 3], Vector2(x, h.GIRIS_Z - 4.0 - _r(0, 5)), rs.randf() * TAU, Vector3(o, o * 1.5, o * .8))
	for sx in [-1.0, 1.0]:
		b.koni(sx * 5.2, -.1, h.GIRIS_Z - .6, 3.0, 7.0, Color("7d6444"), 9, Color("9a805a"))
		b.koni(sx * 3.6, -.1, h.GIRIS_Z + .2, 1.3, 3.4, Color("8a704c"), 7)
		b.koni(sx * 6.8, -.1, h.GIRIS_Z + 1.2, 1.6, 2.2, Color("75603f"), 6)
		_torba(b, sx * 6.0, h.GIRIS_Z + 4.5, 5, 0.0)
		Esya.sil(b, Vector3(sx * 3.1, 0, h.GIRIS_Z - .9), Vector3(sx * 3.1, 3.7, h.GIRIS_Z - .9), .22, .22, Color("4d3b26"), 6)
	b.kutu(0, 3.7, h.GIRIS_Z - 1.4, 8.0, 2.6, 2.4, Color("846a48"))
	b.kutu(0, 3.5, h.GIRIS_Z - .2, 6.8, .35, .35, Color("4d3b26"))
	for x in [-2.6, -.6, 1.7]: b.koni(x, 5.8, h.GIRIS_Z - 1.3, 1.9, 2.0 + absf(x) * .3, Color("93794f"), 6)
	b.kutu(0, 0, h.GIRIS_Z - 1.6, 6.0, 3.75, .5, Color("17110b"))
	s._dekor(b.bitir(), Vector2.ZERO, 0.0)
	for x in [[Vector2(-10.6, -12), 1.9, false], [Vector2(15.5, -28), .4, true], [Vector2(-15, 16), -.3, true], [Vector2(11.5, -55), -1.7, false]]:
		_pikap(x[0], x[1], x[2])
	for p in [Vector2(-7.5, h.GIRIS_Z + 2.0), Vector2(14.5, 6)]:
		s._dekor(Esya.bayrak("1d1d1d"), p, 0.0)

# --- Kasaba ------------------------------------------------------------------

func _kasaba(ekle: Callable, gece: bool) -> void:
	var evler: Array = []
	for t in 6:
		var b := Modeller.Kurucu.new()
		var duvar: Color = [Color("c2ab86"), Color("b7b0a2"), Color("a98e6c"), Color("cbbb9b"), Color("9d968c"), Color("b98f6e")][t]
		var yuk := 3.2 * (1 + t % 3)
		b.kutu(0, 0, 0, 7.0, yuk, 6.0, duvar)
		b.kutu(0, 0, 3.03, 7.04, .5, .06, duvar.darkened(.3))
		for kat in 1 + t % 3:
			b.kutu(0, kat * 3.2 + 3.0, 3.06, 7.1, .2, .12, duvar.darkened(.18))
			for x in [-2.3, 0.0, 2.3]:
				var acik: bool = (kat + t + int(x)) % 3 == 0
				b.kutu(x, .9 + kat * 3.2, 3.02, 1.1, 1.3, .06, Color("ffd68a") if acik and gece else Color("221d18"))
				b.kutu(x, .82 + kat * 3.2, 3.1, 1.3, .1, .16, duvar.darkened(.25))
				b.kutu(x, 2.22 + kat * 3.2, 3.08, 1.3, .12, .12, duvar.darkened(.25))
				if (int(x) + kat + t) % 2: for dx in [-.78, .78]: b.kutu(x + dx, .9 + kat * 3.2, 3.08, .4, 1.3, .05, [Color("4f6f6a"), Color("7a4a38"), Color("56657f")][t % 3])
			if kat > 0 and t % 2 == 0:      # balkon
				b.kutu(-1.2, kat * 3.2 + .55, 3.5, 3.2, .14, 1.0, duvar.darkened(.2))
				for i in 9: b.kutu(-2.7 + i * .375, kat * 3.2 + .69, 3.97, .05, .75, .05, Color("3a342c"))
				b.kutu(-1.2, kat * 3.2 + 1.44, 3.97, 3.2, .07, .08, Color("3a342c"))
		# Kurşun delikleri, çatlak ve kopmuş sıva
		for i in 26: b.kutu(-3.2 + fmod(i * 1.37, 6.4), .5 + fmod(i * .83, yuk - .8), 3.04, .1, .1, .02, Color("4a4035"))
		b.kutu(1.6 - t * .6, yuk * .45, 3.035, 1.5, 1.3, .03, Color("8a5a42"))
		# Yıkık üst: kalan duvarlar, demirler, su deposu
		for i in 7:
			var x := -3.2 + i * 1.05
			b.kutu(x, yuk, 2.75 if i % 2 else -2.75, .9, .25 + ((i * 3 + t) % 5) * .32, .4, duvar.darkened(.12))
			b.kutu(x + .4, yuk, 2.75 if i % 2 else -2.75, .04, .9 + (i % 3) * .3, .04, Color("4a3428"))
		if t % 2: 
			Esya.sil(b, Vector3(1.4, yuk, -.8), Vector3(1.4, yuk + 1.3, -.8), .65, .65, Color("5f7180"), 10)
			b.kutu(-1.6, yuk, 0, 1.4, .08, 2.2, Color("2c3a52"), 1.0, .3)
		for i in 14: b.kutu(-3.2 + i * .48, 0, 3.4 + (i % 3) * .3, .7, .2 + (i * 7 % 4) * .14, .6, duvar.darkened(.2), .7, i * .7)
		evler.append(b.bitir())
	for sol in [-1.0, 1.0]:
		var z := 46.0
		var i := 0 if sol < 0 else 3
		while z > -62.0:
			if absf(z + 22.0) > 4.5 and absf(z - 14.0) > 4.5: ekle.call(evler[i % 6], Vector2(sol * (17.0 + (i % 2) * 1.2), z), -sol * PI / 2, Vector3.ONE)
			ekle.call(evler[(i + 2) % 6], Vector2(sol * (27.0 + (i % 3)), z - 3.0), -sol * PI / 2, Vector3(1, 1.25, 1))
			ekle.call(evler[(i + 4) % 6], Vector2(sol * (38.0 + (i % 2) * 2), z + 2.0), -sol * PI / 2, Vector3(1, .9, 1))
			z -= 8.2
			i += 1
	for x in [-22.0, -14.0, 14.0, 22.0]: ekle.call(evler[int(absf(x)) % 6], Vector2(x, h.GIRIS_Z - 4.0), 0.0, Vector3.ONE)
	var b := Modeller.Kurucu.new()
	# Pazar tezgâhları, tenteler, direk ve teller, palmiye, mevziler
	for i in 14:
		var sx := -1.0 if i % 2 else 1.0
		var z := 36.0 - i * 6.6
		var c: Color = [Color("9c3d34"), Color("2f6b72"), Color("b98a2c"), Color("5a7040")][i % 4]
		b.kutu(sx * 12.9, 2.3, z, 1.7, .1, 3.0, c, 1.0)
		for k in 5: b.kutu(sx * 12.05, 2.05, z - 1.2 + k * .6, .06, .28, .3, c.lightened(.2 if k % 2 else 0.0))
		for dz in [-1.35, 1.35]: b.kutu(sx * 12.2, 0, z + dz, .08, 2.3, .08, Color("4a4238"))
		b.kutu(sx * 13.0, 0, z, .9, .8, 2.4, Color("7a5a38"))
		for k in 8: b.koni(sx * (12.75 + (k % 2) * .4), .8, z - 1.0 + (k / 2) * .65, .2, .22, [Color("d1662e"), Color("7d9a3a"), Color("b8323a")][(i + k / 2) % 3], 6)
	for z in range(-52, 46, 13):
		_direk(b, -10.6, z)
		if z < 30:
			Esya.hat(b, [Vector3(-10.6, 5.8, z), Vector3(-10.6, 5.2, z + 6.5), Vector3(-10.6, 5.8, z + 13)], .02, Color("23201c"), 3)
			Esya.hat(b, [Vector3(-10.6, 5.8, z), Vector3(0, 4.9, z + 3), Vector3(12.8, 4.6, z + 6)], .015, Color("23201c"), 3)
	for p in [Vector2(12.6, 40), Vector2(-12.8, 22), Vector2(13.0, -3), Vector2(-12.6, -36), Vector2(12.8, -47), Vector2(-13.2, 46)]:
		var u := Vector3(p.x, 0, p.y)
		Esya.sil(b, u, u + Vector3(.35, 4.6, .15), .2, .13, Color("7a5c3a"), 7)
		for k in 8:
			var a := TAU * k / 8.0 + _r(-.2, .2)
			var tepe := u + Vector3(.35, 4.6, .15)
			Esya.hat(b, [tepe, tepe + Vector3(cos(a) * 1.1, .35, sin(a) * 1.1), tepe + Vector3(cos(a) * 2.1, -.45, sin(a) * 2.1)], .09, Color("52732f") if k % 2 else Color("6b8a3a"), 4)
	for x in [[-11.6, -7.0, 4], [11.6, -29.0, 5], [-11.4, -51.0, 4], [11.4, 9.0, 4], [-6.5, h.GIRIS_Z + 4.0, 5], [6.5, h.GIRIS_Z + 4.0, 5]]:
		_torba(b, x[0], x[1], x[2], 0.0)
	for p in [Vector2(-12.2, 3), Vector2(12.0, -19), Vector2(-12.4, -25), Vector2(12.4, 27)]:
		for i in 3: _varil(b, p.x, p.y + i * .75, [Color("6d3b2c"), Color("355a6a"), Color("7a6a30")][i])
		_sandik(b, p.x - signf(p.x) * 1.1, p.y + .6, 1.2, Color("7a5a38"))
	_ocak(b, Vector2(11.8, -40))
	_ocak(b, Vector2(-11.8, 30))
	# Hedef ev
	var z: float = h.GIRIS_Z - 3.0
	b.kutu(0, 0, z, 11.0, 6.4, 6.0, Color("bba27c"))
	b.kutu(0, 6.4, z, 11.4, .35, 6.4, Color("8d7656"))
	for i in 11: b.kutu(-5.2 + i * 1.04, 6.75, z + 3.0, .55, .5, .3, Color("9a8260"))
	b.kutu(0, 0, z + 3.04, 1.8, 2.7, .1, Color("17100a"))
	b.kutu(0, 2.7, z + 3.3, 2.6, .18, .7, Color("7a4a38"))
	for x in [-4.0, -2.0, 2.0, 4.0]:
		for y in [1.1, 4.2]:
			b.kutu(x, y, z + 3.04, 1.1, 1.3, .08, Color("221d18"))
			b.kutu(x, y - .08, z + 3.12, 1.3, .1, .14, Color("8d7656"))
	b.kutu(0, 4.2, z + 3.04, 1.3, 1.3, .08, Color("221d18"))
	b.kutu(-.6, 4.3, z + 3.2, .05, 1.0, .05, Color("24261f"))
	s._dekor(b.bitir(), Vector2.ZERO, 0.0)
	for x in [[Vector2(-10.2, 27), .3, 1], [Vector2(10.4, 17), -2.9, 2], [Vector2(-10.0, -1), 2.4, 4], [Vector2(10.6, -11), .2, 7], [Vector2(-10.3, -20), 1.7, 3],
		[Vector2(9.9, -38), 2.0, 8], [Vector2(-10.6, -46), -.4, 11], [Vector2(3.6, 41), 1.5, 6]]:
		_hurda(x[0], x[1], x[2])
	_pikap(Vector2(11.0, -54), -2.2, false)
	s._dekor(Esya.cesme(true), Vector2(-12.6, 12), 0.0)
	s._dekor(Esya.bufe(1), Vector2(12.8, 12), -PI / 2)

# --- Mağaranın içi -----------------------------------------------------------

func magara_ici() -> void:
	var b := Modeller.Kurucu.new()
	var T := Doga.TOPRAK
	b.kutu(0, -.3, -229, 70, .2, 110, Color("0d0a07"))
	b.kutu(0, -.12, -229, 15, .12, 70, Doga.renk("75603f", T))
	for i in 60: b.kutu(_r(-5.5, 5.5), -.004 + (i % 4) * .001, _r(-262, -196), _r(1.0, 2.8), .012, _r(.8, 2.4), Doga.renk(["63503a", "87704e", "5a4a36"][i % 3], T), 1.0, _r(0, PI))
	for i in 420:
		var k := _r(.05, .28)
		b.kutu(_r(-6.6, 6.6), 0, _r(-262, -196), k, k * .5, k * _r(.6, 1.6), [Color("584733"), Color("80694b"), Color("41362a"), Color("96805c")][i % 4], .8, _r(0, PI))
	# Su birikintileri
	for p in [Vector2(-1.5, -208), Vector2(2.2, -227), Vector2(-2.4, -246)]:
		b.koni(p.x, -.005, p.y, _r(.9, 1.5), .02, Color("1d2d38"), 11, Color("31505f"))
	# Kaya duvarlar; odaların arasında geçit daralır ve ahşapla desteklenir.
	var z := -195.0
	var i := 0
	while z > -264.0:
		for sx in [-1.0, 1.0]:
			var r := _r(1.5, 2.4)
			b.koni(sx * (8.0 + _r(0, .6)), -.2, z, r, _r(2.2, 3.6), [Color("7a6347"), Color("66523a"), Color("8b7253")][i % 3], 7, Color("9d835f"))
			b.koni(sx * 9.8, -.2, z + .9, r * 1.3, 3.8, Color("4a3a28"), 5)
			b.koni(sx * _r(6.6, 7.2), -.1, z + _r(-.8, .8), _r(.35, .8), _r(.4, 1.2), Color("5d4b35"), 6, Color("8f7755"))
			if absf(z + 216.0) < 1.0 or absf(z + 235.0) < 1.0:
				b.koni(sx * 6.4, -.2, z, 1.5, 2.6, Color("735d43"), 7, Color("93795a"))
				b.kutu(sx * 5.0, 0, z, .35, 3.0, .35, Color("6a4a2a"))
		z -= 1.9
		i += 1
	for p in [-216.0, -235.0]:
		b.kutu(0, 3.0, p, 10.4, .28, .3, Color("5a3e22"))
		for x in [-4.6, 4.6]: b.kutu(x, 2.5, p, .9, .14, .2, Color("5a3e22"), 1.0)
	for x in range(-8, 9, 2): b.koni(x, -.2, -264.0, 1.9, 3.6, Color("5c4a34"), 7)
	# Cephanelik, yataklar, silah askıları, jeneratör, kablo ve fenerler
	for p in [Vector2(-5.8, -207), Vector2(5.9, -210), Vector2(-5.6, -226), Vector2(5.7, -229), Vector2(-5.5, -255), Vector2(5.6, -247)]:
		_sandik(b, p.x, p.y, _r(-.3, .3), Color("5d6238"))
		_sandik(b, p.x + .15, p.y + .9, _r(-.3, .3), Color("4c5230"))
		b.kutu(p.x + .2, .62, p.y, .8, .4, .5, Color("43492c"), 1.0, .4)
		_varil(b, p.x - signf(p.x) * .2, p.y - 1.3, Color("7b3b2c"))
	for p in [Vector2(-4.9, -230), Vector2(4.9, -217), Vector2(4.4, -256), Vector2(-5.2, -213), Vector2(5.2, -241)]:
		b.kutu(p.x, 0, p.y, .95, .14, 2.1, Color("3f5a6a") if int(p.y) % 2 else Color("6a3f38"))
		b.kutu(p.x, .14, p.y - .75, .7, .14, .42, Color("b9ad96"))
		b.kutu(p.x + .15, .14, p.y + .3, .6, .08, .9, Color("8a7a58"), 1.0, .2)
	for p in [Vector2(-6.3, -219), Vector2(6.3, -238)]:
		b.kutu(p.x, 0, p.y, .2, 1.5, 2.2, Color("5a3e22"))
		for k in 5: b.kutu(p.x - signf(p.x) * .16, .2, p.y - .8 + k * .4, .07, 1.3, .07, Color("20241c"), 1.0, .2)
	b.kutu(-4.9, 0, -241, 1.4, .8, .9, Color("8a6a2a"))
	b.kutu(-4.9, .8, -241, .8, .25, .6, Color("2c2f28"))
	Esya.hat(b, [Vector3(-4.9, .05, -241), Vector3(-6.2, .05, -232), Vector3(-5.9, .05, -220), Vector3(-6.3, .05, -204)], .05, Color("14120f"), 4)
	for p in [Vector2(-6.4, -204), Vector2(6.4, -222), Vector2(-6.4, -240), Vector2(6.4, -252), Vector2(-3.0, -260), Vector2(3.0, -260)]:
		b.kutu(p.x, 0, p.y, .12, 1.7, .12, Color("3a2c1c"))
		b.kutu(p.x, 1.7, p.y, .3, .34, .3, Color("ffd27a"))
	for p in [Vector2(-3.6, -221), Vector2(3.8, -244)]: _ocak(b, p)
	# Elebaşının odası: halı, harita masası, telsiz, bayrak
	b.kutu(0, 0, -255.5, 7.0, .02, 6.0, Color("5a2b24"))
	b.kutu(0, .005, -255.5, 6.0, .02, 5.0, Color("7a3d30"))
	b.kutu(0, 0, -257, 3.0, .85, 1.3, Color("4a3522"))
	b.kutu(-.4, .85, -257, 1.5, .03, .9, Color("d8cba6"))
	for k in 5: b.kutu(-.9 + k * .3, .885, -257.2 + (k % 2) * .3, .1, .02, .1, Color("b8323a"))
	b.kutu(.9, .85, -257, .6, .4, .4, Color("2f3326"))
	b.kutu(1.1, 1.25, -257, .04, .7, .04, Color("20241a"))
	b.kutu(0, 1.2, -262.0, 3.4, 1.8, .1, Color("17140f"))
	b.kutu(0, 1.9, -261.9, 1.6, .3, .06, Color("d8d4c4"))
	var m: MeshInstance3D = s._dekor(b.bitir(), Vector2.ZERO, 0.0)
	m.material_override = Doga.zemin_mat(false)
