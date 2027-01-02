extends Node3D
## Dünya, kameralar, komutan, araçlar ve dokunmatik girdi.

const Kisi := preload("res://betik/kisi.gd")
const Arayuz := preload("res://betik/arayuz.gd")
const IcMekan := preload("res://betik/ic_mekan.gd")
const Olcum := preload("res://betik/olcum.gd")
const GECIS_SURE := 1.4
const GORUNEN_EN_COK := 26
const INSAAT_ALANI := Rect2(-52, 15, 104, 50)   # x, z
const DEVRIYE := [Vector3(-14, 0, 6), Vector3(-44, 0, 6), Vector3(-44, 0, 12), Vector3(-14, 0, 12)]
const MODEL_TIPI := {"asker": "Piyade", "subay": "Nobetci", "saglik": "Saglik", "teknik": "Teknisyen",
	"itfaiye": "Itfaiyeci", "surucu": "Sofor", "pilot": "Pilot"}

var komutan: Node3D
var personel: Array = []
var kamera := Camera3D.new()
var arayuz: CanvasLayer
var olcum: Node
var binalar: Array = []          # {veri, dugum, rect, etiket}
var araclar: Array = []          # {veri, dugum, hedefe}
var surulen = null
var oda: Node3D = null
var yerlesim := ""               # yerleştirilen bina tipi
var mudahale := false
var harita := false
var akici := false
var ictima := false
var karisim := 0.0               # 0 omuz kamerası, 1 kuş bakışı
var bak_yaw := PI
var bak_egim := 0.18
var ust_hedef := Vector3(2, 0, 0)
var ust_mesafe := 50.0
var _gunes: DirectionalLight3D
var _joy_parmak := -1
var _bak_parmak := -1
var _joy_bas := Vector2.ZERO
var _joy := Vector2.ZERO
var _dokunus_bas := Vector2.ZERO
var _hayalet: Node3D
var _hayalet_zemin: MeshInstance3D
var _hayalet_yaw := 180.0
var _dis_konum := Vector3.ZERO
var _heli_t := -1.0
var _heli = null
var _hiz := 0.0
var _devriye: Node3D
var _devriye_sira := 0
var _isaret: Node3D
var _ekip: Array = []
var _ilerleme := 0.0
var _sesler := {}
var _replik := {}
var _personel_imza := ""

func _ready() -> void:
	_replik = JSON.parse_string(FileAccess.get_file_as_string("res://ses/replikler.json"))
	_cevre()
	_yerlestir()
	add_child(kamera)
	kamera.fov = 62
	olcum = Olcum.new()
	add_child(olcum)
	arayuz = Arayuz.new()
	arayuz.ana = self
	add_child(arayuz)
	olcum.bitti.connect(func(r): print("OLCUM ", JSON.stringify(r)); arayuz.ac("sonuc", true, r))
	komutan = _kisi("Komutan", Vector3(-1, 0, 8))
	komutan.rotation.y = PI
	for b in Oyun.k.binalar:
		_bina_kur(b)
	for a in Oyun.k.araclar:
		_arac_kur(a)
	_personel_kur()
	Oyun.degisti.connect(_oyun_degisti)
	Oyun.bildirim.connect(_bildirim)
	Oyun.bina_eklendi.connect(_bina_kur)
	Oyun.bina_bitti.connect(func(_b): arayuz.tazele())
	Oyun.arac_geldi.connect(_arac_kur.bind(true))
	Oyun.gorev_basladi.connect(_gorev_basladi)
	Oyun.gorev_bitti.connect(_gorev_bitti)
	_kamera_guncelle(0.0)
	_soyle("Personel1", 6.0)

func _model(yol: String) -> Node3D:
	return load("res://model/" + yol).instantiate()

func _cevre() -> void:
	var gok := ProceduralSkyMaterial.new()
	gok.sky_top_color = Color(0.30, 0.45, 0.66)
	gok.sky_horizon_color = Color(0.72, 0.74, 0.76)
	gok.ground_horizon_color = Color(0.55, 0.53, 0.50)
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = gok
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.fog_enabled = true
	e.fog_light_color = Color(0.68, 0.72, 0.76)
	e.fog_density = 0.0012
	e.fog_sky_affect = 0.15
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	_gunes = DirectionalLight3D.new()
	_gunes.rotation_degrees = Vector3(-42, -35, 0)
	_gunes.light_color = Color(1.0, 0.94, 0.84)
	_gunes.light_energy = 1.0
	_gunes.shadow_enabled = true
	_gunes.directional_shadow_max_distance = 60.0
	_gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(_gunes)
	var taban := MeshInstance3D.new()
	var duzlem := PlaneMesh.new()
	duzlem.size = Vector2(600, 600)
	taban.mesh = duzlem
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.29, 0.21)
	m.roughness = 1.0
	taban.material_override = m
	taban.position.y = -0.18
	add_child(taban)

