class_name Yol
extends RefCounted
## Konvoy görevlerinin yol haritaları: otoban, dağ geçidi, köprü. Konvoy x=0 şeridinde kuzeye (-z) gider.
## Yol, konvoyun çıktığı konutun gerisinden varılan konutun ötesine kadar uzanır.
## Tam yolculukta pusu yerinin gerisinde bir viraj vardır: saldırganlar ancak viraj dönülünce görünür.
const VIRAJ_BAS := 75.0
const VIRAJ_SON := 135.0
const VIRAJ := 36.0             # virajın gerisinde yol bu kadar doğuda kalır

## Yolun z'deki ortasının yana kayması ve o noktadaki yön (araç ve kabin bu açıyla durur).
static func kay(k, z: float) -> float: return VIRAJ * smoothstep(VIRAJ_BAS, VIRAJ_SON, z) if k.uzun else 0.0
static func yonu(k, z: float) -> float: return atan((kay(k, z + .5) - kay(k, z - .5)))

## Düz kurulan yol ağını viraja büker.
static func buk(k, ag: ArrayMesh) -> ArrayMesh:
	if not k.uzun: return ag
	var o := ArrayMesh.new()
	for i in ag.get_surface_count():
		var a := ag.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for j in v.size(): v[j].x += kay(k, v[j].z)
		a[Mesh.ARRAY_VERTEX] = v
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		o.surface_set_material(i, ag.surface_get_material(i))
	return o

const ADLAR := {"otoban": "Çevre otoyolu", "dag": "Dağ geçidi", "kopru": "Boğaz köprüsü"}

