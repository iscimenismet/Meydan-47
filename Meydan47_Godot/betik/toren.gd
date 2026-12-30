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

func basla() -> void:
	acik = true
	var c: Vector2 = k.makam.p
	_konuk = {"no": 7}
	_ekip = s._ekip_kur("koruma", 4, Vector2(k.konut_x - 1.0, c.y + .6))
	_adam = _ekip.u.duplicate()
	# Arka sağ kapı: ön menteşeden dışarı açılır.
	_kapi = Node3D.new()
	_kapi.position = Vector3(c.x + 1.3, 0, c.y + .1)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("0b0d12")
	mat.metallic = .7
	mat.roughness = .25
	for x in [[.62, .62], [1.3, .4]]:      # alt panel ve cam çerçevesi
		var m := MeshInstance3D.new()
		var kutu := BoxMesh.new()
		kutu.size = Vector3(.09, x[1], 1.15) if x[0] < 1.0 else Vector3(.06, .06, 1.05)
		kutu.material = mat
		m.mesh = kutu
		m.position = Vector3(0, x[0] if x[0] < 1.0 else 1.4, .58)
		_kapi.add_child(m)
	s.add_child(_kapi)
	ilerle(0.0)

## Bir rolü iki nokta arasında yürütür: a anında a0'da, b anında a1'dedir.
func _yuru(o: Dictionary, t: float, a: float, b: float, a0: Vector2, a1: Vector2) -> void:
	var q := a0.lerp(a1, clampf((t - a) / (b - a), 0.0, 1.0))
	var f := a1 - a0
	o.p = q
	o.hareket = t > a and t < b
	if o.hareket: o.yon = atan2(-f.x, -f.y)

## Filmin t. saniyesi.
func ilerle(t: float) -> void:
	if not acik: return
	var c: Vector2 = k.makam.p
	var z := c.y + .6
	# Konuk: kapıdan çıkar, araca yürür, biner.
	var v := {"p": Vector2.ZERO, "yon": PI / 2, "hareket": false}
	if t < 3.0: _yuru(v, t, .2, 3.0, Vector2(k.konut_x - .9, z), Vector2(c.x + 2.35, z))
	else: _yuru(v, t, 3.0, 3.6, Vector2(c.x + 2.35, z), Vector2(c.x + 1.1, z))
	if t < 3.55: s._halk(_konuk, v.p, v.yon, 0.0, [Modeller.YURU if v.hareket else Modeller.DUR, 0.0, ""], ["kisa", 24, 1, 0, 0])
	var kapi_acik := smoothstep(1.9, 2.7, t) - smoothstep(3.7, 4.3, t)
	_kapi.rotation.y = kapi_acik * 1.15
	# 0: kapıyı açan, 1-2: konuğun iki yanındakiler, 3: konut kapısında kalan.
	var u: Dictionary = _adam[0]
	if t < 4.4:
		u.p = Vector2(c.x + 2.0, c.y - .35)
		u.hareket = false
		u.yon = -PI / 2 if t < 3.0 else 0.0
	else: _yuru(u, t, 4.4, 5.8, Vector2(c.x + 2.0, c.y - .35), Vector2(c.x + 1.6, c.y - 1.9))
	for i in 2:
		u = _adam[1 + i]
		var yan := -1.1 if i == 0 else 1.1
		if t < 3.4: _yuru(u, t, .5, 3.4, Vector2(k.konut_x - .4, z + yan), Vector2(c.x + 3.0, z + yan))
		else: _yuru(u, t, 4.0, 6.6, Vector2(c.x + 3.0, z + yan), Vector2(c.x + 1.5, c.y + (-8.0 if i == 0 else 8.0)))
	u = _adam[3]
	u.p = Vector2(k.konut_x - 1.1, z - 1.9)
	u.yon = PI / 2
	u.hareket = false
	# Aracına varan içeri girer.
	for x in [[_adam[0], 5.9], [_adam[1], 6.7], [_adam[2], 6.7]]:
		if t > x[1]: _ekip.u.erase(x[0])

func bitir() -> void:
	if not acik: return
	acik = false
	_kapi.queue_free()
	s.ekipler.erase(_ekip)
	s._harf_no -= 1