func _yerlestir() -> void:
	# binalar, araçlar ve personel kayıttan kurulur; geri kalanı sahne.json'dan
	var liste = JSON.parse_string(FileAccess.get_file_as_string("res://veri/sahne.json"))
	var toplu := {}    # tekrarlanan ağaç ve zemin: dosya -> dönüşümler
	for x in liste:
		var yol: String = x.file
		if yol.begins_with("Karakter/") or yol.begins_with("Bina/") or yol.begins_with("Arac/"):
			continue
		var yer := Vector3(x.position[0], x.position[1], x.position[2])
		if yol.begins_with("Doga/") or (yol.begins_with("Zemin/") and yol != "Zemin/Dag.glb"):
			toplu.get_or_add(yol, []).append(Transform3D(Basis(Vector3.UP, deg_to_rad(x.yaw)), yer))
			continue
		var d := _model(yol)
		d.position = yer
		d.rotation_degrees.y = x.yaw
		add_child(d)
		if yol == "Donati/Bayrak.glb":
			_dongu(d, "Wind")
	for ix in range(-3, 4):      # güneyde inşaat alanı
		for z in [48.0, 64.0]:
			toplu.get_or_add("Zemin/Cimen.glb", []).append(Transform3D(Basis(), Vector3(ix * 16, 0, z)))
	for yol in toplu:
		_toplu_ekle(yol, toplu[yol])
	_devriye = _model("Arac/Zirhli.glb")
	_devriye.position = DEVRIYE[3]
	add_child(_devriye)
	_dongu(_devriye, "Drive")

func _toplu_ekle(yol: String, yerler: Array) -> void:
	var ornek := _model(yol)
	for d in ornek.find_children("*", "MeshInstance3D", true, false):
		var cok := MultiMesh.new()
		cok.transform_format = MultiMesh.TRANSFORM_3D
		cok.mesh = d.mesh
		cok.instance_count = yerler.size()
		for i in yerler.size():
			cok.set_instance_transform(i, yerler[i] * d.transform)
		var m := MultiMeshInstance3D.new()
		m.multimesh = cok
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	ornek.free()

func _oynatici(d: Node3D) -> AnimationPlayer:
	var l := d.find_children("*", "AnimationPlayer", true, false)
	return null if l.is_empty() else l[0]

func _dongu(d: Node3D, klip: String) -> void:
	var o := _oynatici(d)
	if o and o.has_animation(klip):
		o.get_animation(klip).loop_mode = Animation.LOOP_LINEAR
		o.play(klip)

func _oynat(d: Node3D, klip: String) -> void:
	var o := _oynatici(d)
	if o and o.has_animation(klip):
		o.play(klip)

func _kutu_olcusu(d: Node3D) -> AABB:
	var kutu := AABB()
	var ilk := true
	for m in d.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = (d.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
		kutu = a if ilk else kutu.merge(a)
		ilk = false
	return kutu

# --- binalar ---

func _bina_rect(kutu: AABB, yer: Vector3, yaw: float) -> Rect2:
	var a := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), yer) * kutu
	return Rect2(a.position.x, a.position.z, a.size.x, a.size.z)

func _bina_kur(b: Dictionary) -> void:
	var d := _model("Bina/%s.glb" % b.tip)
	d.position = Vector3(b.x, 0, b.z)
	d.rotation_degrees.y = b.yaw
	add_child(d)
	var kutu := _kutu_olcusu(d)
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 64
	l.outline_size = 16
	l.pixel_size = 0.012
	l.position = Vector3(b.x, kutu.end.y + 1.0, b.z)
	add_child(l)
	binalar.append({"veri": b, "dugum": d, "rect": _bina_rect(kutu, d.position, b.yaw).grow(-0.2), "etiket": l,
		"kapi": d.transform * Vector3(0, 0, kutu.end.z + 0.8)})

