class_name Toren
extends RefCounted
## VIP koruma hikâyesi: iki konut ve açılıştaki uğurlama. Konuk kapıdan çıkar, koruma makamın arka
## kapısını açar, konuk biner, korumalar araçlarına dağılır. Film bitince oyuncular sahneden kalkar.

var k                              # Konvoy
var s                              # Saha
var ev: MeshInstance3D             # çıkılan konut
var acik := false
var _konuk: Dictionary = {}
var _ekip: Dictionary = {}
var _adam: Array = []              # ekipten sahnede kalanlar, rol sırasıyla
var _kapi: Node3D
var _govde: Mesh                  # makamın kapalı gövdesi
var _oyuk: ArrayMesh              # arka sağ kapısı boşaltılmış hali
var _ic: Node3D

func _init(konvoy) -> void:
	k = konvoy
	s = konvoy.s

## İki konutu kurar: biri yola çıkılan, öteki varılacak olan.
func kur() -> void:
	ev = s._dekor(_konut(), Vector2(k.konut_x, k.makam.p.y + .6), 0.0)
	s._dekor(_konut(), Vector2(k.konut_x, k.varis - 2.0), 0.0)

## Sıra değişince konut yine makamın hizasında durur.
func yerlestir() -> void: ev.position.z = k.makam.p.y + .6

func _konut() -> ArrayMesh:
	var b := Modeller.Kurucu.new()
	var duvar := Color("e8dcc0")
	var koyu := Color("3a4656")
	var tas := Color("b9b2a2")
	# Avlu ve yaya yolu
	b.kutu(1.1, -3.0, 0, 17.8, 3.02, 30, Color("9a958a"))      # köprüde sudan yükselen iskele de budur
	b.kutu(-3.4, .03, 0, 6.8, .03, 2.6, Color("cfc6ae"))
	b.kutu(-8.0, -.18, 0, 2.4, .2, 3.4, Color("cfc6ae"))      # kapıdan asfalta basamak yolu
	# Gövde, kat silmesi, çatı
	b.kutu(4.6, 0, 0, 9.0, 6.6, 15.0, duvar)
	b.kutu(4.6, 3.2, 0, 9.3, .22, 15.3, tas)
	b.kutu(4.6, 6.6, 0, 9.8, .35, 15.8, tas)
	b.kutu(4.6, 6.95, 0, 8.6, 1.1, 14.4, Color("7a3b30"), .45)
	for z in [-5.6, -3.0, 3.0, 5.6]:
		for y in [1.0, 4.0]:
			b.kutu(.08, y - .1, z, .14, 1.75, 1.5, tas)
			b.kutu(.0, y, z, .14, 1.55, 1.3, koyu)
	# Kapı, sundurma, sütunlar, basamaklar
	b.kutu(.05, 0, 0, .16, 2.9, 2.3, tas)
	b.kutu(-.02, 0, 0, .16, 2.65, 1.9, Color("5a3a22"))
	b.kutu(-1.2, 3.0, 0, 2.6, .3, 5.0, tas)
	for z in [-2.2, -1.4, 1.4, 2.2]: b.kutu(-2.3, 0, z, .3, 3.0, .3, Color("f2eee2"))
	for i in 3: b.kutu(-.4 - i * .45, 0, 0, .5, .3 - i * .09, 3.2 + i * .5, tas)
	# Bahçe duvarı ve kapı direkleri
	for z in [-9.4, 9.4]:
		b.kutu(-6.6, 0, z, .45, 1.15, 12.0, tas)
		b.kutu(-6.6, 1.15, z, .2, .55, 12.0, Color("2c3138"))
	for z in [-3.2, 3.2]:
		b.kutu(-6.6, 0, z, .75, 2.0, .75, tas)
		b.kutu(-6.6, 2.0, z, .3, .3, .3, Color("ffd98a"))
	# Bayraklar
	for z in [-6.8, 6.8]:
		b.kutu(-4.6, 0, z, .1, 5.2, .1, Color("c9ccd1"))
		b.kutu(-4.6, 4.25, z + .75, .05, .95, 1.45, Color("c8102e"))
	for z in [-11.5, -9.0, 9.0, 11.5]:
		b.kutu(-4.8, 0, z, .9, .8, .9, Color("55703a"), .6)
	return b.bitir()

# Uğurlamanın zaman çizelgesi (saniye). Sinema planları bu süreye göre kurulur.
const CIKIS := 3.2            # konuk kapıda görünür
const VARIS := 9.6            # araca varır
const BINDI := 11.8
const KAPANDI := 12.8
const SON := 14.8

var _dis_t := 0.0
var _kapandi := false

