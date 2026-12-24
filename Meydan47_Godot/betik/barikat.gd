class_name Barikat
## Göstericilerin yola kurduğu barikat. Üç bölümden (sol, orta, sağ) ve tek tek devrilen parçalardan oluşur.
## Parça yerleri barikat merkezine göredir; bölüm zayıfladıkça üstteki parçalar kopup kaldırıma düşer.

## it: araçla itme, el: elle sökme, koc: koçlama çarpanı. yan: yeniden tutuşabilir mi.
const TUR := {
	"lastik": {"ad": "lastik", "it": 1.0, "el": 1.5, "koc": 1.4, "yan": true, "ipucu": "Lastik barikat kolay tutuşur. Su sıkıp ekiple sök."},
	"konteyner": {"ad": "konteyner", "it": 1.15, "el": .8, "koc": 1.8, "yan": true, "ipucu": "Konteynerler tekerlekli. TOMA kolay iter."},
	"hurda": {"ad": "devrik araç", "it": .85, "el": .45, "koc": 2.4, "yan": false, "ipucu": "Devrik araçlar ağır. Koçla ya da TOMA ile it."},
	"kutuk": {"ad": "kütük", "it": 1.0, "el": 1.0, "koc": 1.7, "yan": true, "ipucu": "Kütükleri it ya da ekiple tek tek kaldır."},
	"tel": {"ad": "dikenli tel", "it": .5, "el": 2.6, "koc": .9, "yan": false, "ipucu": "Dikenli tel aracı yavaşlatır. Ekip seçip Sök’e bas."}}

## [parça, x, z, dönüş, yan yatış]. Sıra: en sonda duran önce düşer.
const YER := {
	"lastik": [["lastik", -5.1, .2, 0, 0], ["lastik", -3.7, -.25, .4, 0], ["lastik", -2.55, .35, .2, 0], ["palet", -4.4, .95, .1, 0], ["lastik2", -4.4, -.9, .3, 0],
		["lastik", -1.2, 0, .5, 0], ["konteyner", .55, -.35, .12, 0], ["lastik", 1.75, .5, .1, 0], ["tahta", .1, .95, 0, 0], ["lastik2", -.4, -1.1, 0, 0],
		["lastik", 2.8, -.1, .3, 0], ["lastik", 4.0, .3, 0, 0], ["lastik", 5.2, -.15, .6, 0], ["tahta", 3.9, 1.0, -.08, 0], ["lastik2", 4.6, -.95, .2, 0]],
	"konteyner": [["konteyner", -4.7, 0, .1, 0], ["mavi", -2.7, -.2, -.12, 0], ["palet", -3.7, .85, .15, 0], ["torba", -5.3, .9, 0, 0],
		["konteyner", -.65, .1, .05, 0], ["mavi", 1.4, -.25, .16, 1.45], ["tahta", .3, .95, .05, 0], ["torba", 1.5, .75, .5, 0],
		["konteyner", 3.3, .15, -.1, 0], ["mavi", 5.2, -.1, .2, 0], ["palet", 4.3, .95, -.1, 0], ["lastik2", 2.5, .9, 0, 0]],
	"hurda": [["araba0", -3.9, 0, 1.45, 3.14], ["lastik", -5.6, .9, .2, 0], ["tahta", -3.4, 1.5, .1, 0], ["lastik2", -2.1, 1.2, 0, 0],
		["araba1", .3, -.35, 1.72, 1.57], ["palet", -.4, 1.15, 0, 0], ["lastik2", 1.4, 1.1, .4, 0],
		["araba2", 4.2, .1, 1.5, 3.14], ["lastik", 5.6, 1.0, .3, 0], ["tahta", 3.3, 1.55, -.12, 0], ["torba", 2.4, 1.2, 0, 0]],
	"kutuk": [["kutuk", -4.1, .1, .05, 0], ["kutuk2", -4.0, .75, -.1, 0], ["dal", -4.9, -.8, .5, 0], ["tas", -2.7, .9, 0, 0],
		["kutuk", -.1, -.1, -.04, 0], ["kutuk2", .3, .7, .08, 0], ["dal", .9, -.9, 1.2, 0], ["tas", -.9, 1.1, .6, 0],
		["kutuk", 4.0, .1, .06, 0], ["kutuk2", 3.8, .8, .12, 0], ["dal", 4.9, -.7, 2.2, 0], ["tas", 5.1, 1.0, 1.1, 0]],
	"tel": [["kirpi", -4.9, 0, .3, 0], ["kirpi", -3.0, -.1, .9, 0], ["rulo", -4.0, .9, 0, 0], ["rulo", -4.0, -.9, 0, 0],
		["kirpi", -1.0, .05, .1, 0], ["kirpi", 1.0, -.1, .6, 0], ["rulo", 0, .9, 0, 0], ["rulo", 0, -.9, 0, 0],
		["kirpi", 3.0, .1, .4, 0], ["kirpi", 4.9, 0, 1.0, 0], ["rulo", 4.0, .9, 0, 0], ["rulo", 4.0, -.9, 0, 0]]}