func _binalar_guncelle() -> void:
	for x in binalar:
		var b: Dictionary = x.veri
		var l: Label3D = x.etiket
		if b.kalan > 0.0:
			if int(b.seviye) == 0:   # yeni inşaat yerden yükselir
				x.dugum.scale.y = maxf(0.08, 1.0 - b.kalan / float(Oyun.BINA[b.tip][2]))
			l.text = "İNŞAAT %d sn" % int(ceil(b.kalan))
			l.visible = true
		else:
			x.dugum.scale.y = 1.0
			l.text = "%s · %d" % [Oyun.BINA[b.tip][0], int(b.seviye)]
			l.visible = harita

func yerlesim_basla(tip: String) -> void:
	yerlesim_iptal()
	yerlesim = tip
	_hayalet_yaw = 180.0
	_hayalet = _model("Bina/%s.glb" % tip)
	add_child(_hayalet)
	_hayalet_zemin = MeshInstance3D.new()
	_hayalet_zemin.mesh = PlaneMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hayalet_zemin.material_override = m
	add_child(_hayalet_zemin)
	ust_hedef = Vector3(0, 0, 30)
	ust_mesafe = 46.0
	_hayalet.position = _bos_yer()
	_hayalet_boya()
	arayuz.soyle("Yere dokunarak yeri seç, sonra KUR.", 6.0)

func _bos_yer() -> Vector3:
	var kutu := _kutu_olcusu(_hayalet)
	for z in [28, 48, 38, 56]:
		for x in [0, -18, 18, -36, 36]:
			if yer_uygun(_bina_rect(kutu, Vector3(x, 0, z), _hayalet_yaw)):
				return Vector3(x, 0, z)
	return Vector3(0, 0, 30)

func yer_uygun(r: Rect2) -> bool:
	if not INSAAT_ALANI.encloses(r):
		return false
	for x in binalar:
		if r.intersects(x.rect.grow(1.0)):
			return false
	return true

func _hayalet_rect() -> Rect2:
	return _bina_rect(_kutu_olcusu(_hayalet), _hayalet.position, _hayalet_yaw)

func _hayalet_boya() -> void:
	_hayalet.rotation_degrees.y = _hayalet_yaw
	var r := _hayalet_rect()
	_hayalet_zemin.position = Vector3(r.get_center().x, 0.06, r.get_center().y)
	(_hayalet_zemin.mesh as PlaneMesh).size = r.size
	_hayalet_zemin.material_override.albedo_color = Color(0.2, 0.9, 0.3, 0.45) if yer_uygun(r) else Color(0.95, 0.2, 0.15, 0.5)

func yerlesim_tasi(p: Vector3) -> void:
	_hayalet.position = Vector3(snappedf(p.x, 2.0), 0, snappedf(p.z, 2.0))
	_hayalet_boya()

func yerlesim_cevir() -> void:
	_hayalet_yaw = fmod(_hayalet_yaw + 90.0, 360.0)
	_hayalet_boya()

func yerlesim_onayla() -> void:
	if not yer_uygun(_hayalet_rect()):
		_bildirim("Buraya kurulamaz: alan dışı ya da başka binaya yakın.", "Uyari")
		return
	if Oyun.insa_et(yerlesim, _hayalet.position.x, _hayalet.position.z, _hayalet_yaw):
		yerlesim_iptal()

func yerlesim_iptal() -> void:
	yerlesim = ""
	if _hayalet:
		_hayalet.queue_free()
		_hayalet_zemin.queue_free()
		_hayalet = null

# --- bina içi ---

func yakin_kapi():
	for x in binalar:
		if int(x.veri.seviye) > 0 and komutan.position.distance_to(x.kapi) < 2.6:
			return x
	return null

func gir() -> void:
	var x = yakin_kapi()
	if x == null:
		return
	_oynat(x.dugum, "DoorOpen")
	_oynat(x.dugum, "ShutterOpen")
	_soyle("Kapi")
	arayuz.kapat()
	_dis_konum = komutan.position
	oda = IcMekan.new()
	add_child(oda)
	oda.kur(x.veri.tip)
	oda.set_meta("bina", x)
	komutan.position = oda.kapi()
	komutan.rotation.y = PI
	bak_yaw = PI
	_gunes.visible = false