func basla() -> void:
	acik = true
	_kapandi = false
	_dis_t = 0.0
	var c: Vector2 = k.makam.p
	_konuk = {"no": 7, "takim_elbise": true, "adim": .85}
	_ekip = s._ekip_kur("koruma", 4, Vector2(k.konut_x - 1.0, c.y + .6))
	_adam = _ekip.u.duplicate()
	# Arka sağ kapı: ön menteşeden dışarı açılır.
	_kapi = kapi_kur(1.15)
	_kapi.position = Vector3(c.x + 1.02, 0, c.y + .1)
	s.add_child(_kapi)
	# Kapı yerinde gövde gerçekten açılır: ardında koltuk görünür.
	_govde = k.makam.dugum.mesh
	_oyuk = _oy(_govde, .7, Rect2(.12, .44, 1.1, 1.0))
	_ic = _ic_kur()
	_ic.position = Vector3(c.x, 0, c.y)
	_ic.visible = false
	s.add_child(_ic)
	ilerle(0.0)

## Menteşesi düğümün merkezinde olan araç kapısı: alt panel, kol ve cam çerçevesi.
static func kapi_kur(boy: float) -> Node3D:
	var n := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("0b0d12")
	mat.metallic = .7
	mat.roughness = .25
	for x in [[Vector3(.09, .62, boy), Vector3(0, .62, boy * .5)], [Vector3(.06, .06, boy - .1), Vector3(0, 1.4, boy * .5)], [Vector3(.06, .45, .06), Vector3(0, 1.16, boy - .06)], [Vector3(.14, .05, .2), Vector3(0, .86, boy - .22)]]:
		var m := MeshInstance3D.new()
		var kutu := BoxMesh.new()
		kutu.size = x[0]
		kutu.material = mat
		m.mesh = kutu
		m.position = x[1]
		n.add_child(m)
	# Camsız çerçeve boşluk gibi görünüyordu: cam ve ön dikme.
	var cam := StandardMaterial3D.new()
	cam.albedo_color = Color(.09, .12, .17, .82)
	cam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cam.roughness = .08
	cam.metallic = .5
	for x in [[Vector3(.025, .46, boy - .1), Vector3(0, 1.16, boy * .5), cam], [Vector3(.06, .48, .06), Vector3(0, 1.16, .07), mat]]:
		var m := MeshInstance3D.new()
		var kutu := BoxMesh.new()
		kutu.size = x[0]
		kutu.material = x[2]
		m.mesh = kutu
		m.position = x[1]
		n.add_child(m)
	return n

## Gövdenin sağ yanından (x > x0) z-y dikdörtgeni kesilip çıkarılır. Rect2: (z, y, boy, yükseklik).
static func _oy(ag: Mesh, x0: float, r: Rect2) -> ArrayMesh:
	var o := ArrayMesh.new()
	for yuz in ag.get_surface_count():
		var a := ag.surface_get_arrays(yuz)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var renk: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		# Tekerlek verisi (dönme merkezi) UV2'dedir; kaybolursa teker tavana fırlar.
		var uv2 = a[Mesh.ARRAY_TEX_UV2]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in range(0, idx.size(), 3):
			var uc := []
			var ilgili := false
			for j in 3:
				var i := idx[t + j]
				uc.append([v[i], nr[i], renk[i], uv[i], uv2[i] if uv2 != null else Vector2.ZERO])
				if v[i].x > x0: ilgili = true
			var parcalar := [uc]
			if ilgili:
				# Dikdörtgenin dışında kalan dört bölge ayrı ayrı kırpılır.
				var orta := _kirp(_kirp(uc, 2, r.position.x, true), 2, r.end.x, false)
				parcalar = [_kirp(uc, 2, r.position.x, false), _kirp(uc, 2, r.end.x, true), _kirp(orta, 1, r.position.y, false), _kirp(orta, 1, r.end.y, true)]
			for p in parcalar:
				for j in range(1, p.size() - 1):
					for x in [p[0], p[j], p[j + 1]]:
						st.set_normal(x[1])
						st.set_color(x[2])
						st.set_uv(x[3])
						st.set_uv2(x[4])
						st.add_vertex(x[0])
		st.index()
		st.commit(o)
		o.surface_set_material(o.get_surface_count() - 1, ag.surface_get_material(yuz))
	return o

## Çokgenin, seçilen eksende sınırın üstünde (ustu) ya da altında kalan parçası.
static func _kirp(p: Array, eksen: int, sinir: float, ustu: bool) -> Array:
	var o := []
	for i in p.size():
		var a: Array = p[i]
		var b: Array = p[(i + 1) % p.size()]
		var da: float = (a[0][eksen] - sinir) * (1.0 if ustu else -1.0)
		var db: float = (b[0][eksen] - sinir) * (1.0 if ustu else -1.0)
		if da >= 0.0: o.append(a)
		if (da >= 0.0) != (db >= 0.0):
			var t := da / (da - db)
			o.append([a[0].lerp(b[0], t), a[1].lerp(b[1], t).normalized(), a[2].lerp(b[2], t), a[3].lerp(b[3], t), a[4].lerp(b[4], t)])
	return o

