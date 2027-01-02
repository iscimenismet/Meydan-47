extends SceneTree
## Ekran görüntüsü (dokunarak): xvfb-run ... -s test/vadi_ekran.gd -- <klasör>
var dir: String
func _initialize(): _g.call_deferred()
func kare(n := 1):
	for i in n: await process_frame
func cek(ad: String):
	RenderingServer.render_loop_enabled = true
	await kare(5)
	root.get_texture().get_image().save_png(dir + "/" + ad + ".png")
	RenderingServer.render_loop_enabled = false
func sure(sn: float):
	await kare(int(sn * 30))
func dokun(p: Vector2, basili := true, parmak := 0):
	var e := InputEventScreenTouch.new(); e.index = parmak; e.position = p; e.pressed = basili
	root.push_input(e, true)
func tikla(p: Vector2):
	dokun(p); await kare(1); dokun(p, false); await kare(1)
func dugme(kod: String) -> bool:
	await kare(1)
	var v = current_scene
	for d in v.hud._dugmeler:
		if d.kod == kod:
			await tikla(d.r.get_center()); return true
	print("DÜĞME YOK ", kod); return false
func _g():
	dir = OS.get_cmdline_user_args()[0]
	RenderingServer.render_loop_enabled = false
	DirAccess.remove_absolute("user://vadi.json")
	DirAccess.remove_absolute("user://ayar.json")
	change_scene_to_file("res://menu.tscn"); await kare(3); await cek("01_menu")
	change_scene_to_file("res://vadi.tscn"); await kare(3)
	await sure(2.0); await cek("02_giris")
	await sure(4.5); await cek("03_role")
	await sure(2.0)
	var v = current_scene
	await cek("04_hazirlik")
	await dugme("komut"); await sure(1.2); await cek("05_komut")
	var p: Vector2 = v.kamera.unproject_position(v.pad_yeri(0))
	await tikla(p); await sure(0.3); await cek("06_onizleme")
	await dugme("kur"); await tikla(v.kamera.unproject_position(v.pad_yeri(1))); await dugme("kur")
	await dugme("sec:A6"); await sure(0.2); await cek("07_secili")
	await dugme("komut")
	# sol parmakla yürü
	dokun(Vector2(120, 260), true, 1); await kare(1)
	var d := InputEventScreenDrag.new(); d.index = 1; d.position = Vector2(120, 200); root.push_input(d, true)
	var once: Vector2 = v.oyuncu.nokta()
	await sure(2.0); await cek("08_yuruyus"); dokun(d.position, false, 1)
	print("yürünen ", v.oyuncu.nokta().distance_to(once))
	await sure(14.0)
	await dugme("telsiz"); await sure(12.0); await cek("09_takviye")
	v.bak_yaw = PI; v.oyuncu.position = Vector3(2, v.dunya.yukseklik(2, -12), -12)
	await sure(max(0.0, v.mac.s.left) + 6.0)
	await dugme("ates"); dokun(v.hud._dugmeler[1].r.get_center() if v.hud._dugmeler.size() > 1 else Vector2.ZERO, true, 2)
	await sure(1.0); await cek("10_dalga")
	dokun(Vector2.ZERO, false, 2)
	await dugme("komut"); await sure(1.2); await cek("11_dalga_komut")
	await dugme("komut")
	var a = v.araclar[0]
	v.oyuncu.position = Vector3(a.position.x - 2.4, a.position.y, a.position.z); v.oyuncu.dustu = false
	await dugme("eylem"); await sure(1.5); await cek("12_arac")
	await dugme("durdur"); await sure(0.2); await cek("13_durak")
	v.hud._kapat(); v.surdur(); v.mac.s.hp = 0; v.mac.s.stage = "lost"; v._bitir(false); await sure(0.3); await cek("14_sonuc")
	print("çizim ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " üçgen ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