func cik() -> void:
	if oda == null:
		return
	var x: Dictionary = oda.get_meta("bina")
	_oynat(x.dugum, "DoorClose")
	_oynat(x.dugum, "ShutterClose")
	_soyle("Kapi")
	oda.queue_free()
	oda = null
	komutan.position = _dis_konum
	bak_yaw = deg_to_rad(x.veri.yaw)
	komutan.rotation.y = bak_yaw
	_gunes.visible = true
	arayuz.kapat()

func masada() -> bool:
	return oda != null and komutan.position.distance_to(oda.masa) < 2.6

func oda_kullan() -> void:
	match oda.tip:
		"Komuta":
			arayuz.ac("menu")
		"Garaj", "Hangar":
			arayuz.ac("arac")
		"Kogus":
			arayuz.ac("personel")
		"Muhabere":
			if not Oyun.gorev_baslat():
				arayuz.soyle("Açık bir görev var.")
		_:
			arayuz.ac("bina", true, oda.get_meta("bina").veri)

# --- araçlar ---

func _arac_kur(a: Dictionary, yeni := false) -> void:
	var d := _model("Arac/%s.glb" % a.tip)
	d.position = Vector3(54, 0, 11) if yeni and a.tip != "Helikopter" else Vector3(a.x, 0, a.z)
	d.rotation_degrees.y = a.yaw if not yeni else -90.0
	add_child(d)
	var x := {"veri": a, "dugum": d, "hedefe": yeni and a.tip != "Helikopter", "kutu": _kutu_olcusu(d)}
	if yeni and a.tip == "Helikopter":
		d.position.y = 16.0
		create_tween().tween_property(d, "position:y", 0.0, 6.0)
	if x.hedefe:
		_dongu(d, "Drive")
	araclar.append(x)

func heli_var() -> bool:
	return araclar.any(func(a): return a.veri.tip == "Helikopter") and _heli_t < 0.0

func yakin_arac():
	for a in araclar:
		if a.veri.tip != "Helikopter" and not a.hedefe and komutan.position.distance_to(a.dugum.position) < 4.0:
			return a
	return null

func bin() -> void:
	var a = yakin_arac()
	if a == null:
		return
	surulen = a
	_hiz = 0.0
	_oynat(a.dugum, "OpenL")
	_soyle("Kapi")
	komutan.visible = false
	bak_yaw = a.dugum.rotation.y
	arayuz.kapat()
	_soyle("Personel2")
	create_tween().tween_callback(func(): if surulen == a: _dongu(a.dugum, "Drive")).set_delay(0.9)

func in_arac() -> void:
	if surulen == null:
		return
	var d: Node3D = surulen.dugum
	var yan: Vector3 = d.basis.x * (surulen.kutu.size.x / 2 + 0.9)
	var yer := d.position + yan
	if not _serbest(yer):
		yer = d.position - yan
	if not _serbest(yer):
		arayuz.soyle("Kapı açılacak yer yok.")
		return
	komutan.position = Vector3(yer.x, 0, yer.z)
	komutan.visible = true
	var o := _oynatici(d)
	if o:
		o.stop()
	surulen.veri.x = d.position.x
	surulen.veri.z = d.position.z
	surulen.veri.yaw = rad_to_deg(d.rotation.y)
	surulen = null
	_hiz = 0.0
	Oyun.kaydet()

func _surus(g: Vector2, dt: float) -> void:
	var d: Node3D = surulen.dugum
	_hiz = move_toward(_hiz, -g.y * 11.0, dt * 7.0)
	if absf(_hiz) < 0.05:
		return
	d.rotation.y -= g.x * dt * 1.6 * clampf(_hiz / 5.0, -1.0, 1.0)
	var p := d.position + d.basis.z * _hiz * dt
	var burun: Vector3 = p + d.basis.z * signf(_hiz) * (surulen.kutu.size.z / 2)
	if _serbest(p) and _serbest(burun):
		d.position = p
	else:
		_hiz = 0.0
	komutan.position = d.position
	bak_yaw = lerp_angle(bak_yaw, d.rotation.y, minf(1.0, dt * 3.0))

func _araclar_adimla(dt: float) -> void:
	for a in araclar:
		if not a.hedefe:
			continue
		var d: Node3D = a.dugum
		var fark := Vector3(a.veri.x, 0, a.veri.z) - d.position
		if fark.length() < 0.4:
			a.hedefe = false
			d.rotation_degrees.y = a.veri.yaw
			var o := _oynatici(d)
			if o:
				o.stop()
			_bildirim("%s üsse ulaştı." % Oyun.ARAC[a.veri.tip][0], "Personel2")
			continue
		d.rotation.y = atan2(fark.x, fark.z)
		d.position += fark.normalized() * minf(9.0 * dt, fark.length())

