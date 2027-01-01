class_name DepoSahasi
extends Node3D
## Açık artırma alanı: depo sırası, kepenk, görevli, rakipler ve seçili deponun içi.

signal kepenk_acildi

var depo: Dictionary
var en := 3.0
var boy := 2.7
const YUKSEK := 2.7
var icerik: Dictionary = {}
var karakterler: Array = []
var sunucu: Karakter
var gorevli: Karakter
var _dilimler: Array = []
var _kilit: Node3D
var _tutamak: Node3D
var _acilis := 0.0
var _aciliyor := false
var acik := false
var _toz: CPUParticles3D
var fener: SpotLight3D
var gunes: DirectionalLight3D
var _ic_isik: OmniLight3D

func kur(d: Dictionary, rakipler: Array, no: int, hava: String, grafik: int) -> void:
	depo = d
	var b: Dictionary = Veri.denge().boyutlar[d.boyut]
	en = b.en
	boy = b.boy
	gunes = Ortam.kur(self, hava, grafik)
	_zemin(hava)
	_bina(no)
	_cevre(hava, grafik)
	icerik = Yerlesim.kur(self, depo)
	_ortuler()
	_kepenk(no)
	_insanlar(rakipler)
	_ic_isik = OmniLight3D.new()
	_ic_isik.position = Vector3(0, 2.2, -0.35)
	_ic_isik.omni_range = boy + 1.0
	_ic_isik.light_color = Color("#ffe2b8")
	_ic_isik.light_energy = 0.0
	add_child(_ic_isik)
	fener = SpotLight3D.new()
	fener.spot_range = 9.0
	fener.spot_angle = 17.0
	fener.light_energy = 7.0
	fener.light_color = Color("#fff4d6")
	fener.visible = false
	add_child(fener)

func _zemin(hava: String) -> void:
	var islak := hava == "Yağmurlu"
	Modeller.kutu(self, Vector3(40, 0.2, 30), Modeller.mat("#55575a" if not islak else "#393d42", 0.95 if not islak else 0.25, 0.0, "asfalt", 0.8), Vector3(0, -0.11, 13))
	Modeller.kutu(self, Vector3(en + 0.1, 0.04, boy + 0.2), Modeller.mat("#8d8a83", 0.9, 0.0, "beton", 0.6), Vector3(0, -0.012, -boy / 2))
	Modeller.kutu(self, Vector3(22, 0.03, 0.9), Modeller.mat("#8b8983", 0.9 if not islak else 0.3, 0.0, "beton", 0.7), Vector3(0, -0.005, 0.5))
	for i in range(-4, 5):
		Modeller.kutu(self, Vector3(0.09, 0.004, 2.4), Modeller.mat("#c9a23a", 0.8, 0.0, "pas", 1.5), Vector3(i * 2.6 + 1.3, -0.006, 5.6))
	if islak or hava == "Bulutlu":
		for p in [[-1.9, 2.6, 0.6], [2.4, 4.1, 0.9], [0.5, 6.0, 0.5]]:
			var m := Modeller.silindir(self, p[2], 0.004, Modeller.mat(Color(0.18, 0.23, 0.3, 0.75), 0.04, 0.6), Vector3(p[0], -0.007, p[1]))
			m.scale = Vector3(1.4, 1, 0.8)

