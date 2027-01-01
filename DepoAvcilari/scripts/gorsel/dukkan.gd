class_name DukkanSahnesi
extends Node3D
## Oyuncunun dükkânı. Raflarda envanterdeki gerçek modeller durur.

var raf_dugumleri: Dictionary = {}  # uid -> Node3D
var musteri: Karakter
var _gecen: Array = []
var duvar_renkleri := ["#8a9a8c", "#b08a6a", "#7b8ba6", "#a8796f"]

func kur(envanter: Array, grafik: int, disaridan: bool = false) -> void:
	Ortam.kur(self, "Güneşli", grafik)
	var s := int(Oyun.d.dukkan)
	var en := 5.4 + s * 0.8
	var boy := 4.2
	var duvar := Modeller.mat(duvar_renkleri[int(Oyun.d.renk) % 4], 0.95, 0.0, "beton", 0.5)
	var zemin := Modeller.mat("#9b8d78" if s < 2 else "#b9b2a4", 0.8 if s == 0 else 0.35, 0.0, "beton", 0.8)
	Modeller.kutu(self, Vector3(en, 0.1, boy), zemin, Vector3(0, -0.05, -boy / 2))
	Modeller.kutu(self, Vector3(en, 3.0, 0.15), duvar, Vector3(0, 1.5, -boy - 0.07))
	for x in [-en / 2, en / 2]:
		Modeller.kutu(self, Vector3(0.15, 3.0, boy), duvar, Vector3(x, 1.5, -boy / 2))
		Modeller.kutu(self, Vector3(0.5, 3.0, 0.2), duvar, Vector3(x * 0.95, 1.5, 0))
	Modeller.kutu(self, Vector3(en + 0.3, 0.55, 0.25), duvar, Vector3(0, 3.05, 0))
	Modeller.kutu(self, Vector3(en * 0.82, 0.42, 0.08), Modeller.mat("#15303a", 0.5), Vector3(0, 3.1, 0.16))
	var tabela := Label3D.new()
	tabela.text = Oyun.d.dukkan_ad.to_upper()
	tabela.font_size = 120
	tabela.pixel_size = minf(0.0028, en * 0.75 / maxf(1.0, tabela.text.length() * 72.0))
	tabela.modulate = Color("#f5c86a")
	tabela.position = Vector3(0, 3.1, 0.22)
	add_child(tabela)
	Modeller.silindir(self, 0.1, en * 0.88, Modeller.mat("#55656f", 0.4, 0.6, "pas", 1.4), Vector3(0, 2.72, 0.02), Vector3(0, 0, PI / 2))
	# Kaldırım, yol
	Modeller.kutu(self, Vector3(30, 0.1, 2.2), Modeller.mat("#9c978d", 0.95, 0.0, "beton", 0.8), Vector3(0, -0.08, 1.1))
	Modeller.kutu(self, Vector3(30, 0.1, 12), Modeller.mat("#4a4c50", 0.95, 0.0, "asfalt", 0.8), Vector3(0, -0.14, 8.2))
	# Floresanlar
	for x in [-en / 4, en / 4]:
		Modeller.kutu(self, Vector3(0.14, 0.05, 1.5), Modeller.isik_mat("#eaf6ff", 1.6), Vector3(x, 2.9, -boy / 2))
		var l := OmniLight3D.new()
		l.position = Vector3(x, 2.5, -boy / 2)
		l.omni_range = 4.6
		l.light_energy = 0.55 + 0.08 * s
		l.light_color = Color("#f4f0e4")
		add_child(l)
	# Tezgâh
	var ahsap := Modeller.mat("#6f4a2c", 0.6, 0.0, "ahsap", 1.2)
	Modeller.kutu(self, Vector3(1.4, 0.06, 0.6), ahsap, Vector3(en / 2 - 1.05, 0.96, -1.0))
	Modeller.kutu(self, Vector3(1.3, 0.92, 0.5), Modeller.mat("#4c3320", 0.7, 0.0, "ahsap", 1.2), Vector3(en / 2 - 1.05, 0.47, -1.0))
	Modeller.kutu(self, Vector3(0.3, 0.2, 0.28), Modeller.mat("#2a2d33", 0.4, 0.3), Vector3(en / 2 - 0.7, 1.09, -1.0))
	# Saat, bitki
	Modeller.silindir(self, 0.22, 0.05, Modeller.mat("#efeadd", 0.4), Vector3(0, 2.4, -boy + 0.03), Vector3(PI / 2, 0, 0))
	Modeller.halka(self, 0.22, 0.02, Modeller.mat("#3a2a1a"), Vector3(0, 2.4, -boy + 0.06), Vector3(PI / 2, 0, 0))
	Modeller.kutu(self, Vector3(0.015, 0.15, 0.01), Modeller.mat("#111111"), Vector3(0, 2.46, -boy + 0.07))
	Modeller.silindir(self, 0.14, 0.28, Modeller.mat("#a2532f", 0.9), Vector3(-en / 2 + 0.35, 0.14, -0.4), Vector3.ZERO, 0.18)
	for i in 7:
		var a := i * 0.9
		Modeller.kure(self, 0.15, Modeller.mat("#3e7a45", 0.9), Vector3(-en / 2 + 0.35 + cos(a) * 0.1, 0.45 + i * 0.05, -0.4 + sin(a) * 0.1), Vector3(0.7, 1.2, 0.5))
	_esyalari_diz(envanter, en, boy)
	var a := AracModeli.kur(mini(int(Oyun.d.arac), 3))
	a.position = Vector3(-en / 2 - 0.4, -0.08, 3.4)
	a.rotation.y = 0.12
	add_child(a)
	if disaridan:
		for i in 2:
			var g := AracModeli.kur(i * 2, false)
			for m in g.find_children("*", "MeshInstance3D", true, false):
				pass
			g.position = Vector3(-14 - i * 11, -0.09, 7.5 + i * 2.0)
			g.scale = Vector3.ONE * 0.9
			add_child(g)
			_gecen.append(g)

