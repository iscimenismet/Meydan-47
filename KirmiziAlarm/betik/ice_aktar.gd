@tool
extends EditorScenePostImport
## Doku takımlı malzemeleri ortak .tres dosyasına bağlar; düz renkli yüzeyleri
## köşe rengiyle tek yüzeyde birleştirir (çizim çağrısını azaltır).

func _post_import(sahne: Node) -> Object:
	for d in sahne.find_children("*", "MeshInstance3D", true, false):
		d.mesh = _birlestir(d.mesh)
	return sahne

func _duz_mu(m: Material) -> bool:
	return m is BaseMaterial3D and m.albedo_texture == null and not ResourceLoader.exists("res://malzeme/%s.tres" % m.resource_name) \
		and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not m.emission_enabled

func _birlestir(eski: Mesh) -> ArrayMesh:
	var yeni := ArrayMesh.new()
	var ortak: Array = []
	var ortak_bayrak := 0
	for i in eski.get_surface_count():
		var m := eski.surface_get_material(i)
		var a := eski.surface_get_arrays(i)
		var bayrak: int = eski.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		if not _duz_mu(m):
			var ozel := "res://malzeme/%s.tres" % m.resource_name if m.albedo_texture == null else ""
			yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, bayrak)
			yeni.surface_set_material(yeni.get_surface_count() - 1, load(ozel) if ResourceLoader.exists(ozel) else m)
			continue
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		var renk := PackedColorArray()
		renk.resize(n)
		renk.fill(m.albedo_color)
		a[Mesh.ARRAY_COLOR] = renk
		if a[Mesh.ARRAY_INDEX] == null:
			a[Mesh.ARRAY_INDEX] = PackedInt32Array(range(n))
		a[Mesh.ARRAY_TANGENT] = null
		a[Mesh.ARRAY_TEX_UV] = null
		a[Mesh.ARRAY_TEX_UV2] = null
		if ortak.is_empty():
			ortak = a
			ortak_bayrak = bayrak
			continue
		var kayma: int = ortak[Mesh.ARRAY_VERTEX].size()
		for j in Mesh.ARRAY_MAX:
			if ortak[j] == null:
				continue
			if j == Mesh.ARRAY_INDEX:
				var dizin: PackedInt32Array = a[j]
				for k in dizin.size():
					dizin[k] += kayma
				ortak[j].append_array(dizin)
			else:
				ortak[j].append_array(a[j])
	if not ortak.is_empty():
		var duz := StandardMaterial3D.new()
		duz.vertex_color_use_as_albedo = true
		duz.vertex_color_is_srgb = true
		duz.roughness = 0.75
		duz.cull_mode = BaseMaterial3D.CULL_DISABLED
		yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ortak, [], {}, ortak_bayrak)
		yeni.surface_set_material(yeni.get_surface_count() - 1, duz)
	return yeni