static func zemin(s, b, h: String) -> void:
	var asfalt := Doga.renk("6c6f73", Doga.ASFALT)
	var boya := Doga.renk("d8d7cd", Doga.BOYA)
	var cim := Doga.renk("6a7a42", Doga.CIM)
	var beton := Doga.renk("b4b2aa", Doga.BETON)
	var bas := -240.0
	var son: float = s.konvoy.yol_sonu
	var boy := son - bas
	var o := (son + bas) * .5
	var k: Array = _konutlar(s.konvoy)
	# Boydan boya parçalar kısa kutulardan dizilir: viraja bükülebilsin.
	var uz := func(x: float, y: float, w: float, yk: float, renk: Color):
		var z := bas
		while z < son:
			var d := minf(3.0, son - z)
			b.kutu(x, y, z + d * .5, w, yk, d, renk)
			z += d
	match h:
		"otoban":
			uz.call(0, -.22, 320, .2, cim)
			uz.call(2.4, -.2, 20, .2, asfalt)
			uz.call(-17.5, -.2, 14, .2, asfalt)
			for z in range(-240, int(son), 5):
				for x in [-2.4, 2.4, 7.2, -17.5]: b.kutu(x, 0, z, .15, .02, 2.4, boya)
			for x in [-7.2, 11.9, -11.0, -24.0]: uz.call(x, 0, .18, .018, Doga.renk("d9b84a", Doga.BOYA))
			for z in range(-240, int(son), 4):
				b.kutu(-8.9, 0, z, .7, .45, 3.9, beton)
				b.kutu(-8.9, .45, z, .3, .45, 3.9, beton)
				for x in [13.4, -25.6]:      # çelik bariyer
					if x > 0 and _konutta(k, z): continue
					b.kutu(x, 0, z, .12, .75, .12, Color("7f8890"))
					b.kutu(x, .55, z + 2, .08, .28, 4.0, Color("aab3bb"))
			# Üst geçit ve yön levhası
			for x in [-27.0, -8.9, 15.5]: b.kutu(x, 0, -222, 1.4, 5.2, 2.4, beton)
			b.kutu(-5.8, 5.2, -222, 46, .8, 6, beton)
			for x in [-6.0, 12.6]: b.kutu(x, 0, -208, .3, 6.4, .3, Color("7f8890"))
			b.kutu(3.3, 5.4, -208, 19, 2.0, .2, Color("1c6b4a"))
		"dag":
			uz.call(0, -.22, 320, .2, Doga.renk("7d7a62", Doga.TOPRAK))
			uz.call(0, -.2, 12.4, .2, asfalt)
			for s2 in [-1, 1]:
				uz.call(s2 * 9.6, -.195, 6.8, .2, Doga.renk("8d8069", Doga.TOPRAK))
				uz.call(s2 * 5.7, 0, .16, .018, boya)
			for z in range(-240, int(son), 6): b.kutu(2.4, 0, z, .15, .02, 2.6, Doga.renk("d9b84a", Doga.BOYA))
			for z in range(-240, int(son), 3):
				if _konutta(k, z): continue
				b.kutu(14.6, 0, z, .3, .8, .3, Color("e8e6df"))
				b.kutu(14.6, .8, z, .32, .18, .32, Color("c8342f"))
		"kopru":
			uz.call(0, -.2, 22, .2, asfalt)
			for z in range(-240, int(son), 5):
				for x in [-4.8, -2.4, 2.4, 4.8]: b.kutu(x, 0, z, .14, .02, 2.4, boya)
			for s2 in [-1, 1]:
				uz.call(s2 * 9.4, 0, 2.6, .16, Doga.renk("a39c91", Doga.KILIT))
				for z in range(-240, int(son), 3):      # korkuluk konutların önünde açıktır
					if s2 > 0 and _konutta(k, z): continue
					b.kutu(s2 * 10.9, 0, z, .3, 1.0, 3.02, Color("a8b0b8"))
					b.kutu(s2 * 10.9, 1.0, z, .18, .35, .18, Color("8b949d"))
				# Kuleler ve askı halatları
				for i_ in int(boy / 96.0):
					var z: float = -158.0 + i_ * 96.0
					if s2 > 0 and (_konutta(k, z) or _konutta(k, z - 25.0) or _konutta(k, z + 25.0)): continue
					b.kutu(s2 * 12.2, -3, z, 1.8, 19, 1.8, Color("b8432f"))
					# Ana halat kuleden açıklığa sarkar; askılar ondan tabliyeye iner.
					for i in range(-30, 31):
						var zz: float = z + i * 1.3
						var y := 1.6 + 14.4 * pow(absf(i) / 30.0 - 1.0, 2)
						b.kutu(s2 * 11.6, 1.0 + y - .25, zz, .2, .5, 1.36, Color("b8432f"))
						if i % 4 == 0: b.kutu(s2 * 11.6, 1.0, zz, .07, y, .07, Color("c9563f"))
			for x in [-70.0, 70.0]: Mekan._su(s, Vector2(x, o), Vector2(117, boy), s._gece, -.1)

