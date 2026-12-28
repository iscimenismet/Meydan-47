extends SceneTree
func _initialize(): _g.call_deferred()
func _g():
	var O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false
	for id in Array(OS.get_cmdline_user_args()[0].split(",")).map(func(x): return int(x)):
			O.k.kalite = 1; load("res://betik/doga.gd").sade = false
			seed(5); var r = O.yeni_satir(id); r.yontem = "calm"; r.birim = O.veri.ihbar[id].fleet.duplicate()
			var s = load("res://betik/saha.gd").new(); root.add_child(s); O.saha_ihbari = r; s.kur_ihbar(r)
			var c := Camera3D.new(); c.fov = 38; root.add_child(c); c.make_current(); c.look_at_from_position(Vector3(0, 62, 34), Vector3(0, 0, -20))
			for k in 900: s.adimla(.0333)
			if s.yangin != null: s.yangin.sondur()
			for k in 90: s.adimla(.0333)
			for k in 5: s.ciz(); await process_frame
			var t := Time.get_ticks_usec(); for k in 90: s.adimla(.0333)
			var ad := (Time.get_ticks_usec() - t) / 90000.0
			t = Time.get_ticks_usec(); for k in 30: s.ciz()
			var ci := (Time.get_ticks_usec() - t) / 30000.0
			await process_frame; await RenderingServer.frame_post_draw
			print("HIZ id=", id, " adim_ms=", snappedf(ad, .01), " ciz_ms=", snappedf(ci, .01), " ucgen=", RenderingServer.get_rendering_info(1), " cizim=", RenderingServer.get_rendering_info(2), " alev=", s.yangin.yanan().size() if s.yangin != null else 0)
			c.free(); s.free()
	quit()