static func bolum(x: float) -> int: return 0 if x < -2.0 else (2 if x > 2.0 else 1)

## Parçaları sahneye kurar. Her parça kendi düğümüdür, böylece ayrı ayrı devrilir.
static func kur(kok: Node3D, tur: String, no: int) -> Array:
	var l := []
	var say := [0, 0, 0]
	for y in YER[tur]: say[bolum(y[1])] += 1
	var sira := [0, 0, 0]
	for y in YER[tur]:
		var b := bolum(y[1])
		var d := MeshInstance3D.new()
		var araba: bool = y[0].begins_with("araba")
		d.mesh = Modeller.arac([93, 94, 36, 0][(int(y[0][-1]) + no) % 3]) if araba else mesh(y[0])
		var x: float = y[1] * (1.0 if no % 2 == 0 else -1.0)
		if no % 2: b = 2 - b
		var r := Vector3(0, y[3], y[4])
		var p := Vector3(x, 0, y[2])
		if araba: p.y = 1.4 if y[4] > 2 else .92
		elif y[4] > 1: p.y = .78
		d.position = p
		d.rotation = r
		kok.add_child(d)
		var pay: float = float(sira[b]) / say[b]
		sira[b] += 1
		l.append({"d": d, "b": b, "p": p, "r": r, "esik": pay * .92, "durum": 0, "t": 0.0, "agir": araba or y[0] in ["kutuk", "konteyner", "mavi"], "hp": Vector3.ZERO, "hr": Vector3.ZERO, "ses": false})
	return l

## Bölüm sağlığına göre parçaları oynatır. b: Sokak'taki barikat kaydı.
static func ciz(b: Dictionary, dt: float, zaman: float, efekt) -> void:
	for q in b.parca:
		var h: float = b.bol[q.b] / 100.0
		if q.durum == 0:
			if h <= q.esik and (h < 1.0):
				q.durum = 1
				q.t = 0.0
				q.ses = false
				var yan: float = signf(q.p.x) if q.b != 1 else (1.0 if q.d.get_index() % 2 else -1.0)
				q.bp = q.d.position
				q.br = q.d.rotation
				q.hp = Vector3(yan * randf_range(7.0, 8.7), q.p.y + .15, q.p.z + randf_range(-2.6, 1.2))
				q.hr = q.r + Vector3(0, randf_range(-1.2, 1.2), 0) if q.agir else q.r + Vector3(0, randf_range(-2, 2), 0)
			else:
				var o := 1.0 - h
				var sars: float = sin(zaman * 27 + q.p.x * 3) * .02 * b.sars[q.b]
				q.d.position = q.p + Vector3(sars, o * .05, -o * 1.0)
				q.d.rotation = q.r + Vector3(-o * .16 + sars * 1.6, sars, sars * 2)
		elif q.durum == 1:
			var sure := 1.0 if q.agir else .75
			q.t = minf(1, q.t + dt / sure)
			var u: float = q.t
			var e := 1 - (1 - u) * (1 - u)
			q.d.position = q.bp.lerp(q.hp, e) + Vector3(0, sin(PI * u) * (.7 if q.agir else 1.5), 0)
			q.d.rotation = q.br.lerp(q.hr, e) + Vector3(0, 0, 0 if q.agir else -signf(q.hp.x) * TAU * e)
			if u >= 1:
				q.durum = 2
				if efekt != null: efekt.toz(b.kok.global_transform * q.hp, Vector3(0, .7, 0), 5, Color(.62, .58, .52, .38), 1.6)
		elif q.durum == 2 and h > q.esik + .12:
			q.durum = 3
			q.t = 0.0
		elif q.durum == 3:
			# Göstericiler parçayı geri taşır.
			q.t = minf(1, q.t + dt / 1.6)
			var u: float = smoothstep(0, 1, q.t)
			q.d.position = q.hp.lerp(q.p, u) + Vector3(0, sin(PI * u) * .9, 0)
			q.d.rotation = q.hr.lerp(q.r, u)
			if u >= 1: q.durum = 0
	for i in 3: b.sars[i] = maxf(0, b.sars[i] - dt * 3)


