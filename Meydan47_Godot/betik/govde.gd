class_name Govde
## Araç gövde kalıbı. Kesitlerden pahlı gövde örer, tekerlek yuvasını gerçekten keser,
## kapı, cam, panjur ve far gibi parçaları yüzeyin eğimine oturtur.
## Ön -z yönüdür. t: burundan arkaya uzaklık (metre). Yan parçalar (t, y) düzleminde çizilir, iki yana aynalanır.

const SIYAH := Color("14181d")
const KAUCUK := Color("23272b")
const CELIK := Color("8b949c")
const ZCAM := Color("2b4a55")

var b
var L: float
var ks: Array          # [t, [[x, y], ...]] yarım kesit, alttan üste
var renk: Color
var kesik: Array = []  # tekerlek yuvaları (t, y)
var pah := .016

func _init(b_, L_: float, renk_: Color) -> void:
	b = b_
	L = L_
	renk = renk_

func z(t: float) -> float: return t - L * .5

# --- Temel yüzler ------------------------------------------------------------

## Üçgen, n yönüne bakar.
func uc(p: Vector3, q: Vector3, r: Vector3, c: Color, n: Vector3) -> void:
	if (r - p).cross(q - p).length() < .0000004: return
	if (r - p).cross(q - p).dot(n) < 0: b.ucgen(p, r, q, c)
	else: b.ucgen(p, q, r, c)

func dort(p: Vector3, q: Vector3, r: Vector3, s: Vector3, c: Color, n: Vector3) -> void:
	uc(p, q, r, c, n)
	uc(p, r, s, c, n)

func _y2(poly) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in poly: p.append(q if q is Vector2 else Vector2(q[0], q[1]))
	if Geometry2D.is_polygon_clockwise(p): p.reverse()
	return p

