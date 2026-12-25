class_name Karargah
extends RefCounted
## Karakol ekranının sahnesi: emniyet binası, avlu, yol ve arkadaki şehir. Bina geliştirmelerle büyür.

const TAS := Color("cfc9bb")
const TAS2 := Color("8b8a84")
const LACI := Color("1b3f7d")
const CAM := Color("3d5666")
const DEMIR := Color("39424b")
const BEYAZ := Color("e6e6e0")

static func bina(gel: Dictionary) -> ArrayMesh:
	var b := Modeller.Kurucu.new()
	_blok(b, 0, -4, 10.6, 10, 9.4)
	for s in [-1, 1]: _blok(b, s * 8.7, -4.2, 7.0, 8.0, 6.3)
	# orta cephe: giydirme cam, kat bantları, dikmeler
	b.k = 1
	b.kutu(0, .5, 1.0, 8.0, 8.4, .16, CAM)
	b.k = 0
	for y in [3.35, 6.25]: b.kutu(0, y, 1.02, 8.1, .62, .2, Color("5b6d7c"))
	for i in 7: b.kutu(-4.02 + i * 1.34, .5, 1.05, .1, 8.4, .2, Color("c4c9cc"))
	for y in [1.95, 4.9, 7.8]: b.kutu(0, y, 1.06, 8.0, .06, .14, Color("aeb6bb"))
	b.kutu(0, 8.85, 1.05, 8.4, .3, .3, TAS.darkened(.12))
	# dönemeç pencereleri
	for s in [-1, 1]:
		for y in [6.9]:
			for z in 4: Sehir._pen_yan(b, s * 5.3, y, -7.4 + z * 2.1, 1.2, 1.5, s, false, BEYAZ)
	# tabela kuşağı
	b.kutu(0, 3.95, 1.75, 11.4, 2.15, 1.3, LACI)
	b.kutu(0, 4.08, 2.41, 11.0, .07, .04, Color("d9b45a"))
	b.kutu(0, 5.9, 2.41, 11.0, .07, .04, Color("d9b45a"))
	for s in [-1, 1]: _yildiz(b, Vector3(s * 4.55, 5.03, 2.42), .62)
	# giriş saçağı, sütunlar, basamak, rampa
	b.kutu(0, 3.7, 2.9, 7.2, .26, 3.6, TAS.darkened(.06))
	b.kutu(0, 3.66, 4.68, 7.3, .34, .1, LACI)
	b.k = 2
	for i in 4: b.kutu(-2.4 + i * 1.6, 3.67, 3.2, .5, .04, .5, Color("ffe6b4"))
	b.k = 0
	for s in [-1, 1]:
		Esya.sil(b, Vector3(s * 3.1, .3, 4.2), Vector3(s * 3.1, 3.7, 4.2), .2, .2, BEYAZ, 12)
		b.kutu(s * 3.1, 0, 4.2, .62, .34, .62, TAS2)
	for j in 3: b.kutu(0, 0, 2.6 - j * .3, 7.4 - j * .3, .15 * (j + 1), 3.6 - j * .5, TAS2.lightened(.14 + j * .05))
	b.kutu(0, .45, 1.14, 3.7, 2.6, .08, Color("232b32"))
	b.k = 1
	for s in [-1, 1]: for q in [.48, 1.38]: b.kutu(s * q, .5, 1.17, .82, 2.4, .08, Color("50707f"))
	b.k = 0
	for s in [-1, 1]: b.kutu(s * .14, 1.2, 1.26, .05, 1.0, .06, Color("d5d9db"))
	# kanatlar: iki kepenkli garaj, üstte pencereler
	for s in [-1, 1]:
		var x0: float = s * 8.7
		for g in [-1, 1]:
			var gx: float = x0 + g * 1.62
			b.kutu(gx, 0, -.22, 3.05, 3.2, .16, TAS2.darkened(.2))
			b.kutu(gx, 0, -.16, 2.7, 2.95, .12, Color("7d8c98"))
			for q in 6: b.kutu(gx, .46 + q * .48, -.09, 2.7, .035, .03, Color("4b5966"))
			b.k = 1
			for q in 4: b.kutu(gx - .99 + q * .66, 2.02, -.1, .5, .3, .05, CAM)
			b.k = 0
			b.kutu(gx, .02, -.08, 2.7, .12, .05, Color("22272b"))
			for q in 4: b.kutu(gx - 1.05 + q * .7, 3.24, -.1, .35, .1, .03, Color("e0b63c") if q % 2 else Color("23282d"))
		b.kutu(x0, 3.55, -.1, 7.1, .36, .34, LACI)
		for i in 4:
			var px := x0 - 2.46 + i * 1.64
			Sehir._pen(b, px, 4.35, -.18, 1.15, 1.35, 1, false, BEYAZ)
		for g in [-1, 0, 1]:
			b.kutu(x0 + g * 3.24, 2.7, -.05, .16, .34, .22, DEMIR)
			b.k = 2
			b.kutu(x0 + g * 3.24, 2.62, -.02, .12, .1, .16, Color("ffdf9e"))
			b.k = 0
		for z in 3: Sehir._pen_yan(b, s * 12.2, 4.35, -6.4 + z * 2.1, 1.1, 1.35, s, false, BEYAZ)
		b.kutu(s * 12.26, 0, -2.0, .12, 2.2, 1.1, Color("49565f"))
		# yağmur boruları ve klima dış üniteleri
		b.kutu(s * 5.45, .1, -.05, .12, 6.1, .12, DEMIR)
		b.kutu(s * 11.95, .1, -.08, .12, 6.1, .12, DEMIR)
	_cati(b, gel)
	return b.bitir()