# --- Parça modelleri ---------------------------------------------------------

## Yatık lastik: sırt dişleri, yanak, jant boşluğu.
static func _lastik(b, x: float, y: float, z: float, r := .52, c := Color("232930")) -> void:
	var n := 12
	for i in n:
		var u := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n))
		var v := Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n))
		var o := Vector3(x, y, z)
		var ust := Vector3(0, .25, 0)
		var orta := Vector3(0, .05, 0)
		var renk := c if i % 2 else c.lightened(.09)
		b.yuz(o + orta + u * r, o + orta + v * r, o + ust - orta + v * r, o + ust - orta + u * r, renk)
		b.yuz(o + ust - orta + u * r, o + ust - orta + v * r, o + ust + v * r * .84, o + ust + u * r * .84, c.lightened(.05))
		b.yuz(o + ust + u * r * .84, o + ust + v * r * .84, o + ust - orta * .4 + v * r * .56, o + ust - orta * .4 + u * r * .56, c.lightened(.16))
		b.yuz(o + ust - orta * .4 + u * r * .56, o + ust - orta * .4 + v * r * .56, o + v * r * .56, o + u * r * .56, c.darkened(.5))

static func mesh(ad: String) -> ArrayMesh: return Sehir._al("brk" + ad, func(b): _model(b, ad))

static func _model(b, ad: String) -> void:
	var koyu := Color("20262c")
	match ad:
		"lastik":
			for i in 5: _lastik(b, sin(i * 2.1) * .06, i * .255, cos(i * 1.7) * .06, .52 - .02 * (i % 2))
		"lastik2":
			for i in 2: _lastik(b, i * .1, i * .255, -.05 * i, .5)
			b.kutu(.5, .0, .32, .2, .92, .92, Color("262c33"), .96, .5)
		"palet":
			var a := Color("a9804f")
			for k in 2:
				var z := k * .3
				for i in 6: b.kutu(0, .06 + i * .2, z + .02 * i, 1.7, .14, .05, a if (i + k) % 2 else a.darkened(.14))
				for x in [-.75, 0, .75]: b.kutu(x, 0, z + .1, .12, 1.24, .11, a.darkened(.28))
		"tahta":
			var a := Color("9c7446")
			for s in [-1, 1]:
				b.kutu(s * 1.05, 0, .16, .12, 1.45, .12, a.darkened(.3), .9)
				b.kutu(s * 1.05, 0, -.3, .1, .9, .1, a.darkened(.35), .9)
			for i in 3: b.kutu(.06 * (i - 1), .3 + i * .38, .05, 2.7, .24, .06, [a, a.lightened(.1), a.darkened(.12)][i], 1.0, .02 * (i - 1))
			b.kutu(0, .92, .115, 1.9, .5, .02, Color("e3dcca"), 1.0, 0)
			for i in 5: b.kutu(-.66 + i * .33, 1.08, .13, .2, .18, .012, Color("a83a34"))
		"konteyner", "mavi":
			var g := Color("2f7a55") if ad == "konteyner" else Color("3a6ea5")
			b.kutu(0, .2, 0, 1.62, .98, .98, g, 1.1)
			for i in 5: b.kutu(-.66 + i * .33, .28, .52, .06, .8, .05, g.darkened(.16))
			for i in 5: b.kutu(-.66 + i * .33, .28, -.52, .06, .8, .05, g.darkened(.16))
			b.kutu(0, 1.14, 0, 1.92, .09, 1.2, g.darkened(.25))
			b.kutu(0, 1.22, -.04, 1.84, .1, 1.1, g.darkened(.42), .92)
			for s in [-1, 1]:
				b.kutu(s * .98, .85, 0, .12, .1, .7, Color("9aa7b3"))
				for z in [-.36, .36]: b.kutu(s * .62, 0, z, .12, .2, .2, koyu)
			b.kutu(0, .62, .57, .6, .34, .02, Color("eef3f6"))
			b.kutu(0, .7, .585, .34, .18, .01, g)
		"torba":
			for i in 5: b.kutu([-.4, .3, 0, -.15, .45][i], [0, 0, .32, 0, .25][i], [0, .1, .05, .42, -.2][i], .62, .46, .54, [Color("23282e"), Color("2f353c"), Color("1f2429"), Color("2b4a7a"), Color("30363d")][i], .55, i * .7)
		"araba0": pass
		"kutuk":
			for i in 3: _tomruk(b, 0, .28 + (i / 2) * .5, [-.28, .28, 0][i], 3.9 - .3 * i, .28)
			for s in [-1, 1]: b.kutu(s * 1.3, 0, .66, .14, 1.1, .14, Color("5a3c28"), .8)
		"kutuk2":
			for i in 2: _tomruk(b, .1 * i, .2 + i * .36, .05 * i, 3.0 - i * .4, .2)
		"dal":
			b.kutu(0, .1, 0, 2.0, .14, .14, Color("5f4530"), .7, .2)
			for i in 6: b.koni(-.8 + i * .32, .12, (i % 2) * .3 - .15, .36, .75, Color("4f7a42") if i % 2 else Color("628f4e"), 5)
		"tas":
			for i in 4: b.kutu([-.4, .25, 0, .55][i], [0, 0, .3, 0][i], [0, .15, .05, -.3][i], .62, .42, .5, [Color("7f8a92"), Color("929da5"), Color("88939b"), Color("6f7a82")][i], .7, i * .9)
		"kirpi":
			# çelik kirpi: üç çapraz kiriş
			var c := Color("8a5a3c")
			for v in [Vector3(1, 1, .5), Vector3(-1, 1, .6), Vector3(.1, 1, -1.1)]: _kiris(b, Vector3(0, .62, 0), v.normalized() * .92, .07, c if v.x > 0 else c.darkened(.18))
			b.kutu(0, .52, 0, .3, .2, .3, Color("6b747d"))
		"rulo":
			# dikenli tel rulosu
			var n := 78
			var o := Vector3.ZERO
			for i in n + 1:
				var a := TAU * i / 8.0
				var p := Vector3(-1.95 + 3.9 * i / n, .44 + sin(a) * .42, cos(a) * .42)
				if i > 0:
					var yon := (p - o).normalized()
					var e := yon.cross(Vector3(0, .3, 1).normalized()).normalized() * .022
					b.yuz(o - e, o + e, p + e, p - e, Color("c3ccd4"))
					b.yuz(p - e, p + e, o + e, o - e, Color("8f9ba6"))
					if i % 2: b.kutu(p.x, p.y - .04, p.z, .1, .08, .03, Color("dfe6ec"), .2, i)
				o = p
			for x in [-1.9, 1.9]: b.kutu(x, 0, 0, .07, 1.05, .07, Color("5c6670"))