func _devriye_adimla(dt: float) -> void:
	if _devriye.position.distance_to(komutan.position) < 5.0:
		return      # komutana çarpmasın, beklesin
	var fark: Vector3 = DEVRIYE[_devriye_sira] - _devriye.position
	if fark.length() < 0.6:
		_devriye_sira = (_devriye_sira + 1) % DEVRIYE.size()
		return
	_devriye.rotation.y = rotate_toward(_devriye.rotation.y, atan2(fark.x, fark.z), dt * 1.6)
	_devriye.position += _devriye.basis.z * 3.0 * dt

func helikopter_kaldir() -> void:
	if _heli_t >= 0.0:
		return
	for a in araclar:
		if a.veri.tip == "Helikopter":
			_heli = a.dugum
			_heli_t = 0.0
			_dongu(_heli, "Fly")
			_soyle("Rotor")
			_soyle("Personel5")
			return

func _heli_adimla(dt: float) -> void:
	if _heli_t < 0.0:
		return
	_heli_t += dt
	var yuk := smoothstep(2.0, 7.0, _heli_t) * (1.0 - smoothstep(16.0, 22.0, _heli_t))
	var taban := 0.0
	for a in araclar:
		if a.dugum == _heli:
			taban = a.veri.z
	_heli.position.y = yuk * 14.0
	_heli.position.z = taban + sin(clampf((_heli_t - 6.0) / 12.0, 0.0, 1.0) * PI) * 18.0
	if _heli_t > 24.0:
		_heli_t = -1.0
		_oynatici(_heli).stop()
		_sesler["Rotor"].stop()

# --- personel ---

func _kisi(tip: String, yer: Vector3, rota: Array = [], klip := "Idle", yuru := "Walk") -> Node3D:
	var k = Kisi.new()
	add_child(k)
	k.kur(_model("Karakter/%s.glb" % tip), _model("Karakter/Piyade_yakin.glb") if tip == "Piyade" else null)
	k.position = yer
	k.rota = rota
	k.bekleme = klip
	k.yuru = yuru
	return k

func _personel_kur() -> void:
	## Kayıttaki sayıya göre görünen personel; fazlası yalnız sayılarda yaşar.
	var p: Dictionary = Oyun.k.personel
	var imza := str(p)
	if imza == _personel_imza:
		return
	_personel_imza = imza
	var olan := {}
	for x in personel:
		olan[x.tur] = olan.get(x.tur, 0) + 1
	var tur := RandomNumberGenerator.new()
	tur.seed = 47 + personel.size()
	var eklendi := true
	while personel.size() < GORUNEN_EN_COK and eklendi:
		eklendi = false
		for t in p:
			if olan.get(t, 0) >= p[t] or personel.size() >= GORUNEN_EN_COK:
				continue
			var i: int = olan.get(t, 0)
			olan[t] = i + 1
			eklendi = true
			var x: Node3D
			if t == "asker" and i < 8:      # yürüyüş kolu
				var k := Vector3(-(i % 4) * 1.1, 0, -(i / 4) * 1.4)
				var yol: Array = [Vector3(5, 0, 12), Vector3(30, 0, 12), Vector3(30, 0, 14), Vector3(5, 0, 14)]
				x = _kisi("Piyade", yol[3] + k, yol.map(func(n): return n + k), "Idle", "March")
			else:
				var bas := Vector3(tur.randf_range(-30, 30), 0, tur.randf_range(-6.5, 6))
				var rota: Array = [] if i % 3 == 2 else [bas, Vector3(tur.randf_range(-30, 30), 0, tur.randf_range(-6.5, 6))]
				x = _kisi(MODEL_TIPI[t], bas, rota, "Talk" if i % 2 else "Idle", "Carry" if t == "teknik" else "Walk")
				x.rotation.y = tur.randf_range(-PI, PI)
			x.tur = t
			personel.append(x)

func ictima_degistir() -> void:
	ictima = not ictima
	_ekip = []
	for i in personel.size():
		personel[i].selam = 0.0
		personel[i].ictima = _sira_yeri(i) if ictima else null
	if ictima:
		_soyle("Komutan2")
	else:
		_soyle("Komutan6")

