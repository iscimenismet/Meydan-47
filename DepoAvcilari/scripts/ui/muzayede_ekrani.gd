extends Ekran
## Kapı açılışı > inceleme > teklif.

var saha: DepoSahasi
var m: Muzayede
var asama := "giris"
var sure := 20.0
var no := 0
var _t := 0.0
var _ust: VBoxContainer
var _alt: VBoxContainer
var _altyazi: Label
var _sayac: Label
var _fiyat: Label
var _lider: Label
var _cubuk: ProgressBar
var _dugmeler: Dictionary = {}
var _cipler: Array = []
var _bilgi: VBoxContainer
var _bakis := Vector2.ZERO
var _yan := 0.0
var _basis := Vector2.ZERO
var _suruklendi := 0.0
var _parmak: Dictionary = {}
var _notlar: Array = []
var _fiyat_goster := 0.0
var _hedef_kamera := Vector3(0, 2.5, 5.2)

func kur() -> void:
	var a: Dictionary = Oyun.d.aktif
	no = a.no
	var ilan := Oyun.ilan(no)
	saha = DepoSahasi.new()
	dunya.add_child(saha)
	saha.kur(a.depo, Oyun.rakip_verisi(a.rakipler), no, ilan.hava, int(Oyun.d.ayarlar.grafik))
	_hedef_kamera.z = 3.4 + saha.en * 0.75
	kamera_kur(Vector3(2.4, 2.8, 7.4), Vector3(0, 1.0, -0.5), 52)
	var dok := Control.new()
	dok.set_anchors_preset(Control.PRESET_FULL_RECT)
	dok.gui_input.connect(_dokunma)
	icerik.add_child(dok)
	_ust = bolge(false)
	bilgi_seridi(_ust, "DEPO %03d" % no)
	_altyazi = Tema.yazi(_ust, "", 36, Tema.METIN, true)
	_altyazi.add_theme_color_override("font_outline_color", Color.BLACK)
	_altyazi.add_theme_constant_override("outline_size", 10)
	_alt = bolge(true)
	saha.kepenk_acildi.connect(_incele)
	if not a.muzayede.is_empty() or a.incelendi:
		saha.acik_hemen()
		kamera.position = _hedef_kamera
		_artirma()
		return
	saha.kapali_hemen()
	_soyle("sunucu", "sunucu_01")
	saha.sunucu.oyna("gosterme")
	Tema.dugme(_alt, "Geç ›", func(): saha.atla()).name = "gec"
	var t := create_tween()
	t.tween_property(kamera, "position", _hedef_kamera, 3.2).set_trans(Tween.TRANS_SINE)
	var ac := saha.create_tween()  # sahne silinirse bu da durur
	ac.tween_interval(3.4)
	ac.tween_callback(saha.kapiyi_ac)

func _soyle(kim: String, id: String) -> void:
	Ses.soyle(id)
	var adlar := {"sunucu": "Sunucu", "kemal": "Kemal Usta", "ece": "Ece"}
	if _altyazi:
		_altyazi.text = "%s: %s" % [adlar.get(kim, kim), Veri.replik(id)]

func _bosalt_alt() -> void:
	for c in _alt.get_children():
		_alt.remove_child(c)
		c.queue_free()
	_dugmeler = {}
	_cipler = []
	_bilgi = null

# --- İnceleme -------------------------------------------------------------

func _incele() -> void:
	if asama != "giris":
		return
	asama = "inceleme"
	_bosalt_alt()
	kamera.position = _hedef_kamera
	sure = 20.0 + 4.0 * Oyun.d.yetenek.kesif
	_bilgi = Tema.panel(_alt, Color(Tema.PANEL, 0.9))
	var ust := Tema.satir(_bilgi)
	_sayac = Tema.yazi(ust, "", 40, Tema.VURGU)
	var h := Tema.satir(_alt)
	Tema.dugme(h, "‹ Sola", func(): _yan = clampf(_yan - 0.45, -0.9, 0.9), false, 34)
	Tema.dugme(h, "El feneri", func():
		saha.fener.visible = not saha.fener.visible, false, 32)
	Tema.dugme(h, "Sağa ›", func(): _yan = clampf(_yan + 0.45, -0.9, 0.9), false, 34)
	Tema.dugme(_alt, "Artırmaya başla", _artirma, true, 42, 126).name = "basla"
	_ozet()
	if Oyun.ilan(no).egitim:
		_soyle("kemal", "kemal_04")
		_kart("İpucu", "Parmağınla sürükle, iki parmakla (ya da tekerlekle) yakınlaş. Bir eşyaya veya kutuya dokun. Süre eğitimde işlemez.")
	elif "Ece" in Oyun.d.aktif.rakipler and randf() < 0.5:
		_soyle("ece", "ece_01")