static func _tomruk(b, x: float, y: float, z: float, l: float, r: float) -> void:
	var n := 9
	var k := Color("6b4a30")
	var uc := []
	for i in n:
		var u := Vector3(0, cos(TAU * i / n), sin(TAU * i / n)) * r
		var v := Vector3(0, cos(TAU * (i + 1) / n), sin(TAU * (i + 1) / n)) * r
		var a := Vector3(x - l * .5, y, z)
		var c := Vector3(x + l * .5, y, z)
		b.yuz(a + u, c + u, c + v, a + v, k.lightened(.05 * (i % 3)))
		uc.append(u)
		for s in [[a, -1.0], [c, 1.0]]:
			var m: Vector3 = s[0]
			if s[1] > 0: b.yuz(m, m + v, m + u, m + u, Color("d3ab74"))
			else: b.yuz(m, m + u, m + v, m + v, Color("d3ab74"))

static func _kiris(b, o: Vector3, y: Vector3, r: float, c: Color) -> void:
	var e1 := y.cross(Vector3.UP).normalized() * r
	var e2 := y.cross(e1).normalized() * r
	var k := [e1 + e2, e1 - e2, -e1 - e2, -e1 + e2]
	for i in 4:
		var p: Vector3 = k[i]
		var q: Vector3 = k[(i + 1) % 4]
		var d := [o - y + p, o - y + q, o + y + q, o + y + p]
		if (d[2] - d[0]).cross(d[1] - d[0]).dot(p + q) < 0: d.reverse()
		b.yuz(d[0], d[1], d[2], d[3], c.lightened(.06 * (i % 2)))
	for s in [-1.0, 1.0]:
		var m: Vector3 = o + y * s
		var d := [m + k[0], m + k[1], m + k[2], m + k[3]]
		if (d[2] - d[0]).cross(d[1] - d[0]).dot(y * s) < 0: d.reverse()
		b.yuz(d[0], d[1], d[2], d[3], c.darkened(.2))
