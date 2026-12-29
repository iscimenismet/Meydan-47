extends SceneTree
## askeri_cevir.py çıktısını res://model/<ad>.res (ve varsa <ad>_kule.res) ağlarına yazar.
func _initialize():
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	for ad in d:
		for parca in d[ad]:
			var m := ArrayMesh.new()
			for yuzey in ["boya", "cam", "isik"]:
				var q: Dictionary = d[ad][parca][yuzey]
				if q.v.is_empty(): continue
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				for i in q.v.size():
					var c: Array = q.c[i]
					st.set_color(Color(c[0], c[1], c[2], c[3] if c.size() > 3 else 1.0))
					st.set_uv(Vector2(q.uv[i][0], q.uv[i][1]))
					st.set_uv2(Vector2(q.uv2[i][0], q.uv2[i][1]))
					st.set_normal(Vector3(q.n[i][0], q.n[i][1], q.n[i][2]))
					st.add_vertex(Vector3(q.v[i][0], q.v[i][1], q.v[i][2]))
				st.index()
				st.commit(m)
				m.surface_set_name(m.get_surface_count() - 1, yuzey)
			var isim: String = ad if parca == "govde" else ad + "_kule"
			ResourceSaver.save(m, "res://model/%s.res" % isim, ResourceSaver.FLAG_COMPRESS)
			print(isim, " ", m.get_aabb())
	quit()
