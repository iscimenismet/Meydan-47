extends SceneTree
## Polis (Bell 429) ve askeri (S70) helikopter GLB'lerini res://model/*.res ağlarına çevirir.
## Burun -Z'ye döner, ana rotor mili z = 0'a oturur; rotorlar kendi ekseni başlangıçta olacak biçimde ayrılır.
## Gövde boyaması doku olarak kalır (model/*_boyaN.res), öteki parçalar köşe rengidir.
##   godot --headless -s ../kaynak/model/heli_cevir.gd

const MODEL := [["polis", "polis_heli.glb", 1.1], ["askeri", "askeri_heli.glb", .9]]
var don: Transform3D

func _initialize():
	for q in MODEL:
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		var yol: String = ProjectSettings.globalize_path("res://").path_join("../kaynak/model/" + q[1])
		assert(doc.append_from_file(yol, st) == OK)
		var kok: Node = doc.generate_scene(st)
		var ana := _bul(kok, "MainRotor")
		var kuyruk := _bul(kok, "TailRotor")
		don = Transform3D.IDENTITY
		var mil := _kutu(ana).get_center()
		don = Transform3D(Basis(Vector3.UP, -PI / 2).scaled(Vector3.ONE * q[2])) * Transform3D(Basis.IDENTITY, Vector3(-mil.x, 0, -mil.z))
		var r := _kutu(ana).get_center()
		r.y = _kutu(ana).position.y
		var doku: Array = []
		for p in [["govde", kok, [ana, kuyruk], Vector3.ZERO], ["rotor", ana, [], r], ["kuyruk", kuyruk, [], _kutu(kuyruk).get_center()]]:
			var yuzey := {}      # doku -> SurfaceTool; dokusuzlar null altında
			for m in _aglar(p[1], p[2], []): _ekle(yuzey, m, p[3])
			var ag := ArrayMesh.new()
			var n := 0
			for d in yuzey:
				yuzey[d].index()
				yuzey[d].commit(ag)
				var ad := "duz"
				if d != null:
					ad = "boya%d" % doku.size()
					doku.append(d)
					var img: Image = d.get_image()
					if img.is_compressed(): img.decompress()
					if q[0] == "polis": _arma(img, Vector2i(1787, 468), 104)
					img.resize(1024, 256, Image.INTERPOLATE_LANCZOS)
					img.generate_mipmaps()
					ResourceSaver.save(ImageTexture.create_from_image(img), "res://model/%s_%s.res" % [q[0], ad], ResourceSaver.FLAG_COMPRESS)
				ag.surface_set_name(ag.get_surface_count() - 1, ad)
				n += ag.surface_get_array_index_len(ag.get_surface_count() - 1) / 3
			ResourceSaver.save(ag, "res://model/%s_%s.res" % [q[0], p[0]], ResourceSaver.FLAG_COMPRESS)
			print(q[0], " ", p[0], " ucgen=", n, " yer=", p[3], " kutu=", _kutu(p[1]))
		kok.free()
	quit()

## Modeldeki amblem yerine oyunun kurgusal arması: altın halka içinde sekiz köşeli yıldız.
func _arma(img: Image, o: Vector2i, r: int) -> void:
	var lacivert := Color("14285c")
	var altin := Color("e0ab35")
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var p := Vector2(x, y)
			var u := p.length() / r
			if u > 1.0: continue
			var c := Color.WHITE if u > .93 else (altin if u > .84 else lacivert)
			var q := p.rotated(PI / 4)
			var yildiz := maxf(absf(p.x), absf(p.y)) < r * .46 or maxf(absf(q.x), absf(q.y)) < r * .46
			if yildiz: c = altin
			if u < .27: c = Color.WHITE
			if u < .17: c = lacivert
			img.set_pixel(o.x + x, o.y + y, c)

func _bul(n: Node, ad: String) -> Node:
	if n.name == ad: return n
	for c in n.get_children():
		var r := _bul(c, ad)
		if r != null: return r
	return null

func _yer(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != null:
		if n is Node3D: t = n.transform * t
		n = n.get_parent()
	return don * t

func _aglar(n: Node, haric: Array, l: Array) -> Array:
	if n in haric: return l
	if n is ImporterMeshInstance3D or n is MeshInstance3D: l.append(n)
	for c in n.get_children(): _aglar(c, haric, l)
	return l

func _kutu(n: Node) -> AABB:
	var k := AABB()
	var ilk := true
	for m in _aglar(n, [], []):
		var a: Mesh = m.mesh.get_mesh() if m is ImporterMeshInstance3D else m.mesh
		var b: AABB = _yer(m) * a.get_aabb()
		k = b if ilk else k.merge(b)
		ilk = false
	return k

func _ekle(yuzey: Dictionary, m: Node, merkez: Vector3) -> void:
	var a: Mesh = m.mesh.get_mesh() if m is ImporterMeshInstance3D else m.mesh
	var t := _yer(m)
	var nb := t.basis.orthonormalized()
	for y in a.get_surface_count():
		var d := a.surface_get_arrays(y)
		var mat: BaseMaterial3D = m.mesh.get_surface_material(y) if m is ImporterMeshInstance3D else a.surface_get_material(y)
		var doku: Texture2D = mat.albedo_texture
		if not yuzey.has(doku):
			yuzey[doku] = SurfaceTool.new()
			yuzey[doku].begin(Mesh.PRIMITIVE_TRIANGLES)
		var s: SurfaceTool = yuzey[doku]
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = d[Mesh.ARRAY_NORMAL]
		var idx = d[Mesh.ARRAY_INDEX]
		if idx == null or idx.is_empty(): idx = range(v.size())
		var c := mat.albedo_color
		for i in idx:
			if doku != null: s.set_uv(d[Mesh.ARRAY_TEX_UV][i])
			else: s.set_color(Color(c.r, c.g, c.b))
			s.set_normal((nb * nr[i]).normalized())
			s.add_vertex(t * v[i] - merkez)