func _sira_yeri(i: int) -> Vector3:
	return Vector3(-9 + (i % 9) * 1.5, 0, -1.0 + (i / 9) * 1.8)

# --- görevler ---

func _gorev_basladi(g: Dictionary) -> void:
	_soyle("Alarm")
	_isaret_sil()
	_isaret = Node3D.new()
	_isaret.position = Vector3(g.yer[0], 0, g.yer[1])
	add_child(_isaret)
	var m := MeshInstance3D.new()
	var s := CylinderMesh.new()
	s.top_radius = 0.5
	s.bottom_radius = 0.5
	s.height = 14.0
	s.cap_top = false
	s.cap_bottom = false
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(1.0, 0.45, 0.1, 0.35)
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.material = mm
	m.mesh = s
	m.position.y = 7.0
	_isaret.add_child(m)
	if g.id == "hangar":
		_isaret.add_child(_duman(Color(1.0, 0.5, 0.1, 0.9), 1.4, 1.5))
		_isaret.add_child(_duman(Color(0.1, 0.1, 0.1, 0.65), 5.0, 2.6))
	elif g.id == "elektrik":
		var j := _model("Donati/Jenerator.glb")
		_isaret.add_child(j)
		_isaret.add_child(_duman(Color(0.35, 0.35, 0.35, 0.5), 3.0, 1.0))
	elif g.id == "kaza":
		var a := _model("Arac/Arazi.glb")
		a.rotation_degrees = Vector3(0, 60, 72)
		a.position = Vector3(-1.5, 1.0, -1.0)
		_isaret.add_child(a)
		_isaret.add_child(_duman(Color(0.3, 0.3, 0.3, 0.55), 3.0, 1.0))

func _duman(renk: Color, omur: float, boy: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var k := SphereMesh.new()
	k.radius = boy / 2
	k.height = boy
	k.radial_segments = 8
	k.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	k.material = m
	p.mesh = k
	p.amount = 18
	p.lifetime = omur
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.6, 0.2, 0.6)
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0.4, 0.8, 0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.8
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var g := Gradient.new()
	g.set_color(0, renk)
	g.set_color(1, Color(renk, 0.0))
	p.color_ramp = g
	return p

func _isaret_sil() -> void:
	if _isaret:
		_isaret.queue_free()
		_isaret = null

func gorev_yanitla(yol: String) -> void:
	if not Oyun.yanitla(yol):
		return
	var g: Dictionary = Oyun.gorev
	var yer := Vector3(g.yer[0], 0, g.yer[1])
	if yol == "katil":
		_ilerleme = 0.0
		if harita:
			harita_degistir()
		return
	var gerek: Dictionary = g.gerek.duplicate()
	var n := 0
	for p in personel:
		if gerek.get(p.tur, 0) > 0:
			gerek[p.tur] -= 1
			p.selam = 0.0
			p.ictima = yer + Vector3((n % 4) * 1.4 - 2.1, 0, 2.5 + (n / 4) * 1.4)
			_ekip.append(p)
			n += 1
	if yol == "uzaktan" and not harita:
		harita_degistir()
		ust_hedef = yer
		ust_mesafe = 40.0

func _gorev_bitti(_g: Dictionary, _basari: bool) -> void:
	_isaret_sil()
	for p in _ekip:
		p.ictima = null
	_ekip = []
	mudahale = false
	arayuz.ilerleme.hide()
	if arayuz.acik_panel() == "gorev":
		arayuz.kapat()

func gorevde() -> bool:
	## Komutan bizzat katıldığı görevin olay yerinde, yaya.
	var g: Dictionary = Oyun.gorev
	return not g.is_empty() and g.durum == "katil" and surulen == null and oda == null \
		and Vector2(komutan.position.x - g.yer[0], komutan.position.z - g.yer[1]).length() < 7.0

func _mudahale_adimla(dt: float) -> void:
	if not gorevde():
		mudahale = false
		arayuz.ilerleme.hide()
		return
	if mudahale or Input.is_physical_key_pressed(KEY_F):
		_ilerleme += dt / 6.0
		komutan.oyna("Crouch")
	arayuz.ilerleme.visible = _ilerleme > 0.0
	arayuz.ilerleme.value = _ilerleme
	if _ilerleme >= 1.0:
		arayuz.ilerleme.hide()
		Oyun.gorev_tamamla(true, 1.5)

# --- ayarlar ve ölçüm ---