## Taş kaplama gövde: subasman, derz ağı, korkuluk duvarı ve teras.
static func _blok(b, x: float, z: float, w: float, d: float, h: float) -> void:
	b.kutu(x, 0, z, w, h, d, TAS)
	b.kutu(x, 0, z, w + .14, .5, d + .14, TAS2)
	for i in int((h - .6) / .9): b.kutu(x, 1.35 + i * .9, z, w + .03, .03, d + .03, TAS.darkened(.24))
	for i in int(w / 1.5) + 1:
		var q := x - w / 2 + .3 + i * 1.5
		if q < x + w / 2 - .1: b.kutu(q, .5, z, .03, h - .5, d + .03, TAS.darkened(.2))
	for i in int(d / 1.5): b.kutu(x, .5, z - d / 2 + .8 + i * 1.5, w + .03, h - .5, .03, TAS.darkened(.2))
	b.kutu(x, h - .02, z, w + .34, .2, d + .34, BEYAZ)
	b.kutu(x, h + .18, z, w, .03, d, Color("84837d"))
	for s in [-1, 1]:
		b.kutu(x + s * (w / 2 + .02), h + .1, z, .22, .5, d + .26, BEYAZ.darkened(.05))
		b.kutu(x, h + .1, z + s * (d / 2 + .02), w + .26, .5, .22, BEYAZ.darkened(.05))
	b.kutu(x, h - .32, z, w + .2, .22, d + .2, LACI)

## Sekiz köşeli rozet.
static func _yildiz(b, m: Vector3, r: float) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		var u := m + Vector3(sin(a), cos(a), 0) * r
		var p := m + Vector3(sin(a - .39), cos(a - .39), 0) * r * .56
		var q := m + Vector3(sin(a + .39), cos(a + .39), 0) * r * .56
		b.yuz(p, u, q, m, Color("e2bd62"))
	for i in 12:
		var a := TAU * i / 12.0
		var o := Vector3(0, 0, .012)
		b.yuz(m + o, m + o + Vector3(sin(a), cos(a), 0) * r * .4, m + o + Vector3(sin(a + TAU / 12), cos(a + TAU / 12), 0) * r * .4, m + o, Color("f3f1ea"))