## Yalnız kapıdan görünenlerin toplamı; kutuların içi bilinmez.
func _ozet() -> void:
	var lo := 0
	var hi := 0
	var ortulu := 0
	for o in Oyun.d.aktif.depo.esyalar:
		if o.yer != "acik":
			continue
		if saha.ortulu(o.uid):
			ortulu += 1
			continue
		var t := Ekonomi.tahmin(o, Oyun.d.talep, Oyun.d.yetenek.deger)
		lo += t[0]
		hi += t[1]
	var metin := "Görünenler: %s – %s\n%d kapalı kutu%s  •  Nakliye %s" % [Veri.tl(lo), Veri.tl(hi), Oyun.d.aktif.depo.konteynerler.size(),
		", %d örtülü eşya" % ortulu if ortulu > 0 else "", Veri.tl(Oyun.nakliye(Oyun.d.aktif.depo.boyut))]
	var l := Tema.yazi(_bilgi, metin, 30, Tema.SOLUK)
	l.name = "ozet"

func _kart(baslik: String, metin: String, isaret: String = "") -> void:
	if _bilgi == null:
		return
	for c in _bilgi.get_children():
		if c.name.begins_with("kart"):
			c.free()
	var v := VBoxContainer.new()
	v.name = "kart"
	_bilgi.add_child(v)
	Tema.yazi(v, baslik, 36, Tema.VURGU)
	Tema.yazi(v, metin, 30)
	if isaret != "":
		Tema.dugme(v, "Deftere işaretle (%d)" % _notlar.size(), func():
			if not isaret in _notlar:
				_notlar.append(isaret)
				ana.bildir("Deftere yazıldı: " + isaret, "bilgi"), false, 28, 80)

## Dokunulan noktadaki en yakın eşya/kutu.
func _sec(nokta: Vector2) -> String:
	var o := kamera.project_ray_origin(nokta)
	var y := kamera.project_ray_normal(nokta)
	var en := 1e9
	var secili := ""
	for id in saha.icerik.dugumler:
		var t: Node3D = saha.icerik.dugumler[id]
		if not t.visible:
			continue
		var s: Vector3 = t.get_meta("boyut")
		var kutu := AABB(Vector3(-s.x / 2, 0, -s.z / 2), s).grow(0.04)
		var ters := t.global_transform.affine_inverse()
		var vur = kutu.intersects_ray(ters * o, ters.basis * y)
		if vur != null:
			var u: float = o.distance_to(t.global_transform * vur)
			if u < en:
				en = u
				secili = id
	return secili

func _dokunuldu(nokta: Vector2) -> void:
	if asama != "inceleme":
		return
	var id := _sec(nokta)
	if id == "":
		return
	Ses.cal("tik")
	if id.begins_with("k:"):
		var kt: Dictionary = Oyun.d.aktif.depo.konteynerler[int(id.substr(2))]
		var metin := "İçi görünmüyor."
		if kt.tip == "koli":
			metin = "Üzerinde “%s” yazıyor. %s" % [kt.etiket, "Kapağı çökmüş, hafif duruyor." if kt.gorunum == "hafif" else "Dolgun ve ağır duruyor."]
		elif kt.tip == "kasa":
			metin = "Şifreli. Boşuna kilitlenmemiş olabilir."
		_kart(DepoUretici.KONTEYNER[kt.tip].ad, metin, "%s (%s)" % [DepoUretici.KONTEYNER[kt.tip].ad, kt.etiket])
	elif saha.ortulu(id):
		_kart("Örtü altında bir şey", "Silueti büyükçe. Ne olduğu ancak depo senin olursa belli olur.", "Örtülü eşya")
	else:
		for o in Oyun.d.aktif.depo.esyalar:
			if o.uid == id:
				var t := Ekonomi.tahmin(o, Oyun.d.talep, Oyun.d.yetenek.deger)
				var guven: int = int(35 + 9 * Oyun.d.yetenek.deger + 15 * float(saha.fener.visible))
				_kart(Veri.esya(o.tip).ad, "Tahmini: %s – %s\nDurum: %s  •  Güven %%%d" % [Veri.tl(t[0]), Veri.tl(t[1]),
					Ekonomi.kondisyon_ad(o.kon) if saha.fener.visible or Oyun.d.yetenek.deger >= 2 else "Belirsiz (fener tut)", guven], Veri.esya(o.tip).ad)

