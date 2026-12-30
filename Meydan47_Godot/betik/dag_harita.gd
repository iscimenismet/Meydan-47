class_name DagHarita
## Dağ operasyonu haritası: 1000 × 1000 metrelik dağlık arazi. Güneyde iniş alanı, kuzeyde iki dağın
## arasındaki düzlükte 120 × 100 metrelik kamp; arada kıvrılan dar vadi, kuru dere ve patika.
## Yürünen koridor hemen hemen düzdür, yükseklik yanlardadır: kamera yamaçların arkasında kalmaz.

const LZ_Z := 190.0               # iniş alanının ortası
const KAMP := Vector2(0, -190)    # kampın ortası; iniş alanına 380 metre
const ALMA := Vector2(0, -112)    # kampın güney kenarındaki tahliye düzlüğü
const KAMP_Y := 10.0              # kamp düzlüğünün yüksekliği
const MAGARA := [Vector2(-24, -236), Vector2(26, -236)]

var h                                    # Dag
var s                                    # Saha
var rs := RandomNumberGenerator.new()
static var _gurultu: FastNoiseLite = null

func _init(dag) -> void:
	h = dag
	s = dag.s
	rs.seed = 2053

# --- Arazi -------------------------------------------------------------------

static func _duzluk(z: float) -> float:
	return maxf(smoothstep(-105.0, -135.0, z), smoothstep(130.0, 165.0, z))

## Vadinin orta çizgisi.
static func orta(z: float) -> float: return 13.0 * sin(z * .021) * (1.0 - _duzluk(z))

## Yürünebilen koridorun yarı genişliği: vadi dar, kamp ve iniş alanı geniş.
static func genis(z: float) -> float:
	var g := lerpf(21.0, 63.0, smoothstep(-100.0, -130.0, z))
	return lerpf(g, 34.0, smoothstep(130.0, 165.0, z))

## Birimlerin gidebildiği en yakın yer.
static func kisit(q: Vector2) -> Vector2:
	var z := clampf(q.y, -240.0, 222.0)
	var c := orta(z)
	var g := genis(z) - 1.5
	return Vector2(clampf(q.x, c - g, c + g), z)

static func yer(p: Vector2) -> float:
	if _gurultu == null:
		_gurultu = FastNoiseLite.new()
		_gurultu.seed = 7
		_gurultu.frequency = .022
	var x := p.x
	var z := p.y
	var taban := KAMP_Y * smoothstep(150.0, -105.0, z) + sin(z * .08) * .45 * (1.0 - _duzluk(z))
	var e := maxf(absf(x - orta(z)) - genis(z), maxf(-246.0 - z, z - 232.0))
	if e <= 0.0: return taban
	var n := _gurultu.get_noise_2d(x, z)
	var tepe := 62.0 + 34.0 * _gurultu.get_noise_2d(x * .35 + 90.0, z * .35)
	var yuk := minf(e * .82, tepe) + n * minf(1.0, e / 24.0) * 15.0 + absf(_gurultu.get_noise_2d(x * 2.6, z * 2.6)) * minf(1.0, e / 10.0) * 4.0
	return taban + maxf(0.0, yuk)

func _r(a: float, b: float) -> float: return rs.randf_range(a, b)
func _v(p: Vector2, y := 0.0) -> Vector3: return Vector3(p.x, yer(p) + y, p.y)

## Köşe rengi. Komşu köşeler ortak renk aldığı için geçişler yumuşaktır.
func _renk(x: float, z: float, y: float, egim: float) -> Color:
	var n := _gurultu.get_noise_2d(x * 2.2, z * 2.2)
	var m := _gurultu.get_noise_2d(x * 7.0 + 40.0, z * 7.0)
	var c := Color("8a7250").lerp(Color("9d9a52"), smoothstep(-.1, .3, n))      # toprak ile sararmış ot
	c = c.lerp(Color("56683a"), smoothstep(.06, .36, -n))                          # koyu maki
	var yol := absf(x - orta(z))
	var dere := absf(x - orta(z) - 9.0 - 3.0 * sin(z * .06))
	if z < 160 and z > -130: c = c.lerp(Color("b4aa94"), 1.0 - smoothstep(1.2, 4.0, dere + m))
	if z < 190 and z > -135: c = c.lerp(Color("a68a66"), 1.0 - smoothstep(.9, 3.2, yol))
	var kamp := (1.0 - smoothstep(48.0, 62.0, absf(x))) * (1.0 - smoothstep(-142.0, -128.0, z)) * smoothstep(-248.0, -232.0, z)
	c = c.lerp(Color("a38e6c"), kamp * .85)
	var kaya := maxf(smoothstep(.35, .72, egim), smoothstep(36.0, 52.0, y))
	c = c.lerp(Color("827a70").lerp(Color("675f57"), smoothstep(-.3, .3, m)), kaya)
	c = c.lerp(Color("b4afa6"), smoothstep(60.0, 80.0, y))
	c = c.lightened(m * .09) if m > 0 else c.darkened(-m * .12)
	c.a = Doga.TOPRAK
	return c

## İnce ağ oyun alanında, kaba ağ uzaktaki dağlarda.
func zemin(b) -> void:
	yer(Vector2.ZERO)
	b.kutu(0, -3.0, 0, 1.0, .1, 1.0, Color("7a6a4c"))
	_ag(-120.0, 120.0, -300.0, 300.0, 3.0, false)
	_ag(-500.0, 500.0, -500.0, 500.0, 20.0, true)

func _yk(x: float, z: float, kaba: bool) -> float:
	# İnce ağın kenarı kaba ağın kenarıyla aynı doğrudan geçer: arada yarık kalmaz.
	if not kaba:
		if absf(x) > 119.9:
			var a := floorf(z / 20.0) * 20.0
			return lerpf(yer(Vector2(x, a)), yer(Vector2(x, a + 20.0)), (z - a) / 20.0)
		if absf(z) > 299.9:
			var a := floorf(x / 20.0) * 20.0
			return lerpf(yer(Vector2(a, z)), yer(Vector2(a + 20.0, z)), (x - a) / 20.0)
	return yer(Vector2(x, z))