## Arka kabin: taban, tavan, karşı kapı, arka koltuk, ön koltuğun sırtı ve tavan lambası.
static func _ic_kur() -> Node3D:
	var n := Node3D.new()
	var renk := func(kod: String, isik := .12) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(kod)
		m.roughness = .6
		m.emission_enabled = true
		m.emission = Color(kod)
		m.emission_energy_multiplier = isik
		return m
	var deri: StandardMaterial3D = renk.call("8a6a4a", .12)
	var koyu: StandardMaterial3D = renk.call("23262d", .12)
	for x in [[Vector3(1.9, .06, 1.3), Vector3(0, .42, .66), koyu, 0.0],
			[Vector3(1.7, .05, 1.2), Vector3(0, 1.45, .66), renk.call("6b6e74", .12), 0.0],
			[Vector3(.05, 1.05, 1.3), Vector3(-.88, .93, .66), koyu, 0.0], [Vector3(.06, .07, 1.2), Vector3(-.83, 1.0, .66), deri, 0.0],
			[Vector3(1.8, 1.05, .06), Vector3(0, .93, 1.3), koyu, 0.0],
			[Vector3(1.6, .2, .6), Vector3(0, .62, .93), deri, 0.0], [Vector3(1.6, .66, .18), Vector3(0, 1.0, 1.18), deri, 0.0],
			[Vector3(.34, .2, .12), Vector3(.48, 1.34, 1.2), deri, 0.0], [Vector3(.34, .2, .12), Vector3(-.48, 1.34, 1.2), deri, 0.0],
			[Vector3(.7, .8, .16), Vector3(.45, .84, .04), deri, -.06], [Vector3(.7, .8, .16), Vector3(-.45, .84, .04), deri, -.06],
			[Vector3(.3, .18, .1), Vector3(.45, 1.34, .02), koyu, 0.0],
			[Vector3(.94, .05, 1.1), Vector3(.52, .46, .67), renk.call("5a1f22", .12), 0.0],
			[Vector3(.18, .02, .1), Vector3(.45, 1.415, .7), renk.call("ffe6b8", 1.6), 0.0]]:
		var m := MeshInstance3D.new()
		var kutu := BoxMesh.new()
		kutu.size = x[0]
		kutu.material = x[2]
		m.mesh = kutu
		m.position = x[1]
		m.rotation.x = x[3]
		n.add_child(m)
	var l := OmniLight3D.new()
	l.position = Vector3(.55, 1.32, .65)
	l.light_color = Color(1.0, .88, .7)
	l.light_energy = .8
	l.omni_range = 1.4
	n.add_child(l)
	return n

## Bir rolü iki nokta arasında yürütür: a anında a0'da, b anında a1'dedir.
func _yuru(o: Dictionary, t: float, a: float, b: float, a0: Vector2, a1: Vector2) -> void:
	var q := a0.lerp(a1, clampf((t - a) / (b - a), 0.0, 1.0))
	var f := a1 - a0
	o.p = q
	o.hareket = t > a and t < b
	if o.hareket: o.yon = atan2(-f.x, -f.y)

func _dur(o: Dictionary, p: Vector2, yon: float) -> void:
	o.p = p
	o.hareket = false
	o.yon = yon