func _dokunma(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_parmak[e.index] = e.position
		else:
			_parmak.erase(e.index)
	elif e is InputEventScreenDrag:
		if _parmak.size() >= 2 and _parmak.has(e.index):
			for i in _parmak:
				if i != e.index:
					var once: float = _parmak[e.index].distance_to(_parmak[i])
					var simdi: float = e.position.distance_to(_parmak[i])
					if simdi > 1.0:
						_yakinlas(once / simdi)
					break
		_parmak[e.index] = e.position
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_basis = e.position
				_suruklendi = 0.0
			elif _suruklendi < 24.0:
				_dokunuldu(e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_yakinlas(0.9)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_yakinlas(1.1)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and _parmak.size() < 2 and asama != "giris":
		_suruklendi += e.relative.length()
		_bakis.x = clampf(_bakis.x + e.relative.x * 0.0012, -0.45, 0.45)
		_bakis.y = clampf(_bakis.y + e.relative.y * 0.0012, -0.3, 0.3)

func _yakinlas(k: float) -> void:
	if asama != "giris":
		kamera.fov = clampf(kamera.fov * k, 18.0, 56.0)

# --- Artırma --------------------------------------------------------------

func _artirma() -> void:
	if asama == "artirma":
		return
	asama = "artirma"
	Oyun.d.aktif.incelendi = true
	m = Oyun.muzayede_kur()
	m.teklif_geldi.connect(_teklif_geldi)
	m.sayim.connect(func(n): _soyle("sunucu", "sunucu_07" if n == 1 else "sunucu_08"))
	m.bitti.connect(_bitti)
	Oyun.muzayede_kaydet(m)
	_fiyat_goster = m.fiyat
	_bosalt_alt()
	var ciler := Tema.satir(_alt, 8)
	for x in m.rakipler:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", Tema.kutu(Color(Tema.PANEL, 0.9), 18, 10, Color(x.d.ust)))
		var l := Tema.yazi(p, x.d.ad, 24, Tema.METIN, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		ciler.add_child(p)
		_cipler.append(l)
	var v := Tema.panel(_alt, Color(Tema.PANEL, 0.95))
	var h := Tema.satir(v)
	_fiyat = Tema.yazi(h, Veri.tl(m.fiyat), 72, Tema.VURGU)
	_lider = Tema.yazi(h, "Açılış fiyatı", 32, Tema.SOLUK)
	_lider.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lider.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cubuk = ProgressBar.new()
	_cubuk.show_percentage = false
	_cubuk.max_value = Muzayede.SURE
	_cubuk.custom_minimum_size.y = 14
	v.add_child(_cubuk)
	var h1 := Tema.satir(_alt)
	_dugmeler.min = Tema.dugme(h1, "", func(): _ver(m.sonraki_teklif()), true, 38, 130)
	_dugmeler.min.name = "teklif"
	var h2 := Tema.satir(_alt)
	_dugmeler.iki = Tema.dugme(h2, "", func(): _ver(m.sonraki_teklif() + Ekonomi.artis(m.fiyat) * 2), false, 30)
	_dugmeler.bes = Tema.dugme(h2, "", func(): _ver(m.sonraki_teklif() + Ekonomi.artis(m.fiyat) * 8), false, 30)
	var h3 := Tema.satir(_alt)
	_dugmeler.ozel = Tema.dugme(h3, "Özel teklif", func(): _tutar_sor("Özel teklif", _ver), false, 30)
	_dugmeler.oto = Tema.dugme(h3, "Maks. belirle", func(): _tutar_sor("Bu tutara kadar otomatik teklif ver", func(n):
		m.oto_tavan = n
		ana.bildir("Otomatik teklif: en çok " + Veri.tl(n), "bilgi")), false, 30)
	_dugmeler.cekil = Tema.dugme(h3, "Çekil", func(): onayla("Bu depodan çekiliyorsun. Geri dönüş yok.", func():
		m.cekil()
		Oyun.muzayede_kaydet(m), "Çekil"), false, 30)
	_dugmeler.cekil.name = "cekil"
	if Oyun.ilan(no).egitim:
		_soyle("kemal", "kemal_05")
	elif m.lider == -2 and m.fiyat == 5000:
		_soyle("sunucu", "sunucu_02")
	else:
		_altyazi.text = "Sunucu: %s ile açıyorum!" % Veri.tl(m.fiyat)
	_guncelle()

func _tutar_sor(baslik: String, tamam: Callable) -> void:
	var v := pencere(baslik)
	var alt := m.sonraki_teklif()
	var ust: int = maxi(alt, Oyun.d.para)
	var deger := [alt]
	var l := Tema.yazi(v, Veri.tl(alt), 60, Tema.VURGU, true)
	var s := HSlider.new()
	s.min_value = alt
	s.max_value = ust
	s.step = 250
	s.value = alt
	s.custom_minimum_size.y = 90
	v.add_child(s)
	s.value_changed.connect(func(x):
		deger[0] = int(x)
		l.text = Veri.tl(x))
	var h := Tema.satir(v)
	Tema.dugme(h, "Vazgeç", func(): kapat(v))
	Tema.dugme(h, "Tamam", func():
		kapat(v)
		tamam.call(deger[0]), true)

func _ver(tutar: int) -> void:
	var yap := func():
		if not m.oyuncu_teklif(maxi(tutar, m.sonraki_teklif()), Oyun.d.para):
			Ses.cal("hata")
	# Büyük sıçramada yanlış dokunmayı engelle.
	if tutar > m.sonraki_teklif() + Oyun.d.para * 0.3:
		onayla("%s teklif vereceksin. Emin misin?" % Veri.tl(tutar), yap)
	else:
		yap.call()

func _teklif_geldi(kim: int, tutar: int) -> void:
	Ses.cal("teklif", 1.25 if kim == -1 else 1.0)
	var kim_ad := "Sen"
	if kim >= 0:
		kim_ad = m.rakipler[kim].d.ad
		saha.karakterler[kim].oyna("teklif")
		_cipler[kim].text = "%s\n%s" % [kim_ad, Veri.tl(tutar)]
	if kim >= 0 and m.rakipler[kim].d.ad == "Ece" and tutar == 5500:
		_soyle("ece", "ece_02")
	elif tutar == 6000:
		_soyle("sunucu", "sunucu_03")
	elif tutar == 12500:
		_soyle("sunucu", "sunucu_05")
	elif m.sonraki_teklif() == 7000:
		_soyle("sunucu", "sunucu_04")
	elif m.teklif_sayisi % 4 == 0:
		_soyle("sunucu", "sunucu_06")
	else:
		Ses.sus()
		_altyazi.text = "Sunucu: %s! — %s" % [Veri.tl(tutar), kim_ad]
	Oyun.muzayede_kaydet(m)

func _guncelle() -> void:
	var t := m.sonraki_teklif()
	var verebilir := not m.sonuc and not m.oyuncu_cekildi and m.lider != -1
	_dugmeler.min.text = "Teklif ver  %s" % Veri.tl(t)
	if m.lider == -1:
		_dugmeler.min.text = "En yüksek teklif sende"
	elif m.oyuncu_cekildi:
		_dugmeler.min.text = "Çekildin"
	elif t > Oyun.d.para:
		_dugmeler.min.text = "Bakiyen yetmiyor"
	_dugmeler.min.disabled = not verebilir or t > Oyun.d.para
	var a := Ekonomi.artis(m.fiyat)
	for s in [["iki", t + a * 2], ["bes", t + a * 8]]:
		_dugmeler[s[0]].text = Veri.tl(s[1])
		_dugmeler[s[0]].disabled = not verebilir or s[1] > Oyun.d.para
	_dugmeler.ozel.disabled = not verebilir or t > Oyun.d.para
	_dugmeler.oto.disabled = m.sonuc or m.oyuncu_cekildi or t > Oyun.d.para
	_dugmeler.cekil.disabled = m.sonuc or m.oyuncu_cekildi or m.lider == -1
	_lider.text = "Açılış fiyatı" if m.lider == -2 else ("Sende!" if m.lider == -1 else m.rakipler[m.lider].d.ad)
	_lider.add_theme_color_override("font_color", Tema.iyi() if m.lider == -1 else Tema.SOLUK)
	_cubuk.value = m.kalan

func _bitti(kazanan: int, tutar: int) -> void:
	_soyle("sunucu", "sunucu_09")
	var depo: Dictionary = Oyun.d.aktif.depo
	var egitim: bool = Oyun.ilan(no).egitim
	var ece := -1
	for i in m.rakipler.size():
		if m.rakipler[i].d.ad == "Ece":
			ece = i
	for i in saha.karakterler.size():
		saha.karakterler[i].oyna("sevinc" if i == kazanan else "uzgun")
	var kazandim := Oyun.muzayede_bitir(m)
	var baslik := "Depo senin!" if kazandim else ("Satılamadı" if kazanan == -2 else "%s aldı" % m.rakipler[kazanan].d.ad)
	var v := pencere(baslik)
	Ses.cal("para" if kazandim else "hata")
	if kazandim:
		Tema.yazi(v, "Depo bedeli: %s\nNakliye: %s\nKasanda kalan: %s" % [Veri.tl(tutar), Veri.tl(Oyun.nakliye(depo.boyut)), Veri.tl(Oyun.d.para)], 38, Tema.METIN, true)
		Tema.dugme(v, "Depoya gir", func(): ana.git("depo"), true, 42, 130).name = "depoya_gir"
	else:
		if kazanan == ece:
			Ses.soyle("ece_06", false)
		elif ece >= 0:
			Ses.soyle("ece_05", false)
		if kazanan >= 0 and not Oyun.d.kacan.is_empty():
			var k: Dictionary = Oyun.d.kacan[0]
			Tema.yazi(v, "%s ödedi. Dedikoduya göre içinden yaklaşık %s'lik mal çıktı; en iyisi: %s." % [Veri.tl(tutar), Veri.tl(k.deger), k.en], 34, Tema.METIN, true)
		Tema.dugme(v, "Artırmalara dön", func(): ana.git("ilanlar"), true, 40, 120).name = "don"
	if egitim and not kazandim:
		Oyun.d.egitim = false

func _process(dt: float) -> void:
	_t += dt
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_parmak.clear()
	if asama != "giris":
		_yan = clampf(_yan, -0.9, 0.9)
		kamera.position = kamera.position.lerp(_hedef_kamera + Vector3(_yan, 0, 0), minf(1.0, dt * 5.0))
		var sallanma := 0.0 if Oyun.d.ayarlar.az_animasyon else sin(_t * 0.9) * 0.002
		kamera.rotation = Vector3(-0.33 + _bakis.y + sallanma, _bakis.x, 0)
	else:
		kamera.look_at(Vector3(0, 1.0, -0.5))
	saha.fener.global_transform = kamera.global_transform
	if asama == "inceleme":
		if not Oyun.ilan(no).egitim:
			sure -= dt
		_sayac.text = "İnceleme: %d sn" % ceili(sure) if not Oyun.ilan(no).egitim else "İnceleme (süresiz)"
		if sure <= 0.0:
			_artirma()
	elif asama == "artirma" and not m.sonuc:
		m.adimla(dt, Oyun.d.para)
		if not m.sonuc:
			_guncelle()
	if asama == "artirma":
		_fiyat_goster = lerpf(_fiyat_goster, m.fiyat, minf(1.0, dt * 12.0))
		_fiyat.text = Veri.tl(m.fiyat if Oyun.d.ayarlar.az_animasyon else _fiyat_goster)
