class_name Itfaiye
## İtfaiye araçları: arazöz, merdivenli, su tankeri, orman arazözü, yangın helikopteri ve uçağı.
## Burun -z. Kara araçlarında t: burundan arkaya uzaklık (metre).

const AL := Color("d8232c")
const KOYU_AL := Color("a81820")
const AK := Color("f2f5f7")
const SARI := Color("f7d92e")
const GUMUS := Color("d6dce1")
const DEMIR := Color("8d979e")
const SIYAH := Color("14181c")
const CAM := Color("1c3448")

const KARA := [25, 26, 44, 45, 91]
# Dönen parçaların merkezleri (cevir.py yazdırır)
const ROTOR := Vector3(0, 3.188, 0)
const KUYRUK := Vector3(-.139, 3.255, 6.825)
const PAL_SOL := Vector3(-3.101, 2.884, -3.542)
const PAL_SAG := Vector3(3.101, 2.884, -3.542)

static func _boru(b, p: Vector3, q: Vector3, r: float, c: Color, n := 6) -> void:
	Govde.new(b, 1.0, c).boru(p, q, r, c, n)

## Korkuluk: üst boru ve dikmeler.
static func _korkuluk(b, x: float, y: float, z0: float, z1: float, h: float, adet: int, c := GUMUS) -> void:
	_boru(b, Vector3(x, y + h, z0), Vector3(x, y + h, z1), .03, c)
	for i in adet + 1:
		var z := lerpf(z0, z1, float(i) / adet)
		_boru(b, Vector3(x, y, z), Vector3(x, y + h, z), .025, c)

## Dikey el merdiveni.
static func _merdivencik(b, x: float, z: float, y0: float, y1: float, en := .4) -> void:
	for s in [-1, 1]: _boru(b, Vector3(x + s * en / 2, y0, z), Vector3(x + s * en / 2, y1, z), .028, GUMUS)
	for i in int((y1 - y0) / .28): _boru(b, Vector3(x - en / 2, y0 + .18 + i * .28, z), Vector3(x + en / 2, y0 + .18 + i * .28, z), .02, GUMUS, 5)

## Yere yatık hortum makarası, ekseni x boyunca.
static func _makara(b, x: float, y: float, z: float, r: float, en: float) -> void:
	_boru(b, Vector3(x - en / 2, y, z), Vector3(x + en / 2, y, z), r, AL, 14)
	for i in 5: _boru(b, Vector3(x - en * .4 + i * en * .2, y, z), Vector3(x - en * .4 + i * en * .2 + .02, y, z), r * 1.03, KOYU_AL, 14)
	for s in [-1, 1]: _boru(b, Vector3(x + s * en / 2, y, z), Vector3(x + s * (en / 2 + .05), y, z), r * 1.14, GUMUS, 14)

## Kabin: ortak kamyon burnu, üstüne sarı şerit.
static func _kabin(b, L: float, W: float, H: float, boy: float, aks: float) -> Govde:
	var v := Agir.kabin(b, L, W, H, boy, AL, false, aks)
	v.kapla(Govde.dik(.34, 1.14, boy - .04, 1.27), .005, SARI, 0, .2)
	var on := Govde.duz(Vector3(0, 0, v.z(0)), Vector3.RIGHT, Vector3.UP)
	for s in [-1.0, 1.0]: v.levha(Govde.dik(s * W * .33 - .16, 1.14, s * W * .33 + .16, 1.25), on, Vector3.FORWARD, .05, SARI, 0, .004)
	return v

static func _mavi(b, H: float, z: float, W: float) -> void:
	Modeller._tepe(b, H + .01, z, W * .7, Color("2f8bff"), Color("2f8bff"))

static func _arka_yuz(v: Govde) -> Callable: return Govde.duz(Vector3(0, 0, v.z(v.L)), Vector3.RIGHT, Vector3.UP)

## Kırmızı sarı eğik bantlar, arkaya.
static func _chevron(v: Govde, x0: float, x1: float, y0: float, y1: float) -> void:
	Agir.capraz(v, _arka_yuz(v), Vector3.BACK, x0, x1, y0, y1, SARI, AL, maxi(2, roundi((x1 - x0) / .22)))

