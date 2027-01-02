extends Node3D
## Kırmızı Alarm V1: üs, komutan, iki kamera, dokunmatik kontrol.

const Kisi := preload("res://betik/kisi.gd")
const GECIS_SURE := 1.4

var komutan: Node3D
var personel: Array = []
var kamera := Camera3D.new()
var engeller: Array[Rect2] = []    # x,z düzleminde yürünemeyen alanlar
var harita := false
var karisim := 0.0                 # 0 omuz kamerası, 1 kuş bakışı
var bak_yaw := PI
var bak_egim := 0.18
var ust_hedef := Vector3(2, 0, -6)
var ust_mesafe := 48.0
var alarm := false
var _joy_parmak := -1
var _bak_parmak := -1
var _joy_bas := Vector2.ZERO
var _joy := Vector2.ZERO
var _heli: Node3D
var _heli_t := -1.0
var _arac: Node3D
var _arac_sira := 0
var _sesler := {}
var _yazi: Label
var _harita_dugme: Button
var _alarm_dugme: Button
var _joy_cizim: Control
var _yazi_sure := 0.0

const ARAC_ROTA := [Vector3(0, 0, 10), Vector3(-44, 0, 6), Vector3(-44, 0, 12), Vector3(0, 0, 13), Vector3(3, 0, 4)]

func _ready() -> void:
	_cevre()
	_yerlestir()
	_personel_kur()
	add_child(kamera)
	kamera.fov = 62
	_arayuz()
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
	var gunes := DirectionalLight3D.new()
	gunes.rotation_degrees = Vector3(-42, -35, 0)
	gunes.light_color = Color(1.0, 0.94, 0.84)
	gunes.light_energy = 1.0
	gunes.shadow_enabled = true
	gunes.directional_shadow_max_distance = 60.0
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(gunes)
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
	var liste = JSON.parse_string(FileAccess.get_file_as_string("res://veri/sahne.json"))
	var toplu := {}    # tekrarlanan ağaç ve zemin: dosya -> dönüşümler
	for x in liste:
		var yol: String = x.file
		if yol.begins_with("Karakter/"):
			continue
		if yol.begins_with("Doga/") or (yol.begins_with("Zemin/") and yol != "Zemin/Dag.glb"):
			if not toplu.has(yol):
				toplu[yol] = []
			toplu[yol].append(Transform3D(Basis(Vector3.UP, deg_to_rad(x.yaw)), Vector3(x.position[0], x.position[1], x.position[2])))
			continue
		var d := _model(yol)
		d.position = Vector3(x.position[0], x.position[1], x.position[2])
		d.rotation_degrees.y = x.yaw
		add_child(d)
		if yol.begins_with("Bina/"):
			var en := 12.3 if yol.ends_with("Hangar.glb") else 7.4
			var boy := 12.4 if yol.ends_with("Hangar.glb") else 5.5
			engeller.append(Rect2(d.position.x - en, d.position.z - boy, en * 2, boy * 2))
		elif yol == "Arac/Kamyon.glb":
			engeller.append(Rect2(d.position.x - 2.2, d.position.z - 3.0, 4.4, 6.0))
		elif yol == "Arac/Helikopter.glb":
			_heli = d
			engeller.append(Rect2(d.position.x - 2.0, d.position.z - 2.0, 4.0, 4.0))
		elif yol == "Arac/Arazi.glb":
			_arac = d
		elif yol == "Donati/Bayrak.glb":
			_dongu(d, "Wind")
	_dongu(_arac, "Drive")
	for yol in toplu:
		_toplu_ekle(yol, toplu[yol])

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

func _dongu(d: Node3D, klip: String) -> void:
	var o: AnimationPlayer = d.find_children("*", "AnimationPlayer", true, false)[0]
	o.get_animation(klip).loop_mode = Animation.LOOP_LINEAR
	o.play(klip)

func _kisi(tip: String, yer: Vector3, rota: Array = [], klip := "Idle", yuru := "Walk") -> Node3D:
	var k = Kisi.new()
	add_child(k)
	k.kur(_model("Karakter/%s.glb" % tip))
	k.position = yer
	k.rota = rota
	k.bekleme = klip
	k.yuru = yuru
	return k

