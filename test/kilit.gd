extends SceneTree
# godot --headless --audio-driver Dummy -s ../test/kilit.gd -- 51,90,93     (kilit=0 olmalı)
# Orman yangininda araclari rastgele yollar; yolu oldugu halde duran arac arar.
func _initialize(): _g.call_deferred()
func _g():
	var O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false
	var a := OS.get_cmdline_user_args()
	for id in Array(a[0].split(",")).map(func(x): return int(x)):
		var kilit := 0
		var toplam := 0
		for t in 4:
			seed(id * 10 + t)
			var q = O.veri.ihbar[id]
			var r = O.yeni_satir(id); r.yontem = "calm"; r.birim = q.fleet.duplicate()
			var s = load("res://betik/saha.gd").new(); root.add_child(s); O.saha_ihbari = r; s.kur_ihbar(r)
			s.limit = 1e9
			var dur := {}
			for n in 9000:
				if s.asama == "son": break
				s.ilerlet(.0333)
				if n > 600 and n % 120 == 0:
					var l = s.araclar.filter(func(v): return not v.hava)
					if not l.is_empty():
						var v = l.pick_random()
						s.araba_secili = v
						var c = s.yangin.h.pick_random()
						s.arac_yuru(c.yer)
						s.araba_secili = null
						toplam += 1
				for v in s.araclar:
					if v.hava: continue
					if not v.yol.is_empty() and v.hz < .05:
						v.sayac = v.get("sayac", 0) + 1
						if v.sayac == 450:
							kilit += 1
							printerr("KILIT id=", id, " t=", t, " tip=", v.tip, " p=", v.p, " hedef=", v.yol[0], " digerleri=", s.araclar.filter(func(o): return not o.hava and o.p.distance_to(v.p) < 10 and not is_same(o, v)).map(func(o): return [o.tip, o.p, o.yol.size(), o.hz]))
					else: v.sayac = 0
				if n % 600 == 0: await process_frame
			s.free()
		printerr("SONUC ", id, " emir=", toplam, " kilit=", kilit)
	quit()