## Çokgeni d kadar içeri çeker (d < 0 dışarı). Köşe sayısı değişmez.
func ice(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var y := PackedVector2Array()
	var n := p.size()
	for i in n:
		var a := (p[i] - p[(i + n - 1) % n]).normalized().orthogonal()
		var c := (p[(i + 1) % n] - p[i]).normalized().orthogonal()
		var o := (a + c).normalized()
		y.append(p[i] - o * d / maxf(.35, o.dot(a)))
	return y

func _doldur(p: PackedVector2Array, f: Callable, n: Vector3, kal: float, c: Color) -> void:
	var u := Geometry2D.triangulate_polygon(p)
	for i in range(0, u.size(), 3):
		uc(f.call(p[u[i]]) + n * kal, f.call(p[u[i + 1]]) + n * kal, f.call(p[u[i + 2]]) + n * kal, c, n)

func _serit(p: PackedVector2Array, q: PackedVector2Array, f: Callable, n: Vector3, k0: float, k1: float, c: Color, dis := 1.0) -> void:
	var m := p.size()
	var o := Vector3.ZERO
	for i in m: o += f.call(p[i]) / m
	for i in m:
		var j := (i + 1) % m
		var a: Vector3 = f.call(p[i]) + n * k0
		var a2: Vector3 = f.call(p[j]) + n * k0
		var d: Vector3 = f.call(q[i]) + n * k1
		var d2: Vector3 = f.call(q[j]) + n * k1
		var e := (p[j] - p[i]).orthogonal() * -1.0
		var yon: Vector3 = (f.call((p[i] + p[j]) * .5 + e.normalized() * .05) - f.call((p[i] + p[j]) * .5)) * -dis
		dort(a, a2, d2, d, c, yon + n * (.02 if absf(k1 - k0) < absf((q[i] - p[i]).length()) * 3 + .001 else .0))

# --- Yüzey tanımları ---------------------------------------------------------

## Gövde yanında (t, y) noktasının x değeri.
func x(t: float, y: float) -> float:
	var i := 0
	while i < ks.size() - 2 and t > ks[i + 1][0]: i += 1
	var a: Array = ks[i]
	var c: Array = ks[i + 1]
	var u := clampf((t - a[0]) / maxf(.001, c[0] - a[0]), 0, 1)
	var on := Vector2(lerpf(a[1][0][0], c[1][0][0], u), lerpf(a[1][0][1], c[1][0][1], u))
	if y <= on.y: return on.x
	for j in range(1, a[1].size()):
		var s := Vector2(lerpf(a[1][j][0], c[1][j][0], u), lerpf(a[1][j][1], c[1][j][1], u))
		if y <= s.y and s.y > on.y: return lerpf(on.x, s.x, (y - on.y) / (s.y - on.y))
		on = s
	return on.x

func yan(s: float) -> Callable: return func(p: Vector2) -> Vector3: return Vector3(s * x(p.x, p.y), p.y, p.x - L * .5)

func yan_n(s: float, m: Vector2) -> Vector3:
	var dt := (x(m.x + .04, m.y) - x(m.x - .04, m.y)) / .08
	var dy := (x(m.x, m.y + .04) - x(m.x, m.y - .04)) / .08
	return Vector3(s, -dy, -dt).normalized()

## Serbest düzlem: o başlangıç, u ve v birim yönler.
static func duz(o: Vector3, u: Vector3, v: Vector3) -> Callable: return func(p: Vector2) -> Vector3: return o + u * p.x + v * p.y

func orta(p: PackedVector2Array) -> Vector2:
	var o := Vector2.ZERO
	for q in p: o += q / p.size()
	return o

# --- Gövde -------------------------------------------------------------------

## Kesitlerden pahlı kabuk. ust: her aralık için tavan rengi (saydam ise gövde rengi).
func kabuk(kesitler: Array, uc_on := true, uc_ar := true, kose := .026) -> void:
	ks = kesitler
	var h := []
	for i in ks.size():
		var pr: Array = ks[i][1].map(func(q): return Vector2(q[0], q[1]))
		h.append([ks[i][0], _kose(pr, kose)])
	var g := []
	if uc_on: g.append([h[0][0], _kucult(h[0][1], pah)])
	g.append([h[0][0] + (pah if uc_on else 0.0), _ara(h[0], h[1], pah if uc_on else 0.0)])
	for i in range(1, h.size() - 1):
		var on: float = h[i][0] - h[i - 1][0]
		var ar: float = h[i + 1][0] - h[i][0]
		g.append([h[i][0] - minf(pah, on * .3), _ara(h[i], h[i - 1], minf(pah, on * .3))])
		g.append([h[i][0] + minf(pah, ar * .3), _ara(h[i], h[i + 1], minf(pah, ar * .3))])
	var son: Array = h[-1]
	g.append([son[0] - (pah if uc_ar else 0.0), _ara(son, h[-2], pah if uc_ar else 0.0)])
	if uc_ar: g.append([son[0], _kucult(son[1], pah)])
	for i in g.size() - 1:
		var a: Array = g[i]
		var d: Array = g[i + 1]
		var ince: bool = d[0] - a[0] < pah * 2.1
		var m: int = a[1].size()
		for j in m - 1:
			var q := [_v(a, j), _v(d, j), _v(d, j + 1), _v(a, j + 1)]
			var c := renk.lightened(.07) if ince or (j % 3 != 0) else renk
			_yan_yuz(q, c)
		var u: Array = [_v(a, m - 1), _v(d, m - 1)]
		dort(_ay(u[0]), _ay(u[1]), u[1], u[0], renk.lightened(.07) if ince else renk, Vector3(0, 1, -.01))
		dort(_ay(_v(a, 0)), _ay(_v(d, 0)), _v(d, 0), _v(a, 0), SIYAH, Vector3.DOWN)
	for w in [[g[0], Vector3.FORWARD], [g[-1], Vector3.BACK]]:
		for j in w[0][1].size() - 1:
			var p1 := _v(w[0], j)
			var p2 := _v(w[0], j + 1)
			dort(_ay(p1), p1, p2, _ay(p2), renk, w[1])

func _ay(p: Vector3) -> Vector3: return Vector3(-p.x, p.y, p.z)
func _v(k: Array, j: int) -> Vector3: return Vector3(k[1][j].x, k[1][j].y, k[0] - L * .5)
func _ara(a: Array, c: Array, d: float) -> Array:
	var o := clampf(d / maxf(.001, absf(c[0] - a[0])), 0, 1)
	var y := []
	for j in a[1].size(): y.append(a[1][j].lerp(c[1][j], o))
	return y
func _kucult(p: Array, d: float) -> Array:
	var alt: float = p[0].y
	var ust: float = p[-1].y
	return p.map(func(q): return Vector2(maxf(0, q.x - d), clampf(q.y, alt + d * .6, ust - d * .8)))
## Kesitin ara köşelerini iki noktalı paha çevirir.
func _kose(l: Array, r: float) -> Array:
	var y := [l[0]]
	for j in range(1, l.size()):
		var p: Vector2 = l[j]
		var a: Vector2 = l[j - 1] - p
		var d: Vector2 = (l[j + 1] - p) if j + 1 < l.size() else Vector2(-p.x, 0)
		var k := minf(r, minf(a.length(), d.length()) * .35)
		var u := p + a.normalized() * k
		var v := p + d.normalized() * k
		for w in [u, (u + v) * .25 + p * .5, v]: y.append(w)
	return y

## Yan yüzü basar; tekerlek yuvasına giren kısmı keser.
func _yan_yuz(q: Array, c: Color) -> void:
	for t in [[0, 1, 2], [0, 2, 3]]:
		var p: Array = t.map(func(i): return q[i])
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
		if n.length() < .000001: continue
		n = n.normalized()
		if n.x < 0: n = -n
		var par := [PackedVector2Array(p.map(func(v): return Vector2(v.z + L * .5, v.y)))]
		var kes := false
		if absf(n.x) > .12:
			for k in kesik:
				var yeni := []
				for w in par:
					if Geometry2D.intersect_polygons(w, k).is_empty(): yeni.append(w)
					else:
						kes = true
						yeni.append_array(Geometry2D.clip_polygons(w, k))
				par = yeni
		if not kes:
			var m := n if n.x > .01 or n.y > 0 else -n
			uc(p[0], p[1], p[2], c, m)
			uc(_ay(p[0]), _ay(p[1]), _ay(p[2]), c, _ay(m))
			continue
		var kaldir := func(v: Vector2) -> Vector3:
			var zz := v.x - L * .5
			return Vector3(p[0].x - (n.y * (v.y - p[0].y) + n.z * (zz - p[0].z)) / n.x, v.y, zz)
		for w in par:
			var u := Geometry2D.triangulate_polygon(w)
			for i in range(0, u.size(), 3):
				var r := [kaldir.call(w[u[i]]), kaldir.call(w[u[i + 1]]), kaldir.call(w[u[i + 2]])]
				uc(r[0], r[1], r[2], c, n)
				uc(_ay(r[0]), _ay(r[1]), _ay(r[2]), c, _ay(n))

## Tekerlek yuvası ve çamurluk. zin: iç çizgi (t, y), önden arkaya. tas: dışa taşma, kal: dudak kalınlığı.
## Gövdeden önce çağrılır (yuva kesilsin diye), parça gövdeden sonra camurluk_bas ile basılır.
var _cam := []
var yuva_y := 1.0   # yuva derinliği bu yükseklikteki gövde genişliğinden ölçülür
func yuva(zin: Array, tas := .1, kal := .12, c := Color.TRANSPARENT, derin := .62) -> void:
	var p := PackedVector2Array(zin.map(func(q): return Vector2(q[0], q[1])))
	var k := p.duplicate()
	k.append(Vector2(p[-1].x, -.5))
	k.append(Vector2(p[0].x, -.5))
	if Geometry2D.is_polygon_clockwise(k): k.reverse()
	kesik.append(k)
	_cam.append([p, tas, kal, c, derin])

func camurluk_bas() -> void:
	for w in _cam:
		var p: PackedVector2Array = w[0]
		var tas: float = w[1]
		var c: Color = w[3] if w[3].a > 0 else renk
		var n := p.size()
		var o := Vector2.ZERO
		for q in p: o += q / n
		o.y = minf(p[0].y, p[-1].y)
		var dis := func(kal: float) -> PackedVector2Array:
			var y := PackedVector2Array()
			for i in n:
				var a := (p[i] - p[maxi(0, i - 1)]) if i > 0 else (p[1] - p[0])
				var d := (p[mini(n - 1, i + 1)] - p[i]) if i < n - 1 else a
				var u := (a.normalized() + d.normalized()).normalized().orthogonal()
				if u.dot(p[i] - o) < 0: u = -u
				var e := a.normalized().orthogonal()
				if e.dot(u) < 0: e = -e
				var g := u * kal / maxf(.5, u.dot(e))
				if i == 0 or i == n - 1: g = Vector2(signf(p[i].x - o.x) * kal, 0)
				y.append(p[i] + g)
			return y
		var d1: PackedVector2Array = dis.call(w[2] * .72)
		var d2: PackedVector2Array = dis.call(w[2] + tas * .55)
		var d0: PackedVector2Array = dis.call(.015)
		for s in [1.0, -1.0]:
			var X := func(q: Vector2, e: float) -> Vector3: return Vector3(s * (x(q.x, maxf(q.y, yuva_y)) + e), q.y, q.x - L * .5)
			for i in n - 1:
				var m := (p[i] + p[i + 1]) * .5
				var yon2 := (m - o).normalized()
				var yon := Vector3(0, yon2.y, yon2.x)
				var ic: float = x(m.x, yuva_y) - w[4]
				var A := func(q: Vector2) -> Vector3: return Vector3(s * ic, q.y, q.x - L * .5)
				if tas > .001:
					# üst yüz, pah, dış yüz, alt pah
					dort(X.call(d2[i], -.02), X.call(d2[i + 1], -.02), X.call(d1[i + 1], tas - .018), X.call(d1[i], tas - .018), c, yon + Vector3(s * .5, 0, 0))
					dort(X.call(d1[i], tas - .018), X.call(d1[i + 1], tas - .018), X.call(d1[i + 1].lerp(p[i + 1], .16), tas), X.call(d1[i].lerp(p[i], .16), tas), c.lightened(.08), yon * .3 + Vector3(s, 0, 0))
					dort(X.call(d1[i].lerp(p[i], .16), tas), X.call(d1[i + 1].lerp(p[i + 1], .16), tas), X.call(d0[i + 1], tas), X.call(d0[i], tas), c, Vector3(s, 0, 0))
					dort(X.call(d0[i], tas), X.call(d0[i + 1], tas), X.call(p[i + 1], tas - .02), X.call(p[i], tas - .02), c.darkened(.2), -yon * .3 + Vector3(s, 0, 0))
				# yuvanın içi
				dort(X.call(p[i], tas - .02 if tas > .001 else 0.0), X.call(p[i + 1], tas - .02 if tas > .001 else 0.0), A.call(p[i + 1]), A.call(p[i]), SIYAH, -yon)
				uc(A.call(o), A.call(p[i]), A.call(p[i + 1]), SIYAH.darkened(.3), Vector3(s, 0, 0))
			if tas > .001:
				for i in [0, n - 1]:
					var yy := Vector3(0, -1, 0)
					dort(X.call(d2[i], -.02), X.call(d1[i], tas - .018), X.call(p[i], tas - .02), X.call(p[i], -.02), c.darkened(.3), yy)

## Çokgeni yüzeye giydirir: boyuna dilimlere böler, her dilim gövdenin kavisini izler. Tekerlek yuvasına taşmaz.
func kapla(poly, kal: float, c: Color, kat := 0, adim := .07, fren := false, yanlar := [1.0, -1.0]) -> void:
	var par := [_y2(poly)]
	for k in kesik:
		var yeni := []
		for w in par: yeni.append_array(Geometry2D.clip_polygons(w, k))
		par = yeni
	b.k = kat
	if fren: b.uv = Vector2(5, 0)
	for w in par:
		var t0 := INF
		var t1 := -INF
		for q in w:
			t0 = minf(t0, q.x)
			t1 = maxf(t1, q.x)
		var n := maxi(1, ceili((t1 - t0) / adim))
		for i in n:
			var a := lerpf(t0, t1, float(i) / n)
			var d := lerpf(t0, t1, float(i + 1) / n)
			for r in Geometry2D.intersect_polygons(w, PackedVector2Array([Vector2(a, -9), Vector2(d, -9), Vector2(d, 9), Vector2(a, 9)])):
				var u := Geometry2D.triangulate_polygon(r)
				for s in yanlar:
					var f := yan(s)
					for j in range(0, u.size(), 3):
						var m: Vector2 = (r[u[j]] + r[u[j + 1]] + r[u[j + 2]]) / 3.0
						var nn := yan_n(s, m)
						uc(f.call(r[u[j]]) + nn * kal, f.call(r[u[j + 1]]) + nn * kal, f.call(r[u[j + 2]]) + nn * kal, c, nn)
	b.uv = Vector2.ZERO
	b.k = 0

# --- Yüzey parçaları ---------------------------------------------------------

## Kabartma levha: kenarı pahlı. f yüzey eşlemesi, n dışa bakan yön.
func levha(poly, f: Callable, n: Vector3, kal: float, c: Color, kat := 0, kp := .012) -> void:
	var p := _y2(poly)
	b.k = kat
	if kal > .012 and kat == 0:
		var e := minf(kp, kal * .6)
		_serit(p, p, f, n, -.02, kal - e, c.darkened(.06))
		_serit(p, ice(p, e), f, n, kal - e, kal, c.lightened(.09))
		_doldur(ice(p, e), f, n, kal, c)
	else: _doldur(p, f, n, kal, c)
	b.k = 0

## İki yana kabartma levha. poly: (t, y)
func kab(poly, kal := .02, c := Color.TRANSPARENT, kp := .012) -> void:
	var p := _y2(poly)
	for s in [1.0, -1.0]: levha(p, yan(s), yan_n(s, orta(p)), kal, c if c.a > 0 else renk, 0, kp)

static func dik(t0: float, y0: float, t1: float, y1: float) -> Array: return [Vector2(t0, y0), Vector2(t1, y0), Vector2(t1, y1), Vector2(t0, y1)]
## Köşesi kırık dikdörtgen.
static func kirik(t0: float, y0: float, t1: float, y1: float, k := .06) -> Array:
	return [Vector2(t0 + k, y0), Vector2(t1 - k, y0), Vector2(t1, y0 + k), Vector2(t1, y1 - k), Vector2(t1 - k, y1), Vector2(t0 + k, y1), Vector2(t0, y1 - k), Vector2(t0, y0 + k)]

## Kapak ya da kapı aralığı: levha çevresinde ince koyu derz.
func kapi(poly, kal := .022, c := Color.TRANSPARENT) -> void:
	var p := _y2(poly)
	for s in [1.0, -1.0]:
		var n := yan_n(s, orta(p))
		levha(ice(p, -.014), yan(s), n, .004, SIYAH)
		levha(p, yan(s), n, kal, c if c.a > 0 else renk)

## Kapı ya da kapak derzi: yüzeyi izleyen ince koyu çizgi. İki yana.
func derz(poly, kapali := true, en := .02, c := SIYAH) -> void:
	var p := PackedVector2Array()
	for q in poly: p.append(q if q is Vector2 else Vector2(q[0], q[1]))
	var m := p.size()
	for s in [1.0, -1.0]:
		var f := yan(s)
		for i in (m if kapali else m - 1):
			var a := p[i]
			var d := p[(i + 1) % m]
			var u := (d - a).normalized()
			var o := u.orthogonal() * en * .5
			var n := maxi(1, ceili(a.distance_to(d) / .16))
			for j in n:
				var p0 := a.lerp(d, float(j) / n) - (u * en * .5 if j == 0 else Vector2.ZERO)
				var p1 := a.lerp(d, float(j + 1) / n) + (u * en * .5 if j == n - 1 else Vector2.ZERO)
				var nn := yan_n(s, (p0 + p1) * .5)
				dort(f.call(p0 - o) + nn * .006, f.call(p1 - o) + nn * .006, f.call(p1 + o) + nn * .006, f.call(p0 + o) + nn * .006, c, nn)

## Çerçeveli, içeri gömülü cam. tel: 0 düz cam, 1 tel kafesli, 2 sık siyah kafes.
func pencere(poly, f: Callable, n: Vector3, cer := .05, kal := .045, c := Color.TRANSPARENT, tel := 0, camr := ZCAM) -> void:
	var p := _y2(poly)
	var g := c if c.a > 0 else renk
	var i1 := ice(p, .012)
	var i2 := ice(p, cer)
	_serit(p, p, f, n, -.02, kal - .012, g.darkened(.06))
	_serit(p, i1, f, n, kal - .012, kal, g.lightened(.1))
	_serit(i1, i2, f, n, kal, kal, g)
	_serit(i2, i2, f, n, kal, .006, SIYAH, -1.0)
	b.k = 1
	var eski: Vector2 = b.uv
	var u := Geometry2D.triangulate_polygon(i2)
	for i in range(0, u.size(), 3):
		var q := [i2[u[i]], i2[u[i + 1]], i2[u[i + 2]]]
		b.uvl = q
		b.uv2 = Vector2(tel, 0)
		uc_uv(q.map(func(v): return f.call(v) + n * (.008 if tel == 0 else kal - .006)), q, camr, n)
	b.uvl = []
	b.uv = eski
	b.uv2 = Vector2.ZERO
	b.k = 0

func uc_uv(p: Array, q: Array, c: Color, n: Vector3) -> void:
	if (p[2] - p[0]).cross(p[1] - p[0]).dot(n) < 0:
		b.uvl = [q[0], q[2], q[1]]
		b.ucgen(p[0], p[2], p[1], c)
	else:
		b.uvl = q
		b.ucgen(p[0], p[1], p[2], c)
	b.uvl = []

func yan_pencere(poly, cer := .05, kal := .045, c := Color.TRANSPARENT, tel := 0) -> void:
	var p := _y2(poly)
	for s in [1.0, -1.0]: pencere(p, yan(s), yan_n(s, orta(p)), cer, kal, c, tel)

## Panjur: gömük koyu zemin üstünde eğik lameller. poly dörtgen: sol alt, sağ alt, sağ üst, sol üst.
func panjur(q: Array, f: Callable, n: Vector3, adet: int, c: Color, cer := .04, derin := .05, cik := .02) -> void:
	var p := PackedVector2Array(q.map(func(v): return v if v is Vector2 else Vector2(v[0], v[1])))
	var o := orta(p)
	var ic := PackedVector2Array()
	for v in p: ic.append(v + (o - v).normalized() * cer * 1.3)
	if cer > 0: cerceve(p, ic, f, n, cik + .012, c)
	b.k = 0
	_doldur(_y2(ic), f, n, .003, SIYAH.darkened(.3))
	var F := func(u: float, v: float, k: float) -> Vector3: return f.call(ic[0].lerp(ic[1], u).lerp(ic[3].lerp(ic[2], u), v)) + n * k
	for i in adet:
		var v0 := (i + .12) / adet
		var v1 := (i + .62) / adet
		dort(F.call(0, v0, cik), F.call(1, v0, cik), F.call(1, v1, cik * .55), F.call(0, v1, cik * .55), c, n)
		dort(F.call(0, v1, cik * .55), F.call(1, v1, cik * .55), F.call(1, v1 + .1 / adet, .003), F.call(0, v1 + .1 / adet, .003), c.lightened(.08), n + (F.call(.5, 1, 0) - F.call(.5, 0, 0)).normalized())
		dort(F.call(0, v0, .003), F.call(1, v0, .003), F.call(1, v0, cik), F.call(0, v0, cik), c.darkened(.4), (F.call(.5, 0, 0) - F.call(.5, 1, 0)).normalized())

func cerceve(p: PackedVector2Array, ic: PackedVector2Array, f: Callable, n: Vector3, kal: float, c: Color) -> void:
	var m := p.size()
	for i in m:
		var j := (i + 1) % m
		dort(f.call(p[i]) + n * kal, f.call(p[j]) + n * kal, f.call(ic[j]) + n * kal, f.call(ic[i]) + n * kal, c, n)
		var d: Vector3 = f.call((p[i] + p[j]) * .5) - f.call(orta(p))
		dort(f.call(p[i]) - n * .02, f.call(p[j]) - n * .02, f.call(p[j]) + n * kal, f.call(p[i]) + n * kal, c.darkened(.08), d)
		dort(f.call(ic[i]) - n * .02, f.call(ic[j]) - n * .02, f.call(ic[j]) + n * kal, f.call(ic[i]) + n * kal, c.darkened(.3), -d)

## İki nokta arasında boru.
func boru(p: Vector3, q: Vector3, r: float, c: Color, n := 6, r2 := -1.0) -> void:
	var y := (q - p).normalized()
	var a := y.cross(Vector3.UP if absf(y.y) < .9 else Vector3.RIGHT).normalized()
	var d := y.cross(a)
	if r2 < 0: r2 = r
	for i in n:
		var u := a * cos(TAU * i / n) + d * sin(TAU * i / n)
		var v := a * cos(TAU * (i + 1) / n) + d * sin(TAU * (i + 1) / n)
		dort(p + u * r, p + v * r, q + v * r2, q + u * r2, c, u + v)
		uc(p, p + u * r, p + v * r, c, -y)
		uc(q, q + u * r2, q + v * r2, c, y)

func hat(l: Array, r: float, c: Color, n := 5) -> void:
	for i in l.size() - 1: boru(l[i], l[i + 1], r, c, n)

## Yuvarlak far: çanak, cam, kenar halkası.
func lamba(o: Vector3, n: Vector3, r: float, c := Color("fff4d2"), halka := SIYAH, kat := 2, fren := false) -> void:
	var a := n.cross(Vector3.UP).normalized() if absf(n.y) < .95 else Vector3.RIGHT
	var d := a.cross(n)
	var m := 12
	for i in m:
		var u := a * cos(TAU * i / m) + d * sin(TAU * i / m)
		var v := a * cos(TAU * (i + 1) / m) + d * sin(TAU * (i + 1) / m)
		dort(o + u * r * 1.22, o + v * r * 1.22, o + v * r * 1.16 + n * .03, o + u * r * 1.16 + n * .03, halka, u + v)
		dort(o + u * r * 1.16 + n * .03, o + v * r * 1.16 + n * .03, o + v * r + n * .02, o + u * r + n * .02, halka.lightened(.12), n)
		b.k = kat
		if fren: b.uv = Vector2(5, 0)
		uc(o + n * .026, o + u * r + n * .02, o + v * r + n * .02, c, n)
		if fren: b.uv = Vector2.ZERO
		b.k = 0

## Işık dörtgeni (dikdörtgen far, stop, sinyal).
func isik(poly, f: Callable, n: Vector3, kal: float, c: Color, fren := false) -> void:
	b.k = 2
	if fren: b.uv = Vector2(5, 0)
	_doldur(_y2(poly), f, n, kal, c)
	b.uv = Vector2.ZERO
	b.k = 0

## Sıra cıvata: iki nokta arasında adet kadar.
func civata(p: Vector2, q: Vector2, adet: int, c := Color.TRANSPARENT, kal := .024, r := .016) -> void:
	for i in adet:
		var m := p.lerp(q, float(i) / maxi(1, adet - 1))
		for s in [1.0, -1.0]:
			var f := yan(s)
			var n := yan_n(s, m)
			var o: Vector3 = f.call(m) + n * (kal + .012)
			for j in 4:
				var u := Vector2.from_angle(PI / 4 + PI / 2 * j) * r
				var v := Vector2.from_angle(PI / 4 + PI / 2 * (j + 1)) * r
				uc(o, f.call(m + u) + n * kal, f.call(m + v) + n * kal, c if c.a > 0 else renk.darkened(.18), n)

## Kapı kolu, menteşe, atış mazgalı.
func kol(t: float, y: float, en := .16) -> void:
	for s in [1.0, -1.0]:
		var n := yan_n(s, Vector2(t, y))
		var f := yan(s)
		levha(dik(t - en * .5, y - .03, t + en * .5, y + .03), f, n, .03, SIYAH)
		boru(f.call(Vector2(t - en * .4, y)) + n * .055, f.call(Vector2(t + en * .4, y)) + n * .055, .013, KAUCUK, 5)

func mentese(t: float, y: float) -> void: kab(dik(t - .035, y - .055, t + .035, y + .055), .05, renk.darkened(.1), .01)

func mazgal(t: float, y: float) -> void:
	kab(kirik(t - .075, y - .07, t + .075, y + .07, .03), .04, renk.darkened(.08))
	for s in [1.0, -1.0]: lamba(yan(s).call(Vector2(t, y)) + yan_n(s, Vector2(t, y)) * .035, yan_n(s, Vector2(t, y)), .034, SIYAH, renk.darkened(.3), 0)

## Dikey tutamak.
func tutamak(p: Vector3, q: Vector3, n: Vector3, c := SIYAH) -> void: hat([p, p + n * .06, q + n * .06, q], .014, c)

## Basamak: açık ızgara.
func basamak(xx: float, y: float, t0: float, t1: float, en := .2) -> void:
	for s in [-1.0, 1.0]:
		b.kutu(s * (xx + en * .5), y, z((t0 + t1) * .5), en, .035, t1 - t0, KAUCUK)
		for i in 3: b.kutu(s * (xx + en * (.22 + i * .28)), y + .035, z((t0 + t1) * .5), .02, .01, t1 - t0 - .04, CELIK.darkened(.3))

## Çift aynalı askeri dikiz aynası: kollar gövdeye değdiği yerden çıkar.
func ayna(xx: float, y: float, t: float, h := .34, c := Color("22262a"), on := .12) -> void:
	h *= .88
	for s in [-1.0, 1.0]:
		var o := Vector3(s * (xx + .22), y + .06, z(t - on))
		var a1 := Vector3(s * (x(t, y - .14) - .03), y - .14, z(t))
		var a2 := Vector3(s * (x(t + .32, y + .02) - .03), y + .02, z(t + .32))
		hat([a1, Vector3(o.x, y - .12, o.z), o + Vector3(0, h + .26, 0)], .015, c, 5)
		boru(a2, o + Vector3(0, .2, 0), .013, c, 5)
		for i in 2:
			var yy: float = o.y - .1 + i * (h * .72 + .035)
			var hh := h if i == 1 else h * .72
			b.kutu(o.x, yy, o.z, .18, hh, .075, c, .94)
			b.k = 1
			b.kutu(o.x, yy + .025, o.z + .04, .145, hh - .05, .01, Color("7f9fb0"))
			b.k = 0

## Tekerlekler. ts: aks yerleri (t). kapak: kapalı jant.
func teker(ts: Array, r: float, W: float, jant: Color, on := 1, kapak := false, sivil := false) -> void:
	b.sac = true
	b.kapak = kapak
	b.jant = [jant, jant.darkened(.35)]
	for i in ts.size():
		for s in [-1, 1]:
			if sivil: b.binek_teker(s * (W * .5 - .11), z(ts[i]), r, i < on)
			else: b.tekerlek(s * (W * .5 - .17), z(ts[i]), r, i < on, true)
		boru(Vector3(-W * .36, r, z(ts[i])), Vector3(W * .36, r, z(ts[i])), .09, KAUCUK, 6)
		if not sivil: b.kutu(0, r - .2, z(ts[i]), .42, .4, .4, KAUCUK, .8)
	b.sac = false
	b.kapak = false

## Çeki kancası: U demir.
func halka(p: Vector3, c: Color, r := .07) -> void:
	var l := []
	for i in 7: l.append(p + Vector3(cos(PI * i / 6) * r, -sin(PI * i / 6) * r * 1.4, -.05))
	hat(l, .02, c, 5)
	boru(p + Vector3(-r * 1.4, .01, -.05), p + Vector3(r * 1.4, .01, -.05), .018, c, 5)

## Vinç: tambur, iki yan, kanca.
func vinc(y: float, zz: float, en := .5) -> void:
	b.kutu(0, y - .09, zz, en + .1, .2, .16, SIYAH)
	boru(Vector3(-en * .32, y + .02, zz - .1), Vector3(en * .32, y + .02, zz - .1), .055, CELIK, 8)
	for s in [-1, 1]: b.kutu(s * en * .4, y - .07, zz - .06, .07, .18, .16, KAUCUK)
	boru(Vector3(.06, y - .02, zz - .12), Vector3(-.02, y - .12, zz - .17), .02, Color("c9ced2"), 5)

func anten(p: Vector3, h: float) -> void:
	boru(p, p + Vector3(0, .12, 0), .03, SIYAH, 6)
	boru(p + Vector3(0, .1, 0), p + Vector3(0, h, .04), .011, SIYAH, 4, .004)

## Sis havanı grubu: yelpaze gibi açılan kısa borular.
func sis(p: Vector3, yon: float, c: Color, adet := 3) -> void:
	b.kutu(p.x, p.y, p.z, .2, .06, .3, KAUCUK)
	for i in adet:
		for j in 2:
			var a := yon + (i - (adet - 1) * .5) * .32
			var d := Vector3(sin(a) * .75, .62, -cos(a) * .75).normalized()
			var o := p + Vector3((i - (adet - 1) * .5) * .11 * cos(yon), .06 + j * .02, j * .14 + (i - 1) * .11 * sin(yon))
			boru(o, o + d * .2, .042, c, 7)
			boru(o + d * .19, o + d * .215, .034, SIYAH, 7)

## Stepne, arka kapıda dik durur.
func stepne(p: Vector3, r: float, jant: Color, yatik := false) -> void:
	var n := 28
	var L2 := [[-.15, .8], [-.15, .97], [-.09, 1.0], [.09, 1.0], [.15, .97], [.15, .66], [.09, .6], [.05, .3], [.05, 0.0]]
	for i in n:
		var a := TAU * i / n
		var d := TAU * (i + 1) / n
		var F := func(u: float, k: Array) -> Vector3:
			var v: Vector2 = Vector2.from_angle(u) * r * k[1]
			return p + (Vector3(v.x, k[0], v.y) if yatik else Vector3(v.x, v.y, k[0]))
		for j in L2.size() - 1:
			var c := KAUCUK.lightened(.14 if j in [1, 2] and i % 2 else 0.0) if j < 5 else (jant if j != 7 else jant.darkened(.1))
			var o: Vector3 = (F.call((a + d) * .5, L2[j]) + F.call((a + d) * .5, L2[j + 1])) * .5 - p
			var yon := o + (Vector3(0, 1, 0) if yatik else Vector3(0, 0, 1)) * (.8 if j > 3 else (-.6 if j == 0 else 0.0)) * r
			dort(F.call(a, L2[j]), F.call(d, L2[j]), F.call(d, L2[j + 1]), F.call(a, L2[j + 1]), c, yon)
	if yatik: b.kutu(p.x, p.y + .05, p.z, .12, .06, .12, SIYAH)
	else: b.kutu(p.x, p.y - .06, p.z + .07, .12, .12, .06, SIYAH)