func _bina(no: int) -> void:
	var duvar := Modeller.mat("#b9ac93", 0.95, 0.0, "beton", 0.5)
	var ic := Modeller.mat("#8c877c", 0.95, 0.0, "beton", 0.55)
	var sac := Modeller.mat("#6f3f36", 0.6, 0.4, "pas", 0.9)
	var K := 0.16
	# İç duvarlar
	Modeller.kutu(self, Vector3(K, YUKSEK, boy), ic, Vector3(-en / 2 - K / 2, YUKSEK / 2, -boy / 2))
	Modeller.kutu(self, Vector3(K, YUKSEK, boy), ic, Vector3(en / 2 + K / 2, YUKSEK / 2, -boy / 2))
	Modeller.kutu(self, Vector3(en + K * 2, YUKSEK, K), ic, Vector3(0, YUKSEK / 2, -boy - K / 2))
	Modeller.kutu(self, Vector3(en + K * 2, 0.12, boy), ic, Vector3(0, YUKSEK + 0.06, -boy / 2))
	# Cephe
	for x in [-en / 2 - 0.22, en / 2 + 0.22]:
		Modeller.kutu(self, Vector3(0.44, YUKSEK + 0.7, 0.22), duvar, Vector3(x, (YUKSEK + 0.7) / 2, -0.02))
		Modeller.silindir(self, 0.06, 0.9, Modeller.mat("#d9a520", 0.5), Vector3(x, 0.45, 0.22))
	Modeller.kutu(self, Vector3(en, 0.7, 0.22), duvar, Vector3(0, YUKSEK + 0.35, -0.02))
	Modeller.kutu(self, Vector3(en + 0.9, 0.09, 0.62), sac, Vector3(0, YUKSEK + 0.74, 0.12), Vector3(0.1, 0, 0))
	_yazi("DEPO %03d" % no, Vector3(0, YUKSEK + 0.36, 0.11), 96, Color("#2b2118"))
	# Komşu depolar (kapalı)
	var x0 := en / 2 + 0.44
	for yon in [-1, 1]:
		for i in 3:
			var g := 2.3
			var cx: float = yon * (x0 + g / 2 + i * (g + 0.44))
			var kapi := Modeller.mat(["#5c7f86", "#8a4b3a", "#6d7450"][i % 3], 0.5, 0.45, "pas", 1.1)
			Modeller.kutu(self, Vector3(g, YUKSEK - 0.25, 0.08), kapi, Vector3(cx, (YUKSEK - 0.25) / 2, -0.06))
			for s in 13:
				Modeller.kutu(self, Vector3(g, 0.035, 0.03), kapi, Vector3(cx, 0.12 + s * 0.19, -0.005))
			Modeller.kutu(self, Vector3(g, 0.95, 0.22), duvar, Vector3(cx, YUKSEK + 0.22, -0.02))
			Modeller.kutu(self, Vector3(0.44, YUKSEK + 0.7, 0.22), duvar, Vector3(cx + yon * (g / 2 + 0.22), (YUKSEK + 0.7) / 2, -0.02))
			_yazi("%03d" % maxi(1, no + yon * (i + 1)), Vector3(cx, YUKSEK + 0.22, 0.11), 72, Color("#3a2f22"))

func _yazi(metin: String, poz: Vector3, boyut: int, renk: Color) -> Label3D:
	var l := Label3D.new()
	l.text = metin
	l.font_size = boyut
	l.pixel_size = 0.003
	l.modulate = renk
	l.outline_size = 0
	l.position = poz
	add_child(l)
	return l

