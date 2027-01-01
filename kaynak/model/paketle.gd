extends SceneTree
## cevir.py çıktısını res://model/*.res ağlarına yazar.
func _initialize():
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	for ad in d:
		var q: Dictionary = d[ad]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in q.v.size():
			st.set_color(Color(q.c[i][0], q.c[i][1], q.c[i][2]))
			st.set_normal(Vector3(q.n[i][0], q.n[i][1], q.n[i][2]))
			st.add_vertex(Vector3(q.v[i][0], q.v[i][1], q.v[i][2]))
		for i in q.i: st.add_index(int(i))
		var m := st.commit()
		ResourceSaver.save(m, "res://model/%s.res" % ad, ResourceSaver.FLAG_COMPRESS)
		print(ad, " ucgen=", q.i.size() / 3)
	quit()