func kalite_degistir() -> void:
	akici = not akici
	_gunes.shadow_enabled = not akici
	get_viewport().scaling_3d_scale = 0.7 if akici else 1.0
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if akici else Viewport.MSAA_2X

func olc(senaryo: String) -> void:
	if surulen != null:
		in_arac()
	cik()
	yerlesim_iptal()
	if ictima:
		ictima_degistir()
	if harita != (senaryo == "KUS"):
		harita_degistir()
	ust_hedef = Vector3(0, 0, 5)
	ust_mesafe = 60.0
	komutan.position = Vector3(-1, 0, 11)
	bak_yaw = PI
	bak_egim = 0.18
	if senaryo == "KALABALIK":
		ictima_degistir()
		for i in personel.size():
			personel[i].position = _sira_yeri(i)
		komutan.position = Vector3(-3, 0, 9)
	olcum.basla(senaryo)

func yeni_oyun() -> void:
	Oyun.yeni_oyun()
	Oyun.kaydet()
	get_tree().reload_current_scene()

# --- geri bildirim ---

func _ses(ad: String) -> void:
	var s: AudioStreamPlayer = _sesler.get(ad)
	if s == null:
		s = AudioStreamPlayer.new()
		s.stream = load("res://ses/%s.wav" % ad)
		add_child(s)
		_sesler[ad] = s
	s.play()

func _soyle(ad: String, sure := 4.0) -> void:
	_ses(ad)
	if _replik.has(ad):
		arayuz.soyle(_replik[ad], sure)

func _bildirim(metin: String, ses: String) -> void:
	if ses != "":
		_ses(ses)
	arayuz.soyle(metin, 4.0)

func _oyun_degisti() -> void:
	_personel_kur()

func _notification(ne: int) -> void:
	if ne in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		Oyun.kaydet()
		_joy_parmak = -1
		_bak_parmak = -1
		_joy = Vector2.ZERO
		mudahale = false

# --- girdi ---

func yere_izdus(p: Vector2) -> Vector3:
	var o := kamera.project_ray_origin(p)
	var y := kamera.project_ray_normal(p)
	return o - y * (o.y / y.y) if y.y < -0.01 else o

func _dokun(p: Vector2) -> void:
	## Kuş bakışında kısa dokunuş: yer seç ya da bina bilgisi.
	var yer := yere_izdus(p)
	if yerlesim != "":
		yerlesim_tasi(yer)
		return
	for x in binalar:
		if x.rect.has_point(Vector2(yer.x, yer.z)):
			arayuz.ac("bina", true, x.veri)
			return
	arayuz.kapat()

func _unhandled_input(o: InputEvent) -> void:
	var yari := get_viewport().get_visible_rect().size.x * 0.4
	if o is InputEventScreenTouch:
		if o.pressed:
			if arayuz.ustunde(o.position):
				return
			if not harita and o.position.x < yari and _joy_parmak < 0:
				_joy_parmak = o.index
				_joy_bas = o.position
			elif _bak_parmak < 0:
				_bak_parmak = o.index
				_dokunus_bas = o.position
		else:
			if o.index == _joy_parmak:
				_joy_parmak = -1
				_joy = Vector2.ZERO
			if o.index == _bak_parmak:
				_bak_parmak = -1
				if harita and o.position.distance_to(_dokunus_bas) < 10.0:
					_dokun(o.position)
	elif o is InputEventScreenDrag:
		if o.index == _joy_parmak:
			_joy = ((o.position - _joy_bas) / 55.0).limit_length(1.0)
		elif o.index == _bak_parmak:
			if harita:
				var k := ust_mesafe * 0.0022
				ust_hedef.x = clampf(ust_hedef.x - o.relative.x * k, -45, 45)
				ust_hedef.z = clampf(ust_hedef.z - o.relative.y * k, -35, 55)
			else:
				bak_yaw -= o.relative.x * 0.006
				bak_egim = clampf(bak_egim + o.relative.y * 0.004, -0.05, 0.8)

func harita_degistir() -> void:
	harita = not harita
	_joy_parmak = -1
	_joy = Vector2.ZERO
	arayuz.kapat()
	if not harita:
		yerlesim_iptal()

# --- döngü ---