func _cevre(hava: String, grafik: int) -> void:
	var metal := Modeller.mat("#5b6068", 0.45, 0.6)
	var x0 := en / 2 + 0.9
	# Direk ve lamba
	for x in [-x0 - 1.0, x0 + 1.6]:
		Modeller.silindir(self, 0.07, 4.4, metal, Vector3(x, 2.2, 2.4))
		Modeller.kutu(self, Vector3(0.5, 0.12, 0.24), metal, Vector3(x, 4.4, 2.4))
		Modeller.kutu(self, Vector3(0.36, 0.03, 0.18), Modeller.isik_mat("#ffd9a0", 2.0 if hava in ["Gece", "Gün batımı"] else 0.15), Vector3(x, 4.33, 2.4))
		if hava == "Gece":
			var l := OmniLight3D.new()
			l.position = Vector3(x, 4.1, 2.4)
			l.omni_range = 7.5
			l.light_color = Color("#ffcf8a")
			l.light_energy = 2.2
			add_child(l)
	# Palet, lastik, konteyner
	for i in 3:
		var p := Modeller.glb("palet")
		p.position = Vector3(-x0 - 0.5, 0.13 * i, 1.1)
		p.rotation.y = 0.2 * i
		add_child(p)
	for i in 3:
		Modeller.halka(self, 0.24, 0.1, Modeller.mat("#17181a", 0.9), Vector3(x0 + 0.5, 0.1 + i * 0.2, 0.75))
	var cop := Modeller.mat("#2f6b4a", 0.55, 0.3, "pas", 1.5)
	Modeller.kutu(self, Vector3(1.3, 0.85, 0.8), cop, Vector3(x0 + 1.9, 0.52, 1.3), Vector3(0, -0.25, 0))
	Modeller.kutu(self, Vector3(1.36, 0.06, 0.86), Modeller.mat("#24523a", 0.6), Vector3(x0 + 1.9, 0.98, 1.3), Vector3(0.12, -0.25, 0))
	# Araçlar
	var a := AracModeli.kur(mini(int(Oyun.d.arac), 3))
	a.position = Vector3(-x0 - 2.4, 0, 5.2)
	a.rotation.y = 0.7
	add_child(a)
	var a2 := AracModeli.kur(2, false)
	a2.position = Vector3(x0 + 3.4, 0, 6.5)
	a2.rotation.y = 2.4
	add_child(a2)
	if grafik >= 1:
		# Forklift
		var sari := Modeller.mat("#e0a81e", 0.4, 0.2, "pas", 2.0)
		var f := Node3D.new()
		f.position = Vector3(-x0 - 3.6, 0, 1.8)
		f.rotation.y = 0.5
		add_child(f)
		Modeller.kutu(f, Vector3(1.2, 0.6, 0.85), sari, Vector3(0, 0.6, 0))
		for x in [-0.3, 0.35]:
			for z in [-0.38, 0.38]:
				Modeller.kutu(f, Vector3(0.05, 0.9, 0.05), metal, Vector3(x, 1.35, z))
		Modeller.kutu(f, Vector3(0.75, 0.05, 0.85), sari, Vector3(0.02, 1.82, 0))
		for z in [-0.25, 0.25]:
			Modeller.kutu(f, Vector3(0.07, 1.9, 0.07), metal, Vector3(0.68, 0.95, z))
			Modeller.kutu(f, Vector3(0.75, 0.05, 0.1), metal, Vector3(1.05, 0.1, z))
		for x in [-0.4, 0.4]:
			for z in [-0.45, 0.45]:
				Modeller.silindir(f, 0.23, 0.16, Modeller.mat("#141416", 0.9), Vector3(x, 0.23, z), Vector3(PI / 2, 0, 0))
	# Güvenlik kulübesi, çit ve kamera
	var k := Vector3(x0 + 6.2, 0, 3.2)
	Modeller.kutu(self, Vector3(1.5, 2.2, 1.5), Modeller.mat("#d8d2c2", 0.9, 0.0, "beton", 1.0), k + Vector3(0, 1.1, 0))
	Modeller.kutu(self, Vector3(1.7, 0.12, 1.7), Modeller.mat("#7a3a30", 0.7), k + Vector3(0, 2.26, 0))
	Modeller.kutu(self, Vector3(0.04, 0.7, 1.0), Modeller.mat("#24404f", 0.05, 0.5), k + Vector3(-0.76, 1.4, 0))
	_yazi("GÜVENLİK", k + Vector3(0, 2.0, 0.76), 56, Color("#3a2a1a"))
	for i in range(-9, 10):
		Modeller.silindir(self, 0.03, 1.8, metal, Vector3(i * 1.4, 0.9, 11.5))
	for y in [0.5, 1.0, 1.5, 1.78]:
		Modeller.kutu(self, Vector3(25.5, 0.018, 0.018), metal, Vector3(0, y, 11.5))
	Modeller.kutu(self, Vector3(0.22, 0.14, 0.3), Modeller.mat("#eceae4", 0.4), Vector3(-en / 2 - 0.22, YUKSEK + 0.15, 0.26), Vector3(0.35, 0.4, 0))
	# Uyarı levhası
	Modeller.kutu(self, Vector3(0.38, 0.28, 0.02), Modeller.mat("#f2b01e", 0.6), Vector3(en / 2 + 0.22, 1.7, 0.11))
	_yazi("DİKKAT\nKAMERA", Vector3(en / 2 + 0.22, 1.7, 0.125), 30, Color("#191919"))
	# Uzak bina silüetleri
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 9:
		var h := r.randf_range(3.0, 7.0)
		Modeller.kutu(self, Vector3(r.randf_range(3, 5), h, 2.0), Modeller.mat(["#8d8478", "#6f7a80", "#93755f"][i % 3], 0.95, 0.0, "beton", 0.3), Vector3(-18 + i * 4.6, h / 2, -boy - 7.0))

