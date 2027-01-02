extends CanvasLayer
## Üst bilgi çubuğu, eylem düğmeleri, paneller ve başparmak kolu.

var ana: Node3D
var _bilgi: Label
var _yazi: Label
var _gorev_yazi: Label
var _yazi_sure := 0.0
var _eylemler: HBoxContainer
var _eylem_imza := ""
var _panel: PanelContainer
var _icerik: VBoxContainer
var _panel_ad := ""
var _joy: Control
var ilerleme: ProgressBar

func _ready() -> void:
	_joy = Control.new()
	_joy.set_anchors_preset(Control.PRESET_FULL_RECT)
	_joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy.draw.connect(_joy_ciz)
	add_child(_joy)
	_bilgi = _etiket(15)
	_bilgi.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_bilgi.position = Vector2(20, 10)
	add_child(_bilgi)
	_gorev_yazi = _etiket(15)
	_gorev_yazi.add_theme_color_override("font_color", Color(1.0, 0.62, 0.35))
	_gorev_yazi.position = Vector2(20, 34)
	add_child(_gorev_yazi)
	_yazi = _etiket(16)
	_yazi.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_yazi.offset_top = 60
	_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_yazi)
	ilerleme = ProgressBar.new()
	ilerleme.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ilerleme.offset_left = -130
	ilerleme.offset_right = 130
	ilerleme.offset_top = 90
	ilerleme.max_value = 1.0
	ilerleme.step = 0.01
	ilerleme.hide()
	add_child(ilerleme)
	_eylemler = HBoxContainer.new()
	_eylemler.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_eylemler.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_eylemler.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_eylemler.offset_right = -20
	_eylemler.offset_bottom = -14
	add_child(_eylemler)
	_panel = PanelContainer.new()
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.06, 0.09, 0.10, 0.94)
	stil.set_corner_radius_all(8)
	stil.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", stil)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var kaydir := ScrollContainer.new()
	kaydir.custom_minimum_size = Vector2(440, 270)
	kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(kaydir)
	_icerik = VBoxContainer.new()
	_icerik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kaydir.add_child(_icerik)
	_panel.hide()
	add_child(_panel)