func _ag(x0: float, x1: float, z0: float, z1: float, adim: float, kaba: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := int((x1 - x0) / adim)
	var nz := int((z1 - z0) / adim)
	for j in nz + 1:
		for i in nx + 1:
			var x := x0 + i * adim
			var z := z0 + j * adim
			var y := _yk(x, z, kaba)
			var gx := (yer(Vector2(x + 1.5, z)) - yer(Vector2(x - 1.5, z))) / 3.0
			var gz := (yer(Vector2(x, z + 1.5)) - yer(Vector2(x, z - 1.5))) / 3.0
			st.set_color(_renk(x, z, y, Vector2(gx, gz).length()))
			st.set_normal(Vector3(-gx, 1.0, -gz).normalized())
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(Vector3(x, y, z))
	for j in nz:
		for i in nx:
			var x := x0 + i * adim
			var z := z0 + j * adim
			if kaba and x >= -120.1 and x + adim <= 120.1 and z >= -300.1 and z + adim <= 300.1: continue
			var a := j * (nx + 1) + i
			var c := a + nx + 1
			for q in [a, a + 1, c, a + 1, c + 1, c]: st.add_index(q)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Doga.zemin_mat(false)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(m)

# --- Yardımcılar --------------------------------------------------------------

## Aynı ağın çok kopyası tek çizimde.
func _serpme(ag: Mesh, l: Array, golge := true, mat: Material = null) -> void:
	if l.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ag
	mm.instance_count = l.size()
	for i in l.size(): mm.set_instance_transform(i, l[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	if mat != null: n.material_override = mat
	if not golge: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(n)

func _koy(b, p: Vector2, aci: float) -> MeshInstance3D:
	var m: MeshInstance3D = s._dekor(b.bitir(), p, aci)
	m.position.y = yer(p)
	return m

## Kurşunu kesen ve içinden geçilmeyen kutu. olcu: yarı boyut.
func _engel(p: Vector2, aci: float, olcu: Vector2, yuk: float) -> void: h.engeller.append([p, aci, olcu, yuk])

## Tek kum torbası: şişkin gövde, ortasından dikiş, iki ucunda büzülmüş ağız.
func _torba_agi() -> ArrayMesh:
	var b := Modeller.Kurucu.new()
	var c := Color("b39b6c")
	b.kutu(0, 0, 0, .56, .09, .32, c.darkened(.16), 1.14)
	b.kutu(0, .09, 0, .638, .09, .365, c, 1.0)
	b.kutu(0, .18, 0, .638, .08, .365, c.lightened(.07), .84)
	b.kutu(0, .258, 0, .5, .008, .014, c.darkened(.42))                 # dikiş
	for i in 9: b.kutu(-.22 + i * .055, .258, 0, .008, .011, .05, c.darkened(.48))
	for sx in [-1.0, 1.0]:
		b.kutu(sx * .335, .09, 0, .05, .07, .13, c.darkened(.22))
		b.kutu(sx * .372, .095, 0, .035, .06, .2, c.darkened(.1))
		b.kutu(sx * .318, .085, 0, .012, .1, .17, c.darkened(.5))        # ağız ipi
	return b.bitir()

## Üç yanı kapalı torba mevzisi; açık yanı arkada (kuzeyde).
func _mevzi(l: Array, p: Vector2, aci: float) -> void:
	var duz := func(c: Vector2, n: int, a: float):
		var d := Vector2(cos(a), -sin(a))
		for kat in 4:
			for i in n - kat % 2:
				var o := (i - (n - 1) / 2.0 + (kat % 2) * .5) * .64
				var q: Vector2 = c + d * o + Vector2(_r(-.02, .02), _r(-.02, .02))
				l.append(Transform3D(Basis(Vector3.UP, a + _r(-.07, .07)).scaled(Vector3(1, _r(.92, 1.05), _r(.92, 1.06))), _v(q, kat * .245)))
	var on := p + Vector2(0, .95).rotated(-aci)
	duz.call(on, 8, aci)
	for sx in [-2.45, 2.45]: duz.call(p + Vector2(sx, -.05).rotated(-aci), 3, aci + PI / 2)
	_engel(on, aci, Vector2(2.5, .28), 1.1)
	for sx in [-2.45, 2.45]: _engel(p + Vector2(sx, -.05).rotated(-aci), aci + PI / 2, Vector2(.95, .28), 1.1)
	var b := Modeller.Kurucu.new()
	b.kutu(-1.4, 0, -.35, .7, .34, .45, Color("5d6238"))
	b.kutu(-1.4, .34, -.35, .74, .05, .49, Color("6f7446"))
	for x in [-1.62, -1.18]: b.kutu(x, .12, -.57, .08, .14, .03, Color("23221c"))
	for i in 18: b.kutu(_r(-1.8, 1.8), .005, _r(-.5, .5), .018, .018, .08, Color("c9a24a"), 1.0, _r(0, PI))
	b.kutu(1.5, 0, -.5, .28, .42, .28, Color("47583c"))
	_koy(b, p, aci)

## Sırt çadırı: kıvrımlı kumaş, kazığa gerili ipler, açık kapıdan görünen iki yatak.
func _cadir(p: Vector2, aci: float) -> void:
	var b := Modeller.Kurucu.new()
	var c := Color("6b6a45")
	var w := 2.1
	var l := 2.0
	var tepe := 2.25
	var n := 10
	for sx in [-1.0, 1.0]:
		for i in n:
			var z0 := -l + i * 2.0 * l / n
			var z1 := z0 + 2.0 * l / n
			var k0 := .0 if i % 2 == 0 else .1       # kumaş kıvrımı
			var k1 := .1 if i % 2 == 0 else .0
			var sark0 := .0 if i % 2 == 0 else .07
			var sark1 := .07 if i % 2 == 0 else .0
			var a := Vector3(0, tepe - sark0 * 1.4, z0)
			var d := Vector3(0, tepe - sark1 * 1.4, z1)
			var o0 := Vector3(sx * (w * .62 - k0), 1.05 - sark0, z0)
			var o1 := Vector3(sx * (w * .62 - k1), 1.05 - sark1, z1)
			var y0 := Vector3(sx * (w - k0), .06, z0)
			var y1 := Vector3(sx * (w - k1), .06, z1)
			var renk := c.lightened(.07) if i % 2 else c
			if sx < 0:
				b.yuz(a, d, o1, o0, renk)
				b.yuz(o0, o1, y1, y0, renk.darkened(.08))
				b.yuz(d, a, o0, o1, renk.darkened(.35))      # iç yüz
				b.yuz(o1, o0, y0, y1, renk.darkened(.4))
			else:
				b.yuz(d, a, o0, o1, renk)
				b.yuz(o1, o0, y0, y1, renk.darkened(.08))
				b.yuz(a, d, o1, o0, renk.darkened(.35))
				b.yuz(o0, o1, y1, y0, renk.darkened(.4))
	# Arka duvar ve açık kapının iki kanadı
	var ar := [Vector3(-w, .06, -l), Vector3(-w * .62, 1.05, -l), Vector3(0, tepe, -l), Vector3(w * .62, 1.05, -l), Vector3(w, .06, -l)]
	for i in 4:
		b.ucgen(Vector3(0, .06, -l), ar[i], ar[i + 1], c.darkened(.2))
		b.ucgen(Vector3(0, .06, -l), ar[i + 1], ar[i], c.darkened(.45))
	for sx in [-1.0, 1.0]:
		var u := Vector3(0, tepe, l)
		var v := Vector3(sx * w * .62, 1.05, l)
		var y := Vector3(sx * w, .06, l)
		var ic := Vector3(sx * w * .55, .06, l + .18)
		for q in [[u, v, ic], [v, y, ic]]:
			b.ucgen(q[0], q[1], q[2], c.lightened(.04))
			b.ucgen(q[0], q[2], q[1], c.darkened(.3))
	# Yer örtüsü, iki yatak, sandık, fener
	b.kutu(0, 0, 0, w * 1.85, .03, l * 1.95, Color("4a4632"))
	for sx in [-1.0, 1.0]:
		b.kutu(sx * 1.15, .28, -.2, .8, .09, 2.0, Color("4f5a3a"))
		b.kutu(sx * 1.15, .37, -1.0, .6, .12, .34, Color("b9ae92"))
		b.kutu(sx * 1.15, .37, .1, .82, .08, .8, Color("6a4a3a"))
		for dz in [-1.1, .7]:
			for dx in [-.34, .34]: b.kutu(sx * 1.15 + dx, 0, dz, .05, .28, .05, Color("33322a"))
	b.kutu(0, 0, -1.55, .7, .42, .45, Color("5d6238"))
	b.kutu(0, .42, -1.55, .16, .22, .16, Color("ffcf6a"))
	for z in [-l, l]: Esya.sil(b, Vector3(0, 0, z), Vector3(0, tepe + .18, z), .05, .045, Color("4a3a28"), 6)
	# İpler ve kazıklar
	for sx in [-1.0, 1.0]:
		for z in [-l, -l / 3.0, l / 3.0, l]:
			var kazik := Vector3(sx * (w + .95), .0, z * 1.12)
			Esya.hat(b, [Vector3(sx * w * .62, 1.06, z), kazik + Vector3(0, .12, 0)], .012, Color("d9d2bd"), 3)
			Esya.sil(b, kazik, kazik + Vector3(sx * .09, .2, 0), .03, .02, Color("5a4630"), 5)
	for z in [-1.0, 1.0]: Esya.hat(b, [Vector3(0, tepe + .16, z * l), Vector3(0, .1, z * (l + 1.25))], .012, Color("d9d2bd"), 3)
	_koy(b, p, aci)
	_engel(p, aci, Vector2(1.9, 1.9), 2.0)

## Ahşap gözetleme kulesi: çapraz bağlı dört ayak, merdiven, tahta zemin, torbalı korkuluk, sac çatı.
func _kule(l: Array, p: Vector2) -> void:
	var b := Modeller.Kurucu.new()
	var ah := Color("6b543a")
	var yk: float = Harekat.KULE_Y
	for dx in [-1.0, 1.0]:
		for dz in [-1.0, 1.0]:
			Esya.sil(b, Vector3(dx * 1.45, 0, dz * 1.45), Vector3(dx * 1.1, yk, dz * 1.1), .12, .1, ah.darkened(_r(0, .2)), 6)
			Esya.sil(b, Vector3(dx * 1.1, yk, dz * 1.1), Vector3(dx * 1.1, yk + 2.3, dz * 1.1), .07, .07, ah, 5)
	for dz in [-1.0, 1.0]:
		Esya.hat(b, [Vector3(-1.4, .4, dz * 1.4), Vector3(1.15, yk - .4, dz * 1.15)], .05, ah.darkened(.15), 4)
		Esya.hat(b, [Vector3(1.4, .4, dz * 1.4), Vector3(-1.15, yk - .4, dz * 1.15)], .05, ah.darkened(.15), 4)
		Esya.hat(b, [Vector3(dz * 1.4, .4, -1.4), Vector3(dz * 1.15, yk - .4, 1.15)], .05, ah.darkened(.15), 4)
	for i in 10: b.kutu(-1.26 + i * .28, yk - .14, 0, .25, .12, 2.7, ah.lightened(_r(-.06, .12)) if i % 3 else ah.darkened(.2))
	for i in 11: b.kutu(0, .3 + i * .32, -1.55 + i * .035, .6, .05, .1, ah.darkened(.1))
	for x in [-.33, .33]: Esya.hat(b, [Vector3(x, 0, -1.62), Vector3(x, yk, -1.22)], .035, ah, 4)
	for x in [-1.12, 1.12]: b.kutu(x, yk + .95, 0, .1, .09, 2.3, ah)
	b.kutu(0, yk + .95, 1.12, 2.3, .09, .1, ah)
	for i in 13: b.kutu(-1.5 + i * .25, yk + 2.3 + (i % 2) * .025, 0, .26, .05, 3.0, Color("7a5a48") if i % 4 else Color("8d6a50"))
	_koy(b, p, 0.0)
	for k in 3:
		for i in 4 - k % 2:
			l.append(Transform3D(Basis(), Vector3(p.x - .96 + i * .64 + (k % 2) * .32, yer(p) + yk + k * .245, p.y + 1.15)))
	_engel(p, 0.0, Vector2(.5, .5), 1.2)

## Taş ev: tek tek taşlı duvarlar, güneyde kapı, pencereler, yarım çatı; içi görünür.
## tur: ev · komuta · terk
func _tasev(p: Vector2, w: float, l: float, tur: String) -> void:
	var b := Modeller.Kurucu.new()
	var yk := 2.7
	var taslar := [Color("9c907c"), Color("877c6b"), Color("a99d87"), Color("786f62")]
	var duvar := func(x0: float, z0: float, x1: float, z1: float, kapi: bool):
		var boy := Vector2(x1 - x0, z1 - z0).length()
		var yon := Vector2(x1 - x0, z1 - z0) / boy
		var sira := int(yk / .3)
		for k in sira:
			var u := (k % 2) * .24
			while u < boy:
				var en := minf(_r(.38, .62), boy - u)
				var o := u + en * .5
				u += en + .02
				if kapi and absf(o - boy * .5) < .75 + en * .4 and k < 7: continue
				if not kapi and absf(o - boy * .5) < .5 and k >= 3 and k < 6: continue          # pencere
				if tur == "terk" and k > 4 and rs.randf() < .45: continue          # yıkık üst
				var q := Vector2(x0, z0) + yon * o
				b.kutu(q.x, k * .3, q.y, en, .285, .38 + _r(-.03, .05), taslar[rs.randi() % 4], 1.0, -atan2(yon.y, yon.x))
		if not kapi:
			var m := Vector2(x0, z0) + yon * boy * .5
			b.kutu(m.x, .86, m.y, 1.12, .07, .46, Color("5a4630"), 1.0, -atan2(yon.y, yon.x))
			b.kutu(m.x, 1.8, m.y, 1.12, .1, .46, Color("5a4630"), 1.0, -atan2(yon.y, yon.x))
	var x := w / 2.0
	var z := l / 2.0
	duvar.call(-x, z, x, z, true)
	duvar.call(-x, -z, x, -z, false)
	duvar.call(-x, -z, -x, z, false)
	duvar.call(x, -z, x, z, false)
	b.kutu(0, 0, 0, w - .3, .04, l - .3, Color("6e5a40"))
	# Kapı kasası ve aralık kanat
	for sx in [-.8, .8]: b.kutu(sx, 0, z, .12, 2.15, .44, Color("4d3b26"))
	b.kutu(0, 2.1, z, 1.72, .16, .46, Color("4d3b26"))
	b.kutu(-.72, 0, z + .55, .09, 2.05, 1.15, Color("63482f"))
	# Çatı kirişleri; arka yarıda toprak dam, ön yarı açık: içerisi yukarıdan görünür.
	for i in int(w / .9) + 1: b.kutu(-x + .1 + i * .9, yk, 0, .13, .13, l + .3, Color("4d3b26"))
	if tur != "terk":
		b.kutu(0, yk + .13, -z * .55, w + .4, .2, l * .45, Color("8a755a"))
		for i in 14: b.kutu(_r(-x, x), yk + .33, _r(-z, -z * .2), _r(.2, .5), _r(.05, .14), _r(.2, .5), taslar[i % 4])
	# Eşya
	b.kutu(-x + 1.0, .6, -z + .7, 1.3, .06, .8, Color("6a4f33"))
	for dx in [-.55, .55]: for dz in [-.3, .3]: b.kutu(-x + 1.0 + dx, 0, -z + .7 + dz, .07, .6, .07, Color("4d3b26"))
	for i in 4: Esya.sil(b, Vector3(-x + .6 + i * .28, .66, -z + .6 + (i % 2) * .2), Vector3(-x + .6 + i * .28, .8, -z + .6 + (i % 2) * .2), .05, .045, Color("8a8f94"), 6)
	b.kutu(x - .75, .05, -z + 1.15, .85, .16, 1.9, Color("4f5a3a"))
	b.kutu(x - .75, .21, -z + .45, .6, .1, .36, Color("b9ae92"))
	if tur == "komuta":
		b.kutu(0, .75, -.2, 2.0, .08, 1.2, Color("5a4028"))
		for dx in [-.9, .9]: for dz in [-.5, .5]: b.kutu(dx, 0, -.2 + dz, .09, .75, .09, Color("3f2d1c"))
		b.kutu(-.15, .83, -.2, 1.4, .015, .9, Color("d8cba6"))
		for i in 6: b.kutu(-.7 + i * .24, .85, -.45 + (i % 3) * .22, .07, .015, .07, Color("b8323a"))
		b.kutu(.75, .83, -.4, .36, .26, .24, Color("2f3326"))
		b.kutu(.85, 1.09, -.4, .02, .5, .02, Color("20241a"))
		Esya.sil(b, Vector3(x - .5, yk, -z + .5), Vector3(x - .5, yk + 3.2, -z + .5), .05, .03, Color("2c2f28"), 5)
		for i in 3: b.kutu(x - .5, yk + 2.0 + i * .45, -z + .5, .9 - i * .2, .03, .03, Color("2c2f28"))
		b.kutu(0, 1.5, -z + .24, 2.0, 1.0, .04, Color("2a2a2a"))
	_koy(b, p, 0.0)
	for q in [[Vector2(0, -z), Vector2(x, .25)], [Vector2(-x, 0), Vector2(.25, z)], [Vector2(x, 0), Vector2(.25, z)],
		[Vector2(-(x + .85) / 2, z), Vector2((x - .85) / 2, .25)], [Vector2((x + .85) / 2, z), Vector2((x - .85) / 2, .25)]]:
		_engel(p + q[0], 0.0, q[1], yk)

## Kaya yığını içinde karanlık ağız, ahşap destek, içeride sandıklar.
## Mağaranın tavanı kesittir: ağız ve duvarlar durur, içerisi yukarıdan görünür ve tim içine girer.
func _magara(kayalar: Array, p: Vector2) -> void:
	# Yan ve arka duvarlar: üst üste iki sıra kaya.
	var iz: Array = []
	for i in 9:
		for sx in [-1.0, 1.0]: iz.append(p + Vector2(sx * _r(4.8, 5.4), .6 - i * 1.15))
	for i in 11: iz.append(p + Vector2(-5.0 + i, _r(-10.0, -9.4)))
	for q in iz:
		var o := _r(1.1, 1.6)
		kayalar.append(Transform3D(Basis(Vector3.UP, _r(0, TAU)).scaled(Vector3(o, o * _r(1.1, 1.7), o)), _v(q, -.3)))
		var o2 := o * _r(.6, .8)
		kayalar.append(Transform3D(Basis(Vector3.UP, _r(0, TAU)).scaled(Vector3(o2, o2, o2)), _v(q, o * 1.25)))
	var b := Modeller.Kurucu.new()
	b.kutu(0, .02, -4.4, 9.0, .03, 10.0, Color("241c14"))
	for sx in [-2.6, 2.6]: Esya.sil(b, Vector3(sx, 0, .6), Vector3(sx, 2.9, .6), .17, .14, Color("5a3e22"), 6)
	b.kutu(0, 2.85, .6, 5.8, .26, .3, Color("5a3e22"))
	# Arka duvar boyunca depo, yerde yataklar, ortada masa ve fener.
	for i in 4: b.kutu(-3.2 + i * .85, 0, -8.1, .75, .55, .6, Color("5d6238"), 1.0, _r(-.15, .15))
	for i in 2: b.kutu(-2.9 + i * .9, .55, -8.1, .7, .45, .55, Color("4c5230"), 1.0, _r(-.15, .15))
	for i in 3:
		b.kutu(3.4, .04, -2.6 - i * 2.1, 1.0, .16, 1.8, Color("6b5b3e"))
		b.kutu(3.4, .2, -3.3 - i * 2.1, .7, .14, .35, Color("8d8266"))
	b.kutu(-3.3, .75, -4.0, 1.1, .08, 1.7, Color("6a4a2a"))
	for x in [-3.75, -2.85]: for z in [-4.75, -3.25]: b.kutu(x, 0, z, .09, .75, .09, Color("4a3318"))
	b.kutu(-3.3, .84, -3.7, .55, .02, .7, Color("d9d0b4"))
	b.kutu(-3.3, .84, -4.4, .4, .28, .25, Color("39402c"))
	b.kutu(2.2, .1, -8.3, .22, .34, .22, Color("ffcf6a"))
	for i in 3: Esya.sil(b, Vector3(1.0 + i * .3, 0, -8.6), Vector3(1.05 + i * .3, 1.35, -8.9), .04, .03, Color("1c1e18"), 5)
	_koy(b, p, 0.0)
	for sx in [-5.0, 5.0]: _engel(p + Vector2(sx, -4.4), 0.0, Vector2(.8, 5.2), 3.0)
	_engel(p + Vector2(0, -9.8), 0.0, Vector2(5.6, .7), 3.0)
	for sx in [-4.0, 4.0]: _engel(p + Vector2(sx, .6), 0.0, Vector2(1.4, .6), 3.0)

func _pikap(p: Vector2, aci: float) -> void:
	var b := Modeller.Kurucu.new()
	var c := Color("9a8a66")
	b.kutu(0, .55, -.1, 1.9, .5, 4.5, c)
	b.kutu(0, 1.05, -.95, 1.82, .72, 1.6, c.lightened(.06), .84)
	b.kutu(0, 1.25, -1.73, 1.45, .4, .04, Color("18222c"))
	for x in [-.87, .87]: b.kutu(x, 1.22, -.95, .02, .36, 1.1, Color("18222c"))
	b.kutu(0, .75, -2.38, 1.7, .25, .12, Color("2b2b28"))
	for x in [-.65, .65]: b.kutu(x, .82, -2.45, .28, .14, .03, Color("e8e2c8"))
	for x in [-.92, .92]:
		b.kutu(x, 1.05, 1.15, .07, .36, 1.95, c.darkened(.12))
		for z in [-1.55, 1.4]:
			Esya.sil(b, Vector3(x - .2 * signf(x), .43, z), Vector3(x + .14 * signf(x), .43, z), .45, .45, Color("16140f"), 12)
			Esya.sil(b, Vector3(x + .15 * signf(x), .43, z), Vector3(x + .18 * signf(x), .43, z), .22, .22, Color("76705f"), 8)
	b.kutu(0, 1.05, 2.1, 1.85, .36, .07, c.darkened(.18))
	Esya.sil(b, Vector3(0, 1.05, .9), Vector3(0, 1.95, .9), .08, .08, Color("24261f"), 6)
	b.kutu(0, 1.9, .9, .22, .22, .7, Color("24261f"))
	Esya.sil(b, Vector3(0, 2.02, 1.2), Vector3(0, 2.06, 2.45), .045, .035, Color("191b16"), 6)
	for i in 3: b.kutu(-.45 + i * .45, 1.05, 1.6, .34, .24, .5, Color("43492c"))
	_koy(b, p, aci)
	_engel(p, aci, Vector2(1.05, 2.35), 1.55)

func _jenerator(p: Vector2) -> void:
	var b := Modeller.Kurucu.new()
	b.kutu(0, .15, 0, 1.6, .85, .9, Color("a8862a"))
	b.kutu(0, 1.0, 0, 1.66, .08, .96, Color("2c2f28"))
	for i in 7: b.kutu(-.6 + i * .2, .35, .46, .08, .45, .03, Color("2c2f28"))
	b.kutu(.6, .7, .46, .24, .16, .03, Color("d8d4c4"))
	for x in [-.6, .6]: for z in [-.35, .35]: b.kutu(x, 0, z, .14, .16, .14, Color("1a1a18"))
	Esya.sil(b, Vector3(-.55, 1.05, -.2), Vector3(-.55, 1.5, -.2), .07, .07, Color("34302a"), 6)
	for x in [1.2, 1.65]: Esya.sil(b, Vector3(x, 0, .1), Vector3(x, .6, .1), .2, .2, Color("7b3b2c"), 9)
	Esya.hat(b, [Vector3(-.8, .3, 0), Vector3(-2.2, .04, .6), Vector3(-4.6, .04, -.4), Vector3(-7.0, .04, -2.6)], .04, Color("14120f"), 4)
	_koy(b, p, 0.0)
	_engel(p, 0.0, Vector2(.85, .5), 1.1)

## Kamuflaj ağı: dört direk üstünde sarkan, aralarından ışık sızan yaprak desenli örtü.
func _kamuflaj(p: Vector2, w: float, l: float) -> void:
	var b := Modeller.Kurucu.new()
	var renkler := [Color("4f5a30"), Color("6b6236"), Color("3d4628"), Color("7d7248")]
	var nx := int(w / .45)
	var nz := int(l / .45)
	for i in nx:
		for j in nz:
			if rs.randf() < .22: continue
			var u := (i + .5) / nx
			var v := (j + .5) / nz
			var yk := 2.75 - sin(u * PI) * sin(v * PI) * .42 + _r(-.04, .04)
			b.kutu(-w / 2 + u * w, yk, -l / 2 + v * l, _r(.3, .52), .025, _r(.3, .52), renkler[rs.randi() % 4], 1.0, _r(0, PI))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var d := Vector3(sx * w / 2, 0, sz * l / 2)
			Esya.sil(b, d, d + Vector3(0, 2.8, 0), .06, .05, Color("4a3a28"), 6)
			Esya.hat(b, [d + Vector3(0, 2.75, 0), d + Vector3(sx * .9, .05, sz * .9)], .012, Color("d9d2bd"), 3)
	_koy(b, p, 0.0)

func _depo(p: Vector2) -> void:
	var b := Modeller.Kurucu.new()
	var sac := Color("6d7268")
	b.kutu(0, 0, -1.5, 5.0, 2.3, .12, sac)
	for sx in [-2.5, 2.5]: b.kutu(sx, 0, 0, .12, 2.3, 3.0, sac)
	for i in 17: b.kutu(-2.4 + i * .3, 0, -1.43, .06, 2.3, .04, sac.darkened(.2))
	for i in 18: b.kutu(-2.6 + i * .306, 2.3 + (i % 2) * .03, -.35, .3, .06, 2.5, Color("7d8278") if i % 3 else Color("8a5a40"))
	for sx in [-2.45, 2.45]: b.kutu(sx, 0, 1.5, .12, 2.3, .12, Color("4a3a28"))
	for i in 4:
		for k in 2 + i % 2: b.kutu(-1.8 + i * 1.15, k * .46, -.85, 1.0, .44, .7, Color("5d6238") if (i + k) % 2 else Color("6f6a40"), 1.0, _r(-.08, .08))
	for i in 5: Esya.sil(b, Vector3(-1.9 + i * .5, 0, .6), Vector3(-1.9 + i * .5, .8, .6), .22, .22, Color("47583c") if i % 2 else Color("54606a"), 9)
	for i in 6: b.kutu(.9 + (i % 3) * .5, (i / 3) * .22, .5, .44, .2, .7, Color("bda86e"), .85)
	_koy(b, p, 0.0)
	_engel(p + Vector2(0, -.9), 0.0, Vector2(2.55, .7), 2.3)

## Toprak renginde köşeli kaya: iç içe üç sivri kütle.
func _kaya_agi() -> ArrayMesh:
	var b := Modeller.Kurucu.new()
	b.koni(0, -.1, 0, .9, .95, Color("7d7061"), 7, Color("9b8c76"))
	b.koni(.45, -.1, .2, .6, .65, Color("6d6153"), 6, Color("857764"))
	b.koni(-.42, -.1, -.18, .66, .75, Color("877a68"), 5, Color("a4957d"))
	return b.bitir()

# --- Bitki örtüsü -------------------------------------------------------------

const OT := """shader_type spatial;
render_mode cull_disabled;
void vertex(){
 vec3 o = MODEL_MATRIX[3].xyz;
 float r = sin(TIME * 1.7 + o.x * .35 + o.z * .28) * .09 + sin(TIME * 3.3 + o.z) * .03;
 VERTEX.x += r * VERTEX.y * 1.6;
}
void fragment(){ ALBEDO = COLOR.rgb; ROUGHNESS = 1.0; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
"""

func _ot_agi() -> ArrayMesh:
	var b := Modeller.Kurucu.new()
	for i in 11:
		var a := TAU * i / 11.0 + _r(-.3, .3)
		var dip := Vector3(cos(a), 0, sin(a)) * _r(.02, .14)
		var uc := dip * _r(2.0, 3.2) + Vector3(0, _r(.22, .48), 0)
		var yan := Vector3(-sin(a), 0, cos(a)) * .022
		var c := Color("a08f48").lerp(Color("cdb978"), rs.randf())
		b.ucgen(dip - yan, dip + yan, uc, c)
	return b.bitir()

# --- Kurulum ------------------------------------------------------------------

func manzara(_gece: bool) -> void:
	_isik()
	var torbalar: Array = []
	var kayalar: Array = []
	# Kamp: mevziler güneye bakar, ikisi yanlardadır.
	for x in [[Vector2(-30, -146), 0.0], [Vector2(-9, -141), 0.0], [Vector2(13, -143), 0.0], [Vector2(33, -149), 0.0], [Vector2(-46, -176), -PI / 2], [Vector2(48, -180), PI / 2]]:
		_mevzi(torbalar, x[0], x[1])
	for p in [Vector2(-47, -150), Vector2(49, -154)]: _kule(torbalar, p)
	for x in [[Vector2(-27, -167), .25], [Vector2(-17, -181), -.1], [Vector2(-31, -186), .5], [Vector2(19, -170), -.3], [Vector2(31, -184), .15]]:
		_cadir(x[0], x[1])
	_tasev(Vector2(-36, -207), 7.0, 5.6, "ev")
	_tasev(Vector2(36, -209), 6.6, 5.4, "ev")
	_tasev(Vector2(1, -211), 9.0, 7.0, "komuta")
	for p in MAGARA: _magara(kayalar, p)
	for x in [[Vector2(8, -163), .9], [Vector2(-43, -196), -.2], [Vector2(43, -198), .3]]: _pikap(x[0], x[1])
	_jenerator(Vector2(15, -199))
	for x in [[Vector2(8, -163), 6.5, 7.0], [Vector2(-43, -196), 5.5, 7.5], [Vector2(43, -198), 5.5, 7.5], [Vector2(-9, -225), 7.0, 5.0]]:
		_kamuflaj(x[0], x[1], x[2])
	_depo(Vector2(-12, -228))
	_depo(Vector2(13, -228))
	_tasev(Vector2(-11, -4), 6.5, 5.0, "terk")
	_siperler()
	_kamp_esyasi()
	_serpme(_torba_agi(), torbalar)
	_dogal(kayalar)

# Yaklaşma hattında siper alınacak kaya ve devrik kütükler. Kamp ağzında iki sıra.
const SIPERLER := [Vector2(-16, -112), Vector2(-5, -116), Vector2(7, -113), Vector2(18, -117), Vector2(-27, -122), Vector2(29, -124),
	Vector2(-20, -127), Vector2(-3, -129), Vector2(21, -130), Vector2(-40, -132), Vector2(42, -135), Vector2(-52, -160), Vector2(53, -163),
	Vector2(-11, -156), Vector2(7, -158), Vector2(-6, -18), Vector2(5, -14), Vector2(-9, -44), Vector2(10, -48), Vector2(-2, -78), Vector2(8, -82)]

func _siperler() -> void:
	for i in SIPERLER.size():
		var p: Vector2 = SIPERLER[i]
		if p.y > -120 or p.y < -136: p.x += orta(p.y)
		var b := Modeller.Kurucu.new()
		if i % 3 == 2:
			Esya.sil(b, Vector3(-1.4, .38, 0), Vector3(1.4, .42, .05), .4, .36, Color("5f452a"), 9)
			Esya.sil(b, Vector3(-1.1, .9, .02), Vector3(1.0, .92, -.02), .2, .18, Color("70533a"), 8)
			for x in [-1.3, 1.3]: b.kutu(x, 0, .42, .2, .5, .2, Color("4a3522"), 1.0, x)
		else:
			for k in 4: b.koni(-1.05 + k * .7, -.15, _r(-.12, .12), _r(.5, .7), _r(1.0, 1.35), Color("8f8272") if k % 2 else Color("7c7062"), 6, Color("a89a86"))
			for k in 6: b.kutu(_r(-1.7, 1.7), 0, _r(-.7, .7), _r(.12, .3), _r(.08, .2), _r(.12, .3), Color("85786a"), .7, _r(0, PI))
		_koy(b, p, _r(-.18, .18))
		_engel(p, 0.0, Vector2(1.55, .42), 1.15)

## Ateş yerleri, sandık, bidon, masa, çamaşır ipi, çöp: yakından bakınca kamp yaşanmış görünür.
func _kamp_esyasi() -> void:
	var b := Modeller.Kurucu.new()
	var y := KAMP_Y
	for p in [Vector2(-3, -172), Vector2(24, -193)]:
		for i in 9: b.kutu(p.x + cos(i * .7) * .6, y, p.y + sin(i * .7) * .6, .24, .16, .2, Color("5a554c"), .8, i * .7)
		for i in 4: b.kutu(p.x, y + .06, p.y, .09, .08, .7, Color("2e2014"), 1.0, i * .8)
		for i in 5: b.koni(p.x + _r(-.2, .2), y + .08, p.y + _r(-.2, .2), .13, _r(.25, .55), Color("ff8a1e"), 5, Color("ffe27a"))
		h.duman.append(Vector3(p.x, y + .7, p.y))
		for i in 3:
			var a := i * 2.1 + .5
			Esya.sil(b, Vector3(p.x + cos(a) * 1.5 - .5, y + .16, p.y + sin(a) * 1.5), Vector3(p.x + cos(a) * 1.5 + .5, y + .16, p.y + sin(a) * 1.5), .16, .16, Color("5a4228"), 7)
		b.kutu(p.x + .2, y + .42, p.y, .26, .18, .26, Color("33312c"))
		Esya.hat(b, [Vector3(p.x - .7, y, p.y), Vector3(p.x + .2, y + 1.1, p.y), Vector3(p.x + 1.0, y, p.y)], .025, Color("2c2a24"), 4)
	for i in 70:
		var p := Vector2(_r(-40, 40), _r(-222, -156))
		match i % 5:
			0:
				b.kutu(p.x, y, p.y, .8, .4, .5, Color("5d6238"), 1.0, _r(0, PI))
				b.kutu(p.x, y + .4, p.y, .84, .05, .54, Color("73784a"), 1.0, _r(0, PI))
			1: Esya.sil(b, Vector3(p.x, y, p.y), Vector3(p.x, y + .48, p.y), .16, .15, Color("47603c") if i % 2 else Color("8a4030"), 8)
			2: b.kutu(p.x, y, p.y, .34, .48, .18, Color("4a5a36"), 1.0, _r(0, PI))
			3: for k in 3: Esya.sil(b, Vector3(p.x + _r(-.4, .4), y + .04, p.y + _r(-.4, .4)), Vector3(p.x + _r(-.4, .4), y + .04, p.y + _r(-.4, .4)), .045, .045, Color("8a8f94"), 6)
			_: b.kutu(p.x, y, p.y, .5, .12, 1.3, Color("6a4a3a") if i % 2 else Color("3f5a6a"), .9, _r(0, PI))
	# Çamaşır ipi
	for x in [-6.0, -1.0]: Esya.sil(b, Vector3(x, y, -188), Vector3(x, y + 1.8, -188), .05, .05, Color("4a3a28"), 5)
	Esya.hat(b, [Vector3(-6, y + 1.75, -188), Vector3(-3.5, y + 1.6, -188), Vector3(-1, y + 1.75, -188)], .01, Color("d9d2bd"), 3)
	for i in 4: b.kutu(-5.2 + i * 1.15, y + 1.0, -188, .75, .62, .02, [Color("6a6e4a"), Color("8a7a5a"), Color("4a5560"), Color("7a4a3a")][i])
	b.kutu(0, y, -153, .1, 1.2, .1, Color("4a3a28"))
	b.kutu(0, y + 1.0, -153, 1.1, .5, .06, Color("8a6a40"))
	s._dekor(b.bitir(), Vector2.ZERO, 0.0)
	var bayrak: MeshInstance3D = s._dekor(Esya.bayrak("1d1d1d"), Vector2(7, -216), 0.0)
	bayrak.position.y = y

func _bos_mu(p: Vector2, pay: float) -> bool:
	if p.y < -130 and p.y > -240 and absf(p.x) < 58: return false      # kamp
	if p.distance_to(Vector2(0, LZ_Z)) < 26.0 or p.distance_to(ALMA) < 20.0: return false
	if p.distance_to(Vector2(-11, -4)) < 7.0: return false
	return absf(p.x - orta(p.y)) > pay or p.y > 225 or p.y < -245

func _dogal(kayalar: Array) -> void:
	var camlar: Array = []
	var uzak_cam: Array = []
	var calilar: Array = []
	var otlar: Array = []
	var taslar: Array = []
	for i in 3400:
		var p := Vector2(_r(-105, 105), _r(-285, 250))
		if not _bos_mu(p, 8.5): continue
		var o := _r(.75, 1.5)
		# Vadinin içindeki ağaç ve kayalar siperdir.
		var vadide: bool = absf(p.x - orta(p.y)) < genis(p.y) - 1.0 and p.y > -130.0 and p.y < 170.0
		if i % 3 == 0 and (absf(p.x - orta(p.y)) > 12.0 or i % 2 == 0):
			camlar.append(Transform3D(Basis(Vector3.UP, _r(0, TAU)).scaled(Vector3.ONE * o), _v(p, -.15)))
			if vadide: _engel(p, 0.0, Vector2(.35, .35), 1.2)
		elif i % 3 == 1: calilar.append(Transform3D(Basis(Vector3.UP, _r(0, TAU)).scaled(Vector3(o, o * .75, o)), _v(p, -.1)))
		elif i % 6 == 2:
			o = _r(.4, 2.4) * (1.6 if absf(p.x - orta(p.y)) > genis(p.y) else .7)
			kayalar.append(Transform3D(Basis(Vector3.UP, _r(0, TAU)).scaled(Vector3(o, o * _r(.6, 1.1), o)), _v(p, -.25 * o)))
			if vadide and o > .65: _engel(p, 0.0, Vector2.ONE * minf(1.2, o * .55), 1.2)
	for i in 500:
		var p := Vector2(_r(-260, 260), _r(-420, 320))
		if absf(p.x) < 100 and p.y > -270 and p.y < 250: continue
		uzak_cam.append(Transform3D(Basis().scaled(Vector3.ONE * _r(1.2, 2.2)), _v(p, -.3)))
	for i in 7600:
		var p := Vector2(_r(-60, 60), _r(-238, 222))
		p.x = orta(p.y) + p.x * genis(p.y) / 55.0
		if (p.y < -135 and absf(p.x) < 55 and i % 2 != 0) or absf(p.x - orta(p.y)) < 2.4: continue
		otlar.append(Transform3D(Basis(Vector3.UP, _r(0, TAU)).scaled(Vector3.ONE * _r(.7, 1.3)), _v(p)))
	for i in 2600:
		var p := Vector2(_r(-45, 45), _r(-238, 222))
		if i % 3 == 0: p.x = orta(p.y) + 9.0 + 3.0 * sin(p.y * .06) + _r(-2.6, 2.6)      # dere taşları
		var k := _r(.04, .2)
		taslar.append(Transform3D(Basis(Vector3.UP, _r(0, TAU)).scaled(Vector3(k, k * .6, k * _r(.7, 1.6))), _v(p)))
	var tb := Modeller.Kurucu.new()
	tb.kutu(0, 0, 0, 1.0, .8, 1.0, Color("938774"), .55, .4)
	_serpme(tb.bitir(), taslar, false)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = OT
	mat.shader = sh
	_serpme(_ot_agi(), otlar, false, mat)
	_serpme(_kaya_agi(), kayalar)
	_serpme(Yangin.cam(), camlar)
	_serpme(Yangin.cam(), uzak_cam, false)
	_serpme(Yangin.maki(), calilar)
	# İniş alanı: ezilmiş ot, işaret taşları
	var b := Modeller.Kurucu.new()
	for sx in [-15.0, 15.0]:
		for i in 14:
			var q := Vector2(sx, LZ_Z) + Vector2(cos(TAU * i / 14.0), sin(TAU * i / 14.0)) * 7.0
			b.kutu(q.x, yer(q), q.y, .4, .22, .32, Color("d9d4c6"), .7, i * .45)
	s._dekor(b.bitir(), Vector2.ZERO, 0.0)

## Sabahın erken saati: alçak sıcak güneş, uzun gölgeler, hafif dağ sisi.
func _isik() -> void:
	for o in s.get_children():
		if o is WorldEnvironment:
			var e: Environment = o.environment
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color("e9bd9c")
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color("a7b8dc")
			e.ambient_light_energy = .72
			e.fog_enabled = true
			e.fog_light_color = Color("d9c2b4")
			e.fog_density = .0007
			e.fog_sky_affect = 0.0
	if s.gunes != null:
		s.gunes.light_color = Color("ffd3a6")
		s.gunes.light_energy = 1.7
		s.gunes.rotation_degrees = Vector3(-27, 62, 0)
