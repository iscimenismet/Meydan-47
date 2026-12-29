extends SceneTree
## Kaza görevleri: ambulans ve itfaiye çağıran, ekipleri yaralılara yollayan oyuncu.
## godot --headless --audio-driver Dummy -s ../test/kaza.gd -- 1,5,12 [yavas] [belediye]
func _initialize(): _g.call_deferred()
func _g():
	var O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false
	var a := OS.get_cmdline_user_args()
	var gec: int = 900 if "yavas" in a else 90      # düğmeye basana kadar geçen adım
	if "belediye" in a:                              # boşta kendi aracı yok
		for i in [24, 25, 44, 45]: O.k.filo[i] = 0
	for id in Array(a[0].split(",")).map(func(x): return int(x)):
		seed(id + 3)
		var q = O.veri.ihbar[id]
		var r = O.yeni_satir(id); r.yontem = "calm"; r.birim = q.fleet.duplicate()
		var s = load("res://betik/saha.gd").new(); root.add_child(s); O.saha_ihbari = r; s.kur_ihbar(r)
		var son := {}
		s.bitti.connect(func(x): son.merge(x))
		for n in 12000:
			if s.asama == "son": break
			s.ilerlet(.0333)
			if n > gec and n % 90 == 0 and not s.ekipler.is_empty():
				if s.ambulans == null: s.ambulans_cagir()
				if s.get("kurtarma") != null and s.kurtarma.cagirilir(): s.kurtarma.cagir()
				if s.get("saglik") != null and s.saglik.ikinci_olur(): s.saglik.ikinci()
				if n % 450 == 0 or n < gec + 200: s.mudahale()
			if n % 30 == 0: s.ciz(); await process_frame
		print("K ", id, " ok=", son.get("ok"), " sure=", snappedf(s.saat, 1), "/", s.limit, " yarali=", s.isaretler.filter(func(x): return x.tamam).size(), "/", s.isaretler.size(), "sivil=", s.sivil_yarali, " odenek=", son.get("itfaiye_ek"), " ucret=", s.kurtarma.odenen)
		s.free()
	quit()
