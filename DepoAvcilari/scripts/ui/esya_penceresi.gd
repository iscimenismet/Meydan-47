class_name EsyaPenceresi
## Dükkândaki bir eşyanın bütün işlemleri: incele, temizle, tamir, ekspertiz, fiyat, sat.

static func ac(e: Ekran, uid: String, degisince: Callable) -> void:
	var o := Oyun.envanter(uid)
	if o.is_empty():
		return
	var tanim := Veri.esya(o.tip)
	var v := e.pencere(tanim.ad)
	var i := Inceleme.new(520)
	v.add_child(i)
	i.goster(Modeller.esya(o))
	var t := Ekonomi.tahmin(o, Oyun.d.talep, Oyun.d.yetenek.deger)
	var ek := ""
	if o.get("ekspertiz", false):
		ek = "  •  " + ("REPLİKA" if o.sahte else "Orijinal (ekspertizli)")
	Tema.yazi(v, "%s  •  %s  •  %s %%%d%s\n%d birim, %s kg  •  Maliyet payı %s\nTahmini değer: %s – %s" % [Veri.kat_ad(tanim.kat),
		Veri.denge().nadirlik_ad[int(tanim.nadir)], Ekonomi.kondisyon_ad(o.kon), int(o.kon * 100), ek, tanim.hacim, str(tanim.kg),
		Veri.tl(o.get("maliyet", 0)), Veri.tl(t[0]), Veri.tl(t[1])], 28, Tema.SOLUK, true)
	var yenile := func():
		e.kapat(v)
		degisince.call()
		ac(e, uid, degisince)
	var h := Tema.satir(v)
	Tema.dugme(h, "-%10", func():
		o.fiyat = maxi(50, int(o.fiyat * 0.9 / 10) * 10)
		Oyun.kaydet()
		yenile.call(), false, 32, 96)
	Tema.yazi(h, "Raf fiyatı\n" + Veri.tl(o.fiyat), 34, Tema.VURGU, true)
	Tema.dugme(h, "+%10", func():
		o.fiyat = int(o.fiyat * 1.1 / 10 + 1) * 10
		Oyun.kaydet()
		yenile.call(), false, 32, 96)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	v.add_child(g)
	var tm := Tema.dugme(g, "Temizlendi" if o.get("temiz", false) else "Temizle (+%8)", func():
		e.kapat(v)
		_temizlik(e, uid, func():
			degisince.call()
			ac(e, uid, degisince)), false, 30, 100)
	tm.disabled = o.get("temiz", false)
	tm.name = "temizle"
	var tamir_b := Ekonomi.tamir_bedeli(o, Oyun.d.yetenek.tamir)
	var sonra := o.duplicate()
	sonra.kon = Ekonomi.tamir_sonrasi(o)
	var tb := Tema.dugme(g, "Tamir %s" % Veri.tl(tamir_b), func():
		e.onayla("Tamir: %s\nKondisyon: %s > %s\nGörünen değer: %s > %s" % [Veri.tl(tamir_b), Ekonomi.kondisyon_ad(o.kon), Ekonomi.kondisyon_ad(sonra.kon),
			Veri.tl(_orta(o)), Veri.tl(_orta(sonra))], func():
			if Oyun.tamir(uid):
				Ses.cal("kilit")
				yenile.call(), "Tamir et"), false, 30, 100)
	tb.disabled = o.kon >= 0.9
	tb.name = "tamir"
	var ex := Tema.dugme(g, "Ekspertiz %s" % Veri.tl(Ekonomi.ekspertiz_bedeli(o)), func():
		if Oyun.ekspertiz(uid):
			yenile.call(), false, 30, 100)
	ex.disabled = o.get("ekspertiz", false)
	ex.name = "ekspertiz"
	Tema.dugme(g, "Koleksiyona ekle", func():
		if Oyun.koleksiyona(uid):
			e.kapat(v)
			degisince.call(), false, 30, 100)
	var tp := Oyun.toptanci_fiyati(o)
	var h2 := Tema.satir(v)
	Tema.dugme(h2, "Kapat", func(): e.kapat(v)).name = "kapat"
	Tema.dugme(h2, "Toptancıya %s" % Veri.tl(tp), func():
		e.onayla("%s, %s karşılığında toptancıya gidecek." % [tanim.ad, Veri.tl(tp)], func():
			if Oyun.sat(uid, tp):
				Ses.cal("para")
				e.kapat(v)
				degisince.call(), "Sat"), true, 30).name = "toptanci"

static func _orta(o: Dictionary) -> int:
	var t := Ekonomi.tahmin(o, Oyun.d.talep, Oyun.d.yetenek.deger)
	return int((t[0] + t[1]) / 2)

## Parmağın sürtmesiyle kir tabakası incelir.
static func _temizlik(e: Ekran, uid: String, bitince: Callable) -> void:
	var o := Oyun.envanter(uid)
	var v := e.pencere("Temizlik")
	var i := Inceleme.new(800)
	v.add_child(i)
	var model := Modeller.esya(o)
	i.goster(model)
	var kir := StandardMaterial3D.new()
	kir.albedo_color = Color(0.45, 0.36, 0.22, 0.75)
	kir.albedo_texture = Modeller.doku("pas")
	kir.uv1_triplanar = true
	kir.uv1_scale = Vector3.ONE * 4.0
	kir.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	kir.roughness = 1.0
	Modeller._kir(model, kir)
	var l := Tema.yazi(v, "Bezle ov: parmağını eşyanın üzerinde gezdir.  %0", 34, Tema.METIN, true)
	var durum := {"yol": 0.0, "bitti": false, "ses": 0}
	i.surukleme = func(rel: Vector2):
		if durum.bitti:
			return
		durum.yol += rel.length()
		var y := minf(1.0, durum.yol / 3200.0)
		kir.albedo_color.a = 0.75 * (1.0 - y)
		i.pivot.rotation.y += rel.x * 0.0015
		l.text = "Temizlik %%%d" % int(y * 100)
		if int(durum.yol / 260) > durum.ses:
			durum.ses = int(durum.yol / 260)
			Ses.cal("supurme", randf_range(0.9, 1.2))
		if y >= 1.0:
			durum.bitti = true
			Oyun.temizle(uid)
			Ses.cal("kesif", 1.4)
			await e.get_tree().create_timer(0.8).timeout
			if is_instance_valid(e):
				e.kapat(v)
				bitince.call()
	Tema.dugme(v, "Vazgeç", func():
		e.kapat(v)
		bitince.call())