## Yol donatısı: asfalt yaması, lastik izi, rögar, yön levhası, kilometre taşı; otobanda yol kenarı tesisleri.
static func donati(s, b, h: String) -> void:
	var rs := RandomNumberGenerator.new()
	rs.seed = 515 + h.length()
	var son: float = s.konvoy.yol_sonu
	var k := _konutlar(s.konvoy)
	var serit: Array = {"otoban": [-4.8, 0.0, 4.8, 9.6, -14.2, -20.8], "dag": [0.0, 4.6, -3.2], "kopru": [-3.6, 0.0, 3.6, 7.0, -7.0]}[h]
	for z in range(-232, int(son), 7):
		var x: float = serit[rs.randi() % serit.size()] + rs.randf_range(-.5, .5)
		var zz := z + rs.randf_range(-2.0, 2.0)
		match rs.randi() % 5:
			0, 1:      # asfalt yaması
				b.kutu(x, 0, zz, rs.randf_range(1.0, 2.0), .006 + rs.randf() * .002, rs.randf_range(1.6, 4.5), Doga.renk("55575c" if rs.randf() < .6 else "7b7d80", Doga.ASFALT))
			2:         # fren izi
				var a := rs.randf_range(-.08, .08)
				for q in [-.75, .75]: b.kutu(x + q, 0, zz, .24, .009, rs.randf_range(3.0, 7.5), Color("303236"), 1.0, a)
			3:         # rögar
				Mekan._daire(b, Vector2(x, zz), .42, Color("45484d"), .012)
				Mekan._daire(b, Vector2(x, zz), .26, Color("66696f"), .014)
			4:         # çatlak
				var p := Vector2(x, zz)
				var yol := [p]
				for j in 4:
					p += Vector2(rs.randf_range(-.35, .35), rs.randf_range(.3, .8))
					yol.append(p)
				Mekan._serit(b, yol, .05, Color("3b3d41"), .011)
	var yazi := func(t: String, p: Vector3, boy: float, r := Color.WHITE):
		var l := Modeller._yazi(t, r, boy)
		l.position = p + Vector3(kay(s.konvoy, p.z), 0, 0)
		s.add_child(l)
	# Dikili şeyler ayrı ağdadır: zemin malzemesi karda onları bembeyaz kaplardı.
	var d := Modeller.Kurucu.new()
	var kenar: float = {"otoban": 14.3, "dag": 13.2, "kopru": 11.6}[h]
	for i in int((son + 220.0) / 34.0):      # kilometre taşları
		var z := -215.0 + i * 34.0
		if _konutta(k, z): continue
		d.kutu(kenar, 0, z, .1, .9, .1, Color("7f8890"))
		d.kutu(kenar, .9, z, .9, .55, .07, Color("23527a"))
		yazi.call("km %d" % (48 - i), Vector3(kenar, 1.18, z + .06), .0055)
	var adlar := ["HAVALİMANI  8\nMERKEZ  14", "LİMAN  5\nSANAYİ  11", "BAŞKONUT  3", "KUZEY ÇIKIŞI  2\nGİŞELER  6", "MERKEZ  4"]
	for i in int((son + 180.0) / 74.0):      # yön levhaları
		var z := -168.0 + i * 74.0
		if _konutta(k, z) or _konutta(k, z - 6.0): continue
		d.kutu(kenar + .9, 0, z, .24, 4.4, .24, Color("7f8890"))
		d.kutu(kenar - 2.6, 4.2, z, 7.2, .16, .16, Color("7f8890"))
		d.kutu(kenar - 3.6, 2.9, z, 5.0, 1.7, .12, Color("1c6b4a") if h != "dag" else Color("23527a"))
		d.kutu(kenar - 3.6, 2.98, z + .02, 4.86, 1.56, .11, Color("23805a") if h != "dag" else Color("2b629a"))
		yazi.call(adlar[i % adlar.size()], Vector3(kenar - 3.6, 3.75, z + .1), .011)
	if h == "otoban":
		var i := 0
		for t in tesisler(s.konvoy):
			var z: float = t
			match i % 4:
				0: _benzinlik(d, yazi, z)
				1: _fabrika(d, yazi, z)
				2: _tarla(d, z, rs)
				3: _dinlenme(d, yazi, z)
			i += 1
	var n := MeshInstance3D.new()
	n.mesh = buk(s.konvoy, d.bitir())
	s.add_child(n)

## Otoban kenarındaki tesislerin z yerleri; ağaç ve ev oraya konmaz.
static func tesisler(k) -> Array:
	var l := []
	var kz := _konutlar(k)
	var z := -196.0
	while z < k.yol_sonu - 30.0:
		if not (_konutta(kz, z) or _konutta(kz, z - 15.0) or _konutta(kz, z + 15.0)): l.append(z)
		z += 42.0
	return l