## Büyük eşyaların bir kısmı örtü altındadır: yalnız silueti görünür.
func _ortuler() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(depo.tohum) + 3
	for o in depo.esyalar:
		if o.yer != "acik" or not icerik.dugumler.has(o.uid):
			continue
		var t: Node3D = icerik.dugumler[o.uid]
		var s: Vector3 = t.get_meta("boyut")
		if s.y > 0.5 and int(Veri.esya(o.tip).hacim) >= 3 and r.randf() < 0.22:
			var ortu := Node3D.new()
			ortu.name = "Ortu"
			t.add_child(ortu)
			var m := Modeller.mat("#c9c2b0", 0.98, 0.0, "kumas", 3.0)
			Modeller.kutu(ortu, Vector3(s.x * 1.04, s.y * 0.92, s.z * 1.04), m, Vector3(0, s.y * 0.46, 0))
			Modeller.kure(ortu, 0.5, m, Vector3(0, s.y * 0.9, 0), Vector3(s.x * 1.02, s.y * 0.22, s.z * 1.02))
			t.get_child(0).visible = false

func ortulu(uid: String) -> bool:
	return icerik.dugumler.has(uid) and icerik.dugumler[uid].has_node("Ortu")

func ortu_cek(uid: String) -> void:
	if not ortulu(uid):
		return
	var t: Node3D = icerik.dugumler[uid]
	var o: Node3D = t.get_node("Ortu")
	o.name = "Cekilen"
	t.get_child(0).visible = true
	Ses.cal("supurme", 0.6)
	var tw := o.create_tween()
	tw.tween_property(o, "position", Vector3(0, -0.2, 0.5), 0.45).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(o, "scale", Vector3(1.1, 0.06, 1.0), 0.45)
	tw.tween_callback(o.queue_free)

func _kepenk(no: int) -> void:
	var sac := Modeller.mat("#4d6f8f", 0.4, 0.55, "pas", 1.2)
	var n := 16
	for i in n:
		var d := Node3D.new()
		d.position = Vector3(0, (i + 0.5) * YUKSEK / n, 0.035)
		add_child(d)
		Modeller.kutu(d, Vector3(en, YUKSEK / n - 0.008, 0.035), sac, Vector3.ZERO)
		Modeller.kutu(d, Vector3(en, 0.045, 0.03), sac, Vector3(0, 0, 0.025))
		_dilimler.append(d)
	_tutamak = _dilimler[0]
	Modeller.kutu(_tutamak, Vector3(0.3, 0.035, 0.05), Modeller.mat("#1d1f22", 0.4, 0.7), Vector3(0, -0.02, 0.07))
	_kilit = Node3D.new()
	_kilit.position = Vector3(en * 0.32, 0.17, 0.1)
	add_child(_kilit)
	Modeller.kutu(_kilit, Vector3(0.09, 0.08, 0.035), Modeller.mat("#c79a2e", 0.3, 0.9), Vector3.ZERO)
	Modeller.halka(_kilit, 0.032, 0.007, Modeller.mat("#aeb4bb", 0.3, 0.9), Vector3(0, 0.05, 0), Vector3(PI / 2, 0, 0))
	for x in [-en / 2 - 0.02, en / 2 + 0.02]:
		Modeller.kutu(self, Vector3(0.05, YUKSEK, 0.08), Modeller.mat("#33363b", 0.4, 0.7), Vector3(x, YUKSEK / 2, 0.04))
	Modeller.silindir(self, 0.13, en, sac, Vector3(0, YUKSEK + 0.02, 0.0), Vector3(0, 0, PI / 2))
	_toz = CPUParticles3D.new()
	_toz.emitting = false
	_toz.one_shot = true
	_toz.amount = 70
	_toz.lifetime = 2.2
	_toz.explosiveness = 0.75
	_toz.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_toz.emission_box_extents = Vector3(en / 2, 0.02, 0.15)
	_toz.position = Vector3(0, 0.05, 0.1)
	_toz.direction = Vector3(0, 0.6, 1)
	_toz.initial_velocity_min = 0.1
	_toz.initial_velocity_max = 0.5
	_toz.gravity = Vector3(0, -0.08, 0)
	var q := SphereMesh.new()
	q.radius = 0.02
	q.height = 0.04
	q.radial_segments = 6
	q.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.68, 0.55, 0.28)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m
	_toz.mesh = q
	add_child(_toz)

