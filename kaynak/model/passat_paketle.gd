extends SceneTree
## passat_cevir.py çıktısını res://model/passat.res ağına yazar (yüzeyler: boya, cam, isik).
func _initialize():
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var m := ArrayMesh.new()
	for ad in ["boya", "cam", "isik"]:
		var q: Dictionary = d[ad]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in q.v.size():
			st.set_color(Color(q.c[i][0], q.c[i][1], q.c[i][2]))
			st.set_uv(Vector2(q.uv[i][0], q.uv[i][1]))
			st.set_uv2(Vector2(q.uv2[i][0], q.uv2[i][1]))
			st.set_normal(Vector3(q.n[i][0], q.n[i][1], q.n[i][2]))
			st.add_vertex(Vector3(q.v[i][0], q.v[i][1], q.v[i][2]))
		st.index()
		st.commit(m)
		m.surface_set_name(m.get_surface_count() - 1, ad)
	ResourceSaver.save(m, "res://model/passat.res", ResourceSaver.FLAG_COMPRESS)
	print("passat ", m.get_aabb())
	quit()