static func yap(b, k: int) -> void:
	match k:
		26: _merdivenli(b)
		44: _tanker(b)
		45: _orman(b)
		_: _arazoz(b)

static func _arazoz(b) -> void:
	var L := 7.8
	var W := 2.45
	var H := 2.95
	var w := W * .5
	var ak := [.165 * L, .8 * L]
	var v := _kabin(b, L, W, 2.55, 2.5, ak[0])
	var on := 2.6
	Agir.sasi(b, v, W, on)
	var c := Agir.kasa(b, L, W, AL, on, L, .56, H - .06, [ak[1]])
	# Üç büyük sürgülü gümüş kapak.
	Agir.dolap(c, 2.74, .86, 4.5, 2.62, GUMUS)
	Agir.dolap(c, 4.62, 1.44, 6.12, 2.56, GUMUS)
	Agir.dolap(c, 6.24, .86, 7.68, 2.62, GUMUS)
	var z0 := v.z(on)
	var z1 := v.z(L - .04)
	var z := (z0 + z1) * .5
	b.kutu(0, H - .07, z, W - .24, .04, z1 - z0 - .16, DEMIR)
	for s in [-1.0, 1.0]:
		_boru(b, Vector3(s * (w - .06), H + .02, z0 + .1), Vector3(s * (w - .06), H + .02, z1 - .1), .045, GUMUS)
		for i in 3: c.lamba(Vector3(s * (w + .002), 2.74, z0 + .7 + i * 1.8), Vector3(s, 0, 0), .06, Color("fff4d2"), SIYAH)
		# tavandaki sürme merdiven
		_boru(b, Vector3(.42 + s * .3, H + .24, z0 + .9), Vector3(.42 + s * .3, H + .24, z1 + .05), .045, GUMUS)
	for i in 13: _boru(b, Vector3(.12, H + .24, z0 + 1.05 + i * .31), Vector3(.72, H + .24, z0 + 1.05 + i * .31), .022, GUMUS, 5)
	for q in [1.6, 3.9]: b.kutu(.42, H - .04, z0 + q, .76, .32, .07, AL)
	for i in 2:
		b.kutu(-.62, H - .06, z0 + 2.3 + i * 1.25, .86, .08, .9, SIYAH)
		_makara(b, -.62, H + .14, z0 + 2.3 + i * 1.25, .2, .66)
	# arka: kapak, bantlar, merdiven, mavi lambalar
	var fa := _arka_yuz(v)
	c.panjur([[-.6, .86], [.6, .86], [.6, 2.2], [-.6, 2.2]], fa, Vector3.BACK, 12, GUMUS, .04, .03, .008)
	_chevron(c, -w + .08, -.66, .74, 2.6)
	_chevron(c, .66, w - .08, .74, 2.6)
	_chevron(c, -.6, .6, .62, .82)
	for s in [-1.0, 1.0]: c.isik(Govde.dik(s * .94 - .13, 2.66, s * .94 + .13, 2.82), fa, Vector3.BACK, .03, Color("2f8bff"), true)
	_merdivencik(b, .88, z1 + .14, .8, H + .34, .34)
	v.teker(ak, .52, W + .02, Color("b4bcc3"), 1)
	_mavi(b, 2.55, v.z(1.05), W)

