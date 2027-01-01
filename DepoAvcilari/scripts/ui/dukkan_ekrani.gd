extends Ekran

var sahne: DukkanSahnesi
var _alt: VBoxContainer
var _ust: VBoxContainer
var _suruklendi := 0.0
var _bakis := 0.0
var _yan := 0.0

func kur() -> void:
	kamera_kur(Vector3(0, 2.9, 3.2), Vector3(0, 0.65, -2.5), 66)
	var dok := Control.new()
	dok.set_anchors_preset(Control.PRESET_FULL_RECT)
	dok.gui_input.connect(_dokunma)
	icerik.add_child(dok)
	_ust = bolge(false)
	_alt = bolge(true)
	_alt.offset_bottom = -170
	_alt.offset_top = -170
	alt_menu("dukkan")
	_yenile()
	var m: Dictionary = Oyun.d.musteri
	if not m.is_empty():
		sahne.musteri_getir(m.uid.hash())

func _sahne_kur() -> void:
	var eski := sahne
	sahne = DukkanSahnesi.new()
	dunya.add_child(sahne)
	sahne.kur(Oyun.d.envanter, int(Oyun.d.ayarlar.grafik))
	if eski:
		eski.queue_free()
		dunya.remove_child(eski)
		if not Oyun.d.musteri.is_empty():
			sahne.musteri_getir(Oyun.d.musteri.uid.hash())

func _yenile() -> void:
	_sahne_kur()
	_paneller()

func _paneller() -> void:
	for kap in [_ust, _alt]:
		for c in kap.get_children():
			kap.remove_child(c)
			c.queue_free()
	bilgi_seridi(_ust)
	var p := Tema.panel(_ust, Color(Tema.PANEL, 0.8))
	Tema.yazi(p, "%s  •  Raf %d/%d birim  •  %d eşya" % [Oyun.d.dukkan_ad, Oyun.dukkan_hacmi(), Oyun.dukkan().kapasite, Oyun.d.envanter.size()], 30, Tema.SOLUK)
	if Oyun.d.egitim and not Oyun.d.envanter.is_empty():
		Tema.yazi(p, "Kemal Usta: Raftaki eşyaya dokunup temizle; sonra müşteri çağır, sat.", 30, Tema.VURGU)
	var m: Dictionary = Oyun.d.musteri
	if not m.is_empty():
		_musteri_paneli()
		return
	var v := Tema.panel(_alt, Color(Tema.PANEL, 0.92))
	var b := Tema.dugme(v, "Sıradaki müşteri  (%d)" % Oyun.d.musteri_kalan, _musteri, true, 40, 124)
	b.name = "musteri"
	b.disabled = Oyun.d.musteri_kalan <= 0 or Oyun.d.envanter.is_empty()
	if Oyun.d.envanter.is_empty():
		Tema.yazi(v, "Raflar boş. Açık artırmadan depo al.", 30, Tema.SOLUK, true)
	var h := Tema.satir(v)
	if not Oyun.d.aktif.is_empty():
		Tema.dugme(h, "Depoya dön", func(): ana.devam(), true)
	Tema.dugme(h, "Teslimat işi", func():
		if Oyun.teslimat_isi():
			Ses.cal("motor")
			_paneller()
		else:
			ana.bildir("Bugünkü teslimatı yaptın.", "bilgi"), false, 32).name = "teslimat"
	var g := Tema.dugme(h, "Günü bitir", _gun_sor, false, 32)
	g.name = "gun"
	g.disabled = not Oyun.d.aktif.is_empty()

