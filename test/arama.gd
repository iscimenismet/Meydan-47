extends SceneTree
## Arama görevleri: seslenen, boş ekipleri gelen sese, ize ya da alana yollayan oyuncu.
## godot --headless --audio-driver Dummy -s ../test/arama.gd -- 2,27,36 [bos]
func _initialize(): _g.call_deferred()
func _g():
	var O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false
	var a := OS.get_cmdline_user_args()
	var bos := "bos" in a                              # hiç emir vermeyen oyuncu
	for id in Array(a[0].split(",")).map(func(x): return int(x)):
		seed(id + 3)
		var q = O.veri.ihbar[id]
		var r = O.yeni_satir(id); r.yontem = "calm"; r.birim = q.fleet.duplicate()
		var s = load("res://betik/saha.gd").new(); root.add_child(s); O.saha_ihbari = r; s.kur_ihbar(r)
		var son := {}
		s.bitti.connect(func(x): son.merge(x))
		for n in 14000:
			if s.asama == "son": break
			s.ilerlet(.0333)
			if not bos and n % 45 == 0 and (not s.ekipler.is_empty() or not s.tarama.havadakiler().is_empty()): _oyna(s)
			if n % 30 == 0: s.ciz(); await process_frame
		var h: Array = s.isaretler
		print("A ", id, " ok=", son.get("ok"), " sure=", snappedf(s.saat, 1), "/", s.limit, " hedef=", s.hedef, " bulunan=", h.filter(func(x): return x.tamam).size(), "/", h.size(), " agir=", s.sivil_yarali)
		s.free()
	quit()
func _oyna(s):
	s.tarama.seslen()
	var verilen := []
	var kalan: Array = s.tarama.kayiplar()
	if kalan.is_empty(): return
	var bosta: Array = s.ekipler.filter(func(e): return not s.tarama._goturuyor(e) and s.saglam(e).all(func(u): return u.yol.is_empty()))
	for e in bosta:
		var l := kalan.filter(func(h): return not h in verilen)
		if l.is_empty(): l = kalan
		l.sort_custom(func(x, y): return e.p.distance_to(x.alan) < e.p.distance_to(y.alan))
		var h: Dictionary = l[0]
		verilen.append(h)
		var p: Vector2 = h.yanki_p if h.yanki > 0 else h.iz if h.iz_var else h.alan + Vector2.from_angle(randf() * TAU) * randf() * h.r * .7
		s.ekip_yuru(e, p)
		s.baslat()
	for arac in s.araclar:
		if arac.hava and arac.indi and arac.yol.is_empty() and not kalan.is_empty():
			var h: Dictionary = kalan[-1]
			arac.yol = [h.yanki_p if h.yanki > 0 else h.alan + Vector2.from_angle(randf() * TAU) * h.r * .6]