static func _merdivenli(b) -> void:
	var L := 9.0
	var W := 2.45
	var w := W * .5
	var ak := [.14 * L, .7 * L, .84 * L]
	var v := _kabin(b, L, W, 2.4, 1.95, ak[0])
	var on := 2.05
	Agir.sasi(b, v, W, on)
	var c := Agir.kasa(b, L, W, AL, on, L, .56, 1.5, [ak[1], ak[2]], .97, .05)
	var z0 := v.z(on)
	var z1 := v.z(L - .04)
	# kabinin arkasındaki yüksek dolap
	var d := Govde.new(b, L, AL)
	var kes := [[w * .97, 1.46], [w, 1.56], [w, 2.3], [w * .94, 2.42]]
	d.kabuk([[on, kes], [on + 1.4, kes]])
	Agir.dolap(d, on + .14, 1.56, on + 1.26, 2.3, GUMUS)
	for q in [[2.2, 3.34], [3.56, 4.9]]: Agir.dolap(c, q[0], .72, q[1], 1.38, GUMUS)
	Agir.dolap(c, 8.14, .72, 8.88, 1.38, GUMUS)
	c.kab(Govde.dik(on + .04, 1.4, L - .06, 1.48), .006, SARI, 0.0)
	b.kutu(0, 1.5, (z0 + 1.4 + z1) * .5, W - .14, .03, z1 - z0 - 1.5, GUMUS)
	for s in [-1.0, 1.0]:
		_korkuluk(b, s * (w - .05), 1.52, z0 + 1.55, z1 - .1, .5, 7)
		for q in [on + .3, L - .3]:
			b.kutu(s * (w - .1), .34, v.z(q), .26, .5, .3, DEMIR, .96)
			b.kutu(s * (w - .1), .28, v.z(q), .34, .06, .38, SIYAH)
	# döner tabla ve iki yanında kırmızı kule
	var zz := 2.6
	b.koni(0, 1.52, zz, .98, .12, SIYAH, 20)
	b.koni(0, 1.6, zz, .86, .3, AL, 20)
	for s in [-1.0, 1.0]:
		b.kutu(s * .68, 1.9, zz + .1, .34, 1.02, 1.05, AL, .86)
		_boru(b, Vector3(s * .5, 1.9, zz - .8), Vector3(s * .5, 2.62, zz - 1.7), .09, DEMIR, 8)
	b.kutu(.74, 1.52, zz - 1.55, .5, .42, .34, GUMUS)
	var fa := _arka_yuz(v)
	_chevron(c, -w + .08, w - .08, .66, 1.44)
	for s in [-1.0, 1.0]: c.isik(Govde.dik(s * .98 - .12, 1.5, s * .98 + .12, 1.62), fa, Vector3.BACK, .03, Color("2f8bff"), true)
	v.teker(ak, .52, W + .02, Color("b4bcc3"), 1)
	_mavi(b, 2.4, v.z(1.05), W)

## Kafes kirişli merdiven bölümü. 0 ana gövde, 1 içinden çıkan uç ve sepet. Tabla ekseninden -z'ye uzanır.
static func merdiven(b, i: int) -> void:
	var x := .5 if i == 0 else .38
	var h := .52 if i == 0 else .4
	var y := 0.0 if i == 0 else .06
	var l := 6.6 if i == 0 else 6.3
	var n := 8
	for s in [-1.0, 1.0]:
		b.kutu(s * x, y, -l * .5 + .2, .09, .09, l, GUMUS)
		b.kutu(s * x, y + h, -l * .5 + .2, .08, .08, l, GUMUS)
		for j in n + 1:
			var z := .2 - l * j / n
			_boru(b, Vector3(s * x, y + .05, z), Vector3(s * x, y + h, z), .028, GUMUS, 5)
			if j < n: _boru(b, Vector3(s * x, y + .05 if j % 2 == 0 else y + h, z), Vector3(s * x, y + h if j % 2 == 0 else y + .05, z - l / n), .028, GUMUS, 5)
	for j in 16: b.kutu(0, y + .02, .1 - j * l / 16.0, x * 2, .045, .07, DEMIR)
	if i == 0: b.kutu(0, -.14, .1, 1.1, .3, .9, AL, .9)
	else:
		# sepet: taban, korkuluk, ön yüzde kırmızı ak bant
		var z := -l - .25
		b.kutu(0, -.12, z, 1.5, .1, .9, GUMUS)
		for s in [-1.0, 1.0]:
			_korkuluk(b, s * .73, -.04, z - .42, z + .42, .82, 2)
			_boru(b, Vector3(-.73, .78, z + s * .42), Vector3(.73, .78, z + s * .42), .03, GUMUS)
		b.kutu(0, -.05, z - .43, 1.46, .34, .04, AK)
		for j in 5: b.kutu(-.58 + j * .29, -.05, z - .455, .13, .34, .02, AL)

