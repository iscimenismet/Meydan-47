extends Node3D
## Bina içi: üsten uzakta kurulan tek bir oda. Türe göre döşenir.

const Kisi := preload("res://betik/kisi.gd")
const MERKEZ := Vector3(400, 0, 0)

var tip := ""
var yari := Vector2(6, 5)            # odanın yarı genişliği (x, z)
var engeller: Array[Rect2] = []      # dünya x,z
var kisiler: Array = []
var masa := Vector3.ZERO             # etkileşim noktası (dünya)

func kur(bina_tipi: String) -> void:
	tip = bina_tipi
	position = MERKEZ
	if tip in ["Hangar", "Garaj", "Atolye", "Depo", "Itfaiye"]:
		yari = Vector2(9, 8)
	_kutu(Vector3(0, -0.1, 0), Vector3(yari.x * 2, 0.2, yari.y * 2), load("res://malzeme/cement.tres"))
	var duvar: Material = load("res://malzeme/olive.tres")
	_kutu(Vector3(0, 1.6, -yari.y - 0.1), Vector3(yari.x * 2, 3.2, 0.2), duvar)
	_kutu(Vector3(-yari.x - 0.1, 1.6, 0), Vector3(0.2, 3.2, yari.y * 2), duvar)
	_kutu(Vector3(yari.x + 0.1, 1.6, 0), Vector3(0.2, 3.2, yari.y * 2), duvar)
	var isik := OmniLight3D.new()
	isik.position = Vector3(0, 3.0, 0)
	isik.omni_range = 16.0
	isik.light_energy = 0.8
	add_child(isik)
	_yazi(Vector3(0, 2.5, -yari.y + 0.02), Oyun.BINA[tip][0].to_upper())
	masa = MERKEZ + Vector3(0, 0, -yari.y + 2.4)
	_dose()

func kapi() -> Vector3:
	return MERKEZ + Vector3(0, 0, yari.y - 0.8)

func _dose() -> void:
	match tip:
		"Komuta", "Muhabere", "Guvenlik":
			_esya("Masa", 0, -yari.y + 1.4, 0, true)
			_esya("Bilgisayar", 0, -yari.y + 1.4, 180, false, 0.80)
			_esya("Sandalye", 0, -yari.y + 0.7, 0)
			for x in [-3.5, 3.5]:
				_esya("Masa", x, -1.0, 90, true)
				_esya("Sandalye", x - signf(x) * 0.9, -1.0, signf(x) * 90)
				_esya("Telsiz", x, -1.0, 0, false, 0.80)
			_kisi("Nobetci", 3.5 + 0.8, -1.0, -90, "Idle")
			_kisi("Saglik" if tip == "Guvenlik" else "Sofor", -2.5, 1.5, 40, "Talk")
		"Kogus":
			for x in [-4.6, -2.3, 2.3, 4.6]:
				for z in [-3.4, -0.4]:
					_ranza(x, z)
			_kisi("Piyade", -1.0, -2.0, 90, "Talk")
			_kisi("Piyade", 0.4, -2.0, -90, "Idle")
		"Revir":
			for x in [-4.0, -1.5, 1.5, 4.0]:
				_esya("Sedye", x, -2.8, 90, true)
			_kisi("Saglik", -2.7, -2.0, 0, "Idle")
		"Yemekhane", "Kantin":
			for x in [-3.5, 0.0, 3.5]:
				for z in [-2.6, 0.6]:
					_esya("Masa", x, z, 0, true)
					_esya("Sandalye", x, z - 0.8, 0)
					_esya("Sandalye", x, z + 0.8, 180)
					_kisi("Piyade", x, z - 0.8, 0, "Seated")
		"Hangar", "Garaj", "Atolye", "Itfaiye", "Depo":
			for x in [-7.5, -6.3, 6.3, 7.5]:
				_esya("Kasa", x, -6.5, 0, true)
				_esya("Varil", x, -4.8, 0, true)
			_esya("Jenerator", 6.5, 2.0, -90, true)
			_esya("Palet", -6.5, 2.0, 0, true)
			_kisi("Teknisyen", 3.0, -3.0, 20, "Talk")
			_kisi("Muhendis", 4.0, -2.0, -140, "Idle")
		_:
			for x in [-3.5, 3.5]:
				_esya("Bank", x, -1.0, 90, true)
			_kisi("Nobetci", 2.0, -2.5, -20, "Idle")

func _esya(ad: String, x: float, z: float, yaw: float, engel := false, y := 0.0) -> void:
	var d: Node3D = load("res://model/Donati/%s.glb" % ad).instantiate()
	d.position = Vector3(x, y, z)
	d.rotation_degrees.y = yaw
	add_child(d)
	if engel:
		engeller.append(Rect2(MERKEZ.x + x - 0.6, MERKEZ.z + z - 0.5, 1.2, 1.0))

func _ranza(x: float, z: float) -> void:
	var metal: Material = load("res://malzeme/olive.tres")
	var bez: Material = load("res://malzeme/cloth.tres")
	for y in [0.45, 1.5]:
		_kutu(Vector3(x, y, z), Vector3(0.95, 0.08, 2.0), metal)
		_kutu(Vector3(x, y + 0.12, z), Vector3(0.88, 0.16, 1.9), bez)
	for dx in [-0.45, 0.45]:
		for dz in [-0.97, 0.97]:
			_kutu(Vector3(x + dx, 0.9, z + dz), Vector3(0.07, 1.8, 0.07), metal)
	engeller.append(Rect2(MERKEZ.x + x - 0.6, MERKEZ.z + z - 1.1, 1.2, 2.2))

func _kisi(model: String, x: float, z: float, yaw: float, klip: String) -> void:
	var p = Kisi.new()
	add_child(p)
	p.kur(load("res://model/Karakter/%s.glb" % model).instantiate(),
		load("res://model/Karakter/Piyade_yakin.glb").instantiate() if model == "Piyade" else null)
	p.position = Vector3(x, 0, z)
	p.rotation_degrees.y = yaw
	p.oyna(klip)
	kisiler.append(p)

func _kutu(yer: Vector3, olcu: Vector3, malzeme: Material) -> void:
	var m := MeshInstance3D.new()
	var k := BoxMesh.new()
	k.size = olcu
	k.material = malzeme
	m.mesh = k
	m.position = yer
	add_child(m)

func _yazi(yer: Vector3, metin: String) -> void:
	var l := Label3D.new()
	l.text = metin
	l.position = yer
	l.font_size = 64
	l.pixel_size = 0.005
	add_child(l)