func _process(dt: float) -> void:
	for i in _gecen.size():
		var g: Node3D = _gecen[i]
		g.position.x += dt * (2.6 + i)
		if g.position.x > 15.0:
			g.position.x = -15.0 - i * 6.0

func _esyalari_diz(envanter: Array, en: float, boy: float) -> void:
	var sirali: Array = envanter.duplicate()
	sirali.sort_custom(func(p, q): return int(Veri.esya(p.tip).hacim) < int(Veri.esya(q.tip).hacim))
	# Raflar arka duvarda; küçükler rafa, büyükler zemine.
	var raf_n := int((en - 0.3) / 1.3)
	var gozler: Array = []
	for i in raf_n:
		var x := -(raf_n - 1) * 0.65 + i * 1.3
		var raf := Modeller.glb("raf")
		raf.position = Vector3(x, 0, -boy + 0.3)
		add_child(raf)
		for kat in [2, 1, 3, 0]:
			gozler.append({"x0": x - 0.56, "x": x - 0.56, "x1": x + 0.56, "y": 0.145 + kat * 0.42, "z": -boy + 0.3})
	var zemin_x := -en / 2 + 0.75
	var zemin_z := -boy + 1.15
	for o in sirali:
		var n := Modeller.esya(o)
		var a := Modeller.sinir(n)
		var t := Node3D.new()
		add_child(t)
		var kondu := false
		var olcek := 1.0
		var yuk := a.size.y
		if yuk > 0.385:
			olcek = 0.385 / yuk
		if int(Veri.esya(o.tip).hacim) <= 2 and a.size.x * olcek < 1.0:
			for g in gozler:
				var w := a.size.x * olcek
				if g.x + w <= g.x1:
					t.position = Vector3(g.x + w / 2, g.y, g.z)
					g.x += w + 0.06
					t.scale = Vector3.ONE * olcek
					kondu = true
					break
		if not kondu:
			if zemin_x + a.size.x / 2 > en / 2 - 0.2:
				zemin_x = -en / 2 + 0.75
				zemin_z += 1.0
			t.position = Vector3(zemin_x, 0, minf(zemin_z, -1.4))
			zemin_x += a.size.x + 0.15
		var mz := a.get_center()
		n.position = Vector3(-mz.x, -a.position.y, -mz.z)
		t.add_child(n)
		t.set_meta("boyut", a.size * t.scale)
		raf_dugumleri[o.uid] = t

func musteri_getir(tohum: int) -> void:
	if musteri:
		musteri.queue_free()
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	musteri = Karakter.new()
	add_child(musteri)
	musteri.kur(Color.from_hsv(r.randf(), 0.5, 0.55), Color.from_hsv(r.randf(), 0.25, 0.3), ["", "kasket", "gozluk", "fotr"][r.randi() % 4], tohum)
	musteri.position = Vector3(-2.4, 0, 0.8)
	musteri.yuru(Vector3(0.7, 0, -0.75))

func musteri_gonder() -> void:
	if not musteri:
		return
	var m := musteri
	musteri = null
	m.yuru(Vector3(-3.4, 0, 1.0))
	var t := m.create_tween()
	t.tween_interval(3.6)
	t.tween_callback(m.queue_free)