static func _tanker(b) -> void:
	var L := 8.6
	var W := 2.45
	var w := W * .5
	var ak := [.145 * L, .68 * L, .84 * L]
	var v := _kabin(b, L, W, 2.6, 1.95, ak[0])
	var on := 2.1
	Agir.sasi(b, v, W, on)
	var z0 := v.z(2.2)
	var z1 := v.z(L - .35)
	var cy := 2.04
	var rx := 1.2
	var ry := .92
	var n := 20
	var nk := func(a: float, k: float, z: float) -> Vector3: return Vector3(cos(a) * rx * k, cy + sin(a) * ry * k, z)
	for i in n:
		var a := TAU * i / n
		var c := TAU * (i + 1) / n
		b.yuz(nk.call(a, 1.0, z1), nk.call(c, 1.0, z1), nk.call(c, 1.0, z0), nk.call(a, 1.0, z0), AL)
		# bombeli uçlar
		for q in [[z0, -1.0], [z1, 1.0]]:
			var p0: Vector3 = nk.call(a, 1.0, q[0])
			var p1: Vector3 = nk.call(c, 1.0, q[0])
			var i0: Vector3 = nk.call(a, .72, q[0] + q[1] * .2)
			var i1: Vector3 = nk.call(c, .72, q[0] + q[1] * .2)
			var o := Vector3(0, cy, q[0] + q[1] * .24)
			if q[1] > 0:
				b.yuz(i0, i1, p1, p0, AL)
				b.yuz(o, o, i1, i0, AL)
			else:
				b.yuz(p0, p1, i1, i0, AL)
				b.yuz(i0, i1, o, o, AL)
		for zk in [z0 + .55, (z0 + z1) * .5, z1 - .55]:
			b.yuz(nk.call(a, 1.02, zk + .08), nk.call(c, 1.02, zk + .08), nk.call(c, 1.02, zk - .08), nk.call(a, 1.02, zk - .08), GUMUS)
	var zm := (z0 + z1) * .5
	var bl := z1 - z0
	for s in [-1.0, 1.0]:
		b.kutu(s * (rx * .955), cy - .36, zm, .04, .09, bl - .05, SARI)
		b.kutu(s * .5, .98, zm, .18, .2, bl - .3, SIYAH)
		b.kutu(s * (w - .2), .62, v.z(3.5), .34, .5, 1.1, GUMUS)
		for yy in [.56, .86]: b.kutu(s * (w - .03), yy, v.z(3.7), .05, .09, 2.6, GUMUS)
		_korkuluk(b, s * .62, cy + ry, z0 + .15, z1 - .15, .34, 6)
	b.kutu(0, cy + ry - .01, zm, 1.3, .04, bl - .2, DEMIR)
	for q in [z0 + .95, z1 - .95]:
		b.koni(0, cy + ry + .02, q, .4, .16, GUMUS, 16, GUMUS)
		b.koni(0, cy + ry + .16, q, .3, .06, DEMIR, 16, GUMUS)
	# arka: merdiven, iki vanalı ağız, bantlar
	_merdivencik(b, .6, z1 + .3, .9, cy + ry + .36, .42)
	for s in [-1.0, 1.0]:
		var x: float = -.42 + s * .24
		_boru(b, Vector3(x, 1.02, z1 - .1), Vector3(x, 1.02, v.z(L) + .1), .11, GUMUS, 10)
		_boru(b, Vector3(x, 1.02, v.z(L) + .1), Vector3(x, 1.02, v.z(L) + .2), .15, GUMUS, 10)
		b.kutu(x, 1.16, v.z(L) - .08, .24, .06, .08, AL)
		Agir.camurluk(v, ak[1] if s < 0 else ak[2], W, .52)
	b.kutu(0, .66, v.z(L) - .05, W * .96, .24, .1, AL)
	_chevron(v, -w + .06, w - .06, .56, .76)
	v.teker(ak, .52, W + .02, Color("b4bcc3"), 1)
	_mavi(b, 2.6, v.z(1.05), W)