static func _klima(b, x: float, y: float, z: float) -> void:
	b.kutu(x, y, z, 1.3, .8, .9, Color("b4b8b6"))
	b.kutu(x, y + .15, z + .46, 1.1, .5, .03, Color("5a6163"))
	Esya.sil(b, Vector3(x, y + .8, z), Vector3(x, y + .86, z), .34, .34, Color("4b5254"), 12)

static func _cati(b, gel: Dictionary) -> void:
	var y := 9.6
	b.kutu(0, y, -5.6, 4.2, 1.5, 3.0, TAS)
	b.kutu(0, y + 1.5, -5.6, 4.5, .16, 3.3, BEYAZ)
	b.kutu(1.2, y, -4.08, .8, 1.25, .06, DEMIR)
	for i in 2: _klima(b, -3.9, y, -5.0 + i * 1.4)
	# kafes direk
	var K := Vector3(-3.7, y, -7.6)
	for sx in [-1, 1]: for sz in [-1, 1]: Esya.sil(b, K + Vector3(sx * .4, 0, sz * .4), K + Vector3(sx * .1, 5.4, sz * .1), .045, .035, Color("c9ced0"), 5)
	for i in 7:
		var h := i * .75
		var r := .4 - .3 * h / 5.4
		var r2 := .4 - .3 * (h + .75) / 5.4
		for s in [-1, 1]:
			var c := Color("c63a35") if i % 2 else Color("e6e6e2")
			Esya.sil(b, K + Vector3(-r, h, s * r), K + Vector3(r2, h + .75, s * r2), .03, .03, c, 4)
			Esya.sil(b, K + Vector3(s * r, h, r), K + Vector3(s * r2, h + .75, -r2), .03, .03, c, 4)
	b.k = 2
	b.kutu(K.x, y + 5.4, K.z, .22, .26, .22, Color("ff3a3a"))
	b.k = 0
	Esya.sil(b, Vector3(4.2, y, -1.4), Vector3(4.2, y + 4.2, -1.4), .05, .02, Color("9aa3a8"), 6)
	for s in [-1, 1]:
		_klima(b, s * 6.8, 6.5, -6.4)
		b.kutu(s * 10.6, 6.5, -6.6, 1.5, .5, 1.5, Color("9aa0a0"))
		for q in 3: Esya.sil(b, Vector3(s * (8.4 + q * .7), 6.5, -7.2), Vector3(s * (8.4 + q * .7), 7.1, -7.2), .11, .11, Color("8d9394"), 8)
	# geliştirmeler
	for i in gel.get("telsiz", 0):
		var c := Vector3(4.3 - i * 1.25, y, -8.0)
		Esya.sil(b, c, c + Vector3(0, .8, 0), .06, .06, DEMIR, 6)
		Esya.sil(b, c + Vector3(0, .95, -.1), c + Vector3(0, 1.12, .24), .1, .56, Color("e4e6e4"), 14)
		Esya.sil(b, c + Vector3(0, 1.0, 0), c + Vector3(0, 1.3, .55), .03, .03, DEMIR, 5)
	for i in gel.get("mali", 0):
		var x: float = -2.6 + i * 1.5
		b.yuz(Vector3(x - .66, y + .95, -3.4), Vector3(x + .66, y + .95, -3.4), Vector3(x + .66, y + .15, -1.5), Vector3(x - .66, y + .15, -1.5), Color("1c2f55"))
		for q in 3: b.yuz(Vector3(x - .68, y + .98 - q * .3 , -3.4 + q * .71), Vector3(x + .68, y + .98 - q * .3, -3.4 + q * .71), Vector3(x + .68, y + .96 - q * .3, -3.36 + q * .71), Vector3(x - .68, y + .96 - q * .3, -3.36 + q * .71), Color("c3cbd2"))
		for s in [-1, 1]: b.kutu(x + s * .5, y, -3.3, .06, .9, .06, DEMIR)
	if gel.get("revir", 0) > 0:
		var h: float = 1.5 + gel.revir * .3
		b.kutu(8.7, 6.5, -3.4, 4.6, h, 3.0, BEYAZ)
		b.kutu(8.7, 6.5 + h, -3.4, 4.9, .14, 3.3, Color("b9bdbb"))
		b.kutu(8.7, 6.5 + h * .28, -1.88, .9, .28, .05, Color("cf2f3a"))
		b.kutu(8.7, 6.5 + h * .28 - .31, -1.88, .28, .9, .05, Color("cf2f3a"))
		for s in [-1, 1]: Sehir._pen(b, 8.7 + s * 1.5, 7.0, -1.88, .8, .8, 1, false, Color("8f989c"))
	for i in gel.get("depo", 0):
		var x: float = -11.2 + i * 1.5
		b.kutu(x, 6.5, -2.2, 1.35, 1.1, 1.9, Color("56705a"))
		for q in 5: b.kutu(x - .5 + q * .25, 6.56, -1.23, .05, .98, .04, Color("3f5443"))
	if gel.get("kriz", 0) > 0:
		var h: float = 1.5 + gel.kriz * .35
		b.kutu(0, y + 1.66, -5.6, 4.0, .2, 2.8, TAS2)
		b.k = 1
		b.kutu(0, y + 1.86, -5.6, 3.7, h, 2.5, CAM)
		b.k = 0
		for i in 5: for z in [-6.88, -4.32]: b.kutu(-1.85 + i * .925, y + 1.86, z, .09, h, .09, BEYAZ)
		b.kutu(0, y + 1.86 + h, -5.6, 4.1, .16, 2.9, LACI)

