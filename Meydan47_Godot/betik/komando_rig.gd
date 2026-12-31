class_name KomandoRig
extends Node3D
## Sinematikler için ayrıntılı komando: eklemleri kodla oynayan gövde, yüz (göz, kaş, çene, dudak) ve tüfek.
## Kök ayakların bastığı yerdedir, yüz -z'ye bakar. Alanlar her karede yazılır, sonra uygula() çağrılır.
## Kollar ve bacaklar iki kemikli ters kinematikle hedefe uzanır: oturma, kalkma, yürüme aynı alanlardan
## kesintisiz geçer.

const KOL := [.29, .28]
const BACAK := [.43, .43]
const FORMA := Color("6d6a45")
const PANTOLON := Color("5f5c3b")
const YELEK := Color("3f4527")
const CEP := Color("4c5230")
const KAYIS := Color("2b2c20")
const BOT := Color("5a4a32")
const METAL := Color("17181a")
const TEN := [Color("c99a78"), Color("b8876a"), Color("d6a985"), Color("a87a5c")]

# Durum
var kalca := Vector3(0, .93, 0)
var egim := 0.0                       # öne eğilme (radyan)
var donus := 0.0                      # gövde dönüşü
var ayak := [Vector3(-.13, .09, 0), Vector3(.13, .09, 0)]
var ayak_pit := [0.0, 0.0]
var el := [Vector3(-.2, .95, -.25), Vector3(.2, .95, -.2)]     # [sol, sağ]
var tufek := Transform3D(Basis.IDENTITY, Vector3(0, 1.1, -.25))
var bas_yaw := 0.0
var bas_pit := 0.0
var agiz := 0.0                       # 0 kapalı, 1 açık
var agiz_en := 0.0                    # -1 büzük (o, u), 1 yayık (e)
var gulus := 0.0
var kas := 0.0                        # -1 çatık, 1 kalkık
var goz_kapak := 0.0
var goz_yon := Vector2.ZERO

var _p := {}
static var _ag_bellek := {}
static var _mat: StandardMaterial3D = null

# --- Ağ üretimi --------------------------------------------------------------

static func _malzeme() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = .82
	return _mat

## Parçalar tek ağda toplanır: [ağ, yer, renk].
static func birlestir(parcalar: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for p in parcalar:
		var a: Array = p[0].get_mesh_arrays()
		var t: Transform3D = p[1]
		var nb := t.basis.inverse().transposed()
		var taban := v.size()
		var kv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var kn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in kv.size():
			v.append(t * kv[i])
			n.append((nb * kn[i]).normalized())
			c.append(p[2])
		var ki: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in ki: ix.append(taban + i)
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_NORMAL] = n
	d[Mesh.ARRAY_COLOR] = c
	d[Mesh.ARRAY_INDEX] = ix
	var ag := ArrayMesh.new()
	ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	ag.surface_set_material(0, _malzeme())
	return ag

static func kutu(boy: Vector3, yer: Vector3, renk: Color, don := Vector3.ZERO) -> Array:
	var m := BoxMesh.new()
	m.size = boy
	return [m, Transform3D(Basis.from_euler(don), yer), renk]

static func top(r: float, yer: Vector3, renk: Color, olcek := Vector3.ONE, yarim := false) -> Array:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r if yarim else r * 2
	m.is_hemisphere = yarim
	m.radial_segments = 14
	m.rings = 7
	return [m, Transform3D(Basis.from_scale(olcek), yer), renk]

static func boru(a: Vector3, b: Vector3, r: float, r2: float, renk: Color) -> Array:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r2
	m.height = a.distance_to(b)
	m.radial_segments = 10
	m.rings = 1
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < .99 else Vector3.RIGHT).normalized()
	return [m, Transform3D(Basis(x, y, x.cross(y)), (a + b) * .5), renk]

static func _agi(ad: String, uret: Callable) -> ArrayMesh:
	if not _ag_bellek.has(ad): _ag_bellek[ad] = birlestir(uret.call())
	return _ag_bellek[ad]

