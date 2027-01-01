class_name AracModeli
## Beyaz ticari araç. sinif büyüdükçe kasa uzar. Ön yüz +X.

static func kur(sinif: int = 0, logo: bool = true) -> Node3D:
	var n := Node3D.new()
	var boya := Modeller.mat("#e7e8e4", 0.35, 0.15, "pas", 0.7)
	var koyu := Modeller.mat("#22252a", 0.6)
	var cam := Modeller.mat("#1c3140", 0.05, 0.5)
	var lastik := Modeller.mat("#121214", 0.9)
	var jant := Modeller.mat("#a9aeb5", 0.3, 0.8)
	var uz: float = 2.1 + sinif * 0.4
	var on := uz * 0.5
	# Kabin
	Modeller.kutu(n, Vector3(1.25, 0.62, 1.72), boya, Vector3(on + 0.62, 0.86, 0))
	Modeller.kutu(n, Vector3(0.95, 0.62, 1.66), boya, Vector3(on + 0.5, 1.46, 0))
	Modeller.kutu(n, Vector3(0.05, 0.46, 1.5), cam, Vector3(on + 0.99, 1.47, 0), Vector3(0, 0, 0.18))
	for z in [-0.835, 0.835]:
		Modeller.kutu(n, Vector3(0.66, 0.4, 0.02), cam, Vector3(on + 0.52, 1.5, z))
		Modeller.kutu(n, Vector3(0.012, 1.1, 0.012), koyu, Vector3(on + 0.1, 1.15, z * 1.035))
		Modeller.kutu(n, Vector3(0.14, 0.03, 0.03), koyu, Vector3(on + 0.22, 1.1, z * 1.045))
		Modeller.kutu(n, Vector3(0.08, 0.2, 0.14), koyu, Vector3(on + 1.05, 1.32, z * 1.16))
	Modeller.kutu(n, Vector3(0.14, 0.2, 1.76), koyu, Vector3(on + 1.28, 0.6, 0))
	for z in [-0.6, 0.6]:
		Modeller.kutu(n, Vector3(0.04, 0.13, 0.28), Modeller.isik_mat("#fff3c9", 0.5), Vector3(on + 1.26, 0.92, z))
		Modeller.kutu(n, Vector3(0.04, 0.17, 0.12), Modeller.isik_mat("#c4231c", 0.5), Vector3(-on - 0.02, 0.86, z * 1.36))
	Modeller.kutu(n, Vector3(0.02, 0.18, 0.7), koyu, Vector3(on + 1.26, 0.9, 0))
	# Kasa
	Modeller.kutu(n, Vector3(uz, 0.1, 1.72), boya, Vector3(0, 0.66, 0))
	for z in [-0.83, 0.83]:
		Modeller.kutu(n, Vector3(uz, 0.38, 0.06), boya, Vector3(0, 0.9, z))
	Modeller.kutu(n, Vector3(0.06, 0.38, 1.72), boya, Vector3(-on, 0.9, 0))
	Modeller.kutu(n, Vector3(uz - 0.1, 0.02, 1.56), Modeller.mat("#6a5238", 0.9, 0.0, "ahsap", 1.5), Vector3(0, 0.72, 0))
	if sinif >= 2:
		Modeller.kutu(n, Vector3(uz, 1.0, 1.72), boya, Vector3(0, 1.58, 0))
	Modeller.kutu(n, Vector3(uz + 1.3, 0.16, 1.0), koyu, Vector3(0.6, 0.52, 0))
	for x in [-on + 0.45, on + 0.6]:
		for z in [-0.8, 0.8]:
			Modeller.silindir(n, 0.34, 0.24, lastik, Vector3(x, 0.34, z), Vector3(PI / 2, 0, 0))
			Modeller.silindir(n, 0.19, 0.255, jant, Vector3(x, 0.34, z), Vector3(PI / 2, 0, 0))
			Modeller.silindir(n, 0.06, 0.27, koyu, Vector3(x, 0.34, z), Vector3(PI / 2, 0, 0))
	# Plaka ve logo
	var p := Label3D.new()
	p.text = "01 DA 047"
	p.font_size = 48
	p.pixel_size = 0.002
	p.modulate = Color("#111111")
	p.outline_size = 22
	p.outline_modulate = Color.WHITE
	p.position = Vector3(-on - 0.05, 0.66, 0)
	p.rotation.y = -PI / 2
	n.add_child(p)
	if logo:
		for z in [-0.87, 0.87]:
			var s := Sprite3D.new()
			s.texture = load("res://depo_v1/marka/logo.png")
			s.pixel_size = 0.62 / s.texture.get_width()
			s.position = Vector3(on + 0.62, 0.86, z)
			s.rotation.y = 0.0 if z > 0 else PI
			n.add_child(s)
	return n