## Uzak apartman kulesi: yalnız görünen iki yüzünde pencere vardır.
static var _kule := {}
static func kule(i: int) -> ArrayMesh:
	if _kule.has(i): return _kule[i]
	var b := Modeller.Kurucu.new()
	var r: Color = [Color("b9ae9c"), Color("9fa9ad"), Color("c2a88c"), Color("a8a79f"), Color("b08f7c")][i % 5]
	var kat: int = [11, 14, 9, 16, 12][i % 5]
	var w: float = [9.0, 8.0, 11.0, 8.4, 9.6][i % 5]
	b.kutu(0, 0, 0, w, kat * 1.5 + 1.4, 7, r)
	b.kutu(0, kat * 1.5 + 1.4, 0, w + .4, .4, 7.4, r.darkened(.25))
	b.kutu(w * .2, kat * 1.5 + 1.8, 0, 2.6, 1.4, 2.6, r.darkened(.12))
	var n := int(w / 1.7)
	for y in kat:
		b.kutu(0, 1.2 + y * 1.5, 0, w + .1, .1, 7.1, r.lightened(.12))
		b.k = 1
		for x in n: Sehir._on(b, (x - (n - 1) / 2.0) * 1.6, 1.55 + y * 1.5, 3.53, .95, .85, 1, Color("46606e") if (x * 5 + y * 3 + i) % 4 else Color("6d8793"))
		for s in [-1, 1]: for z in 3: b.kutu(s * w / 2, 1.55 + y * 1.5, -2.0 + z * 2.0, .06, .85, .95, Color("4f6976"))
		b.k = 0
		if i % 2: b.kutu(-w * .5 + 1.4, 1.35 + y * 1.5, 3.8, 1.9, .5, .7, r.lightened(.18))
	_kule[i] = b.bitir()
	return _kule[i]

