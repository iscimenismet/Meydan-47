extends Ekran
## Kazanılan depo: kutu aç, eşyaları yükle ya da yerinde sat, ayrıl.

var saha: DepoSahasi
var _alt: VBoxContainer
var _kapasite: Label
var _cubuk: ProgressBar
var _bilgi: VBoxContainer
var _secili := ""
var _cikanlar: Dictionary = {}  # uid -> Node3D (kutudan çıkıp öne dizilenler)
var _bakis := Vector2.ZERO
var _suruklendi := 0.0
var _basis := Vector2.ZERO
var _ayrildi := false

func kur() -> void:
	var a: Dictionary = Oyun.d.aktif
	saha = DepoSahasi.new()
	dunya.add_child(saha)
	var ilan := Oyun.ilan(a.no)
	saha.kur(a.depo, [], a.no, ilan.get("hava", "Güneşli"), int(Oyun.d.ayarlar.grafik))
	saha.acik_hemen()
	saha.gorevli.visible = false
	saha.sunucu.visible = false
	kamera_kur(Vector3(0, 2.5, 1.1 + saha.en * 0.55), Vector3(0, 0.5, -1.0), 58)
	var dok := Control.new()
	dok.set_anchors_preset(Control.PRESET_FULL_RECT)
	dok.gui_input.connect(_dokunma)
	icerik.add_child(dok)
	var ust := bolge(false)
	bilgi_seridi(ust, "DEPO %03d" % a.no)
	var p := Tema.panel(ust, Color(Tema.PANEL, 0.85))
	_kapasite = Tema.yazi(p, "", 32)
	_cubuk = ProgressBar.new()
	_cubuk.show_percentage = false
	_cubuk.custom_minimum_size.y = 16
	p.add_child(_cubuk)
	_alt = bolge(true)
	_bilgi = Tema.panel(_alt, Color(Tema.PANEL, 0.94))
	var h := Tema.satir(_alt)
	Tema.dugme(h, "Eşya listesi", _liste, false, 34).name = "liste"
	Tema.dugme(h, "Otomatik yükle", _otomatik, false, 34).name = "otomatik"
	var h2 := Tema.satir(_alt)
	Tema.dugme(h2, "Ek sefer", _ek_sefer, false, 34).name = "ek_sefer"
	Tema.dugme(h2, "Depodan ayrıl", _ayril_sor, true, 34).name = "ayril"
	# Kayıttan dönüşte açık kutular açık, alınanlar yok.
	for k in a.depo.konteynerler.size():
		if a.depo.konteynerler[k].acildi:
			Modeller.ac(saha.icerik.dugumler["k:%d" % k].get_child(0), 0.01)
	_diz()
	_sec("")
	if a.egitim:
		ana.bildir("Bir kutuya dokunup aç. Sandığı unutma!", "bilgi")
		Ses.soyle("kemal_07")

## Alınanları gizler, açılan kutulardan çıkanları eşiğin önüne dizer.
func _diz() -> void:
	var a: Dictionary = Oyun.d.aktif
	var x: float = -saha.en / 2 + 0.15
	var z := 0.35
	for o in Oyun.acik_esyalar():
		if o.yer == "acik" and saha.icerik.dugumler.has(o.uid):
			continue
		if not _cikanlar.has(o.uid):
			var n := Modeller.esya(o)
			var s := Modeller.sinir(n)
			var t := Node3D.new()
			saha.add_child(t)
			var olcek := minf(1.0, 0.6 / maxf(0.01, maxf(s.size.x, s.size.y)))
			t.scale = Vector3.ONE * maxf(olcek, 0.35)
			var mz := s.get_center()
			n.position = Vector3(-mz.x, -s.position.y, -mz.z)
			t.add_child(n)
			t.set_meta("boyut", s.size)
			_cikanlar[o.uid] = t
	for uid in _cikanlar:
		var t: Node3D = _cikanlar[uid]
		t.visible = not uid in a.alinan
		if not t.visible:
			continue
		var w: float = maxf(0.16, (t.get_meta("boyut") as Vector3).x * t.scale.x)
		if x + w > saha.en / 2 - 0.1:
			x = -saha.en / 2 + 0.15
			z += 0.45
		t.position = Vector3(x + w / 2, 0.01, z)
		x += w + 0.08
	for uid in saha.icerik.dugumler:
		if not uid.begins_with("k:"):
			saha.icerik.dugumler[uid].visible = not uid in a.alinan
	var h := Oyun.kamyon_hacmi()
	_kapasite.text = "Kamyonet %d / %d birim   •   Dükkân %d / %d   •   Sefer %d" % [h, Oyun.arac().kapasite, Oyun.dukkan_hacmi(), Oyun.dukkan().kapasite, a.sefer]
	_cubuk.max_value = Oyun.arac().kapasite
	_cubuk.value = h