static func _benzinlik(b, yazi: Callable, z: float) -> void:
	b.kutu(23.0, 0, z, 17.0, .03, 24.0, Doga.renk("8d8f92", Doga.BETON))
	for x in [18.5, 24.5]: for q in [-4.5, 4.5]: b.kutu(x, 0, z + q, .35, 3.6, .35, Color("e9ece8"))
	b.kutu(21.5, 3.6, z, 8.6, .5, 11.6, Color("f2f2ee"))
	b.kutu(21.5, 3.72, z, 8.7, .26, 11.7, Color("c8342f"))
	for q in [-2.8, 2.8]:
		b.kutu(21.5, 0, z + q, 2.6, .18, 1.0, Color("a8a79f"))
		for x in [20.8, 22.2]:
			b.kutu(x, .18, z + q, .55, 1.15, .5, Color("c8342f"))
			b.k = 2
			b.kutu(x, .95, z + q + .26, .36, .24, .02, Color("bfe4ff"))
			b.k = 0
	b.kutu(29.0, 0, z, 4.0, 2.8, 9.0, Color("e6e2d8"))
	b.k = 1
	b.kutu(26.98, .5, z, .06, 1.7, 7.0, Color("5f9dbf"))
	b.k = 0
	b.kutu(29.0, 2.8, z, 4.3, .3, 9.3, Color("c8342f"))
	b.kutu(16.0, 0, z + 9.5, .3, 5.0, .3, Color("7f8890"))
	b.kutu(16.0, 3.6, z + 9.5, 2.2, 1.8, .25, Color("c8342f"))
	yazi.call("YOLDAŞ\nAKARYAKIT", Vector3(16.0, 4.5, z + 9.66), .006)
	yazi.call("MARKET", Vector3(29.0, 3.5, z + 4.8), .009)

static func _fabrika(b, yazi: Callable, z: float) -> void:
	b.kutu(27.0, 0, z, 24.0, .03, 28.0, Doga.renk("8a867e", Doga.BETON))
	b.kutu(29.0, 0, z, 13.0, 5.0, 20.0, Color("93a0a8"))
	for i in 12: b.kutu(22.46, .3, z - 9.2 + i * 1.68, .08, 4.4, .24, Color("7a868e"))
	for i in 5:
		b.kutu(29.0, 5.0, z - 8.0 + i * 4.0, 13.0, .9, 2.0, Color("6f7a82"), .55)
	for i in 3:
		b.kutu(22.4, 0, z - 6.0 + i * 6.0, .1, 3.0, 3.2, Color("4a5a66"))
	for q in [-6.0, 2.0]:
		Esya.sil(b, Vector3(33.0, 0, z + q), Vector3(33.0, 12.0, z + q), 1.1, .8, Color("a1674c"), 12)
		Esya.sil(b, Vector3(33.0, 10.6, z + q), Vector3(33.0, 11.4, z + q), .9, .88, Color("d6d2c6"), 12)
	for i in 8: b.kutu(15.4, 0, z - 12.0 + i * 3.4, .1, 1.3, .1, Color("7f8890"))
	for y in [.5, 1.1]: b.kutu(15.4, y, z, .06, .06, 27.0, Color("9aa3aa"))
	yazi.call("BEREKET GIDA", Vector3(29.0, 5.6, z + 10.1), .012)

static func _tarla(b, z: float, rs: RandomNumberGenerator) -> void:
	for j in 3:
		var x := 19.0 + j * 8.6
		var r: String = ["9a8a3a", "6f5a3a", "7d8f34"][(j + int(absf(z))) % 3]
		b.kutu(x, 0, z, 8.0, .025, 30.0, Doga.renk(r, Doga.TOPRAK))
		for i in 14: b.kutu(x - 3.6 + i * .55, 0, z, .2, .06 + (i % 2) * .03, 29.2, Color(r).lightened(.18))
	for i in 7:       # saman balyaları
		var p := Vector2(rs.randf_range(17, 40), z + rs.randf_range(-13, 13))
		Esya.sil(b, Vector3(p.x - .55, .55, p.y), Vector3(p.x + .55, .55, p.y), .55, .55, Color("c9a84a"), 10)