func _personel_kur() -> void:
	komutan = _kisi("Komutan", Vector3(-1, 0, 8))
	komutan.rotation.y = PI
	# yürüyüş kolu
	for i in 6:
		var k := Vector3(-(i % 3) * 1.1, 0, -(i / 3) * 1.4)
		var tur: Array = [Vector3(5, 0, 12), Vector3(30, 0, 12), Vector3(30, 0, 17), Vector3(5, 0, 17)]
		var p := _kisi("Piyade", tur[3] + k, tur.map(func(n): return n + k), "Idle", "March")
		personel.append(p)
	personel.append(_kisi("Nobetci", Vector3(-2, 0, -7.6)))
	personel.append(_kisi("Pilot", Vector3(11, 0, -2), [Vector3(11, 0, -2), Vector3(13, 0, 3), Vector3(6, 0, -4)]))
	personel.append(_kisi("Saglik", Vector3(3.2, 0, -6), [], "Talk"))
	var m := _kisi("Muhendis", Vector3(4.6, 0, -6), [], "Talk")
	personel[-1].rotation.y = PI / 2
	m.rotation.y = -PI / 2
	personel.append(m)
	personel.append(_kisi("Teknisyen", Vector3(20, 0, -6), [Vector3(20, 0, -6), Vector3(9, 0, -6.5), Vector3(9, 0, -1)], "Idle", "Carry"))
	personel.append(_kisi("Sofor", Vector3(-6, 0, -0.5), [Vector3(-6, 0, -0.5), Vector3(-14, 0, -6), Vector3(-5, 0, -6)]))
	personel.append(_kisi("Itfaiyeci", Vector3(-24, 0, -6), [Vector3(-24, 0, -6), Vector3(-11, 0, -7)]))

# --- arayüz ---

func _dugme(yazi: String, simge: String, is_: Callable) -> Button:
	var b := Button.new()
	b.text = yazi
	b.icon = load("res://ui/%s.svg" % simge)
	b.custom_minimum_size = Vector2(108, 48)
	b.add_theme_constant_override("icon_max_width", 22)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(is_)
	return b

func _arayuz() -> void:
	var k := CanvasLayer.new()
	add_child(k)
	_joy_cizim = Control.new()
	_joy_cizim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_joy_cizim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_cizim.draw.connect(_joy_ciz)
	k.add_child(_joy_cizim)
	_yazi = Label.new()
	_yazi.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_yazi.offset_top = 14
	_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yazi.add_theme_constant_override("outline_size", 6)
	_yazi.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	k.add_child(_yazi)
	var kutu := HBoxContainer.new()
	kutu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	kutu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	kutu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	kutu.offset_right = -24
	kutu.offset_bottom = -20
	k.add_child(kutu)
	_harita_dugme = _dugme("HARİTA", "Harita", harita_degistir)
	_alarm_dugme = _dugme("ALARM", "Alarm", alarm_degistir)
	kutu.add_child(_harita_dugme)
	kutu.add_child(_alarm_dugme)
	kutu.add_child(_dugme("HELİKOPTER", "Ucak", helikopter_kaldir))

func _joy_ciz() -> void:
	if _joy_parmak < 0:
		return
	_joy_cizim.draw_arc(_joy_bas, 55, 0, TAU, 40, Color(1, 1, 1, 0.45), 2.0)
	_joy_cizim.draw_circle(_joy_bas + _joy * 55, 22, Color(1, 1, 1, 0.5))

func _soyle(ad: String, sure := 4.0) -> void:
	var s: AudioStreamPlayer = _sesler.get(ad)
	if s == null:
		s = AudioStreamPlayer.new()
		s.stream = load("res://ses/%s.wav" % ad)
		add_child(s)
		_sesler[ad] = s
	s.play()
	var metin = JSON.parse_string(FileAccess.get_file_as_string("res://ses/replikler.json"))
	if metin.has(ad):
		_yazi.text = metin[ad]
		_yazi_sure = sure

# --- komutlar ---

func harita_degistir() -> void:
	harita = not harita
	_harita_dugme.text = "KOMUTAN" if harita else "HARİTA"
	_harita_dugme.icon = load("res://ui/%s.svg" % ("Komuta" if harita else "Harita"))

func alarm_degistir() -> void:
	alarm = not alarm
	_alarm_dugme.text = "ALARMI BİTİR" if alarm else "ALARM"
	for i in personel.size():
		personel[i].selam = 0.0
		personel[i].ictima = Vector3(-8 + (i % 7) * 1.6, 0, 0.0 + (i / 7) * 1.8) if alarm else null
	if alarm:
		_soyle("Alarm")
		_soyle("Komutan2")
	else:
		_sesler["Alarm"].stop()
		_soyle("Merkez6")

func helikopter_kaldir() -> void:
	if _heli_t >= 0.0:
		return
	_heli_t = 0.0
	_dongu(_heli, "Fly")
	_soyle("Rotor")
	_soyle("Merkez3" if alarm else "Personel5")

# --- girdi ---