func _serbest(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if oda != null:
		var m: Vector3 = oda.MERKEZ
		if absf(p.x - m.x) > oda.yari.x - 0.4 or absf(p.z - m.z) > oda.yari.y - 0.4:
			return false
		for r in oda.engeller:
			if r.has_point(q):
				return false
		return true
	for x in binalar:
		if x.rect.has_point(q):
			return false
	for a in araclar:
		if a != surulen and not a.hedefe:
			var yerel: Vector3 = a.dugum.transform.affine_inverse() * Vector3(p.x, 1.0, p.z)
			var k: AABB = a.kutu
			if a.veri.tip == "Helikopter":
				k = AABB(Vector3(-1.5, 0, -3), Vector3(3, 3, 6))
			if yerel.x > k.position.x and yerel.x < k.end.x and yerel.z > k.position.z and yerel.z < k.end.z:
				return false
	return absf(p.x) < 55 and p.z > -50 and p.z < 66

func _komutan_adimla(dt: float) -> void:
	var g := _joy
	g.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	g.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	g = g.limit_length(1.0)
	if surulen != null:
		_surus(g, dt)
		return
	if harita or g.length() < 0.15:
		if not mudahale:
			komutan.oyna("Idle")
		return
	var ileri := Vector3(sin(bak_yaw), 0, cos(bak_yaw))
	var sag := Vector3(-ileri.z, 0, ileri.x)
	var yon := ileri * -g.y + sag * g.x
	var kos := g.length() > 0.85 and oda == null
	var adim := yon * (4.6 if kos else 1.9) * dt
	for a in [Vector3(adim.x, 0, 0), Vector3(0, 0, adim.z)]:
		if _serbest(komutan.position + a):
			komutan.position += a
	komutan.don(yon, dt * 2.0)
	komutan.oyna("Run" if kos else "Walk")

func _kamera_guncelle(dt: float) -> void:
	karisim = move_toward(karisim, 1.0 if harita else 0.0, dt / GECIS_SURE)
	var ileri := Vector3(sin(bak_yaw), 0, cos(bak_yaw))
	var sag := Vector3(-ileri.z, 0, ileri.x)
	var bas := komutan.position + Vector3(0, 1.65, 0) + sag * 0.55
	var geri := -ileri * cos(bak_egim) + Vector3.UP * sin(bak_egim)
	var mesafe := 3.6
	if surulen != null:
		bas = komutan.position + Vector3(0, 2.8, 0)
		mesafe = 9.0
	# kamera binaya girmesin
	while mesafe > 0.8 and surulen == null and oda == null and not _serbest(bas + geri * mesafe) and (bas + geri * mesafe).y < 6.0:
		mesafe -= 0.2
	var yer := bas + geri * mesafe
	var bakilan := bas + ileri * 2.0
	if oda != null:      # ön duvar yok; kamera yanlardan ve arkadan taşmasın, biraz yukarıdan baksın
		yer += Vector3(0, 0.8, 0)
		yer.x = clampf(yer.x, oda.MERKEZ.x - oda.yari.x + 0.2, oda.MERKEZ.x + oda.yari.x - 0.2)
		yer.z = clampf(yer.z, oda.MERKEZ.z - oda.yari.y + 0.2, oda.MERKEZ.z + oda.yari.y + 3.0)
		bakilan.y = 0.9
	var omuz := Transform3D(Basis(), yer).looking_at(bakilan)
	var ust := Transform3D(Basis(), ust_hedef + Vector3(0, ust_mesafe * 0.8, ust_mesafe * 0.6)).looking_at(ust_hedef)
	kamera.global_transform = omuz.interpolate_with(ust, smoothstep(0.0, 1.0, karisim))

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	Oyun.adimla(dt)
	_komutan_adimla(dt)
	for p in personel:
		p.adimla(dt)
		p.ayrinti(kamera.global_position)
		if oda == null and surulen == null and not ictima and p.ictima == null and p.selam <= 0.0 \
				and p.selam_arasi <= 0.0 and p.position.distance_to(komutan.position) < 3.0:
			p.don(komutan.position - p.position, 1.0)
			p.selam_ver()
			_soyle("Personel6")
	if oda != null:
		for p in oda.kisiler:
			p.ayrinti(kamera.global_position)
	_mudahale_adimla(dt)
	_heli_adimla(dt)
	_araclar_adimla(dt)
	_devriye_adimla(dt)
	_binalar_guncelle()
	if _hayalet:
		_hayalet_boya()
	_kamera_guncelle(dt)
	arayuz.guncelle(dt)