func _musteri_paneli() -> void:
	var m: Dictionary = Oyun.d.musteri
	var o := Oyun.envanter(m.uid)
	if o.is_empty():
		Oyun.musteri_gonder()
		_paneller()
		return
	var v := Tema.panel(_alt, Color(Tema.PANEL, 0.95))
	Tema.yazi(v, "%s  •  %s" % [m.tip, Veri.esya(o.tip).ad], 36, Tema.VURGU)
	Tema.yazi(v, "“%s”" % m.soz, 36)
	Tema.yazi(v, "Etiket %s  •  Teklifi %s  •  Maliyetin %s" % [Veri.tl(o.fiyat), Veri.tl(m.teklif), Veri.tl(o.get("maliyet", 0))], 28, Tema.SOLUK)
	Tema.dugme(v, "Kabul et  %s" % Veri.tl(m.teklif), func(): _sonuc(Oyun.pazarlik(m.teklif)), true, 38, 116).name = "kabul"
	var h := Tema.satir(v)
	var orta := int((m.teklif + o.fiyat) / 2 / 50) * 50
	Tema.dugme(h, "%s iste" % Veri.tl(orta), func(): _sonuc(Oyun.pazarlik(orta)), false, 30).disabled = orta <= m.teklif
	Tema.dugme(h, "Fiyatta ısrar", func(): _sonuc(Oyun.pazarlik(o.fiyat)), false, 30).disabled = o.fiyat <= m.teklif
	Tema.dugme(h, "Satma", func():
		Oyun.musteri_gonder()
		sahne.musteri_gonder()
		_paneller(), false, 30).name = "satma"

func _musteri() -> void:
	if not Oyun.musteri_cagir():
		return
	Ses.cal("zil")
	Ses.soyle(Oyun.d.musteri.ses)
	sahne.musteri_getir(Oyun.d.musteri.uid.hash())
	_paneller()

func _sonuc(s: String) -> void:
	match s:
		"satildi":
			Ses.cal("para")
			Ses.soyle("musteri_06")
			ana.bildir("Satıldı!", "iyi")
			if Oyun.d.egitim:
				Oyun.d.egitim = false
				Oyun.mesaj("Kemal Usta", "İşi kaptın evlat. Bundan sonrası sende.")
				Oyun.kaydet()
			sahne.musteri_gonder()
			_yenile()
		"gitti":
			Ses.cal("hata")
			ana.bildir("Müşteri sinirlenip çıktı.", "kotu")
			sahne.musteri_gonder()
			_paneller()
		_:
			Ses.soyle(Oyun.d.musteri.ses)
			_paneller()

func _gun_sor() -> void:
	onayla("Günü bitir?\nKira ve elektrik: %s" % Veri.tl(Oyun.kira()), func():
		var o := Oyun.gunu_bitir()
		var v := pencere("Gün %d bitti" % o.gun)
		Tema.yazi(v, "Gider: %s\n\nHaber: %s\n\nKasada: %s" % [Veri.tl(o.kira), o.haber, Veri.tl(Oyun.d.para)], 36, Tema.METIN, true)
		Tema.dugme(v, "Yeni güne başla", func():
			kapat(v)
			_yenile(), true).name = "yeni_gun", "Bitir")

func _dokunma(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_suruklendi = 0.0
		elif _suruklendi < 24.0:
			_dokunuldu(e.position)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_suruklendi += e.relative.length()
		_yan = clampf(_yan - e.relative.x * 0.004, -1.5, 1.5)

func _dokunuldu(nokta: Vector2) -> void:
	var o := kamera.project_ray_origin(nokta)
	var y := kamera.project_ray_normal(nokta)
	var en := 1e9
	var secili := ""
	for uid in sahne.raf_dugumleri:
		var t: Node3D = sahne.raf_dugumleri[uid]
		var s: Vector3 = t.get_meta("boyut") / t.scale
		var ters := t.global_transform.affine_inverse()
		var vur = AABB(Vector3(-s.x / 2, 0, -s.z / 2), s).grow(0.08).intersects_ray(ters * o, ters.basis * y)
		if vur != null and o.distance_to(t.global_transform * vur) < en:
			en = o.distance_to(t.global_transform * vur)
			secili = uid
	if secili != "":
		EsyaPenceresi.ac(self, secili, _yenile)

func _process(dt: float) -> void:
	_bakis = lerpf(_bakis, _yan, minf(1.0, dt * 6.0))
	kamera.position.x = _bakis
