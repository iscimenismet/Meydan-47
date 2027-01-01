class_name Modeller
## Ortak malzemeler, ilkel şekiller ve eşya modelleri. Paketteki GLB'ler doğrudan kullanılır,
## kalan eşyalar parçalı olarak koddan kurulur. Her modelin kökü zemin ortasındadır.

static var _mat: Dictionary = {}
static var _doku: Dictionary = {}
static var _mesh: Dictionary = {}

static func doku(tur: String) -> ImageTexture:
	if _doku.has(tur):
		return _doku[tur]
	var n := FastNoiseLite.new()
	n.seed = tur.hash() % 100000
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new()
	r.seed = n.seed
	for y in 256:
		for x in 256:
			var v := 1.0
			match tur:
				"beton":
					n.frequency = 0.03
					v = 0.86 + n.get_noise_2d(x, y) * 0.22 + r.randf() * 0.08
				"asfalt":
					v = 0.72 + r.randf() * 0.4
				"ahsap":
					n.frequency = 0.02
					v = 0.86 + sin(y * 0.35 + n.get_noise_2d(x * 0.4, y * 3.0) * 7.0) * 0.1 + r.randf() * 0.05
				"karton":
					n.frequency = 0.015
					v = 0.9 + n.get_noise_2d(x, y) * 0.16 + r.randf() * 0.07
				"pas":
					n.frequency = 0.022
					v = 0.95 + minf(0.0, n.get_noise_2d(x, y)) * 0.5 + r.randf() * 0.04
				"kumas":
					v = 0.88 + ((x % 4 < 2) as int) * 0.07 + ((y % 4 < 2) as int) * 0.05
			v = clampf(v, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	# Beton çatlakları.
	if tur == "beton":
		for c in 7:
			var p := Vector2(r.randf() * 256, r.randf() * 256)
			var yon := r.randf() * TAU
			for i in 70:
				yon += r.randf_range(-0.5, 0.5)
				p += Vector2.from_angle(yon)
				img.set_pixel(posmod(int(p.x), 256), posmod(int(p.y), 256), Color(0.52, 0.52, 0.52))
	img.generate_mipmaps()
	_doku[tur] = ImageTexture.create_from_image(img)
	return _doku[tur]

static func mat(renk, puruz: float = 0.7, metal: float = 0.0, dk: String = "", olcek: float = 1.0) -> StandardMaterial3D:
	var c: Color = renk if renk is Color else Color(renk)
	var k := "%s|%.2f|%.2f|%s|%.2f" % [c.to_html(), puruz, metal, dk, olcek]
	if not _mat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = puruz
		m.metallic = metal
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if dk != "":
			m.albedo_texture = doku(dk)
			m.uv1_triplanar = true
			m.uv1_world_triplanar = false
			m.uv1_scale = Vector3.ONE * olcek
		_mat[k] = m
	return _mat[k]

static func isik_mat(renk, guc: float = 1.5) -> StandardMaterial3D:
	var k := "isik|%s|%.1f" % [str(renk), guc]
	if not _mat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(renk)
		m.emission_enabled = true
		m.emission = Color(renk)
		m.emission_energy_multiplier = guc
		_mat[k] = m
	return _mat[k]

static func _ekle(ust: Node3D, mesh: Mesh, m: Material, poz: Vector3, don: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = poz
	mi.rotation = don
	ust.add_child(mi)
	return mi

static func kutu(ust: Node3D, boyut: Vector3, m: Material, poz: Vector3, don: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var k := "k%s" % boyut
	if not _mesh.has(k):
		var b := BoxMesh.new()
		b.size = boyut
		_mesh[k] = b
	return _ekle(ust, _mesh[k], m, poz, don)

static func silindir(ust: Node3D, r: float, h: float, m: Material, poz: Vector3, don: Vector3 = Vector3.ZERO, r_ust: float = -1.0) -> MeshInstance3D:
	var k := "s%.3f,%.3f,%.3f" % [r, h, r_ust]
	if not _mesh.has(k):
		var c := CylinderMesh.new()
		c.bottom_radius = r
		c.top_radius = r if r_ust < 0.0 else r_ust
		c.height = h
		c.radial_segments = 20
		c.rings = 1
		_mesh[k] = c
	return _ekle(ust, _mesh[k], m, poz, don)

static func kure(ust: Node3D, r: float, m: Material, poz: Vector3, olcek: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var k := "q%.3f" % r
	if not _mesh.has(k):
		var s := SphereMesh.new()
		s.radius = r
		s.height = r * 2.0
		s.radial_segments = 16
		s.rings = 8
		_mesh[k] = s
	var mi := _ekle(ust, _mesh[k], m, poz)
	mi.scale = olcek
	return mi

static func halka(ust: Node3D, r: float, kalin: float, m: Material, poz: Vector3, don: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var k := "t%.3f,%.3f" % [r, kalin]
	if not _mesh.has(k):
		var t := TorusMesh.new()
		t.inner_radius = r - kalin
		t.outer_radius = r + kalin
		t.rings = 24
		t.ring_segments = 8
		_mesh[k] = t
	return _ekle(ust, _mesh[k], m, poz, don)

## Modelin yerel sınır kutusu.
static func sinir(n: Node3D) -> AABB:
	var sonuc := [AABB(), false]
	_sinir(n, Transform3D.IDENTITY, sonuc)
	return sonuc[0]

static func _sinir(n: Node, t: Transform3D, sonuc: Array) -> void:
	if n is MeshInstance3D and n.mesh:
		var a: AABB = t * n.mesh.get_aabb()
		sonuc[0] = a if not sonuc[1] else sonuc[0].merge(a)
		sonuc[1] = true
	for c in n.get_children():
		if c is Node3D:
			_sinir(c, t * c.transform, sonuc)

static func glb(id: String) -> Node3D:
	return load("res://depo_v1/modeller/%s.glb" % id).instantiate()

static func konteyner(tip: String) -> Node3D:
	return glb(tip)

## Konteyneri paket notlarındaki menteşe düğümleriyle açar.
static func ac(n: Node3D, sure: float = 0.4) -> void:
	var sira := ["Tape", "FlapY-1", "FlapY1", "FlapX-1", "FlapX1", "Lid", "Door", "Drawer0", "Drawer1", "Drawer2", "Cover"]
	var gecikme := 0.0
	for ad in sira:
		var p := n.find_child(ad, true, false) as Node3D
		if p == null:
			continue
		if ad == "Tape":
			p.visible = false
			continue
		var ozellik := "rotation_degrees:x"
		var hedef := -102.0
		if ad == "Door":
			ozellik = "rotation_degrees:y"
		elif ad.begins_with("Drawer"):
			ozellik = "position:z"
			hedef = 0.27
		elif ad.begins_with("Flap"):
			var s := -1.0 if "-1" in ad else 1.0
			hedef = -121.0 * s
			if "X" in ad:
				ozellik = "rotation_degrees:z"
		var t := p.create_tween()
		t.tween_interval(gecikme)
		t.tween_property(p, ozellik, hedef, sure).set_trans(Tween.TRANS_SINE)
		gecikme += sure * 0.35

static func esya(o: Dictionary) -> Node3D:
	var e := Veri.esya(o.tip)
	var model: String = e.model
	var n: Node3D
	if model.begins_with("glb:"):
		n = glb(model.substr(4))
	else:
		n = Node3D.new()
		_kur(n, model, Color(e.renk))
	# Hurda eşya gözle de yıpranmış görünür.
	if float(o.get("kon", 1.0)) < 0.35 and not o.get("temiz", false):
		var leke := mat(Color(0.25, 0.17, 0.1, 0.42), 1.0, 0.0, "pas", 3.0)
		_kir(n, leke)
	return n

static func _kir(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		n.material_overlay = m
	for c in n.get_children():
		_kir(c, m)

static func _kur(n: Node3D, model: String, c: Color) -> void:
	var ana := mat(c, 0.55)
	var ahsap := mat(c, 0.6, 0.0, "ahsap", 1.6)
	var kumas := mat(c, 0.95, 0.0, "kumas", 6.0)
	var koyu := mat("#16181c", 0.5)
	var celik := mat("#aeb4bb", 0.3, 0.8)
	var altin := mat("#d9a93f", 0.28, 0.85)
	var lastik := mat("#141416", 0.9)
	var X := Vector3(PI / 2, 0, 0)
	var Z := Vector3(0, 0, PI / 2)
	var V := func(x, y, z): return Vector3(x, y, z)
	match model:
		"ekran":
			kutu(n, V.call(0.92, 0.55, 0.05), ana, V.call(0, 0.37, 0))
			kutu(n, V.call(0.88, 0.5, 0.01), mat("#0a1622", 0.08, 0.3), V.call(0, 0.375, 0.028))
			kutu(n, V.call(0.06, 0.09, 0.04), koyu, V.call(0, 0.06, 0))
			kutu(n, V.call(0.36, 0.02, 0.2), koyu, V.call(0, 0.01, 0))
		"laptop":
			kutu(n, V.call(0.36, 0.022, 0.25), ana, V.call(0, 0.011, 0))
			kutu(n, V.call(0.32, 0.004, 0.13), koyu, V.call(0, 0.024, -0.035))
			kutu(n, V.call(0.36, 0.24, 0.012), ana, V.call(0, 0.135, -0.155), V.call(-0.28, 0, 0))
			kutu(n, V.call(0.33, 0.21, 0.002), mat("#101c2c", 0.1), V.call(0, 0.137, -0.147), V.call(-0.28, 0, 0))
		"kutu_cihaz":
			kutu(n, V.call(0.24, 0.46, 0.44), ana, V.call(0, 0.25, 0))
			kutu(n, V.call(0.2, 0.4, 0.01), koyu, V.call(0, 0.25, 0.224))
			for i in 5:
				kutu(n, V.call(0.14, 0.008, 0.005), celik, V.call(0, 0.13 + i * 0.022, 0.231))
			silindir(n, 0.018, 0.012, isik_mat("#37d67a"), V.call(0.06, 0.4, 0.232), X)
			for x in [-0.09, 0.09]:
				kutu(n, V.call(0.04, 0.02, 0.4), lastik, V.call(x, 0.01, 0))
		"konsol":
			kutu(n, V.call(0.32, 0.07, 0.24), ana, V.call(0, 0.035, 0))
			kutu(n, V.call(0.2, 0.012, 0.07), koyu, V.call(0, 0.076, -0.04))
			for x in [-0.09, 0.09]:
				silindir(n, 0.018, 0.015, mat("#c0392b"), V.call(x, 0.075, 0.07))
				kutu(n, V.call(0.11, 0.025, 0.07), koyu, V.call(x, 0.014, 0.19))
		"telefon":
			kutu(n, V.call(0.06, 0.018, 0.13), ana, V.call(0, 0.009, 0))
			kutu(n, V.call(0.046, 0.003, 0.045), mat("#86a88a", 0.2), V.call(0, 0.019, -0.028))
			for i in 12:
				kutu(n, V.call(0.012, 0.004, 0.011), celik, V.call(-0.015 + (i % 3) * 0.015, 0.019, 0.01 + int(i / 3) * 0.015))
		"hoparlor":
			kutu(n, V.call(0.3, 0.52, 0.26), ahsap, V.call(0, 0.26, 0))
			for p in [[0.17, 0.095], [0.38, 0.045]]:
				silindir(n, p[1], 0.02, koyu, V.call(0, p[0], 0.132), X)
				halka(n, p[1], 0.008, celik, V.call(0, p[0], 0.142), X)
		"teleskop":
			for i in 3:
				var a := i * TAU / 3.0
				kutu(n, V.call(0.025, 0.86, 0.025), koyu, V.call(sin(a) * 0.17, 0.4, cos(a) * 0.17), V.call(-cos(a) * 0.4, 0, sin(a) * 0.4))
			silindir(n, 0.075, 0.72, ana, V.call(0, 0.9, 0), V.call(1.0, 0, 0))
			silindir(n, 0.088, 0.06, koyu, V.call(0, 1.09, 0.3), V.call(1.0, 0, 0))
			silindir(n, 0.022, 0.12, altin, V.call(0.07, 0.78, -0.22), V.call(1.0, 0, 0))
		"koltuk":
			kutu(n, V.call(1.5, 0.26, 0.72), ana, V.call(0, 0.24, 0))
			kutu(n, V.call(1.5, 0.55, 0.2), ana, V.call(0, 0.62, -0.29), V.call(-0.1, 0, 0))
			for x in [-0.82, 0.82]:
				kutu(n, V.call(0.18, 0.42, 0.74), ana, V.call(x, 0.4, 0))
				silindir(n, 0.1, 0.74, ana, V.call(x, 0.61, 0), X)
			for x in [-0.36, 0.36]:
				kutu(n, V.call(0.7, 0.13, 0.54), ana, V.call(x, 0.43, 0.06))
			for x in [-0.8, 0.8]:
				for z in [-0.3, 0.3]:
					silindir(n, 0.035, 0.11, mat("#3a2312"), V.call(x, 0.055, z))
		"sandalye":
			kutu(n, V.call(0.44, 0.05, 0.44), ahsap, V.call(0, 0.46, 0))
			for x in [-0.19, 0.19]:
				for z in [-0.19, 0.19]:
					kutu(n, V.call(0.045, 0.46, 0.045), ahsap, V.call(x, 0.23, z))
				kutu(n, V.call(0.045, 0.5, 0.045), ahsap, V.call(x, 0.72, -0.19))
			for y in [0.72, 0.9]:
				kutu(n, V.call(0.4, 0.09, 0.025), ahsap, V.call(0, y, -0.2))
		"masa":
			kutu(n, V.call(1.25, 0.06, 0.65), ahsap, V.call(0, 0.75, 0))
			for x in [-0.56, 0.56]:
				for z in [-0.27, 0.27]:
					kutu(n, V.call(0.07, 0.72, 0.07), ahsap, V.call(x, 0.36, z))
			kutu(n, V.call(0.42, 0.16, 0.6), ahsap, V.call(0.3, 0.64, 0))
			silindir(n, 0.022, 0.03, altin, V.call(0.3, 0.64, 0.315), X)
		"sehpa":
			silindir(n, 0.38, 0.045, ahsap, V.call(0, 0.42, 0))
			silindir(n, 0.055, 0.38, ahsap, V.call(0, 0.22, 0))
			silindir(n, 0.22, 0.035, ahsap, V.call(0, 0.018, 0))
		"kitaplik":
			for x in [-0.42, 0.42]:
				kutu(n, V.call(0.04, 1.6, 0.3), ahsap, V.call(x, 0.8, 0))
			kutu(n, V.call(0.88, 1.6, 0.02), ahsap, V.call(0, 0.8, -0.14))
			var renkler := ["#7d2a2a", "#2a4d6e", "#3c5c3a", "#b58a3a", "#4a3560"]
			for i in 5:
				var y := 0.03 + i * 0.39
				kutu(n, V.call(0.82, 0.035, 0.28), ahsap, V.call(0, y, 0))
				if i < 4:
					var x := -0.37
					var j := i * 3
					while x < 0.2:
						var w := 0.035 + (j * 7 % 4) * 0.008
						var h := 0.22 + (j * 5 % 3) * 0.04
						kutu(n, V.call(w, h, 0.19), mat(renkler[j % 5]), V.call(x + w / 2, y + h / 2 + 0.018, 0))
						x += w + 0.006
						j += 1
		"ayna":
			halka(n, 0.33, 0.04, altin, V.call(0, 1.05, 0), X)
			silindir(n, 0.31, 0.015, mat("#cfe3ea", 0.03, 0.9), V.call(0, 1.05, -0.01), X)
			for x in [-0.4, 0.4]:
				kutu(n, V.call(0.05, 1.1, 0.05), ahsap, V.call(x, 0.57, 0))
				kutu(n, V.call(0.07, 0.05, 0.42), ahsap, V.call(x, 0.025, 0))
		"dolap_beyaz":
			kutu(n, V.call(0.64, 1.7, 0.6), mat(c, 0.25, 0.2), V.call(0, 0.87, 0))
			kutu(n, V.call(0.65, 0.012, 0.605), koyu, V.call(0, 1.18, 0))
			for y in [1.4, 0.85]:
				kutu(n, V.call(0.03, 0.3, 0.035), celik, V.call(-0.24, y, 0.32))
			kutu(n, V.call(0.6, 0.03, 0.56), lastik, V.call(0, 0.015, 0))
		"camasir":
			kutu(n, V.call(0.6, 0.84, 0.55), mat(c, 0.28, 0.15), V.call(0, 0.43, 0))
			halka(n, 0.17, 0.035, celik, V.call(0, 0.4, 0.28), X)
			silindir(n, 0.15, 0.02, mat("#2b4658", 0.05, 0.4), V.call(0, 0.4, 0.278), X)
			silindir(n, 0.04, 0.03, celik, V.call(0.18, 0.76, 0.29), X)
			kutu(n, V.call(0.2, 0.07, 0.01), koyu, V.call(-0.12, 0.76, 0.28))
		"firin":
			kutu(n, V.call(0.48, 0.3, 0.34), ana, V.call(0, 0.17, 0))
			kutu(n, V.call(0.3, 0.21, 0.01), mat("#231a14", 0.05, 0.4), V.call(-0.06, 0.17, 0.174))
			kutu(n, V.call(0.28, 0.018, 0.025), celik, V.call(-0.06, 0.29, 0.19))
			for i in 3:
				silindir(n, 0.022, 0.025, celik, V.call(0.17, 0.25 - i * 0.075, 0.18), X)
		"supurge":
			kure(n, 0.17, ana, V.call(0, 0.17, 0), V.call(1.0, 0.85, 1.35))
			for x in [-0.16, 0.16]:
				silindir(n, 0.07, 0.035, lastik, V.call(x, 0.075, -0.12), Z)
			halka(n, 0.16, 0.022, koyu, V.call(0.05, 0.31, 0.05), V.call(0.4, 0, 0.2))
			silindir(n, 0.018, 0.75, celik, V.call(0.26, 0.38, 0.1), V.call(0, 0, -0.25))
		"dikis":
			kutu(n, V.call(0.5, 0.05, 0.22), mat("#7a4e2c", 0.6, 0.0, "ahsap", 2.0), V.call(0, 0.025, 0))
			kutu(n, V.call(0.4, 0.05, 0.13), ana, V.call(0, 0.075, 0))
			kutu(n, V.call(0.09, 0.2, 0.11), ana, V.call(0.15, 0.2, 0))
			kutu(n, V.call(0.36, 0.08, 0.1), ana, V.call(0.01, 0.31, 0))
			kutu(n, V.call(0.06, 0.1, 0.07), ana, V.call(-0.15, 0.24, 0))
			silindir(n, 0.004, 0.09, celik, V.call(-0.15, 0.145, 0))
			halka(n, 0.062, 0.012, altin, V.call(0.215, 0.27, 0), Z)
			kutu(n, V.call(0.2, 0.012, 0.002), altin, V.call(0.0, 0.31, 0.052))
		"semaver":
			var b := mat(c, 0.25, 0.85)
			silindir(n, 0.1, 0.03, b, V.call(0, 0.015, 0))
			silindir(n, 0.045, 0.07, b, V.call(0, 0.06, 0))
			kure(n, 0.13, b, V.call(0, 0.21, 0), V.call(1.0, 1.15, 1.0))
			silindir(n, 0.07, 0.07, b, V.call(0, 0.37, 0), Vector3.ZERO, 0.04)
			kure(n, 0.055, mat("#e9e3d2", 0.2), V.call(0, 0.46, 0), V.call(1.0, 0.8, 1.0))
			silindir(n, 0.012, 0.09, b, V.call(0, 0.17, 0.16), X)
			for x in [-0.15, 0.15]:
				halka(n, 0.045, 0.008, b, V.call(x, 0.24, 0), X)
		"hali":
			var h := mat(c, 0.98, 0.0, "kumas", 5.0)
			silindir(n, 0.13, 1.25, h, V.call(0, 0.13, 0), Z)
			for x in [-0.45, -0.3, 0.3, 0.45]:
				silindir(n, 0.133, 0.05, mat("#d9b26a", 0.95, 0.0, "kumas", 5.0), V.call(x, 0.13, 0), Z)
			for x in [-0.627, 0.627]:
				halka(n, 0.07, 0.012, mat("#1f3552"), V.call(x, 0.13, 0), Z)
		"tencere":
			var t := mat(c, 0.22, 0.85)
			var y := 0.0
			for r in [0.17, 0.14, 0.11]:
				silindir(n, r, 0.11, t, V.call(0, y + 0.055, 0))
				halka(n, r, 0.007, t, V.call(0, y + 0.11, 0))
				for x in [-r - 0.015, r + 0.015]:
					kutu(n, V.call(0.035, 0.018, 0.07), koyu, V.call(x, y + 0.08, 0))
				y += 0.115
			kure(n, 0.025, koyu, V.call(0, y + 0.015, 0))
		"avize":
			silindir(n, 0.16, 0.03, altin, V.call(0, 0.015, 0))
			silindir(n, 0.018, 0.4, altin, V.call(0, 0.22, 0))
			halka(n, 0.22, 0.012, altin, V.call(0, 0.2, 0))
			for i in 8:
				var a := i * TAU / 8.0
				var p := Vector3(cos(a) * 0.22, 0.24, sin(a) * 0.22)
				silindir(n, 0.014, 0.08, mat("#f3ead0"), p)
				kure(n, 0.022, mat("#cfe8f5", 0.05, 0.6), p - V.call(0, 0.11, 0), V.call(1.0, 1.7, 1.0))
		"lamba":
			silindir(n, 0.09, 0.025, ana, V.call(0, 0.012, 0))
			silindir(n, 0.012, 0.3, altin, V.call(0, 0.17, 0))
			silindir(n, 0.13, 0.13, mat("#e9dcb8", 0.9, 0.0, "kumas", 6.0), V.call(0, 0.36, 0), Vector3.ZERO, 0.07)
		"vazo":
			var v := mat(c, 0.15, 0.25)
			silindir(n, 0.08, 0.02, altin, V.call(0, 0.01, 0))
			kure(n, 0.14, v, V.call(0, 0.17, 0), V.call(1.0, 1.15, 1.0))
			silindir(n, 0.045, 0.13, v, V.call(0, 0.37, 0))
			silindir(n, 0.045, 0.04, v, V.call(0, 0.45, 0), Vector3.ZERO, 0.075)
			for y in [0.17, 0.31]:
				halka(n, 0.141 if y < 0.2 else 0.052, 0.007, altin, V.call(0, y, 0))
		"tablo":
			kutu(n, V.call(0.74, 0.56, 0.035), mat("#b58a2e", 0.35, 0.6), V.call(0, 0.29, 0), V.call(-0.08, 0, 0))
			kutu(n, V.call(0.62, 0.44, 0.012), mat(c, 0.6, 0.0, "pas", 4.0), V.call(0, 0.292, 0.022), V.call(-0.08, 0, 0))
			kutu(n, V.call(0.62, 0.15, 0.002), mat(c.darkened(0.45), 0.7), V.call(0, 0.155, 0.04), V.call(-0.08, 0, 0))
			silindir(n, 0.05, 0.004, mat("#e8c25a", 0.6), V.call(0.14, 0.38, 0.026), X)
		"daktilo":
			kutu(n, V.call(0.38, 0.1, 0.32), ana, V.call(0, 0.05, 0))
			kutu(n, V.call(0.4, 0.07, 0.14), ana, V.call(0, 0.13, -0.08))
			silindir(n, 0.03, 0.48, koyu, V.call(0, 0.19, -0.11), Z)
			kutu(n, V.call(0.24, 0.17, 0.003), mat("#f4eeda", 0.9), V.call(0, 0.27, -0.14), V.call(-0.2, 0, 0))
			for i in 30:
				silindir(n, 0.011, 0.012, celik, V.call(-0.14 + (i % 10) * 0.031, 0.108 - int(i / 10) * 0.006, 0.05 + int(i / 10) * 0.038))
		"kolye":
			kutu(n, V.call(0.2, 0.025, 0.2), mat("#3a1420", 0.95, 0.0, "kumas", 8.0), V.call(0, 0.012, 0))
			var a := mat(c, 0.2, 0.9)
			for i in 30:
				var t := i * TAU / 30.0
				kure(n, 0.006, a, V.call(cos(t) * 0.062, 0.03, sin(t) * 0.07))
			kure(n, 0.018, a, V.call(0, 0.034, 0.085), V.call(1.0, 0.5, 1.3))
		"yuzuk":
			kutu(n, V.call(0.08, 0.04, 0.08), mat("#1c2440", 0.9, 0.0, "kumas", 8.0), V.call(0, 0.02, 0))
			halka(n, 0.018, 0.005, mat(c, 0.18, 0.95), V.call(0, 0.058, 0), X)
			kure(n, 0.009, mat("#dff6ff", 0.02, 0.7), V.call(0, 0.08, 0))
		"bros":
			kutu(n, V.call(0.1, 0.02, 0.1), mat("#181820", 0.9), V.call(0, 0.01, 0))
			kure(n, 0.022, mat(c, 0.05, 0.5), V.call(0, 0.03, 0), V.call(1.0, 0.6, 1.3))
			for i in 10:
				var t := i * TAU / 10.0
				kure(n, 0.007, altin, V.call(cos(t) * 0.031, 0.028, sin(t) * 0.037))
		"jant":
			for i in 4:
				var x := -0.39 + i * 0.26
				silindir(n, 0.22, 0.12, ana, V.call(x, 0.22, 0), Z)
				silindir(n, 0.17, 0.125, mat("#30343a", 0.4, 0.6), V.call(x, 0.22, 0), Z)
				silindir(n, 0.05, 0.14, ana, V.call(x, 0.22, 0), Z)
				for j in 5:
					kutu(n, V.call(0.132, 0.32, 0.035), ana, V.call(x, 0.22, 0), V.call(j * TAU / 10.0, 0, 0))
		"lastik":
			for i in 4:
				halka(n, 0.21, 0.08, lastik, V.call(0, 0.085 + i * 0.165, 0))
				silindir(n, 0.12, 0.03, koyu, V.call(0, 0.085 + i * 0.165, 0))
		"motor":
			kutu(n, V.call(0.55, 0.3, 0.38), mat(c, 0.55, 0.75, "pas", 3.0), V.call(0, 0.22, 0))
			kutu(n, V.call(0.5, 0.12, 0.24), celik, V.call(0, 0.43, 0))
			for i in 4:
				silindir(n, 0.04, 0.07, koyu, V.call(-0.18 + i * 0.12, 0.52, 0))
				silindir(n, 0.025, 0.2, mat("#7a4a2a", 0.6, 0.6, "pas", 5.0), V.call(-0.18 + i * 0.12, 0.28, 0.22), V.call(0.7, 0, 0))
			silindir(n, 0.13, 0.05, koyu, V.call(0.31, 0.2, 0), Z)
			for x in [-0.2, 0.2]:
				kutu(n, V.call(0.08, 0.08, 0.42), koyu, V.call(x, 0.04, 0))
		"aku":
			kutu(n, V.call(0.26, 0.19, 0.17), ana, V.call(0, 0.095, 0))
			for x in [-0.08, 0.08]:
				silindir(n, 0.018, 0.04, mat("#c0392b") if x > 0 else celik, V.call(x, 0.21, 0))
			kutu(n, V.call(0.18, 0.08, 0.004), mat("#d9a520"), V.call(0, 0.1, 0.087))
		"motosiklet":
			for x in [-0.62, 0.62]:
				halka(n, 0.26, 0.065, lastik, V.call(x, 0.325, 0), X)
				silindir(n, 0.17, 0.06, celik, V.call(x, 0.325, 0), X)
			kutu(n, V.call(0.44, 0.28, 0.2), mat("#4a4f57", 0.5, 0.7, "pas", 3.0), V.call(0.02, 0.38, 0))
			kure(n, 0.17, mat(c, 0.25, 0.4), V.call(0.14, 0.64, 0), V.call(1.6, 0.9, 1.0))
			kutu(n, V.call(0.46, 0.1, 0.2), lastik, V.call(-0.27, 0.66, 0))
			kutu(n, V.call(0.35, 0.06, 0.22), mat(c, 0.25, 0.4), V.call(-0.62, 0.62, 0))
			silindir(n, 0.028, 0.75, celik, V.call(0.52, 0.64, 0), V.call(0, 0, 0.42))
			silindir(n, 0.018, 0.5, koyu, V.call(0.38, 0.98, 0), X)
			kure(n, 0.085, isik_mat("#fff1c4", 0.25), V.call(0.5, 0.86, 0))
			silindir(n, 0.035, 0.8, celik, V.call(-0.3, 0.28, 0.13), Z)
		"araba":
			kutu(n, V.call(0.24, 0.05, 0.11), mat(c, 0.2, 0.4), V.call(0, 0.05, 0))
			kutu(n, V.call(0.12, 0.05, 0.1), mat(c, 0.2, 0.4), V.call(-0.01, 0.1, 0))
			kutu(n, V.call(0.125, 0.035, 0.102), mat("#9fd3ea", 0.05, 0.4), V.call(-0.01, 0.103, 0))
			for x in [-0.075, 0.075]:
				for z in [-0.058, 0.058]:
					silindir(n, 0.03, 0.02, lastik, V.call(x, 0.03, z), X)
					silindir(n, 0.012, 0.022, celik, V.call(x, 0.03, z), X)
		"robot":
			kutu(n, V.call(0.14, 0.16, 0.1), mat(c, 0.3, 0.75), V.call(0, 0.17, 0))
			kutu(n, V.call(0.11, 0.09, 0.09), mat(c, 0.3, 0.75), V.call(0, 0.3, 0))
			for x in [-0.025, 0.025]:
				kure(n, 0.012, isik_mat("#ff5a4a", 1.0), V.call(x, 0.31, 0.047))
			for x in [-0.045, 0.045]:
				kutu(n, V.call(0.045, 0.09, 0.07), mat("#b03a2e", 0.4, 0.4), V.call(x, 0.045, 0))
				kutu(n, V.call(0.035, 0.14, 0.04), celik, V.call(x * 2.2, 0.16, 0))
			silindir(n, 0.004, 0.06, celik, V.call(0, 0.37, 0))
			kure(n, 0.012, altin, V.call(0, 0.405, 0))
		"bebek":
			silindir(n, 0.11, 0.2, mat(c, 0.95, 0.0, "kumas", 7.0), V.call(0, 0.1, 0), Vector3.ZERO, 0.04)
			kure(n, 0.065, mat("#f3d9c8", 0.25), V.call(0, 0.27, 0))
			kure(n, 0.072, mat("#6b3a1c", 0.8), V.call(0, 0.29, -0.015))
			for x in [-0.022, 0.022]:
				kure(n, 0.008, mat("#1d3550", 0.1), V.call(x, 0.275, 0.06))
		"tren":
			for i in 3:
				var x := -0.22 + i * 0.22
				var g := mat(c if i != 1 else Color("#8c2f2a"), 0.3, 0.4)
				kutu(n, V.call(0.19, 0.08, 0.1), g, V.call(x, 0.09, 0))
				if i == 2:
					silindir(n, 0.022, 0.07, koyu, V.call(x + 0.05, 0.165, 0))
					kutu(n, V.call(0.07, 0.07, 0.1), g, V.call(x - 0.06, 0.165, 0))
				for dx in [-0.055, 0.055]:
					for z in [-0.055, 0.055]:
						silindir(n, 0.028, 0.012, koyu, V.call(x + dx, 0.045, z), X)
			for z in [-0.045, 0.045]:
				kutu(n, V.call(0.72, 0.012, 0.012), celik, V.call(0, 0.012, z))
		"plak":
			kutu(n, V.call(0.36, 0.2, 0.34), mat("#6b4a2a", 0.8, 0.0, "ahsap", 2.0), V.call(0, 0.1, 0))
			var renkler := ["#b23a3a", "#2c6b74", "#d9a23a", "#43306b", "#222222"]
			for i in 12:
				kutu(n, V.call(0.022, 0.31, 0.31), mat(renkler[i % 5]), V.call(-0.15 + i * 0.027, 0.19, 0), V.call(0, 0, -0.08 if i > 7 else 0.03))
		"para":
			kutu(n, V.call(0.3, 0.03, 0.22), mat("#233524", 0.95, 0.0, "kumas", 7.0), V.call(0, 0.015, 0))
			for i in 12:
				var p := Vector3(-0.1 + (i % 4) * 0.066, 0.034, -0.065 + int(i / 4) * 0.065)
				silindir(n, 0.026, 0.008, mat(c if i % 3 else Color("#b8bcc2"), 0.35, 0.85, "pas", 8.0), p)
		"kitap":
			kutu(n, V.call(0.23, 0.035, 0.31), mat(c, 0.6), V.call(0, 0.0175, 0))
			kutu(n, V.call(0.215, 0.025, 0.3), mat("#efe6cc", 0.9), V.call(0.012, 0.0175, 0))
			kutu(n, V.call(0.23, 0.004, 0.31), mat(c, 0.55, 0.0, "pas", 5.0), V.call(0, 0.037, 0))
			kutu(n, V.call(0.14, 0.002, 0.07), altin, V.call(0, 0.04, -0.07))
		"forma":
			kutu(n, V.call(0.42, 0.5, 0.03), mat("#3a2a1c", 0.5), V.call(0, 0.26, 0), V.call(-0.1, 0, 0))
			kutu(n, V.call(0.2, 0.32, 0.012), kumas, V.call(0, 0.24, 0.024), V.call(-0.1, 0, 0))
			for x in [-0.13, 0.13]:
				kutu(n, V.call(0.1, 0.09, 0.012), kumas, V.call(x, 0.35, 0.013), V.call(-0.1, 0, x * 3.5))
			kutu(n, V.call(0.07, 0.11, 0.002), mat("#f2f2f2"), V.call(0, 0.25, 0.034), V.call(-0.1, 0, 0))
		"gitar", "baglama":
			var saz := model == "baglama"
			var g := mat(c, 0.25, 0.1, "ahsap", 2.0)
			silindir(n, 0.18, 0.09, g, V.call(0, 0.19, 0), X)
			if not saz:
				silindir(n, 0.135, 0.09, g, V.call(0, 0.43, 0), X)
				silindir(n, 0.055, 0.092, koyu, V.call(0, 0.32, 0.002), X)
			else:
				silindir(n, 0.035, 0.092, koyu, V.call(0, 0.22, 0.002), X)
			var boy := 0.72 if saz else 0.5
			kutu(n, V.call(0.04 if saz else 0.055, boy, 0.03), mat("#3a2414", 0.4), V.call(0, 0.34 + boy / 2, 0.02))
			kutu(n, V.call(0.075, 0.13, 0.035), g, V.call(0, 0.36 + boy + 0.05, 0.02))
			for i in 3:
				kutu(n, V.call(0.002, boy + 0.22, 0.002), celik, V.call(-0.012 + i * 0.012, 0.14 + (boy + 0.22) / 2, 0.052))
			kutu(n, V.call(0.09, 0.022, 0.015), koyu, V.call(0, 0.12, 0.052))
		"matkap":
			silindir(n, 0.055, 0.24, ana, V.call(0, 0.19, 0), Z)
			silindir(n, 0.03, 0.05, celik, V.call(0.14, 0.19, 0), Z)
			silindir(n, 0.008, 0.09, celik, V.call(0.2, 0.19, 0), Z)
			kutu(n, V.call(0.06, 0.13, 0.05), koyu, V.call(-0.04, 0.11, 0), V.call(0, 0, -0.25))
			kutu(n, V.call(0.11, 0.06, 0.08), koyu, V.call(-0.065, 0.03, 0))
		"kompresor":
			silindir(n, 0.19, 0.7, mat(c, 0.35, 0.4), V.call(0, 0.28, 0), Z)
			for x in [-0.35, 0.35]:
				kure(n, 0.19, mat(c, 0.35, 0.4), V.call(x, 0.28, 0), V.call(0.45, 1.0, 1.0))
				silindir(n, 0.07, 0.06, lastik, V.call(x * 0.8, 0.07, 0.16), X)
			kutu(n, V.call(0.3, 0.17, 0.22), koyu, V.call(-0.08, 0.54, 0))
			halka(n, 0.09, 0.02, celik, V.call(0.2, 0.55, 0), Z)
			silindir(n, 0.04, 0.03, mat("#e8e8e8"), V.call(0.08, 0.53, 0.13), X)
		"bisiklet":
			var k := mat(c, 0.25, 0.5)
			for x in [-0.5, 0.5]:
				halka(n, 0.31, 0.022, lastik, V.call(x, 0.332, 0), X)
				halka(n, 0.28, 0.007, celik, V.call(x, 0.332, 0), X)
				for j in 4:
					silindir(n, 0.003, 0.56, celik, V.call(x, 0.332, 0), V.call(0, 0, j * PI / 4.0))
			var boru := func(a: Vector3, b: Vector3):
				var yon := b - a
				silindir(n, 0.018, yon.length(), k, (a + b) * 0.5, Vector3(0, 0, -atan2(yon.x, yon.y)))
			boru.call(V.call(-0.5, 0.33, 0), V.call(-0.05, 0.3, 0))
			boru.call(V.call(-0.5, 0.33, 0), V.call(-0.18, 0.72, 0))
			boru.call(V.call(-0.05, 0.3, 0), V.call(-0.2, 0.76, 0))
			boru.call(V.call(-0.05, 0.3, 0), V.call(0.34, 0.7, 0))
			boru.call(V.call(-0.18, 0.72, 0), V.call(0.34, 0.72, 0))
			boru.call(V.call(0.5, 0.33, 0), V.call(0.33, 0.82, 0))
			kutu(n, V.call(0.2, 0.04, 0.09), koyu, V.call(-0.22, 0.79, 0))
			silindir(n, 0.016, 0.4, koyu, V.call(0.33, 0.84, 0), X)
			silindir(n, 0.07, 0.04, celik, V.call(-0.05, 0.3, 0), X)
		"dambil":
			for z in [-0.13, 0.13]:
				silindir(n, 0.022, 0.34, celik, V.call(0, 0.1, z), Z)
				for x in [-0.14, 0.14]:
					silindir(n, 0.1, 0.045, ana, V.call(x, 0.1, z), Z)
					silindir(n, 0.07, 0.04, ana, V.call(x * 1.3, 0.1, z), Z)
		"mont":
			kutu(n, V.call(0.48, 0.09, 0.38), mat(c, 0.45, 0.1, "pas", 6.0), V.call(0, 0.045, 0))
			kutu(n, V.call(0.12, 0.05, 0.36), ana, V.call(-0.18, 0.11, 0.01), V.call(0, 0.2, 0))
			kutu(n, V.call(0.12, 0.05, 0.36), ana, V.call(0.18, 0.11, 0.01), V.call(0, -0.2, 0))
			kutu(n, V.call(0.2, 0.04, 0.07), koyu, V.call(0, 0.105, -0.14))
			kutu(n, V.call(0.008, 0.005, 0.34), celik, V.call(0, 0.093, 0.01))
		"canta":
			var k := mat(c, 0.35, 0.0, "pas", 7.0)
			kutu(n, V.call(0.34, 0.22, 0.14), k, V.call(0, 0.11, 0))
			kutu(n, V.call(0.35, 0.09, 0.15), ana, V.call(0, 0.19, 0))
			kutu(n, V.call(0.04, 0.035, 0.008), altin, V.call(0, 0.15, 0.078))
			halka(n, 0.09, 0.012, ana, V.call(0, 0.235, 0), X)
		"sapka":
			silindir(n, 0.16, 0.012, ana, V.call(0, 0.006, 0))
			silindir(n, 0.095, 0.11, ana, V.call(0, 0.066, 0), Vector3.ZERO, 0.08)
			silindir(n, 0.097, 0.025, koyu, V.call(0, 0.028, 0))
		"tas":
			silindir(n, 0.1, 0.02, mat("#5a3a22", 0.6, 0.0, "ahsap", 3.0), V.call(0, 0.01, 0))
			var t := mat(c, 0.35, 0.65, "pas", 5.0)
			kure(n, 0.08, t, V.call(0, 0.08, 0), V.call(1.2, 0.85, 1.0))
			kure(n, 0.045, t, V.call(0.06, 0.1, 0.02))
			kure(n, 0.035, t, V.call(-0.05, 0.12, 0.03))
		"kilic":
			kutu(n, V.call(0.62, 0.022, 0.05), mat("#c9ced4", 0.18, 0.95), V.call(0.06, 0.08, 0), V.call(0, 0, 0.06))
			kutu(n, V.call(0.02, 0.05, 0.12), altin, V.call(-0.26, 0.062, 0))
			kutu(n, V.call(0.16, 0.035, 0.045), mat(c, 0.2, 0.2), V.call(-0.35, 0.056, 0))
			for x in [-0.25, 0.25]:
				kutu(n, V.call(0.05, 0.06, 0.1), mat("#4a2a18", 0.6, 0.0, "ahsap", 3.0), V.call(x, 0.03, 0))
		_:
			kutu(n, V.call(0.3, 0.3, 0.3), ana, V.call(0, 0.15, 0))
