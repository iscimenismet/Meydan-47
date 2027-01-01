extends Ekran

var _v: VBoxContainer

func kur() -> void:
	_v = sayfa("Envanter", func(): ana.git("dukkan"), 170, 1.0)
	alt_menu("envanter")
	_doldur()

func _doldur() -> void:
	for c in _v.get_children():
		_v.remove_child(c)
		c.queue_free()
	bilgi_seridi(_v, "%d / %d birim" % [Oyun.dukkan_hacmi(), Oyun.dukkan().kapasite])
	if Oyun.d.envanter.is_empty():
		Tema.yazi(_v, "Rafların boş.", 40, Tema.SOLUK, true)
		return
	var liste: Array = Oyun.d.envanter.duplicate()
	liste.sort_custom(func(p, q): return p.fiyat > q.fiyat)
	for o in liste:
		var e := Veri.esya(o.tip)
		var uid: String = o.uid
		var b := Tema.dugme(_v, "%s  —  %s  •  %s" % [e.ad, Ekonomi.kondisyon_ad(o.kon), Veri.tl(o.fiyat)], func(): EsyaPenceresi.ac(self, uid, _doldur), false, 32, 112)
		b.add_theme_color_override("font_color", Color(Veri.denge().nadirlik_renk[int(e.nadir)]))
