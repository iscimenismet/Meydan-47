class_name KarIzi
extends Node3D
## Karda yürüyenlerin ayak izi, koşanın botundan kalkan kar ve soğukta görünen nefes.

const EN_COK := 900

var _mm: MultiMesh
var _sira := 0
var _son := {}          # kişi sözlüğü yerine kimliği: son iz yeri ve hangi ayak
var _nefes := 0.0

func _init() -> void:
	var m := QuadMesh.new()
	m.size = Vector2(.17, .32)
	m.orientation = PlaneMesh.FACE_Y
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.27, .36, .5, .42)
	m.material = mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = m
	_mm.instance_count = EN_COK
	_mm.visible_instance_count = 0
	_mm.custom_aabb = AABB(Vector3(-200, -2, -200), Vector3(400, 30, 400))
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

## kisiler: [kimlik, yer, zemin yüksekliği]
func adim(l: Array, efekt, dt: float) -> void:
	_nefes -= dt
	var nefes := _nefes <= 0
	if nefes: _nefes = .7
	for x in l:
		var p: Vector2 = x[1]
		var v = _son.get(x[0])
		if v == null:
			_son[x[0]] = [p, false]
			continue
		var d: Vector2 = p - v[0]
		var u := d.length()
		if u < .55:
			if nefes and randf() < .12: efekt.at("duman", Vector3(p.x, x[2] + 1.55, p.y), Vector3(0, .3, 0), .9, .08, .34, Color(1, 1, 1, .3), 0, 0, .5, .3)
			continue
		v[0] = p
		if u > 3.0: continue
		v[1] = not v[1]
		var yan := d.orthogonal().normalized() * (.13 if v[1] else -.13)
		_mm.set_instance_transform(_sira, Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(p.x + yan.x, x[2] + .09, p.y + yan.y)))
		_sira = (_sira + 1) % EN_COK
		_mm.visible_instance_count = mini(EN_COK, maxi(_mm.visible_instance_count, _sira if _sira > 0 else EN_COK))
		if u > .66 or randf() < .14: efekt.at("duman", Vector3(p.x, x[2] + .15, p.y), Vector3(-d.x * .5, .7, -d.y * .5), .55, .1, .45, Color(.95, .97, 1.0, .5), 0, -1.0, .4, .4)
