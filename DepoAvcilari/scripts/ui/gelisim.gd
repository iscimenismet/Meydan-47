extends Ekran

var _v: VBoxContainer

func kur() -> void:
	_v = sayfa("Gelişim", func(): ana.git("dukkan"), 170, 1.0)
	alt_menu("gelisim")
	_doldur()

func _doldur() -> void:
	for c in _v.get_children():
		_v.remove_child(c)
		c.queue_free()
	bilgi_seridi(_v)
	var p := Tema.panel(_v)
	Tema.yazi(p, "Seviye %d  •  %d yetenek puanı  •  İtibar %d" % [Oyun.seviye(), Oyun.d.puan, Oyun.d.itibar], 36)
	var c := ProgressBar.new()
	c.max_value = 1.0
	c.step = 0.001
	c.value = Oyun.seviye_ilerleme()
	c.show_percentage = false
	c.custom_minimum_size.y = 20
	p.add_child(c)
	for id in Oyun.YETENEKLER:
		var y: Array = Oyun.YETENEKLER[id]
		var n: int = Oyun.d.yetenek[id]
		var q := Tema.panel(_v)
		var h := Tema.satir(q)
		var s := Tema.sutun(h, 4)
		Tema.yazi(s, "%s   %d/5" % [y[0], n], 34)
		Tema.yazi(s, y[1], 26, Tema.SOLUK)
		var b := Tema.dugme(h, "+1", func():
			if Oyun.yetenek_al(id):
				Ses.cal("seviye")
				_doldur(), true, 36, 100)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size.x = 150
		b.disabled = Oyun.d.puan <= 0 or n >= 5
		b.name = "al_" + id
	_satin_al("Araç", Oyun.arac(), Veri.denge().araclar, int(Oyun.d.arac), Oyun.arac_al, "arac")
	_satin_al("Dükkân", Oyun.dukkan(), Veri.denge().dukkanlar, int(Oyun.d.dukkan), Oyun.dukkan_buyut, "dukkan_al")
	if not Oyun.d.gecmis.is_empty():
		Tema.yazi(_v, "Depo geçmişi", 40, Tema.VURGU)
		for k in Oyun.d.gecmis.slice(0, 8):
			var no: int = k.no
			var net: int = k.gelir - k.fiyat - k.nakliye - k.tamir - k.ekspertiz
			Tema.dugme(_v, "Depo %03d  •  %s%s" % [k.no, Veri.tl(net), "  (%d satılmadı)" % k.kalan if k.kalan > 0 else ""], func(): ana.git("sonuc", no), false, 32, 100)
	if not Oyun.d.kacan.is_empty():
		Tema.yazi(_v, "Kaçırdığın depolar", 40, Tema.VURGU)
		for k in Oyun.d.kacan.slice(0, 6):
			var q := Tema.panel(_v)
			Tema.yazi(q, "Depo %03d: %s %s ödedi. Çıkan mal ≈ %s (en iyisi: %s)." % [k.no, k.kim, Veri.tl(k.fiyat), Veri.tl(k.deger), k.en], 30, Tema.SOLUK)

func _satin_al(baslik: String, simdiki: Dictionary, liste: Array, i: int, al: Callable, ad: String) -> void:
	var p := Tema.panel(_v)
	Tema.yazi(p, "%s: %s  (%d birim)" % [baslik, simdiki.ad, simdiki.kapasite], 34)
	if i + 1 >= liste.size():
		Tema.yazi(p, "En üst seviye.", 30, Tema.SOLUK)
		return
	var s: Dictionary = liste[i + 1]
	var b := Tema.dugme(p, "%s  (%d birim)  —  %s" % [s.ad, s.kapasite, Veri.tl(s.fiyat)], func():
		onayla("%s için %s ödenecek." % [s.ad, Veri.tl(s.fiyat)], func():
			if al.call():
				Ses.cal("para")
				_doldur(), "Satın al"), false, 30, 104)
	b.disabled = Oyun.d.para < s.fiyat
	b.name = ad