func _insanlar(rakipler: Array) -> void:
	sunucu = Karakter.new()
	sunucu.kur(Color("#c9a227"), Color("#2b2b33"), "fotr", 99)
	sunucu.position = Vector3(-en / 2 - 0.55, 0, 0.75)
	sunucu.rotation.y = 0.5
	add_child(sunucu)
	Modeller.kutu(sunucu, Vector3(0.18, 0.26, 0.02), Modeller.mat("#6b4a2a"), Vector3(-0.25, 1.0, 0.16))
	gorevli = Karakter.new()
	gorevli.kur(Color("#2f5d8a"), Color("#2f5d8a"), "kasket", 98)
	gorevli.position = Vector3(en / 2 + 0.75, 0, 0.9)
	gorevli.rotation.y = -0.7
	add_child(gorevli)
	# Rakipler iki kanatta durur: deponun ağzı açık kalmalı.
	var k0 := en * 0.5
	var yerler := [Vector3(-k0 - 0.2, 0, 1.5), Vector3(-k0 - 0.3, 0, 2.7), Vector3(k0 + 0.3, 0, 2.7), Vector3(k0 + 0.2, 0, 1.5)]
	for i in rakipler.size():
		var v: Dictionary = rakipler[i]
		var k := Karakter.new()
		k.kur(Color(v.ust), Color(v.alt), v.aksesuar, v.ad.hash())
		var p: Vector3 = yerler[i % 4]
		k.position = p
		k.rotation.y = atan2(-p.x, -boy / 2 - p.z)
		add_child(k)
		karakterler.append(k)

## Kepengi açar: görevli gelir, kilidi çıkarır, kepenk yükselir.
func kapiyi_ac() -> void:
	if acik or _aciliyor:
		return
	_aciliyor = true
	gorevli.yuru(Vector3(en * 0.34, 0, 0.55))
	var t := create_tween()
	t.tween_interval(1.4)
	t.tween_callback(func():
		gorevli.rotation.y = PI
		gorevli.oyna("gosterme")
		Ses.cal("kilit"))
	t.tween_interval(0.7)
	t.tween_property(_kilit, "position", Vector3(en * 0.32, 0.9, 0.25), 0.35)
	t.tween_callback(func():
		_kilit.visible = false
		Ses.cal("kepenk")
		_toz.emitting = true
		gorevli.yuru(Vector3(en / 2 + 0.6, 0, 0.7)))
	t.tween_method(_kepenk_ayarla, 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_acildi)
	set_meta("tween", t)

## Sinematik geçilirse oyun durumu aynı sonuca varır.
func atla() -> void:
	if acik:
		return
	if has_meta("tween"):
		get_meta("tween").kill()
	_kilit.visible = false
	_kepenk_ayarla(1.0)
	gorevli.position = Vector3(en / 2 + 0.6, 0, 0.7)
	gorevli._hedef = null
	_acildi()

func _acildi() -> void:
	if acik:
		return
	acik = true
	_aciliyor = false
	gorevli.rotation.y = -0.7
	for k in karakterler:
		k.rotation.y = atan2(-k.position.x, -boy / 2 - k.position.z)
	kepenk_acildi.emit()

func kapali_hemen() -> void:
	_kepenk_ayarla(0.0)

func acik_hemen() -> void:
	_kilit.visible = false
	_kepenk_ayarla(1.0)
	acik = true

## Dilimler yukarı kayar ve tambura sarılır.
func _kepenk_ayarla(v: float) -> void:
	_acilis = v
	var n := _dilimler.size()
	for i in n:
		var y := (i + 0.5) * YUKSEK / n + v * YUKSEK * 0.97
		var d: Node3D = _dilimler[i]
		d.visible = y < YUKSEK - 0.01
		d.position.y = y
	_ic_isik.light_energy = v * (0.8 if boy < 3.0 else 1.1)