func _etiket(boy: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func dugme(yazi: String, is_: Callable, simge := "", en := 96) -> Button:
	var b := Button.new()
	b.text = yazi
	if simge != "":
		b.icon = load("res://ui/%s.svg" % simge)
		b.add_theme_constant_override("icon_max_width", 20)
	b.custom_minimum_size = Vector2(en, 46)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	if is_.is_valid():
		b.pressed.connect(is_)
	return b

func soyle(metin: String, sure := 4.0) -> void:
	_yazi.text = metin
	_yazi_sure = sure

func ustunde(p: Vector2) -> bool:
	if _panel.visible and _panel.get_global_rect().has_point(p):
		return true
	return _eylemler.get_global_rect().has_point(p)

func _joy_ciz() -> void:
	if ana._joy_parmak < 0:
		return
	_joy.draw_arc(ana._joy_bas, 55, 0, TAU, 40, Color(1, 1, 1, 0.45), 2.0)
	_joy.draw_circle(ana._joy_bas + ana._joy * 55, 22, Color(1, 1, 1, 0.5))

# --- her kare ---

func guncelle(dt: float) -> void:
	var k: Dictionary = Oyun.k
	_bilgi.text = "%s TL    Personel %d/%d    Moral %%%d    Gün %d  %02d:%02d" % [
		Oyun.para(k.para), Oyun.mevcut(), Oyun.kapasite(), int(k.moral), k.gun, int(k.saat), int(fmod(k.saat, 1.0) * 60)]
	var g: Dictionary = Oyun.gorev
	if g.is_empty():
		_gorev_yazi.text = ""
	else:
		var durum: String = {"bekliyor": "yanıt bekliyor", "gonder": "ekip görevde", "uzaktan": "uzaktan yönetiliyor", "katil": "olay yerine git: " + g.is}[g.durum]
		_gorev_yazi.text = "● %s — %s (%d sn)" % [g.ad, durum, int(g.sure)]
	if ana.olcum.acik:
		_gorev_yazi.text = "Ölçülüyor: %s, %d sn. Ekrana dokunma." % [ana.olcum.etiket, ana.olcum.kalan()]
	_joy.queue_redraw()
	if _yazi_sure > 0.0:
		_yazi_sure -= dt
		if _yazi_sure <= 0.0:
			_yazi.text = ""
	_eylem_guncelle()

func _eylem_guncelle() -> void:
	# [yazı, simge, işlev, basılı tutulur mu]
	var l: Array = []
	var g: Dictionary = Oyun.gorev
	if ana.yerlesim != "":
		l = [["ÇEVİR", "Geri", ana.yerlesim_cevir], ["KUR", "Onay", ana.yerlesim_onayla], ["İPTAL", "Kapat", ana.yerlesim_iptal]]
	else:
		if not g.is_empty() and g.durum == "bekliyor":
			l.append(["GÖREV", "Alarm", func(): ac("gorev")])
		elif not g.is_empty() and g.durum == "uzaktan" and not g.karar and g.sure < 20.0:
			l.append(["TAKVİYE 25B", "Telsiz", func(): Oyun.takviye(true)])
			l.append(["DEVAM", "Onay", func(): Oyun.takviye(false)])
		if ana.gorevde():
			l.append(["MÜDAHALE (basılı tut)", "Telsiz", Callable(), true])
		if ana.surulen != null:
			l.append(["ARAÇTAN İN", "Arac", ana.in_arac])
		elif ana.oda != null:
			if ana.masada():
				l.append(["KULLAN", "Komuta", ana.oda_kullan])
			l.append(["DIŞARI ÇIK", "Geri", ana.cik])
		elif not ana.harita:
			if ana.yakin_arac() != null:
				l.append(["ARACA BİN", "Arac", ana.bin])
			if ana.yakin_kapi() != null:
				l.append(["İÇERİ GİR", "Komuta", ana.gir])
		if ana.oda == null and ana.surulen == null:
			if ana.harita:
				l.append(["İNŞAAT", "Insaat", func(): ac("insaat")])
				l.append(["KOMUTAN", "Komuta", ana.harita_degistir])
			else:
				l.append(["HARİTA", "Harita", ana.harita_degistir])
		l.append(["MENÜ", "Menu", func(): ac("menu")])
	var imza := str(l.map(func(a): return a[0]))
	if imza == _eylem_imza:
		return
	_eylem_imza = imza
	for c in _eylemler.get_children():
		_eylemler.remove_child(c)
		c.queue_free()
	for a in l:
		var tut: bool = a.size() > 3
		var b := dugme(a[0], Callable() if tut else a[2], a[1])
		if tut:
			b.button_down.connect(func(): ana.mudahale = true)
			b.button_up.connect(func(): ana.mudahale = false)
		_eylemler.add_child(b)

# --- paneller ---

func kapat() -> void:
	_panel.set_meta("sil", false)
	_panel.hide()
	_panel_ad = ""

func acik_panel() -> String:
	return _panel_ad

func tazele() -> void:
	if _panel_ad != "":
		ac(_panel_ad, false)

func _satir(metin: String, dugme_yazi := "", is_: Callable = Callable(), acik := true) -> void:
	var s := HBoxContainer.new()
	var l := Label.new()
	l.text = metin
	l.add_theme_font_size_override("font_size", 13)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(l)
	if dugme_yazi != "":
		var b := dugme(dugme_yazi, is_, "", 120)
		b.disabled = not acik
		b.mouse_filter = Control.MOUSE_FILTER_PASS     # düğmeden sürükleyince liste kaysın
		s.add_child(b)
	_icerik.add_child(s)

func ac(ad: String, basa := true, veri = null) -> void:
	_panel_ad = ad
	_panel.show()
	if veri != null:
		_panel.set_meta("veri", veri)
	for c in _icerik.get_children():
		_icerik.remove_child(c)
		c.queue_free()
	if basa:
		(_icerik.get_parent() as ScrollContainer).scroll_vertical = 0
	var bas := {"menu": "Menü", "insaat": "İnşaat", "personel": "Personel", "arac": "Araç satın al",
		"gorev": "Görev", "bina": "Bina", "fps": "FPS ölçümü", "sonuc": "Ölçüm sonucu"}
	_satir(bas[ad].to_upper(), "KAPAT", kapat)
	match ad:
		"menu":
			_satir("Günlük gelir %s TL, gider %s TL" % [Oyun.para(Oyun.gelir()), Oyun.para(Oyun.gider())])
			_satir("Görevler: %d başarılı, %d başarısız" % [Oyun.k.basari, Oyun.k.basarisiz])
			_satir("Personel al ve eğit", "PERSONEL", func(): ac("personel"))
			_satir("Kara ve hava araçları", "ARAÇ AL", func(): ac("arac"))
			_satir("Birliği içtima alanına topla", "İÇTİMA", func(): kapat(); ana.ictima_degistir())
			_satir("Tatbikat için görev çağır", "ALARM", func(): kapat(); Oyun.gorev_baslat(), Oyun.gorev.is_empty())
			_satir("Helikopteri havalandır", "KALKIŞ", func(): kapat(); ana.helikopter_kaldir(), ana.heli_var())
			_satir("Görüntü: %s" % ("akıcı" if ana.akici else "kaliteli"), "DEĞİŞTİR", func(): ana.kalite_degistir(); tazele())
			_satir("Telefonda hız ölçümü", "FPS ÖLÇ", func(): ac("fps"))
			_satir("Vadi 47 savunma maçı", "ANA MENÜ", func(): Oyun.kaydet(); get_tree().change_scene_to_file("res://menu.tscn"))
			var emin: bool = _panel.get_meta("sil", false)
			_satir("Kaydı sil, baştan başla", "EMİN MİSİN?" if emin else "YENİ OYUN", func():
				if emin:
					ana.yeni_oyun()
				else:
					_panel.set_meta("sil", true)
					tazele())
		"insaat":
			for tip in Oyun.BINA:
				var b: Array = Oyun.BINA[tip]
				_satir("%s — %s TL\n%s" % [b[0], Oyun.para(b[1]), b[3]], "SEÇ",
					func(): kapat(); ana.yerlesim_basla(tip), Oyun.k.para >= b[1])
		"personel":
			_satir("Mevcut %d / %d. Maaş kişi başı günde %s TL." % [Oyun.mevcut(), Oyun.kapasite(), Oyun.para(Oyun.MAAS)])
			for tip in Oyun.PERSONEL:
				var p: Array = Oyun.PERSONEL[tip]
				_satir("%s: %d  (%s TL)" % [p[0], Oyun.k.personel[tip], Oyun.para(p[1])], "İŞE AL",
					func(): Oyun.ise_al(tip); tazele())
		"arac":
			_satir("Kara %d/%d, hava %d/%d" % [Oyun.arac_sayisi(false), Oyun.arac_yeri(false), Oyun.arac_sayisi(true), Oyun.arac_yeri(true)])
			for tip in Oyun.ARAC:
				var a: Array = Oyun.ARAC[tip]
				_satir("%s — %s TL" % [a[0], Oyun.para(a[1])], "SATIN AL", func(): Oyun.arac_al(tip); tazele())
		"gorev":
			var g: Dictionary = Oyun.gorev
			if g.is_empty() or g.durum != "bekliyor":
				kapat()
				return
			var gerek: Array = g.gerek.keys().map(func(t): return "%d %s" % [g.gerek[t], Oyun.PERSONEL[t][0]])
			_satir("%s. Ödül %s TL. Gereken ekip: %s.%s" % [g.ad, Oyun.para(g.odul), ", ".join(gerek),
				"" if Oyun.ekip_yeter() else " EKSİK: " + Oyun.eksik()])
			_satir("Ekip kendi halleder. Başarı %%%d" % int(Oyun.ihtimal() * 100), "EKİBİ GÖNDER",
				func(): kapat(); ana.gorev_yanitla("gonder"), Oyun.ekip_yeter())
			_satir("Haritadan izle, yarı yolda takviye kararı ver. +%10", "UZAKTAN YÖNET",
				func(): kapat(); ana.gorev_yanitla("uzaktan"), Oyun.ekip_yeter())
			_satir("Olay yerine git ve müdahale et. Kesin başarı, ödül 1,5 kat.", "BİZZAT KATIL",
				func(): kapat(); ana.gorev_yanitla("katil"))
		"bina":
			var b: Dictionary = _panel.get_meta("veri")
			var t: Array = Oyun.BINA[b.tip]
			_satir("%s — seviye %d\n%s" % [t[0], b.seviye, t[3]])
			if b.kalan > 0.0:
				_satir("İnşaat sürüyor: %d sn" % int(ceil(b.kalan)))
			elif int(b.seviye) < Oyun.EN_YUKSEK:
				var bedel := Oyun.yukseltme_bedeli(b)
				_satir("Seviye %d: %s TL" % [int(b.seviye) + 1, Oyun.para(bedel)], "YÜKSELT",
					func(): Oyun.yukselt(b); tazele(), Oyun.k.para >= bedel)
			else:
				_satir("En yüksek seviyede.")
		"fps":
			_satir("5 saniye ısınma, 30 saniye ölçüm. Telefonu şarja takma, ekrana dokunma.")
			_satir("Omuz kamerası, yürüyen birlik", "YAKIN", func(): kapat(); ana.olc("TPS"))
			_satir("Bütün üs yukarıdan", "KUŞ BAKIŞI", func(): kapat(); ana.olc("KUS"))
			_satir("Birlik toplu, yakından", "KALABALIK", func(): kapat(); ana.olc("KALABALIK"))
		"sonuc":
			var r: Dictionary = _panel.get_meta("veri")
			_satir("%s / %s\nFPS %s   %%95 kare %s ms   50 ms üstü %d\nÇizim %d   Üçgen %d   Tampon %s\nBu ekranın görüntüsünü al." % [
				r.etiket, "akıcı" if ana.akici else "kaliteli", r.fps, r.p95ms, r["50ms_ustu"], r.cizim, r.ucgen, r.tampon])