func _parca(ad: String, ag: Mesh, ata: Node3D = self, golge := true, yakin := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ag
	if not golge: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if yakin: m.visibility_range_end = 14.0      # yüz ayrıntısı uzaktan çizilmez
	ata.add_child(m)
	_p[ad] = m
	return m

## no: ten rengi ve teçhizat farkı. canta: sırt çantası.
func kur(no: int, canta := true) -> void:
	var ten: Color = TEN[no % TEN.size()]
	var t := str(no % TEN.size())
	_parca("govde", _agi("govde" + str(canta), func():
		var l := [boru(Vector3(0, .02, 0), Vector3(0, .3, 0), .14, .17, FORMA), boru(Vector3(0, .28, 0), Vector3(0, .48, 0), .175, .1, FORMA),
			top(.17, Vector3(0, .34, 0), FORMA, Vector3(1.18, 1.0, .75)), boru(Vector3(0, .46, 0), Vector3(0, .53, -.005), .062, .056, FORMA),
			kutu(Vector3(.33, .3, .09), Vector3(0, .27, -.12), YELEK), kutu(Vector3(.33, .34, .08), Vector3(0, .29, .12), YELEK),
			kutu(Vector3(.36, .09, .25), Vector3(0, .13, 0), YELEK), kutu(Vector3(.31, .055, .2), Vector3(0, .0, 0), KAYIS),
			kutu(Vector3(.06, .05, .025), Vector3(0, .0, -.11), METAL)]
		for sx in [-1.0, 1.0]:
			l.append(kutu(Vector3(.07, .03, .25), Vector3(sx * .12, .45, .0), YELEK, Vector3(0, 0, -sx * .28)))      # omuz askısı
			l.append(kutu(Vector3(.05, .2, .025), Vector3(sx * .13, .36, -.155), KAYIS))
			l.append(top(.075, Vector3(sx * .2, .42, 0), FORMA))
		for x in [-.1, 0.0, .1]:      # şarjör cepleri, kapaklı
			l.append(kutu(Vector3(.085, .13, .055), Vector3(x, .17, -.18), CEP))
			l.append(kutu(Vector3(.088, .03, .06), Vector3(x, .235, -.182), KAYIS))
			l.append(kutu(Vector3(.05, .05, .03), Vector3(x, .265, -.18), METAL))
		l.append_array([kutu(Vector3(.07, .12, .06), Vector3(-.13, .36, -.18), CEP), boru(Vector3(-.13, .42, -.19), Vector3(-.13, .56, -.17), .007, .004, METAL),      # telsiz
			kutu(Vector3(.14, .06, .03), Vector3(.04, .37, -.17), CEP), kutu(Vector3(.06, .035, .005), Vector3(.07, .375, -.188), Color("b23a2e")),
			kutu(Vector3(.09, .14, .09), Vector3(.2, .04, .02), CEP), kutu(Vector3(.09, .12, .09), Vector3(-.2, .04, .02), CEP)])
		if canta: l.append_array([kutu(Vector3(.28, .34, .15), Vector3(0, .26, .23), CEP), kutu(Vector3(.24, .13, .05), Vector3(0, .17, .32), YELEK),
			boru(Vector3(-.13, .46, .23), Vector3(.13, .46, .23), .05, .05, YELEK)])
		return l))
	_parca("legen", _agi("legen", func(): return [top(.14, Vector3(0, -.03, 0), PANTOLON, Vector3(1.15, .85, .85))]))
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		_parca("ust%d" % i, _agi("ust", func(): return [boru(Vector3.ZERO, Vector3(0, -KOL[0], 0), .066, .052, FORMA), top(.066, Vector3.ZERO, FORMA),
			kutu(Vector3(.05, .09, .02), Vector3(0, -.11, -.06), CEP)]))
		_parca("on%d" % i, _agi("on", func(): return [boru(Vector3.ZERO, Vector3(0, -KOL[1], 0), .05, .04, FORMA), top(.053, Vector3.ZERO, FORMA),
			boru(Vector3(0, -.22, 0), Vector3(0, -.28, 0), .045, .043, KAYIS)]))
		_parca("el%d" % i, _agi("el%d" % i, func():
			var l := [kutu(Vector3(.07, .085, .042), Vector3(0, -.035, 0), KAYIS), kutu(Vector3(.022, .055, .028), Vector3(-sx * .044, -.04, -.012), KAYIS, Vector3(0, 0, -sx * .5))]
			for f in 4: l.append(kutu(Vector3(.0155, .065, .022), Vector3(-.026 + f * .0172, -.1, -.008), KAYIS, Vector3(.35, 0, 0)))
			return l))
		_parca("uyluk%d" % i, _agi("uyluk", func(): return [boru(Vector3.ZERO, Vector3(0, -BACAK[0], 0), .092, .068, PANTOLON), top(.092, Vector3.ZERO, PANTOLON),
			kutu(Vector3(.1, .13, .05), Vector3(0, -.2, -.075), CEP)]))
		_parca("baldir%d" % i, _agi("baldir", func(): return [boru(Vector3.ZERO, Vector3(0, -BACAK[1], 0), .068, .05, PANTOLON), top(.07, Vector3.ZERO, PANTOLON),
			kutu(Vector3(.11, .12, .05), Vector3(0, -.015, -.062), KAYIS), kutu(Vector3(.085, .085, .02), Vector3(0, -.015, -.09), METAL),
			boru(Vector3(0, -.3, 0), Vector3(0, -.42, 0), .06, .058, BOT)]))
		_parca("bot%d" % i, _agi("bot", func(): return [kutu(Vector3(.12, .09, .17), Vector3(0, -.015, -.02), BOT), top(.062, Vector3(0, -.035, -.11), BOT, Vector3(1.0, .75, 1.15)),
			kutu(Vector3(.128, .028, .27), Vector3(0, -.072, -.045), METAL), boru(Vector3(0, .0, .01), Vector3(0, .07, .01), .062, .06, BOT),
			kutu(Vector3(.06, .006, .07), Vector3(0, .033, -.075), KAYIS, Vector3(.25, 0, 0))]))
	_kafa(ten, t, no)
	_parca("tufek", _agi("tufek", func(): return [kutu(Vector3(.045, .085, .3), Vector3(0, .02, -.07), METAL), kutu(Vector3(.052, .06, .22), Vector3(0, .025, -.31), Color("2a2c26")),
		boru(Vector3(0, .03, -.4), Vector3(0, .03, -.58), .013, .013, METAL), boru(Vector3(0, .03, -.55), Vector3(0, .03, -.62), .022, .022, METAL),
		kutu(Vector3(.035, .14, .07), Vector3(0, -.085, -.12), Color("3a3324"), Vector3(-.22, 0, 0)), kutu(Vector3(.033, .09, .045), Vector3(0, -.06, .025), METAL, Vector3(.3, 0, 0)),
		kutu(Vector3(.035, .045, .14), Vector3(0, .02, .14), METAL), kutu(Vector3(.042, .11, .06), Vector3(0, -.005, .235), Color("2a2c26")),
		kutu(Vector3(.035, .045, .09), Vector3(0, .1, -.06), METAL), boru(Vector3(0, .12, -.11), Vector3(0, .12, -.01), .022, .022, METAL),
		kutu(Vector3(.012, .03, .012), Vector3(0, .075, -.38), METAL)]))
	uygula()

func _kafa(ten: Color, t: String, no: int) -> void:
	var bas := Node3D.new()
	add_child(bas)
	_p.bas = bas
	var sac := Color("241a12") if no % 3 else Color("3a2b1c")
	var goz := Color("e9e6df")
	_parca("kafa", _agi("kafa" + t + str(no % 3), func():
		var l := [boru(Vector3(0, -.03, 0), Vector3(0, .09, -.005), .056, .052, ten),
			top(.102, Vector3(0, .135, .002), ten, Vector3(.95, 1.18, 1.04)),
			top(.07, Vector3(0, .082, -.024), ten, Vector3(1.08, .7, 1.0)),                                   # elmacık ve çene kökü
			boru(Vector3(0, .148, -.101), Vector3(0, .108, -.118), .009, .016, ten.darkened(.06)),             # burun
			top(.097, Vector3(0, .15, .02), sac, Vector3(.99, 1.0, 1.02), true),
			kutu(Vector3(.05, .009, .006), Vector3(0, .085, -.102), ten.darkened(.28))]                        # üst dudak
		if no % 3 == 1: l.append(top(.072, Vector3(0, .072, -.032), ten.darkened(.22), Vector3(1.04, .7, 1.0)))      # kirli sakal
		for sx in [-1.0, 1.0]:
			l.append(top(.021, Vector3(sx * .037, .143, -.088), ten.darkened(.22), Vector3(1.2, .85, .5)))     # göz çukuru
			l.append(top(.0102, Vector3(sx * .037, .142, -.0945), goz, Vector3(1.35, .72, .7)))
			l.append(top(.026, Vector3(sx * .1, .125, .012), ten.darkened(.08), Vector3(.4, 1.0, .72)))        # kulak
			l.append(kutu(Vector3(.045, .075, .06), Vector3(sx * .112, .128, .014), METAL))                    # telsiz kulaklığı
			l.append(boru(Vector3(sx * .105, .12, -.02), Vector3(sx * .042, .048, -.092), .006, .006, KAYIS))  # çene kayışı
		# kask: kubbe, kenar, ray, gece görüş yuvası
		l.append(top(.128, Vector3(0, .185, .01), Color("7a744c"), Vector3(.98, .92, 1.08), true))
		l.append(boru(Vector3(0, .18, .01), Vector3(0, .197, .01), .128, .126, Color("666040")))
		l.append_array([kutu(Vector3(.042, .048, .022), Vector3(0, .235, -.118), METAL, Vector3(.35, 0, 0)), kutu(Vector3(.07, .018, .02), Vector3(0, .2, -.128), METAL),
			kutu(Vector3(.016, .02, .16), Vector3(-.12, .215, .02), METAL), kutu(Vector3(.016, .02, .16), Vector3(.12, .215, .02), METAL),
			boru(Vector3(.1, .12, -.02), Vector3(.035, .06, -.125), .004, .004, METAL), top(.012, Vector3(.035, .06, -.127), METAL)])      # mikrofon
		return l), bas, true)
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		_parca("bebek%d" % i, _agi("bebek", func(): return [top(.0058, Vector3.ZERO, Color("20140c"), Vector3(1, 1, .5))]), bas, false, true)
		_parca("kapak%d" % i, _agi("kapak" + t, func(): return [kutu(Vector3(.04, .025, .006), Vector3(0, -.0125, 0), ten.darkened(.1))]), bas, false, true)
		_parca("kas%d" % i, _agi("kas", func(): return [kutu(Vector3(.042, .009, .008), Vector3.ZERO, Color("2a1d12"))]), bas, false, true)
		_parca("kose%d" % i, _agi("kose", func(): return [kutu(Vector3(.016, .007, .006), Vector3(sx * .006, 0, 0), Color("6e3f39"))]), bas, false, true)
	_parca("agizi", _agi("agizi", func(): return [kutu(Vector3(.046, .01, .006), Vector3.ZERO, Color("3a1512")), kutu(Vector3(.034, .0022, .002), Vector3(0, .0036, -.0034), Color("ded8cc"))]), bas, false, true)
	_parca("alt", _agi("alt" + t + str(no % 3), func():
		var c: Color = ten.darkened(.22) if no % 3 == 1 else ten
		return [kutu(Vector3(.046, .011, .012), Vector3(0, 0, 0), Color("8d5a52")), top(.03, Vector3(0, -.022, .031), c, Vector3(1.2, .62, .75))]), bas, false)

# --- Duruş -------------------------------------------------------------------

## İki kemikli uzanma: kökten hedefe, dirsek ya da diz 'yone' doğru bükülür. Dönen: [ara eklem, uç].
static func uzan(kok: Vector3, hedef: Vector3, a: float, b: float, yone: Vector3) -> Array:
	var f := hedef - kok
	var d := clampf(f.length(), absf(a - b) + .005, a + b - .001)
	var u := f.normalized() if f.length() > .0001 else Vector3.DOWN
	var c := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var yan := (yone - u * yone.dot(u)).normalized()
	if yan.length() < .5: yan = u.cross(Vector3.RIGHT).normalized()
	return [kok + u * a * c + yan * a * sqrt(1.0 - c * c), kok + u * d]

## -y ekseni 'yon'e bakan taban; +z olabildiğince 'arka'ya döner.
static func _bak(yon: Vector3, arka: Vector3) -> Basis:
	var y := -yon.normalized()
	var z := arka - y * arka.dot(y)
	if z.length() < .001: z = Vector3.RIGHT.cross(y)
	z = z.normalized()
	return Basis(y.cross(z), y, z)

## Gövdenin kök uzayındaki yeri.
func govde_yeri() -> Transform3D: return Transform3D(Basis.from_euler(Vector3(-egim, donus, 0)), kalca)

func uygula() -> void:
	var g := govde_yeri()
	_p.govde.transform = g
	_p.legen.transform = Transform3D(Basis.from_euler(Vector3(0, donus * .4, 0)), kalca)
	var arka := g.basis.z
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		var omuz: Vector3 = g * Vector3(sx * .215, .41, 0)
		var k := uzan(omuz, el[i], KOL[0], KOL[1], g.basis * Vector3(sx * .9, -.5, .55))
		_p["ust%d" % i].transform = Transform3D(_bak(k[0] - omuz, arka), omuz)
		var on := _bak(k[1] - k[0], arka)
		_p["on%d" % i].transform = Transform3D(on, k[0])
		_p["el%d" % i].transform = Transform3D(on, k[1])
		var kalca_i: Vector3 = _p.legen.transform * Vector3(sx * .095, -.04, 0)
		var b := uzan(kalca_i, ayak[i], BACAK[0], BACAK[1], Vector3(sx * .12, .35, -1.0))
		_p["uyluk%d" % i].transform = Transform3D(_bak(b[0] - kalca_i, Vector3.BACK), kalca_i)
		_p["baldir%d" % i].transform = Transform3D(_bak(b[1] - b[0], Vector3.BACK), b[0])
		_p["bot%d" % i].transform = Transform3D(Basis.from_euler(Vector3(ayak_pit[i], -sx * .1, 0)), b[1])
	_p.tufek.transform = tufek
	var boyun: Vector3 = g * Vector3(0, .5, -.005)
	_p.bas.transform = Transform3D(Basis.from_euler(Vector3(-egim * .35 + bas_pit, donus + bas_yaw, 0)), boyun)
	# Yüz.
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		_p["bebek%d" % i].position = Vector3(sx * .037 + goz_yon.x * .005, .142 + goz_yon.y * .003, -.1012)
		var kp: MeshInstance3D = _p["kapak%d" % i]
		kp.position = Vector3(sx * .037, .1525, -.1035)
		kp.scale = Vector3(1, clampf(maxf(goz_kapak, .2 + gulus * .16), .08, 1.0), 1)
		var ks: MeshInstance3D = _p["kas%d" % i]
		ks.position = Vector3(sx * .039, .166 + kas * .009, -.1055)
		ks.rotation = Vector3(0, 0, sx * (-kas * .1 if kas > 0 else -kas * .32))
		var ko: MeshInstance3D = _p["kose%d" % i]
		ko.position = Vector3(sx * (.022 + agiz_en * .004 + gulus * .004), .072 - agiz * .006 + gulus * .011, -.1035)
		ko.rotation = Vector3(0, 0, sx * gulus * .6)
	var agz: MeshInstance3D = _p.agizi
	agz.position = Vector3(0, .075 - agiz * .012, -.101)
	agz.scale = Vector3(1.0 + agiz_en * .18, .1 + agiz * 2.3, 1.0)
	_p.alt.position = Vector3(0, .067 - agiz * .027, -.1005)
	_p.alt.scale = Vector3(1.0 + agiz_en * .16 + gulus * .12, 1, 1)

# --- Ortak hareketler (sinematikler) -----------------------------------------

## Kayıtlı repliğin ağız hareketi: [açıklık 0..1, genişlik -1..1]. ta: repliğin başından geçen süre.
static func soz(ad: String) -> Dictionary:
	for x in KabinSoz.SOZ:
		if x.ad == ad: return x
	return {}

static func ses_agzi(ad: String, ta: float) -> Array:
	var x := soz(ad)
	if x.is_empty() or ta < 0.0 or ta > x.sn: return [0.0, 0.0]
	var z: String = x.zarf
	var i := ta * 30.0
	var a := int(i)
	var v := 0.0
	if a < z.length(): v = lerpf(float(z.unicode_at(a) - 48), float(z.unicode_at(mini(a + 1, z.length() - 1)) - 48), i - a) / 9.0
	var en := 0.0
	var m := .2
	for u in x.unlu:
		if absf(u[0] - ta) < m:
			m = absf(u[0] - ta)
			en = 1.0 if u[1] == "e" else -1.0 if u[1] == "o" else 0.0
	return [v, en]

## Rig'in kök uzayında verilen noktaya baş dönüşü: [yatay, dikey].
func bas_acisi(hedef: Vector3) -> Array:
	var f: Vector3 = hedef - (kalca + Vector3(0, .66, 0))
	return [clampf(angle_difference(donus, atan2(-f.x, -f.z)), -1.15, 1.15), clampf(atan2(f.y, Vector2(f.x, f.z).length()), -.6, .4)]

## Sırada oturur (kalk 0) ya da ayağa doğrulur (kalk 1). sars: aracın sarsıntısı, sal: yanal salınım.
func otur(kalk: float, sars: float, sal: float, faz: float) -> void:
	kalca = Vector3(sal * (1.0 - kalk), lerpf(.56, .86, kalk) + sars, lerpf(.04, -.06, kalk))
	egim = lerpf(.08 + sin(faz * 3.0) * .03, .34, kalk) + sars * 2.0
	donus = sal * .7 * (1.0 - kalk)
	for a in 2:
		var sx := -1.0 if a == 0 else 1.0
		ayak[a] = Vector3(sx * .15, .09, lerpf(-.46, -.04 + sx * .1, kalk))
		ayak_pit[a] = 0.0
	var g := govde_yeri()
	var dizde := Transform3D(Basis.from_euler(Vector3(-1.46, 0, sin(faz) * .06)), Vector3(.015, .8 + sars, -.3))
	tufek = dizde.interpolate_with(g * Transform3D(Basis.from_euler(Vector3(-.55, .72, 0)), Vector3(.06, .2, -.24)), kalk)
	el[1] = tufek * Vector3(.035, -.03, .05)
	el[0] = tufek * Vector3(-.045, .0, -.26)

## Koşan ya da duran komandonun duruşu. yol: gidilen mesafe (adımın fazı). coku: tek diz üstüne.
func durus(yol: float, kosu: float, coku: float) -> void:
	const ADIM := .8
	var faz := yol / ADIM * .5
	for a in 2:
		var sx := -1.0 if a == 0 else 1.0
		var u := fposmod(faz + a * .5, 1.0)
		var z := lerpf(-ADIM * .5, ADIM * .5, u * 2.0) if u < .5 else lerpf(ADIM * .5, -ADIM * .5, (u - .5) * 2.0)
		var y := .09 + (sin((u - .5) * TAU) * .2 if u >= .5 else 0.0)
		ayak[a] = Vector3(sx * .13, .09, sx * .06).lerp(Vector3(sx * .11, y, z), kosu)
		ayak_pit[a] = -.5 * sin((u - .5) * TAU) * kosu if u >= .5 else 0.0
	kalca = Vector3(0, .9 - .05 * kosu + absf(sin(faz * TAU)) * .045 * kosu, .02)
	egim = .06 + .26 * kosu
	donus = sin(faz * TAU) * .09 * kosu
	# Varınca tek dizinin üstüne çöker.
	if coku > 0:
		ayak[0] = ayak[0].lerp(Vector3(-.15, .09, -.3), coku)
		ayak[1] = ayak[1].lerp(Vector3(.17, .08, .42), coku)
		ayak_pit[1] = -1.2 * coku
		kalca = kalca.lerp(Vector3(0, .52, .06), coku)
		egim = lerpf(egim, .14, coku)
	var g := govde_yeri()
	tufek = g * Transform3D(Basis.from_euler(Vector3(-.5 + .35 * coku, .7 - .55 * coku, 0)), Vector3(.07, .2 + .06 * coku, -.25 - .03 * coku))
	el[1] = tufek * Vector3(.035, -.03, .05)
	el[0] = tufek * Vector3(-.045, .0, -.27)