func _hedefler() -> Dictionary:
	var c := {}
	for uid in saha.icerik.dugumler:
		if saha.icerik.dugumler[uid].visible:
			c[uid] = saha.icerik.dugumler[uid]
	for uid in _cikanlar:
		if _cikanlar[uid].visible:
			c[uid] = _cikanlar[uid]
	return c

func _dokunma(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_basis = e.position
				_suruklendi = 0.0
			elif _suruklendi < 24.0:
				var o := kamera.project_ray_origin(e.position)
				var y := kamera.project_ray_normal(e.position)
				var en := 1e9
				var secili := ""
				var h := _hedefler()
				for id in h:
					var t: Node3D = h[id]
					var s: Vector3 = t.get_meta("boyut")
					var ters := t.global_transform.affine_inverse()
					var vur = AABB(Vector3(-s.x / 2, 0, -s.z / 2), s).grow(0.05).intersects_ray(ters * o, ters.basis * y)
					if vur != null and o.distance_to(t.global_transform * vur) < en:
						en = o.distance_to(t.global_transform * vur)
						secili = id
				if secili != "":
					Ses.cal("tik")
					_sec(secili)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			kamera.fov = clampf(kamera.fov * 0.9, 22, 60)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			kamera.fov = clampf(kamera.fov * 1.1, 22, 60)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_suruklendi += e.relative.length()
		_bakis.x = clampf(_bakis.x + e.relative.x * 0.0012, -0.5, 0.5)
		_bakis.y = clampf(_bakis.y + e.relative.y * 0.0012, -0.35, 0.35)

func _process(_dt: float) -> void:
	kamera.rotation = Vector3(-0.6 + _bakis.y, _bakis.x, 0)

func _sec(id: String) -> void:
	_secili = id
	for c in _bilgi.get_children():
		_bilgi.remove_child(c)
		c.queue_free()
	if id == "":
		Tema.yazi(_bilgi, "Kutulara ve eşyalara dokun.  Açılmamış kutu: %d" % Oyun.acilmamis(), 32, Tema.SOLUK, true)
		return
	if id.begins_with("k:"):
		var k := int(id.substr(2))
		var kt: Dictionary = Oyun.d.aktif.depo.konteynerler[k]
		Tema.yazi(_bilgi, DepoUretici.KONTEYNER[kt.tip].ad + (" — “%s”" % kt.etiket if kt.etiket != "" else ""), 38, Tema.VURGU)
		if kt.acildi:
			Tema.yazi(_bilgi, "Açıldı. İçinden çıkanlar önde duruyor.", 30, Tema.SOLUK)
		else:
			Tema.dugme(_bilgi, "Aç", func(): _kutu_penceresi(k), true, 40, 120).name = "ac"
		return
	var o := Oyun.depo_esya(id)
	if saha.ortulu(id):
		Tema.yazi(_bilgi, "Örtü altında bir şey", 38, Tema.VURGU)
		Tema.dugme(_bilgi, "Örtüyü çek", func():
			saha.ortu_cek(id)
			await get_tree().create_timer(0.5).timeout
			if _secili == id:
				_sec(id), true).name = "ortu"
		return
	var e := Veri.esya(o.tip)
	var t := Ekonomi.tahmin(o, Oyun.d.talep, Oyun.d.yetenek.deger)
	Tema.yazi(_bilgi, e.ad, 40, Color(Veri.denge().nadirlik_renk[int(e.nadir)]))
	Tema.yazi(_bilgi, "%s  •  %s  •  %d birim  •  %s kg\nTahmini: %s – %s" % [Veri.denge().nadirlik_ad[int(e.nadir)], Ekonomi.kondisyon_ad(o.kon), e.hacim,
		str(e.kg), Veri.tl(t[0]), Veri.tl(t[1])], 30)
	var h := Tema.satir(_bilgi)
	Tema.dugme(h, "Yükle", func():
		if Oyun.yukle_kamyona(id):
			Ses.cal("karton")
			_diz()
			_sec(""), true, 34, 108).name = "yukle"
	Tema.dugme(h, "İncele", func(): _incele_penceresi(o), false, 32, 108)
	Tema.dugme(h, "Sat %s" % Veri.tl(int(Ekonomi.deger(o, Oyun.d.talep) * (float(Veri.denge().toptanci_orani) - 0.1))), func():
		onayla("%s yerinde, ucuza satılacak." % e.ad, func():
			if Oyun.yerinde_sat(id) > 0:
				Ses.cal("para")
				_diz()
				_sec(""), "Sat"), false, 28, 108)
	if o.tip in ["deri_koltuk", "komodin", "masa", "sandik", "radyo"] and not o.get("arandi", false):
		var ipucu: String = "  (bir şey tıkırdıyor…)" if o.has("gizli") and Oyun.d.yetenek.kesif >= 2 else ""
		Tema.dugme(_bilgi, "Gizli bölmeyi ara" + ipucu, func():
			var g := Oyun.gizli_ara(id)
			if g.is_empty():
				ana.bildir("Gizli bir şey yok.", "bilgi")
				_sec(id)
			else:
				_diz()
				_kesif([g], "Gizli bölme!"), false, 32, 100).name = "gizli"

func _incele_penceresi(o: Dictionary) -> void:
	var v := pencere(Veri.esya(o.tip).ad)
	var i := Inceleme.new(700)
	v.add_child(i)
	i.goster(Modeller.esya(o))
	Tema.yazi(v, "Parmağınla döndür.", 28, Tema.SOLUK, true)
	Tema.dugme(v, "Kapat", func(): kapat(v), true)

## Bandı sürükleyerek kes (ya da mandalı kaldır), kapaklar açılır, içindekiler tek tek çıkar.
func _kutu_penceresi(k: int) -> void:
	var kt: Dictionary = Oyun.d.aktif.depo.konteynerler[k]
	var v := pencere(DepoUretici.KONTEYNER[kt.tip].ad)
	var i := Inceleme.new(700)
	v.add_child(i)
	var model := Modeller.konteyner(kt.tip)
	i.goster(model, 1.15)
	i.pivot.rotation = Vector3(0.25, -0.35, 0)
	var durum := {"ilerleme": 0.0, "bitti": false, "vurus": 0}
	var yonerge := Tema.yazi(v, "", 34, Tema.METIN, true)
	var cubuk := ProgressBar.new()
	cubuk.max_value = 1.0
	cubuk.step = 0.001
	cubuk.show_percentage = false
	cubuk.custom_minimum_size.y = 40
	v.add_child(cubuk)
	var ac := func():
		if durum.bitti:
			return
		durum.bitti = true
		var icinden := Oyun.kutu_ac(k)
		Ses.cal("karton" if kt.tip == "koli" else "kapak")
		Modeller.ac(model, 0.05 if Oyun.d.ayarlar.az_animasyon else 0.4)
		Modeller.ac(saha.icerik.dugumler["k:%d" % k].get_child(0), 0.4)
		await get_tree().create_timer(0.2 if Oyun.d.ayarlar.az_animasyon else 1.1).timeout
		if not is_instance_valid(self):
			return
		kapat(v)
		_diz()
		_sec("")
		if icinden.is_empty():
			ana.bildir("Kutu boş: sadece eski gazete ve ambalaj.", "kotu")
		else:
			_kesif(icinden)
	if kt.tip == "kasa":
		yonerge.text = "İbre yeşil bölgedeyken çevir (3 kez)."
		var bolge_ := ColorRect.new()
		bolge_.color = Color(Tema.iyi(), 0.4)
		bolge_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bolge_.anchor_left = 0.4
		bolge_.anchor_right = 0.62
		bolge_.anchor_bottom = 1.0
		cubuk.add_child(bolge_)
		var tw := cubuk.create_tween().set_loops()
		tw.tween_property(cubuk, "value", 1.0, 0.9)
		tw.tween_property(cubuk, "value", 0.0, 0.9)
		Tema.dugme(v, "Çevir", func():
			if cubuk.value >= 0.4 and cubuk.value <= 0.62:
				durum.vurus += 1
				Ses.cal("kilit", 1.0 + 0.15 * durum.vurus)
				yonerge.text = "Tık! %d / 3" % durum.vurus
				if durum.vurus >= 3:
					tw.kill()
					ac.call()
			else:
				durum.vurus = 0
				Ses.cal("hata")
				yonerge.text = "Kaçtı. Baştan.", true).name = "cevir"
	else:
		yonerge.text = "Bandı kesmek için parmağını yana sürükle." if kt.tip == "koli" else "Mandalı açmak için parmağını yana sürükle."
		var adim := [0]
		i.surukleme = func(rel: Vector2):
			if durum.bitti:
				return
			durum.ilerleme += absf(rel.x) / 900.0
			cubuk.value = durum.ilerleme
			if int(durum.ilerleme * 7) > adim[0]:
				adim[0] = int(durum.ilerleme * 7)
				Ses.cal("bant", randf_range(0.85, 1.15))
			if durum.ilerleme >= 1.0:
				ac.call()
	var h := Tema.satir(v)
	Tema.dugme(h, "Sonra", func(): kapat(v))
	Tema.dugme(h, "Hızlı aç" if kt.tip != "kasa" else "Çilingir 750 TL", func():
		if kt.tip == "kasa":
			if Oyun.d.para < 750:
				ana.bildir("Paran yetmiyor.", "kotu")
				return
			Oyun.para(-750, "Çilingir")
		ac.call()).name = "hizli"

## Çıkan eşyaları tek tek tanıtır.
func _kesif(liste: Array, baslik: String = "") -> void:
	var v := pencere(baslik)
	var i := Inceleme.new(620)
	v.add_child(i)
	var ad := Tema.yazi(v, "", 46, Tema.METIN, true)
	var alt := Tema.yazi(v, "", 32, Tema.SOLUK, true)
	var sira := [0]
	var goster := func():
		var o: Dictionary = liste[sira[0]]
		var e := Veri.esya(o.tip)
		var nadir := int(e.nadir)
		i.goster(Modeller.esya(o), 1.6)
		i.create_tween().tween_method(func(x): i._uzak = x; i._kamera(), 3.4, 2.1, 0.5).set_trans(Tween.TRANS_BACK)
		ad.text = e.ad
		ad.add_theme_color_override("font_color", Color(Veri.denge().nadirlik_renk[nadir]))
		var t := Ekonomi.tahmin(o, Oyun.d.talep, Oyun.d.yetenek.deger)
		alt.text = "%s  •  %s\nTahmini: %s – %s   (%d/%d)" % [Veri.denge().nadirlik_ad[nadir], Ekonomi.kondisyon_ad(o.kon), Veri.tl(t[0]), Veri.tl(t[1]), sira[0] + 1, liste.size()]
		if nadir >= 2:
			Ses.cal("kesif", 1.0 + (nadir - 2) * 0.06)
			var isik := ColorRect.new()
			isik.color = Color(Veri.denge().nadirlik_renk[nadir], 0.35)
			isik.set_anchors_preset(Control.PRESET_FULL_RECT)
			isik.mouse_filter = Control.MOUSE_FILTER_IGNORE
			kok.add_child(isik)
			var tw := isik.create_tween()
			tw.tween_property(isik, "color:a", 0.0, 0.7)
			tw.tween_callback(isik.queue_free)
		else:
			Ses.cal("karton", 1.3)
	var h := Tema.satir(v)
	Tema.dugme(h, "Hepsini geç", func(): kapat(v)).name = "gec"
	Tema.dugme(h, "Sonraki ›", func():
		sira[0] += 1
		if sira[0] >= liste.size():
			kapat(v)
		else:
			goster.call(), true).name = "sonraki"
	goster.call()

func _liste() -> void:
	var v := pencere("Depodaki eşyalar")
	var s := ScrollContainer.new()
	s.custom_minimum_size.y = 1000
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = 24
	v.add_child(s)
	var l := Tema.sutun(s, 10)
	var liste := Oyun.acik_esyalar()
	if liste.is_empty():
		Tema.yazi(l, "Görünürde alınacak eşya yok.", 34, Tema.SOLUK, true)
	for o in liste:
		if saha.ortulu(o.uid):
			continue
		var e := Veri.esya(o.tip)
		var t := Ekonomi.tahmin(o, Oyun.d.talep, Oyun.d.yetenek.deger)
		var uid: String = o.uid
		var b := Tema.dugme(l, "%s  (%d br)   ~%s" % [e.ad, e.hacim, Veri.tl((t[0] + t[1]) / 2)], func():
			kapat(v)
			_sec(uid), false, 32, 100)
		b.add_theme_color_override("font_color", Color(Veri.denge().nadirlik_renk[int(e.nadir)]))
	Tema.dugme(v, "Kapat", func(): kapat(v), true)

## Birim başına değeri en yüksek olandan başlayarak doldurur.
func _otomatik() -> void:
	var liste := Oyun.acik_esyalar().filter(func(o): return not saha.ortulu(o.uid))
	liste.sort_custom(func(p, q): return float(Ekonomi.deger(p)) / float(Veri.esya(p.tip).hacim) > float(Ekonomi.deger(q)) / float(Veri.esya(q.tip).hacim))
	var n := 0
	for o in liste:
		if Oyun.kamyon_hacmi() + int(Veri.esya(o.tip).hacim) <= Oyun.arac().kapasite:
			if Oyun.yukle_kamyona(o.uid):
				n += 1
	Ses.cal("karton")
	ana.bildir("%d eşya yüklendi." % n if n > 0 else "Yüklenecek yer ya da eşya yok.", "bilgi")
	_diz()
	_sec("")

func _ek_sefer() -> void:
	if Oyun.d.aktif.kamyon.is_empty():
		ana.bildir("Kamyonet zaten boş.", "bilgi")
		return
	onayla("Yükü dükkâna götürüp geri döneceksin.\nEk nakliye: %s" % Veri.tl(Oyun.nakliye(Oyun.d.aktif.depo.boyut)), func():
		Ses.cal("motor")
		Oyun.ek_sefer()
		ana.git("depo"), "Git")

func _ayril_sor() -> void:
	var kalan := Oyun.acik_esyalar().size()
	var uyari := ""
	if Oyun.acilmamis() > 0:
		uyari += "%d açılmamış kutu var!\n" % Oyun.acilmamis()
	if kalan > 0:
		uyari += "%d eşya depoda kalacak ve kaybolacak.\n" % kalan
	var git := func():
		if _ayrildi:
			return
		_ayrildi = true
		var no: int = Oyun.d.aktif.no
		Ses.cal("motor")
		Oyun.depodan_ayril()
		ana.git("sonuc", no)
	if uyari == "":
		git.call()
	else:
		onayla(uyari + "Yine de ayrılıyor musun?", git, "Ayrıl")
