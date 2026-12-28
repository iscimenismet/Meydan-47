extends SceneTree
# Gerçek dokunuşla baştan sona oynayan oyuncu: -- tohum adim acik(0/1) dikey(0/1) onek
var O; var ana; var gor := {}; var iz := []; var kir := {}
func _initialize(): _g.call_deferred()
func yaz(b) -> String:
	var s: String = b.text
	for x in b.find_children("*", "Label", true, false): s += " " + x.text
	return s.strip_edges().replace("\n", " ").left(60)
func dugme(n: Node, l: Array) -> void:
	for c in n.get_children():
		if c is BaseButton and c.is_visible_in_tree() and not c.disabled: l.append(c)
		dugme(c, l)
func bas(p: Vector2) -> void:
	for d in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d
		e.position = root.get_final_transform() * p; e.global_position = e.position
		Input.parse_input_event(e); await process_frame
func kare(ad): 
	if OS.get_environment("KARE") == "": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s_%s.jpg" % [OS.get_cmdline_user_args()[4], ad], .85)
func denetle(yer: String) -> void:
	var ek := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for n in root.find_children("*", "Control", true, false):
		if not n.is_visible_in_tree(): continue
		var r: Rect2 = n.get_global_rect(); var k := ""
		var kaydir := false; var u = n.get_parent()
		while u: 
			if u is ScrollContainer: kaydir = true
			u = u.get_parent()
		if n is BaseButton:
			if not kaydir and not ek.grow(1).encloses(r): k = "TASMA dugme %s %s" % [yaz(n), r]
			elif r.size.y < 30 or r.size.x < 30: k = "KUCUK dugme %s %s" % [yaz(n), r.size]
			if n is Button and n.text != "" and n.get_theme_font("font").get_string_size(n.text, 0, -1, n.get_theme_font_size("font_size")).x > r.size.x + 1 and n.autowrap_mode == 0: k = "SIGMAZ %s %.0f" % [yaz(n), r.size.x]
		elif n is Label and n.text != "" and not kaydir and not ek.grow(2).encloses(r) and n.get_line_count() > 0: k = "TASMA yazi %s %s" % [n.text.left(40), r]
		if k != "" and not kir.has(k.left(40)): kir[k.left(40)] = 1; print("BULGU [", yer, "] ", k)
func _g():
	var a = OS.get_cmdline_user_args(); O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false
	seed(int(a[0]))
	ana = load("res://ana.tscn").instantiate(); root.add_child(ana); ana.telefon = true
	for i in 5: await process_frame
	ana._boyut(); ana.goster("karakol"); ana.set("_resim_dur", true)
	for i in 5: await process_frame
	if OS.get_environment("KARE") == "": RenderingServer.render_loop_enabled = false; Engine.time_scale = 6.0
	var t0 := Time.get_ticks_msec()
	var son := ""; var takili := 0; var kn := 0
	for n in int(a[1]):
		if Time.get_ticks_msec() - t0 > 65000: break
		var yer: String = ana.ekran + ("/pencere" if ana.pencere_acik() else "") + ("/sinema" if ana.sinema else "")
		var l := []; dugme(ana.pencere_kat if ana.pencere_acik() else ana, l)
		l = l.filter(func(b): return root.get_visible_rect().has_point(b.get_global_rect().get_center()))
		denetle(yer)
		if l.is_empty() and not ana.sinema:
			takili += 1
			if takili == 40: print("TAKILDI ", yer, " ", iz.slice(-6)); await kare("tak%d" % n); break
		else: takili = 0
		var imza := yer + str(l.map(yaz))
		if not gor.has(imza) and kn < 40 and yer.get_slice("/", 0) != "saha": gor[imza] = 1; await kare("%02d" % kn); kn += 1
		if not l.is_empty():
			l.shuffle(); l.sort_custom(func(x, y): return gor.get(yer + yaz(x), 0) < gor.get(yer + yaz(y), 0))
			var b = l[0]; var ad := yaz(b); gor[yer + ad] = gor.get(yer + ad, 0) + 1; iz.append(yer + ">" + ad)
			var once := imza
			await bas(b.get_global_rect().get_center())
		if ana.ekran == "saha" and n % 4 == 0: await bas(Vector2(randf_range(120, 600), randf_range(130, 330)))
		for i in 2: await process_frame
		if ana.saha != null and is_instance_valid(ana.saha) and not ana.durdu and not ana.sinema and not ana.pencere_acik():
			for i in 45: if ana.saha != null and is_instance_valid(ana.saha): ana.saha.adimla(.033)
		if O.has_method("adimla") and ana.ekran == "sehir": for i in 20: O.adimla(.2)
	var es := {}
	for x in iz: es[x.get_slice(">", 0)] = es.get(x.get_slice(">", 0), 0) + 1
	print("EKRAN ", es)
	print("BITTI kare=%d ekran=%s vardiya=%s para=%s guven=%s" % [kn, ana.ekran, O.k.get("vardiya"), O.k.get("para"), O.k.get("guven")]); print("IZ ", gor.keys().filter(func(x): return x.length() < 120).size())
	quit()