func _unhandled_input(o: InputEvent) -> void:
	var yari := get_viewport().get_visible_rect().size.x * 0.4
	if o is InputEventScreenTouch:
		if o.pressed:
			if not harita and o.position.x < yari and _joy_parmak < 0:
				_joy_parmak = o.index
				_joy_bas = o.position
			elif _bak_parmak < 0:
				_bak_parmak = o.index
		else:
			if o.index == _joy_parmak:
				_joy_parmak = -1
				_joy = Vector2.ZERO
			if o.index == _bak_parmak:
				_bak_parmak = -1
	elif o is InputEventScreenDrag:
		if o.index == _joy_parmak:
			_joy = ((o.position - _joy_bas) / 55.0).limit_length(1.0)
		elif o.index == _bak_parmak:
			if harita:
				var k := ust_mesafe * 0.0022
				ust_hedef.x = clampf(ust_hedef.x - o.relative.x * k, -40, 45)
				ust_hedef.z = clampf(ust_hedef.z - o.relative.y * k, -35, 30)
			else:
				bak_yaw -= o.relative.x * 0.006
				bak_egim = clampf(bak_egim + o.relative.y * 0.004, -0.05, 0.8)

# --- döngü ---

func _serbest(p: Vector3) -> bool:
	for r in engeller:
		if r.has_point(Vector2(p.x, p.z)):
			return false
	return absf(p.x) < 55 and p.z > -50 and p.z < 38

func _komutan_adimla(dt: float) -> void:
	var g := _joy
	g.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	g.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	g = g.limit_length(1.0)
	if harita or g.length() < 0.15:
		komutan.oyna("Idle")
		return
	var ileri := Vector3(sin(bak_yaw), 0, cos(bak_yaw))
	var sag := Vector3(-ileri.z, 0, ileri.x)
	var yon := ileri * -g.y + sag * g.x
	var kos := g.length() > 0.85
	var adim := yon * (4.2 if kos else 1.9) * dt
	for a in [Vector3(adim.x, 0, 0), Vector3(0, 0, adim.z)]:
		if _serbest(komutan.position + a):
			komutan.position += a
	komutan.don(yon, dt * 2.0)
	komutan.oyna("Run" if kos else "Walk")

func _heli_adimla(dt: float) -> void:
	if _heli_t < 0.0:
		return
	_heli_t += dt
	var yuk := smoothstep(2.0, 7.0, _heli_t) * (1.0 - smoothstep(16.0, 22.0, _heli_t))
	_heli.position.y = yuk * 14.0
	_heli.position.z = sin(clampf((_heli_t - 6.0) / 12.0, 0.0, 1.0) * PI) * 18.0
	if _heli_t > 24.0:
		_heli_t = -1.0
		_heli.find_children("*", "AnimationPlayer", true, false)[0].stop()
		_sesler["Rotor"].stop()

func _arac_adimla(dt: float) -> void:
	var fark: Vector3 = ARAC_ROTA[_arac_sira] - _arac.position
	if fark.length() < 0.6:
		_arac_sira = (_arac_sira + 1) % ARAC_ROTA.size()
		return
	_arac.rotation.y = rotate_toward(_arac.rotation.y, atan2(fark.x, fark.z), dt * 1.6)
	_arac.position += _arac.basis.z * 3.0 * dt

func _kamera_guncelle(dt: float) -> void:
	karisim = move_toward(karisim, 1.0 if harita else 0.0, dt / GECIS_SURE)
	var ileri := Vector3(sin(bak_yaw), 0, cos(bak_yaw))
	var sag := Vector3(-ileri.z, 0, ileri.x)
	var bas := komutan.position + Vector3(0, 1.65, 0) + sag * 0.55
	var geri := -ileri * cos(bak_egim) + Vector3.UP * sin(bak_egim)
	var mesafe := 3.6
	# kamera binaya girmesin
	while mesafe > 0.8 and not _serbest(bas + geri * mesafe) and (bas + geri * mesafe).y < 6.0:
		mesafe -= 0.2
	var omuz := Transform3D(Basis(), bas + geri * mesafe).looking_at(bas + ileri * 2.0)
	var ust := Transform3D(Basis(), ust_hedef + Vector3(0, ust_mesafe * 0.8, ust_mesafe * 0.6)).looking_at(ust_hedef)
	kamera.global_transform = omuz.interpolate_with(ust, smoothstep(0.0, 1.0, karisim))

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_komutan_adimla(dt)
	for p in personel:
		p.adimla(dt)
		if not alarm and p.selam <= 0.0 and p.selam_arasi <= 0.0 and p.position.distance_to(komutan.position) < 3.0:
			p.don(komutan.position - p.position, 1.0)
			p.selam_ver()
			_soyle("Personel6")
	_heli_adimla(dt)
	_arac_adimla(dt)
	_kamera_guncelle(dt)
	_joy_cizim.queue_redraw()
	if _yazi_sure > 0.0:
		_yazi_sure -= dt
		if _yazi_sure <= 0.0:
			_yazi.text = ""
