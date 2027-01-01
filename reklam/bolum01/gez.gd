extends SceneTree
## Oyunu gerçek dokunuş olaylarıyla oynatır. Oyun koduna dokunmaz; yalnız kayıt aracıdır.
## -- klasor            : klasor/cmdN dosyalarını sırayla okur (keşif)
## -- klasor senaryo.txt: dosyayı baştan sona oynatıp çıkar (kayıt)
var O; var ana; var K := ""; var no := 0; var iz: Control; var kayit := false

class Halka extends Control:
	var p := Vector2.ZERO; var t := 99.0
	func _process(dt):
		if t < 1.0: t += dt; queue_redraw()
	func _draw():
		if t > .6: return
		var a := 1.0 - smoothstep(.3, .6, t)
		var r := 20.0 + 16.0 * smoothstep(0.0, .35, t)
		draw_circle(p, 13.0, Color(1, 1, 1, .45 * a))
		draw_arc(p, r, 0, TAU, 48, Color(0, 0, 0, .35 * a), 6.0, true)
		draw_arc(p, r, 0, TAU, 48, Color(1, 1, 1, .95 * a), 3.0, true)

func _initialize(): _g.call_deferred()
func yaz(b) -> String:
	var s: String = b.text if "text" in b else ""
	for x in b.find_children("*", "Label", true, false): s += " " + x.text
	return s.strip_edges().replace("\n", " ").left(70)
func dugme(n: Node, l: Array) -> void:
	for c in n.get_children():
		if c is BaseButton and c.is_visible_in_tree(): l.append(c)
		dugme(c, l)
func liste() -> Array:
	var l := []; dugme(ana.pencere_kat if ana.pencere_acik() else ana, l)
	return l.filter(func(b): return root.get_visible_rect().intersects(b.get_global_rect()))
func olay(p: Vector2, d: bool) -> void:
	var q: Vector2 = root.get_final_transform() * p
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = q; e.global_position = q
	Input.parse_input_event(e)
func kare_say(n: int) -> void:
	for i in n: await process_frame
func bas(p: Vector2) -> void:
	print("DOKUNUS ", Engine.get_process_frames(), " ", p)   # yalnız kayıt defteri; ekrana işaret çizilmez
	olay(p, true); await kare_say(5); olay(p, false); await kare_say(2)
func _g():
	var a := OS.get_cmdline_user_args()
	K = a[0]; seed(47)
	O = root.get_node("Oyun")
	ana = load("res://ana.tscn").instantiate(); root.add_child(ana); ana.telefon = true
	var kat := CanvasLayer.new(); kat.layer = 128; root.add_child(kat)
	iz = Halka.new(); iz.mouse_filter = Control.MOUSE_FILTER_IGNORE; kat.add_child(iz)
	for i in 5: await process_frame
	ana._boyut()
	RenderingServer.render_loop_enabled = false
	if a.size() > 1 and not a[1].begins_with("--"):
		for satir in FileAccess.get_file_as_string(a[1]).split("\n", false):
			await calistir(satir)
		quit(); return
	while true:
		var f := K + "/cmd%d" % no
		if not FileAccess.file_exists(f):
			OS.delay_msec(200); continue
		await process_frame
		for satir in FileAccess.get_file_as_string(f).split("\n", false):
			if satir == "cik": quit(); return
			await calistir(satir)
		print("TAMAM ", no)
		no += 1

func calistir(satir: String) -> void:
	var a := satir.split(" ", false, 1)
	if a.is_empty() or a[0].begins_with("#"): return
	match a[0]:
		"bekle": await kare_say(int(round(float(a[1]) * 60)))
		"liste":
			print("EKRAN ", ana.ekran, " pencere=", ana.pencere_acik(), " sinema=", ana.sinema != null)
			for b in liste(): print("  [%d,%d] %s%s" % [b.get_global_rect().get_center().x, b.get_global_rect().get_center().y, yaz(b), " (kapali)" if b.disabled else ""])
		"bas":
			var bulundu := false
			for b in liste():
				if yaz(b).containsn(a[1]) and not b.disabled:
					await bas(b.get_global_rect().get_center()); bulundu = true; break
			print("BAS ", a[1], " ", bulundu, " kare=", Engine.get_process_frames())
		"goster":
			var l := []; dugme(ana, l)
			for b in l:
				if yaz(b).containsn(a[1]) and b.is_visible_in_tree():
					var u = b.get_parent()
					while u and not u is ScrollContainer: u = u.get_parent()
					if u: u.ensure_control_visible(b)
					break
			await kare_say(20)
		"xy":
			var s := a[1].split(" "); await bas(Vector2(float(s[0]), float(s[1])))
		"yaklas":   # iki parmakla yakınlaştırma hareketi
			var e := InputEventMagnifyGesture.new(); e.factor = float(a[1]); e.position = root.get_final_transform() * Vector2(240, 400)
			Input.parse_input_event(e); await kare_say(3)
		"kaydir":   # tek parmakla sürükleme: x1 y1 x2 y2
			var s := a[1].split(" ")
			var p0 := Vector2(float(s[0]), float(s[1])); var p1 := Vector2(float(s[2]), float(s[3]))
			var T := root.get_final_transform()
			var t := InputEventScreenTouch.new(); t.index = 0; t.pressed = true; t.position = T * p0; Input.parse_input_event(t)
			await kare_say(2)
			var once := p0
			for i in 20:
				var p := p0.lerp(p1, (i + 1) / 20.0)
				var d := InputEventScreenDrag.new(); d.index = 0; d.position = T * p; d.relative = T.basis_xform(p - once); Input.parse_input_event(d); once = p
				await process_frame
			var u := InputEventScreenTouch.new(); u.index = 0; u.pressed = false; u.position = T * p1; Input.parse_input_event(u)
			await kare_say(4)
		"tekerlek":   # fare tekerleği: x y adet
			var s := a[1].split(" "); var q: Vector2 = root.get_final_transform() * Vector2(float(s[0]), float(s[1]))
			for i in int(s[2]):
				for d in [true, false]:
					var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_WHEEL_DOWN; e.pressed = d; e.factor = .35; e.position = q; e.global_position = q
					Input.parse_input_event(e)
				await kare_say(5)
			print("TEKERLEK ", Engine.get_process_frames())
		"ciz":
			RenderingServer.render_loop_enabled = a[1] == "1"
		"isaret":
			kayit = a[1] == "BASLA"
			print("ISARET ", a[1], " ", Engine.get_process_frames())
		"kare":
			var once_ciz := RenderingServer.render_loop_enabled
			RenderingServer.render_loop_enabled = true
			await process_frame; await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(K + "/" + a[1] + ".jpg", .85)
			RenderingServer.render_loop_enabled = once_ciz
		"kod":
			var g := GDScript.new(); g.source_code = "extends RefCounted\nfunc f(O, ana, s):\n\t" + a[1].replace(" ; ", "\n\t"); g.reload()
			var r = g.new().f(O, ana, ana.saha); if r != null: print("KOD ", r)