static func _orman(b) -> void:
	var L := 6.2
	var W := 2.35
	var w := W * .5
	var ak := [.19 * L, .8 * L]
	var v := _kabin(b, L, W, 2.5, 2.05, ak[0])
	var on := 2.15
	Agir.sasi(b, v, W, on)
	var c := Agir.kasa(b, L, W, AL, on, L - .3, .9, 2.42, [ak[1]], .78, .3)
	Agir.dolap(c, on + .2, 1.02, on + 1.5, 1.72, GUMUS)
	c.kab(Govde.dik(on + .04, 1.84, L - .34, 1.92), .006, SARI, 0.0)
	var z0 := v.z(on)
	var z1 := v.z(L - .34)
	var zm := (z0 + z1) * .5
	var bl := z1 - z0
	for s in [-1.0, 1.0]:
		Agir.camurluk(v, ak[1], W, .6, KOYU_AL)
		b.kutu(s * .72, 2.43, zm, .34, .04, bl - .3, GUMUS)
		# kabin koruma kafesi
		var x: float = s * (w + .04)
		for q in [[Vector3(x, .7, v.z(-.2)), Vector3(x, 1.5, v.z(-.12))], [Vector3(x, 1.5, v.z(-.12)), Vector3(x * .96, 1.52, v.z(.02))],
			[Vector3(x * .96, 1.52, v.z(.02)), Vector3(s * w * .9, 2.66, v.z(.46))], [Vector3(s * w * .9, 2.66, v.z(.46)), Vector3(s * w * .9, 2.66, v.z(1.95))],
			[Vector3(s * w * .9, 2.66, v.z(1.95)), Vector3(x, 1.0, v.z(2.08))], [Vector3(x, .9, v.z(-.2)), Vector3(x, .9, v.z(.35))]]:
			_boru(b, q[0], q[1], .05, AL, 7)
		_boru(b, Vector3(s * .5, .6, v.z(-.26)), Vector3(s * .5, 1.55, v.z(-.2)), .045, AL, 7)
	for q in [[.46, 2.66], [1.95, 2.66]]: _boru(b, Vector3(-w * .9, q[1], v.z(q[0])), Vector3(w * .9, q[1], v.z(q[0])), .05, AL, 7)
	for y in [.72, 1.1, 1.5]: _boru(b, Vector3(-w - .04, y, v.z(-.2 if y < 1.4 else -.13)), Vector3(w + .04, y, v.z(-.2 if y < 1.4 else -.13)), .048, AL, 7)
	b.kutu(0, .48, v.z(-.2), .5, .2, .14, SIYAH)
	b.kutu(0, .4, v.z(-.29), .14, .12, .1, DEMIR)
	b.koni(.34, 2.42, zm + .25, .3, .1, GUMUS, 14, GUMUS)
	b.kutu(-.1, 2.42, zm - .45, .5, .08, .5, GUMUS)
	_boru(b, Vector3(-.6, 2.55, z0 + .15), Vector3(.6, 2.55, z0 + .15), .04, GUMUS)
	# arka: hortum makarası, pompa tablası, bantlar
	_makara(b, .42, 2.0, z1 + .26, .34, .7)
	b.kutu(-.1, 1.0, z1 + .08, .8, .62, .14, GUMUS)
	for i in 2: _boru(b, Vector3(-.3 + i * .36, 1.44, z1 + .14), Vector3(-.3 + i * .36, 1.44, z1 + .18), .1, AK, 12)
	for i in 3: b.kutu(-.36 + i * .26, 1.14, z1 + .18, .12, .12, .08, AL)
	for s in [-1.0, 1.0]: Agir.capraz(v, Govde.duz(Vector3(0, 0, z1 + .02), Vector3.RIGHT, Vector3.UP), Vector3.BACK, minf(s * .56, s * 1.06), maxf(s * .56, s * 1.06), .96, 1.56, SARI, AL, 2)
	v.teker(ak, .62, W + .14, Color("b4bcc3"), 1)
	_mavi(b, 2.66, v.z(1.2), W)

# --- Yazılar ------------------------------------------------------------------

static func _yaz(ic: Node3D, t: String, p: Vector3, aci: float, boy: float, r := AK) -> void:
	var l := Modeller._yazi(t, r, boy)
	l.position = p
	l.rotation.y = aci
	ic.add_child(l)