## Avlu, yol ve çevre. kok: düğümün ekleneceği yer. Yoldaki arabaları döndürür: [düğüm, hız].
static func kur(kok: Node3D) -> Array:
	var az: bool = Doga.sade
	var b := Modeller.Kurucu.new()
	b.izle = true
	b.kutu(0, -.2, 0, 420, .2, 320, Doga.renk("6c7c42", Doga.CIM))
	b.kutu(0, 0, 2.2, 36, .04, 23, Doga.renk("6f7072", Doga.ASFALT))
	b.kutu(0, .01, 6.2, 6.6, .05, 11.6, Doga.renk("b1aca1", Doga.PLAK))
	b.kutu(0, .01, 13.0, 420, .1, 2.6, Doga.renk("a49e93", Doga.KILIT))
	b.kutu(0, .01, 14.4, 420, .13, .3, Color("b9b7b0"))
	b.kutu(0, 0, 19.2, 420, .05, 9.4, Doga.renk("616365", Doga.ASFALT))
	b.kutu(0, .01, 24.0, 420, .13, .3, Color("b9b7b0"))
	b.kutu(0, .01, 25.4, 420, .1, 2.6, Doga.renk("a49e93", Doga.KILIT))
	# avlu girişleri kaldırımı keser
	for s in [-1, 1]: b.kutu(s * 9.0, .02, 13.2, 7.0, .135, 2.8, Doga.renk("6f7072", Doga.ASFALT))
	var cizgi := Doga.renk("d8d7cd", Doga.BOYA)
	for i in range(-24, 25): if absi(i) > 0: b.kutu(i * 4.6, .055, 19.2, 2.2, .012, .18, cizgi)
	for s in [-1, 1]:
		b.kutu(0, .055, 19.2 + s * 4.3, 420, .01, .12, cizgi)
		for i in 5: b.kutu(s * (3.25 + i * 2.7), .045, 7.6, .12, .012, 6, cizgi)
		b.kutu(s * 8.65, .045, 4.6, 10.8, .012, .12, cizgi)
	for i in 8: b.kutu(-3.15 + i * .9, .056, 19.2, .5, .012, 7.6, cizgi)
	# çimde yürüyüş yolu ve çiçek tarhları
	b.kutu(0, .0, 33, 420, .04, 2.2, Doga.renk("b39a72", Doga.PARKE))
	# yan ve arka duvar, demir parmaklık
	for s in [-1, 1]:
		b.kutu(s * 18.2, 0, -.5, .4, .7, 24, TAS2.lightened(.1))
		for i in 9: b.kutu(s * 18.2, 0, -12.2 + i * 2.95, .5, 1.7, .5, TAS)
		if not az: for i in 60: b.kutu(s * 18.2, .7, -12.0 + i * .4, .04, .9, .04, DEMIR)
		b.kutu(s * 18.2, 1.5, -.5, .06, .06, 24, DEMIR)
	b.kutu(0, 0, -12.4, 36, 1.7, .3, TAS2.lightened(.1))
	# nöbetçi kulübesi ve kollu bariyer
	b.kutu(15.4, 0, 11.0, 1.7, .3, 1.7, TAS2)
	b.kutu(15.4, .3, 11.0, 1.4, .9, 1.4, LACI)
	b.k = 1
	b.kutu(15.4, 1.2, 11.0, 1.34, 1.0, 1.34, CAM)
	b.k = 0
	for sx in [-1, 1]: for sz in [-1, 1]: b.kutu(15.4 + sx * .66, 1.2, 11.0 + sz * .66, .1, 1.0, .1, BEYAZ)
	b.kutu(15.4, 2.2, 11.0, 1.9, .2, 1.9, BEYAZ)
	b.kutu(12.9, 0, 11.7, .34, 1.0, .34, Color("e0b63c"))
	for i in 8: b.kutu(12.6 - i * .85, .95, 11.7, .85, .13, .09, Color("c8332d") if i % 2 else BEYAZ)
	var n := MeshInstance3D.new()
	n.mesh = b.bitir()
	n.set_surface_override_material(0, Doga.zemin_mat(false, "k"))
	kok.add_child(n)
	var liste := {}
	var koy := func(m: Mesh, p: Vector2, a := 0.0, o := Vector3.ONE):
		if not liste.has(m): liste[m] = []
		liste[m].append(Transform3D(Basis(Vector3.UP, a).scaled_local(o), Vector3(p.x, 0, p.y)))
	for i in 3: koy.call(Esya.bayrak() if i == 1 else Esya.bayrak("1b3f7d"), Vector2(-15.5 + i * 3.4, 1.2), 0.0, Vector3.ONE * (1.0 if i == 1 else .86))
	for s in [-1, 1]:
		koy.call(Esya.saksi(1), Vector2(s * 4.1, 5.4))
		koy.call(Esya.saksi(0), Vector2(s * 4.1, 3.4))
		for i in 4: koy.call(Esya.baba(), Vector2(s * (1.0 + i * 1.3), 11.6))
		for i in 5: koy.call(Esya.lamba(), Vector2(s * (19.0 + i * 17), 14.0 if i % 2 else 24.5), PI if i % 2 == 0 else 0.0)
		for i in 9: koy.call(Doga.agac(i + s), Vector2(s * (21.5 + (i % 3) * 5.5 + sin(i * 2.0)), -10 + i * 2.5), i, Vector3.ONE * (1.15 + .12 * (i % 3)))
		for i in 7: koy.call(Doga.cali(i), Vector2(s * 19.6, -10 + i * 3.3), i)
		for i in 4: koy.call(Doga.cali(i + 2), Vector2(s * (17 + i * 7.5), 28.4 + i % 2), i, Vector3.ONE * .9)
		for i in 3: koy.call(Esya.bank(), Vector2(s * (7 + i * 13), 31.4), PI)
		koy.call(Doga.agac(3 + s), Vector2(s * 27, 31), 1.0, Vector3.ONE * 1.1)
	koy.call(Esya.durak(), Vector2(23, 12.9), 0)
	koy.call(Esya.kova(), Vector2(19.4, 12.6))
	koy.call(Esya.hidrant(), Vector2(-14.0, 13.6))
	for i in 15: koy.call(Doga.agac(i), Vector2(-42 + i * 6, -16 - (i % 3) * 2.4), i, Vector3.ONE * 1.5)
	# şehir: yakın sıra apartmanlar, arkada kuleler
	for i in 13: koy.call(Sehir.bina(i * 3 + 1, false, false, true, true), Vector2(-90 + i * 15, -34 - (i % 2) * 4), 0, Vector3.ONE * (1.55 + .12 * (i % 3)))
	for i in 5:
		var k := kule(i)
		for j in 5: koy.call(k, Vector2(-108 + (i + j * 5) * 9.4 + sin(i * 3.0 + j) * 2.0, -62 - ((i * 2 + j) % 4) * 9), 0, Vector3.ONE * (1.0 + .1 * ((i + j) % 4)))
	for m in liste:
		var d := MultiMeshInstance3D.new()
		var c := MultiMesh.new()
		c.transform_format = MultiMesh.TRANSFORM_3D
		c.mesh = m
		c.instance_count = liste[m].size()
		for i in liste[m].size(): c.set_instance_transform(i, liste[m][i])
		d.multimesh = c
		kok.add_child(d)
	b.iz.append_array([[0, -4, 10.6, 10, 0], [-8.7, -4.2, 7, 8, 0], [8.7, -4.2, 7, 8, 0]])
	Doga.dip(liste, b.iz, Rect2(-48, -44, 96, 96), false, "k")
	var yol := []
	for i in 4 if az else 7:
		var yon := 1 if i % 2 else -1
		var d := MeshInstance3D.new()
		d.mesh = Doga.trafikte(i * 3 + 1)
		d.position = Vector3(-70 + i * 23, .06, 19.2 + yon * 2.2)
		d.rotation.y = -yon * PI / 2
		kok.add_child(d)
		yol.append([d, yon * (6.5 + (i / 2) * .0)])
	return yol
