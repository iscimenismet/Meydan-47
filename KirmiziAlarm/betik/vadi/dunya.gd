extends Node3D
## Vadi 47 sahnesi: yerlesim.json, zemin yüksekliği, engeller, kapılar, ışık.

const Yol := preload("res://betik/vadi/yol.gd")
const Ayar := preload("res://betik/vadi/ayar.gd")

var ag := Yol.new()
var gunes: DirectionalLight3D
var cevre: Environment
var kapilar: Array = []          # [kuzey(z=-36), güney(z=36)]: {dugum, acik, z}
var lambalar: MeshInstance3D
var _lamba_isik: Array = []
var _zemin: TriangleMesh

func model(yol: String) -> Node3D:
	return load("res://vadi/%s" % yol).instantiate()

func yukseklik(x: float, z: float) -> float:
	var r := _zemin.intersect_ray(Vector3(x, 90, z), Vector3.DOWN)
	return r.position.y if r else 0.0

func kur() -> void:
	_isik()
	var liste = JSON.parse_string(FileAccess.get_file_as_string("res://vadi/yerlesim.json"))
	var toplu := {}
	for x in liste:
		var yol: String = x.file
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(x.yaw)), Vector3(x.position[0], x.position[1], x.position[2]))
		var tur := yol.get_file().get_basename()
		if tur in ["Cam1", "Duvar", "Lamba", "Siper", "Kasa", "Varil", "Platform"]:
			# çamlar uzaklıkla gizlenebilsin diye dört parçaya bölünür
			var anahtar := yol + ("|%d%d" % [int(t.origin.x > 0), int(t.origin.z > 0)] if tur == "Cam1" else "|")
			toplu.get_or_add(anahtar, []).append(t)
			continue
		var d := model(yol)
		d.transform = t
		add_child(d)
		if tur == "Vadi":
			var mi: MeshInstance3D = d.find_children("*", "MeshInstance3D", true, false)[0]
			_zemin = mi.mesh.generate_triangle_mesh()
		elif tur == "Giris":
			var o: AnimationPlayer = d.find_children("*", "AnimationPlayer", true, false)[0]
			kapilar.append({"oynatici": o, "acik": false, "z": t.origin.z})
		elif tur == "Bayrak":
			var o: AnimationPlayer = d.find_children("*", "AnimationPlayer", true, false)[0]
			o.get_animation("Wind").loop_mode = Animation.LOOP_LINEAR
			o.play("Wind")
		elif yol.begins_with("Bina/"):
			ag.engel(_rect(d).grow(0.3), true)
		elif tur == "Kule":
			ag.engel(_rect(d).grow(0.2))
		elif tur == "Role":
			ag.engel(_rect(d).grow(0.2))
	kapilar.sort_custom(func(a, b): return a.z < b.z)
	for anahtar in toplu:
		_toplu(anahtar.get_slice("|", 0), toplu[anahtar])
	for i in 2:
		_kapi_engeli(i)

func _rect(d: Node3D) -> Rect2:
	var kutu := AABB()
	var ilk := true
	for m in d.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = m.global_transform * m.get_aabb()
		kutu = a if ilk else kutu.merge(a)
		ilk = false
	return Rect2(kutu.position.x, kutu.position.z, kutu.size.x, kutu.size.z)

func _toplu(yol: String, yerler: Array) -> void:
	var ornek := model(yol)
	add_child(ornek)
	var tur := yol.get_file().get_basename()
	var parcalar := ornek.find_children("*", "MeshInstance3D", true, false)
	var kutu := AABB()
	for i in parcalar.size():
		var a: AABB = parcalar[i].global_transform * parcalar[i].get_aabb()
		kutu = a if i == 0 else kutu.merge(a)
	if tur in ["Duvar", "Siper", "Kasa", "Varil"]:
		for t in yerler:
			var a: AABB = t * kutu
			ag.engel(Rect2(a.position.x, a.position.z, a.size.x, a.size.z).grow(0.3 if tur == "Duvar" else 0.2), tur == "Duvar")
	elif tur == "Lamba":
		for t in yerler:
			ag.engel(Rect2(t.origin.x - 0.4, t.origin.z - 0.4, 0.8, 0.8))
	for p in parcalar:
		var cok := MultiMesh.new()
		cok.transform_format = MultiMesh.TRANSFORM_3D
		cok.mesh = p.mesh
		cok.instance_count = yerler.size()
		for i in yerler.size():
			cok.set_instance_transform(i, yerler[i] * p.global_transform)
		var m := MultiMeshInstance3D.new()
		m.multimesh = cok
		if tur == "Cam1":
			m.visibility_range_end = 190.0
		if tur in ["Cam1", "Platform", "Lamba"]:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	remove_child(ornek)
	ornek.free()

func kapi(i: int, ac: bool, aninda := false) -> void:
	var k: Dictionary = kapilar[i]
	if k.acik == ac:
		return
	k.acik = ac
	var o: AnimationPlayer = k.oynatici
	if ac:
		o.play("Open")
	else:
		o.play_backwards("Open")
	if aninda:
		o.advance(10.0)
	_kapi_engeli(i)

func _kapi_engeli(i: int) -> void:
	var z: float = kapilar[i].z
	var r: Array = [Rect2(-6.3, z - 1.0, 1.8, 2.0), Rect2(4.5, z - 1.0, 1.8, 2.0)] if kapilar[i].acik else [Rect2(-6.3, z - 1.0, 12.6, 2.0)]
	ag.gecici("kapi%d" % i, r, true)

func _isik() -> void:
	var gok := ProceduralSkyMaterial.new()
	gok.sky_top_color = Color(0.30, 0.45, 0.66)
	gok.sky_horizon_color = Color(0.72, 0.74, 0.76)
	gok.ground_horizon_color = Color(0.55, 0.53, 0.50)
	cevre = Environment.new()
	cevre.background_mode = Environment.BG_SKY
	cevre.sky = Sky.new()
	cevre.sky.sky_material = gok
	cevre.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	cevre.ambient_light_energy = 0.65
	cevre.tonemap_mode = Environment.TONE_MAPPER_ACES
	cevre.fog_enabled = true
	cevre.fog_light_color = Color(0.68, 0.72, 0.76)
	cevre.fog_density = 0.0016
	cevre.fog_sky_affect = 0.15
	var w := WorldEnvironment.new()
	w.environment = cevre
	add_child(w)
	gunes = DirectionalLight3D.new()
	gunes.rotation_degrees = Vector3(-44, -35, 0)
	gunes.light_color = Color(1.0, 0.94, 0.84)
	gunes.light_energy = 1.05
	gunes.shadow_enabled = true
	gunes.directional_shadow_max_distance = 55.0
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(gunes)

func enerji(var_mi: bool) -> void:
	gunes.light_energy = 1.05 if var_mi else 0.28
	cevre.ambient_light_energy = 0.65 if var_mi else 0.28