static func _dinlenme(b, yazi: Callable, z: float) -> void:
	b.kutu(24.0, 0, z, 19.0, .03, 26.0, Doga.renk("8d8f92", Doga.ASFALT))
	for i in 8: b.kutu(19.0, 0, z - 10.5 + i * 3.0, 5.0, .04, .12, Color("d8d7cd"))
	b.kutu(30.5, 0, z, 5.6, 3.0, 14.0, Color("d9c9a8"))
	b.kutu(30.5, 3.0, z, 6.2, .35, 14.6, Color("8a4a36"))
	b.k = 1
	b.kutu(27.68, .6, z, .06, 1.7, 11.0, Color("5f9dbf"))
	b.k = 0
	b.kutu(26.4, 2.5, z, 2.6, .14, 12.0, Color("3f6f7a"))
	for i in 3:
		var q := z - 4.0 + i * 4.0
		Esya.sil(b, Vector3(26.0, .7, q), Vector3(26.0, .76, q), .6, .6, Color("f2f2ee"), 10)
		b.kutu(26.0, 0, q, .1, .7, .1, Color("56646e"))
	yazi.call("DİNLENME TESİSİ", Vector3(30.5, 3.9, z + 7.4), .009)
	for i in 3: Kaporta.kopya(b, Doga.trafikte(13 if i == 0 else i * 3 + 1), Vector3(19.0, 0, z - 9.0 + i * 6.0), Color(["c9cdd1", "a8382f", "2f6fb0"][i]), Basis(Vector3.UP, PI / 2))

## Konutların durduğu z aralıkları: oraya bariyer, ağaç ve kaya konmaz.
static func _konutlar(k) -> Array:
	return [Vector2(k.oncu_z - 16.0, k.oncu_z + 56.0), Vector2(k.varis - 18.0, k.varis + 14.0)]

static func _konutta(k: Array, z: float) -> bool: return k.any(func(a): return z > a.x and z < a.y)

static func manzara(ekle_: Callable, rs: RandomNumberGenerator, h: String, gece: bool, konvoy) -> void:
	var k := _konutlar(konvoy)
	var son: float = konvoy.yol_sonu - 20.0
	var kat := (son + 230.0) / 230.0       # uzun yolda aynı sıklık
	var tes: Array = tesisler(konvoy) if h == "otoban" else []
	var ekle := func(m: Mesh, p: Vector2, aci: float, olcek: Vector3):
		if p.x > 0 and p.x < 38.0 and _konutta(k, p.y): return
		if p.x > 0 and p.x < 42.0 and tes.any(func(z): return absf(p.y - z) < 17.0): return
		ekle_.call(m, p + Vector2(kay(konvoy, p.y), 0), aci, olcek)
	match h:
		"otoban":
			for i in int(420 * kat):
				var p := Vector2(rs.randf_range(17, 90) * (1.0 if i % 3 else -1.5) , rs.randf_range(-230, son))
				if p.x < 0 and p.x > -29: continue
				if i % 11 == 0: ekle.call(Sehir.koyevi(i, gece), p, rs.randf() * TAU, Vector3.ONE)
				else: ekle.call(Doga.agac(i, absf(p.x) > 34), p, rs.randf() * TAU, Vector3.ONE * rs.randf_range(.9, 1.5))
			for z in range(-220, int(son), 22): ekle.call(Sehir.lamba(gece), Vector2(-9.7, z), PI, Vector3.ONE)
			if not konvoy.uzun:       # uzun yolculukta karşı şerit akar (konvoy.trafik)
				for i in 8: ekle.call(Doga.trafikte(i * 7 + 2), Vector2(-14.0 if i % 2 else -20.5, -84 + i * 19), PI, Vector3.ONE)
		"dag":
			for i in int(200 * kat):
				var yan := -1.0 if i % 2 else 1.0
				var x := rs.randf_range(16.5, 46)
				var o := rs.randf_range(1.2, 2.2) + (x - 16.0) * .14
				ekle.call(Sehir.kaya(), Vector2(yan * x, rs.randf_range(-230, son)), rs.randf() * TAU, Vector3(o, o * rs.randf_range(1.0, 1.7), o))
			for i in int(300 * kat):
				var yan := -1.0 if i % 2 else 1.0
				ekle.call(Yangin.cam(), Vector2(yan * rs.randf_range(13.5, 70), rs.randf_range(-230, son)), rs.randf() * TAU, Vector3.ONE * rs.randf_range(.8, 1.4))
			for i in int(90 * kat):
				var yan := -1.0 if i % 2 else 1.0
				ekle.call(Sehir.kaya(), Vector2(yan * rs.randf_range(12.0, 15.0), rs.randf_range(-230, son)), rs.randf() * TAU, Vector3.ONE * rs.randf_range(.25, .7))
