extends SceneTree
func _initialize(): _g.call_deferred()
func _g():
	var O=root.get_node("Oyun"); O.kayit_acik=false; O.acik=false
	var e: Dictionary = O.k.duplicate(true); e.filo=e.filo.slice(0,42); O._filo_tamamla(e); print("ESKI filo ",e.filo.size()," 42/43=",e.filo[42],"/",e.filo[43])
	O.k=e
	# Bütün filoda yalnız 42/43 ve bir polis aracı kalsın: başka olaylara hava aracı gitmemeli.
	for i in O.k.filo.size(): O.k.filo[i]=1 if i in [0,25,42,43] else 0
	var kotu=0; var yan=0
	for id in O.veri.ihbar.size():
		var r=O.yeni_satir(id); r.buyudu=1; var f=O.filo_kur(r)
		if O.veri.ihbar[id].kind!="fire" and f.any(func(a): return a in [42,43]): kotu+=1; print("KOTU ",id,f)
		if O.veri.ihbar[id].kind=="fire" and f.any(func(a): return a in [42,43]): yan+=1
	print("yanlis=",kotu," yangina giden=",yan); quit()