## Filmin t. saniyesi.
func ilerle(t: float) -> void:
	if not acik: return
	_dis_t = t
	var c: Vector2 = k.makam.p
	var z := c.y + 1.1
	var kapi := Vector2(k.konut_x - .5, z)          # konutun kapısı
	var yan_kapi := Vector2(c.x + 1.9, c.y + 1.25)  # makamın kapı kolu
	for u in _adam: u.erase("poz")
	# Makamın kapısı: konuk yaklaşırken açılır, oturunca kapanır.
	var acilis := smoothstep(8.4, 9.3, t) - smoothstep(12.0, KAPANDI, t)
	_kapi.rotation.y = acilis * 1.15
	var acik_ := acilis > .02
	_kapi.visible = acik_      # kapalıyken çerçevesi tavandan taşmasın
	_ic.visible = acik_
	k.makam.dugum.mesh = _oyuk if acik_ else _govde
	if t >= KAPANDI and not _kapandi:
		_kapandi = true
		Ses.efekt("kapanis", .9)
	# Kapı çarpınca süspansiyon bir kez esner.
	var es := t - KAPANDI
	k.makam.dugum.position.y = -.06 * sin(es * 16.0) * exp(-es * 5.0) if es > 0.0 and es < 1.0 else 0.0
	# 0: kapıyı açan koruma.
	var u: Dictionary = _adam[0]
	if t < 2.4: _dur(u, kapi + Vector2(0, -.6), PI / 2)
	elif t < 6.0: _yuru(u, t, 2.4, 6.0, kapi + Vector2(0, -.6), yan_kapi)
	elif t < 8.4: _dur(u, yan_kapi, -PI / 2)
	elif t < 9.4:
		_dur(u, yan_kapi + Vector2(.5, .9) * smoothstep(8.4, 9.4, t), PI / 2)      # kapıyı tutup kenara çekilir
		u.poz = Modeller.TASI
	elif t < 12.0: _dur(u, yan_kapi + Vector2(.5, .9), PI * .35)
	elif t < KAPANDI:
		_dur(u, yan_kapi, PI / 2)
		u.poz = Modeller.TASI
	else: _yuru(u, t, 13.0, 14.4, yan_kapi, Vector2(c.x + 1.6, c.y + 3.2))
	# 1-2: önden çıkar, çevreyi kolaçan eder, konuğun iki yanında yürür.
	for i in 2:
		u = _adam[1 + i]
		var yan := -1.3 if i == 0 else -2.1       # yürüyüşte konuğun yol tarafında, kameraya göre arkasında
		var bekle := Vector2(k.konut_x - (3.4 if i == 0 else 2.0), z + yan)
		var yani := Vector2(c.x + (3.0 if i == 0 else 4.5), z + yan)
		if t < 2.0: _yuru(u, t, .2, 2.0, kapi + Vector2(.2, yan * .4), bekle)
		elif t < 3.8:
			_dur(u, bekle, PI / 2 + sin(t * 2.6 + i * PI) * 1.3)      # başıyla sağı solu tarar
			u.poz = Modeller.GOZLE
		elif t < VARIS: _yuru(u, t, 3.8, VARIS, bekle, yani)
		elif t < KAPANDI: _dur(u, yani, -PI / 2 if i == 0 else -PI / 2 + sin(t * 2.0) * .9)
		else: _yuru(u, t, 13.0, 14.6, yani, Vector2(c.x + 1.5, c.y + (-8.0 if i == 0 else 8.0)))
	# 3: konutun kapısında kalır.
	_dur(_adam[3], kapi + Vector2(-.6, -1.9), PI / 2)
	# Aracına varan içeri girer.
	for x in [[_adam[0], 14.4], [_adam[1], 14.6], [_adam[2], 14.6]]:
		if t > x[1]: _ekip.u.erase(x[0])

## Konuk her karede sahayla birlikte çizilir: ayrı çizilirse kalabalık sayacı sıfırlanınca görünmez olur.
func ciz() -> void:
	if not acik or _dis_t < CIKIS or _dis_t > KAPANDI - .25: return
	var t := _dis_t
	var c: Vector2 = k.makam.p
	var z := c.y + 1.1
	var p := Vector2.ZERO
	var yon := PI / 2
	var poz := Modeller.DUR
	var y := 0.0
	var yanasma := Vector2(c.x + 2.2, z)
	if t < VARIS:
		p = Vector2(k.konut_x - .6, z).lerp(yanasma, (t - CIKIS) / (VARIS - CIKIS))
		poz = Modeller.YURU
	elif t < 10.8:      # başını eğip bir ayağını içeri atar
		p = yanasma.lerp(Vector2(c.x + 1.35, c.y + .65), smoothstep(VARIS, 10.8, t))
		poz = Modeller.EGIL_YURU
	elif t < BINDI:      # eğilip içeri süzülür
		p = Vector2(c.x + 1.35, c.y + .65).lerp(Vector2(c.x + .6, c.y + .75), smoothstep(10.8, BINDI, t))
		yon = lerpf(PI / 2, 0.0, smoothstep(10.8, 11.6, t))
		poz = Modeller.EGIL_YURU
	else:      # arka koltukta, yüzü öne
		p = Vector2(c.x + .5, c.y + .82)
		yon = 0.0
		poz = Modeller.OTUR
		y = -.5        # başı tavanın altında kalsın
	s._halk(_konuk, p, yon, y, [poz, t * .5, ""], ["kisa", 25, 1, 1])

func bitir() -> void:
	if not acik: return
	acik = false
	k.makam.dugum.position.y = 0.0
	k.makam.dugum.mesh = _govde
	_kapi.queue_free()
	_ic.queue_free()
	s.ekipler.erase(_ekip)
	s._harf_no -= 1