## Yan yazılar iki yüze, ön yazı burna, arka yazı kuyruğa.
static func yazilar(ic: Node3D, k: int) -> void:
	var a: Array = Modeller.ARAC[k]
	var on: float = -a[0] / 2 - .03
	for s in [-1.0, 1.0]:
		var yan: float = s * PI / 2
		var x: float = s * (a[1] / 2 + .05)
		var z0: float = -a[0] / 2 + {25: 1.3, 91: 1.3, 26: 1.12, 44: 1.15, 45: 1.25}[k]
		_yaz(ic, "İTFAİYE", Vector3(x, 1.54, z0), yan, .0034)
		_yaz(ic, "112", Vector3(x, 1.31, z0), yan, .0036)
		if k == 44: _yaz(ic, "SU TANKERİ", Vector3(s * 1.24, 2.16, 1.1), yan, .0075)
		elif k == 45: _yaz(ic, "ORMAN ARAZÖZÜ", Vector3(s * 1.21, 2.08, 1.25), yan, .0032)
	_yaz(ic, "İTFAİYE 112", Vector3(0, 1.335, on - .03), PI, .0036)
	if k == 44: _yaz(ic, "SU TANKERİ", Vector3(-.3, 2.3, a[0] / 2 - .08), 0, .0036)
	elif k in [25, 91]: _yaz(ic, "İTFAİYE 112", Vector3(0, 2.46, a[0] / 2 + .05), 0, .0042)

# --- Hava araçları -------------------------------------------------------------
## Helikopter ve uçak hazır modeldir: kaynak/model/ altındaki USD dosyalarından çevrilmiş ağlar.

static func ag(ad: String) -> Mesh:
	var m: ArrayMesh = load("res://model/%s.res" % ad)
	if m.surface_get_material(0) == null: m.surface_set_material(0, Modeller.malzeme(0))
	return m

## Gövde yazıları: iki yana, uçakta ayrıca numara.
static func hava_yazilari(ic: Node3D, k: int) -> void:
	var koyu := Color("1a1c22")
	for s in [-1.0, 1.0]:
		var yan: float = s * PI / 2
		if k == 43:
			_yaz(ic, "ANADOLU HAVA FİLOSU", Vector3(s * 1.11, 1.4, -2.2), yan, .0036, koyu)
			_yaz(ic, "4", Vector3(s * 1.09, 1.42, -4.55), yan, .0085, koyu)
		else:
			_yaz(ic, "ORMAN KORUMA FİLOSU", Vector3(s * 1.0, 1.23, .9), yan, .0026, koyu)

## Polis (5) ve askeri (14) helikopter: kaynak/model/heli_cevir.gd yerleri yazdırır.
const KOPTER := {5: ["polis", 3.43, Vector3(-.374, 2.662, 7.678), 5.46], 14: ["askeri", 3.931, Vector3(-.441, 4.212, 10.269), 6.67]}

static func kopter(k: int, parca: Callable) -> void:
	var q: Array = KOPTER[k]
	var ad: String = q[0]
	var g: ArrayMesh = load("res://model/%s_govde.res" % ad)
	for y in g.get_surface_count():
		var yuzey := g.surface_get_name(y)
		g.surface_set_material(y, Modeller.malzeme(0) if yuzey == "duz" else Modeller.boyali("%s_%s" % [ad, yuzey]))
	parca.call("Govde%d" % k, g, Vector3.ZERO)
	var mil := Vector3(0, q[1], 0)
	parca.call("Pervane", ag(ad + "_rotor"), mil)
	parca.call("Disk", Modeller.disk(), mil + Vector3(0, .12, 0)).scale = Vector3.ONE * (q[3] / 3.9)
	parca.call("KuyrukModel", ag(ad + "_kuyruk"), q[2])

## Gövde ve dönen parçalar. parca(ad, ağ, yer) araca düğüm ekler.
static func hava(k: int, parca: Callable) -> void:
	if k == 42:
		parca.call("Govde42", ag("heli_govde"), Vector3.ZERO).material_override = Modeller.hava_boyasi(42)
		parca.call("Pervane", ag("heli_rotor"), ROTOR)
		var d: Node3D = parca.call("Disk", Modeller.disk(), ROTOR + Vector3(0, .03, 0))
		d.scale = Vector3.ONE * 1.3
		parca.call("KuyrukModel", ag("heli_kuyruk"), KUYRUK)
	else:
		parca.call("Govde43", ag("ucak_govde"), Vector3.ZERO).material_override = Modeller.hava_boyasi(43)
		for q in [["PalSol", "ucak_pal_sol", PAL_SOL], ["PalSag", "ucak_pal_sag", PAL_SAG]]:
			parca.call(q[0], ag(q[1]), q[2])
			var d: Node3D = parca.call("Disk" + q[0], Modeller.disk(), q[2] + Vector3(0, 0, -.05))
			d.rotation.x = PI / 2
			d.scale = Vector3.ONE * .36
