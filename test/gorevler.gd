extends SceneTree
# Görev verisini denetler, her etkin görevi açıp bir süre yürütür, takılan görevlileri ve bellek artışını yazar.
#   godot --headless --audio-driver Dummy -s ../test/gorevler.gd -- [ilk son adim]
var O
var bulgu := 0
func _initialize(): _g.call_deferred()

func yaz(t: String) -> void:
	bulgu += 1
	print("BULGU ", t)

func _g():
	O = root.get_node("Oyun")
	O.kayit_acik = false
	O.k.ses = false
	var a := OS.get_cmdline_user_args()
	var n: int = O.veri.ihbar.size()
	var ilk := int(a[0]) if a.size() > 0 else 0
	var son := int(a[1]) if a.size() > 1 else n - 1
	var adim := int(a[2]) if a.size() > 2 else 450
	var etkin := 0
	for i in n:
		var q: Dictionary = O.veri.ihbar[i]
		for alan in ["name", "district", "kind", "icon", "brief", "fleet", "count", "goal", "seconds"]:
			if not q.has(alan): yaz("%d alan eksik: %s" % [i, alan])
		if q.get("seconds", 0) <= 0: yaz("%d süre yok" % i)
		if q.get("fleet", []).any(func(x): return x < 0 or x >= O.veri.garaj.size()): yaz("%d geçersiz araç" % i)
		if not q.has("harekat"): etkin += 1
		elif O.HAREKAT_ACIK: yaz("%d kapalı olması gereken görev açık" % i)
	print("VERI %d görev, %d etkin" % [n, etkin])
	var ilk_bellek := 0.0
	var acilan := 0
	for i in range(ilk, son + 1):
		if O.veri.ihbar[i].has("harekat"): continue
		var r: Dictionary = O.yeni_satir(i)
		r.yontem = "calm"
		r.birim = O.veri.ihbar[i].fleet.duplicate()
		var s = load("res://betik/saha.gd").new()
		root.add_child(s)
		O.saha_ihbari = r
		s.kur_ihbar(r)
		for j in adim:
			s.adimla(.0333)
			if j % 45 == 0:
				s.ciz()
				await process_frame
		if s.araclar.is_empty(): yaz("%d araç gelmedi" % i)
		var disi := 0
		for e in s.ekipler:
			for x in e.uyeler:
				if not (is_finite(x.p.x) and is_finite(x.p.y)) or x.p.length() > 400: disi += 1
		if disi: yaz("%d sahadan çıkan ya da bozuk konumlu görevli: %d" % [i, disi])
		s.queue_free()
		O.saha_ihbari = null
		for j in 3: await process_frame
		acilan += 1
		var mb := OS.get_static_memory_usage() / 1048576.0
		if acilan == 10: ilk_bellek = mb
		if acilan % 10 == 0: print("BELLEK %d görev sonra %.1f MB, nesne %d, yetim %d" % [acilan, mb, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	print("GOREVLER: %d görev açıldı, %d bulgu, bellek 10. görevde %.1f MB, sonda %.1f MB" % [acilan, bulgu, ilk_bellek, OS.get_static_memory_usage() / 1048576.0])
	quit()
