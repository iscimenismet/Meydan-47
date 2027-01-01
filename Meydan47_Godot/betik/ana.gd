extends Control
## Ana ekran: karakol, şehir haritası, saha ve pencereler arasında geçişi yönetir.

const A := preload("res://betik/arayuz.gd")
const SEKME := [["nobet", "Nöbet"], ["gorev", "Görevler"], ["filo", "Filo"], ["kadro", "Kadro"], ["gelistir", "Geliştir"], ["op", "Operasyon"]]
const REHBER := ["Nöbet buradan başlar. Vardiyayı başlat, şehirden ihbarlar gelecek.",
	"İlk ihbar düştü. Süre dolmadan Ekip gönder’e dokun.",
	"Ekip varınca sarı Emir ver çıkar. Ona dokun, Ayır ve sakinleştir’i seç: yavaştır ama güven kazandırır.",
	"Bir olaya kendin inebilirsin. Yönet ile sahaya geç, daha çok ödenek ve yıldız kazan.",
	"Ekip seç ve gideceği yere dokun. Anons gerginliği hızla düşürür.",
	"Vardiya görevleri sağ üstte. Ödüller vardiya sonunda ödenir."]

var ekran := "karakol"
var sekme := "serbest" if Oyun.acik else "nobet"
var dikey := false
var saha: Saha
var karakol3b: Node3D
var kam: Camera3D
var hedef := Vector2.ZERO
var uzaklik := 46.0
var _son: Array = []           # görev sonu çekimi: [kalan sn, sonuç]; bitince sonuç penceresi
var _yak := 1.0              # olay kamerası: çatışmada uzaklığın çarpanı
var _yak_p := Vector2.ZERO    # ve bakışın olaya kayması
var _sahne_once: Array = []      # saha içi sahne başlamadan önceki bakış: [hedef, uzaklık, plan]
var izle := true            # sokak görevinde kamera hattı izler
var hiz := 1.0
var masa_hizi := 1.0
var durdu := false
var resim := {}
var portre := {}
var ust: UstCizim
var arka: Control       # ekran katmanı
var pencere_kat: Control
var _dolap: Control
var _kart := {}
var _imza := ""
var _not := ""
var _not_sn := 0.0
var _son_op := -1
var _kuyruk: Array = []
var _bas = null
var _surukle := false
var _parmak := {}
var _kistir := 0.0
var _rehber_kutu = null
## İlk kavga, kaza ve yangında sıradaki adımı gösteren kart.
const DERS := {"fight": "İLK KAVGA", "crash": "İLK KAZA", "fire": "İLK YANGIN"}
var _ders_kutu: PanelContainer
var _pad_imza := ""
var _u := {}
var _esc := Callable()   # açık pencerede Esc tuşunun işi
var _avlu: Array = []
var _yol: Array = []   # karakolun önünden geçen arabalar: [düğüm, hız]
var telefon := false
var yerlesim := false    # araç yerleşimi modu: zaman durur, araçlar sürüklenir
var _tut = null
var _tut_ilk := []
var _tut_fark := Vector2.ZERO
var bariyer_mod := false
var final: Final = null       # hikâyenin son sahnesi
var sinema: Sinema = null   # ihbar açılış filmi oynarken dolu
var _gorus := [Vector2.ZERO, 46.0]   # yerleşimden önceki bakış
var kam_aci := 0.0         # dağ görevinde kamera döndürülür
var _burgu := 100.0        # iki parmağın son açısı

func _en_yakin_bakis() -> float: return 9.0 if saha != null and saha.konvoy is Dag else 18.0
func _sinir_hedef(h: Vector2) -> Vector2:
	if saha != null and saha.konvoy is Dag: return h.clamp(Vector2(-90, -255), Vector2(90, 235))
	if saha != null and saha.konvoy != null and saha.konvoy.uzun: return h.clamp(Vector2(-60, -220), Vector2(60, saha.konvoy.yol_sonu - 40.0))
	return h.clamp(Vector2(-115, -150), Vector2(115, 70))


func _ready() -> void:
	theme = A.tema()
	telefon = Oyun.telefon()
	get_tree().quit_on_go_back = false
	Olcum.oturum_ac(Oyun.k, int(Time.get_unix_time_from_system() / 86400.0))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	kam = Camera3D.new()
	kam.fov = 38
	kam.far = 420
	kam.near = .5      # üst üste binen döşeme katmanları web derinliğinde karışmasın
	add_child(kam)
	ust = UstCizim.new()
	ust.kam = kam
	ust.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ust)
	arka = _tam()
	pencere_kat = _tam()
	Oyun.haber.connect(func(t):
		_not = t
		_not_sn = 5.0
		if ekran == "saha" and saha != null and saha._mesaj_sn <= 0: saha.soyle(t))
	Oyun.vardiya_bitti.connect(func(r): _kuyruk.append(func(): _rapor(r)))
	Oyun.uzaklastirildi.connect(func(c, x): _kuyruk.append(func(): _uzaklastirma(c, x)))
	Oyun.karar_geldi.connect(func(q): _kuyruk.append(func(): _karar(q)))
	get_viewport().size_changed.connect(_boyut)
	_boyut()
	Doga.sade = Oyun.kal() == 0
	_karakol_kur()
	_kalite()
	goster("karakol")
	_resimleri_cek()
	_gunluk()

## Yeni oyuncu ilk vardiyasını bitirmeden ödül penceresiyle karşılanmaz; botlarda (kayıt kapalı) çıkmaz.
func _gunluk() -> void:
	if not Oyun.kayit_acik or Oyun.k.vardiya < 1 or pencere_acik(): return
	var yerel: float = Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60
	var o := Oyun.gunluk_odul(int(yerel / 86400.0))
	if o.is_empty(): return
	var t := "[color=#ffd257]+%s ödenek[/color]\n\n%d. gün art arda geldin." % [Oyun.lira(o.para), o.seri]
	t += " Yarın gelirsen +%s." % Oyun.lira(50 + 30 * mini(o.seri, 6)) if o.seri < 7 else " En yüksek günlük ödüldesin."
	pencere("Günlük ödenek", t, [["Al", func(): pass, "ana"]])
	goster(ekran)

## Sonuç tek satırlık metne çevrilir: telefonda paylaşım penceresi, yoksa pano.
func _paylas(metin: String) -> void:
	if OS.has_feature("web"):
		var m := JSON.stringify(metin)
		JavaScriptBridge.eval("navigator.share ? navigator.share({text: %s}).catch(function(){}) : navigator.clipboard.writeText(%s)" % [m, m])
	else:
		DisplayServer.clipboard_set(metin)
	_not = "Sonuç hazır: istediğin yere yapıştır."
	_not_sn = 4.0

func _tam() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c

func _boyut() -> void:
	var s := DisplayServer.window_get_size()
	var yeni := s.y > s.x
	# Telefonda aynı düğme parmakla basılacak kadar büyür.
	var olcu := (Vector2i(480, 860) if yeni else Vector2i(900, 500)) if telefon else (Vector2i(520, 900) if yeni else Vector2i(1280, 720))
	if get_window().content_scale_size != olcu: get_window().content_scale_size = olcu
	if yeni != dikey:
		dikey = yeni
		if is_inside_tree() and karakol3b != null: goster(ekran)

## Çentik ve yuvarlak köşe payı: sol, üst, sağ, alt (arayüz biriminde).
func _pay() -> Vector4:
	if not OS.has_feature("mobile"): return Vector4(26, 0, 26, 0) if telefon and not dikey else Vector4.ZERO
	var g := DisplayServer.get_display_safe_area()
	var w := Vector2(DisplayServer.window_get_size())
	if g.size == Vector2i.ZERO or w.x < 1: return Vector4.ZERO
	var o := size / w
	return Vector4(maxf(0, g.position.x) * o.x, maxf(0, g.position.y) * o.y, maxf(0, w.x - g.end.x) * o.x, maxf(0, w.y - g.end.y) * o.y)

## Akıcılık bekçisi: telefon yetişemezse önce çözünürlük, en son gölge ve parlama iner; rahatlayınca geri çıkar.
## Seçilen ayarı değiştirmez. Çözünürlük işe yaramıyorsa (düşük güç modu gibi) görüntüyü boşuna bozmaz.
const KADEME := [[1.0, 2], [.9, 2], [.9, 1], [.85, 0], [.75, 0]]      # önce gölge kısılır, çözünürlük en son
var _kademe := 0
var _olc := [0.0, 0]          # süre, kare
var _olc_z := 0.0
var _az := 0
var _cok := 0
var _ilk_hiz := 0.0
var _inis := 0                # art arda inilen kademe
var _cikti := false           # bir kez geri çıkıldı; yine düşerse orada kalır
var _kilit := false
func _hiz_bekcisi() -> void:
	# Gerçek saat kullanılır: oyunun dt değeri kırpılır, çok düşük hızı gizler.
	var z := Time.get_ticks_msec() / 1000.0
	var dt := z - _olc_z
	_olc_z = z
	if not telefon or _kilit or ekran != "saha" or saha == null or sinema != null or dt > 3.0:
		_olc = [0.0, 0]
		return
	_olc[0] += dt
	_olc[1] += 1
	if _olc[0] < 2.0: return
	var h: float = _olc[1] / _olc[0]
	_olc = [0.0, 0]
	_az = _az + 1 if h < 48 else 0
	_cok = _cok + 1 if h > 57 else 0
	if _az >= 2:
		_az = 0
		if _inis == 0: _ilk_hiz = h
		elif _inis >= 2 and h < _ilk_hiz * 1.08:
			_kilit = true
			return _kademe_al(_kademe - _inis)
		if _kademe == KADEME.size() - 1: return
		_inis += 1
		_kademe_al(_kademe + 1)
	elif _cok >= 10 and _kademe > 0 and not _cikti:
		_cok = 0
		_inis = 0
		_cikti = true
		_kademe_al(_kademe - 1)

func _kademe_al(n: int) -> void:
	_kademe = n
	Oyun.kal_tavan = KADEME[n][1]
	_kalite()

## Görüntü kalitesi: 0 hızlı, 1 dengeli, 2 yüksek.
func _kalite() -> void:
	var n: int = Oyun.kal()
	Doga.sade = n == 0
	var v := get_viewport()
	v.msaa_3d = [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][n]      # kenar yumuşatma hiç kapanmaz: araçlar piksel piksel görünür
	v.scaling_3d_scale = minf([.9, 1.0, 1.0][Oyun.k.kalite], KADEME[_kademe][0])
	# Tarayıcı zaten ekran hızında çağırır; ayrıca sınır koymak kare atlatır.
	Engine.max_fps = 60 if telefon and not OS.has_feature("web") else 0
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][n], true)
	for kok in [karakol3b, saha]:
		if kok == null: continue
		Isik.kalite(kok, n)
		for g in kok.find_children("*", "DirectionalLight3D", true, false): g.shadow_enabled = n > 0

func bosalt(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

## Araç ve amir küçük resimleri bir kez çizilip bellekte tutulur.
func _resimleri_cek() -> void:
	if DisplayServer.get_name() == "headless": return
	var v := SubViewport.new()
	v.size = Vector2i(240, 150)
	v.own_world_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.msaa_3d = Viewport.MSAA_4X
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(c)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-50, 25, 0)
	g.light_energy = .7
	v.add_child(g)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0, 0, 0, 0)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("dcebfa")
	we.environment.ambient_light_energy = .5
	v.add_child(we)
	var kok := Node3D.new()
	v.add_child(kok)
	add_child(v)
	c.look_at_from_position(Vector3(-7, 6, -9), Vector3(0, .9, 0))
	for k in Oyun.veri.arac.size():
		if k in Oyun.EMEKLI: continue
		bosalt(kok)
		var m := Modeller.arac_dugum(k)
		kok.add_child(m)
		if k in [5, 14]: m.position = Vector3(0, -2.3, -1.7)      # kuyruk uzun: kareye ortala
		c.size = 12.0 if k == 5 else 14.5 if k == 14 else 5.4 if k == 42 else 9.5 if k == 43 else 13.0 if k == 46 else 6.2 if k == 47 else (2.6 if k in [7, 30] else m.mesh.get_aabb().size.z * .66)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		resim[k] = ImageTexture.create_from_image(v.get_texture().get_image())
		for j in 3: await get_tree().process_frame   # model örmek bir kareyi doldurur; araya boş kare girsin
	v.size = Vector2i(130, 130)
	c.look_at_from_position(Vector3(-1.4, 2.0, -4), Vector3(0, 1.2, 0))
	c.size = 1.35
	for i in Oyun.veri.amir.size():
		bosalt(kok)
		kok.add_child(Modeller.figur_dugum(Oyun.veri.amir[i][4], 0, i))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		portre[i] = ImageTexture.create_from_image(v.get_texture().get_image())
	v.queue_free()
	if ekran == "karakol": goster("karakol")
	_isit()

## Sahada ilk kez görünen kişi ve araç modeli o anda örülürse görüntü takılır; hepsi menüdeyken teker teker hazırlanır.
func _isit() -> void:
	var isler := []
	for tip in Uniforma.BIRIM: for sd in [false, true]: isler.append(Modeller.figur.bind(tip, sd))
	for b in Modeller.BAS: for ek in ["", ":s"]: for sd in [false, true]: isler.append(Modeller.figur.bind("h:" + b + ek, sd))
	for k in [93, 94, 95]: isler.append(Modeller.arac.bind(k))
	for i in isler:
		i.call()
		for j in 2: await get_tree().process_frame

func _tablo(t, boy: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.custom_minimum_size = boy
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# --- Karakol sahnesi ---------------------------------------------------------

func _karakol_kur() -> void:
	if karakol3b != null: karakol3b.queue_free()
	_avlu.clear()
	karakol3b = Node3D.new()
	add_child(karakol3b)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_color = Color("cfdfe8")
	Isik.ortam(e, Color("86abd8"), Color("c6d2dc"), Color("8c8474"), .74)
	e.fog_enabled = true
	e.fog_light_color = Color("c3d5e0")
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_density = .62
	e.fog_depth_begin = 78.0
	e.fog_depth_end = 210.0
	e.fog_depth_curve = .8
	e.fog_sky_affect = 0.0
	Modeller.gokyuzu(false)
	Isik.ton(e, false, Oyun.kal(), 1.0)
	we.environment = e
	karakol3b.add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-42, -40, 0)
	g.light_energy = 1.5
	g.shadow_blur = 1.0
	g.light_color = Color("ffe9c8")
	g.shadow_enabled = true
	g.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	g.directional_shadow_max_distance = 110
	karakol3b.add_child(g)
	_yol = Karargah.kur(karakol3b)
	var bn := MeshInstance3D.new()
	bn.mesh = Karargah.bina(Oyun.k.gel)
	karakol3b.add_child(bn)
	var tb := Label3D.new()
	tb.text = "MEYDAN 47"
	tb.font = A.baslik_font
	tb.font_size = 160
	tb.outline_size = 24
	tb.outline_modulate = Color("103b82")
	tb.pixel_size = .0112
	tb.position = Vector3(0, 5.05, 2.45)
	tb.position.z = 2.46
	karakol3b.add_child(tb)
	var avlu: Array = Oyun.veri.sira.filter(func(i): return Oyun.k.filo[i] > 0 and not i in Oyun.HAVA and Oyun.mesgul(i) < Oyun.k.filo[i])
	avlu = avlu.slice(-8)
	avlu.reverse()
	for i in avlu.size():
		var d := Modeller.arac_dugum(avlu[i])
		d.set_meta("arac", avlu[i])
		d.position = Vector3((-1 if i % 2 else 1) * (4.6 + (i / 2) * 2.7), 0, minf(7.4, 11.0 + d.mesh.get_aabb().position.z))
		d.rotation.y = PI
		karakol3b.add_child(d)
	if Oyun.k.filo[5] + Oyun.k.filo[14] > 0: 
		var hl := Modeller.arac_dugum(5 if Oyun.k.filo[5] else 14)
		hl.position = Vector3(-9, 14.5, 3)
		hl.rotation.y = 2.2
		karakol3b.add_child(hl)
		_avlu.append([hl, "", 0])
	var kisi := [[-1.6, 5.6, "police"], [1.6, 5.4, "shield"], [0.0, 7.0, "chief"], [2.9, 6.6, "fire"], [-2.9, 6.8, "medic"], [-2.2, 9.6, "k9"], [1.5, 9.3, "gendarme"], [3.1, 9.2, "special"], [.2, 9.9, "traffic"]]
	for i in kisi.size():
		var m := Modeller.figur_dugum(kisi[i][2], 0, i)
		_avlu.append([m, kisi[i][2], i])
		m.position = Vector3(kisi[i][0], 0, kisi[i][1])
		m.rotation.y = PI
		karakol3b.add_child(m)
	var kp := MeshInstance3D.new()
	kp.mesh = Modeller.kopek()
	kp.position = Vector3(-1.4, 0, 9.8)
	kp.rotation.y = PI
	karakol3b.add_child(kp)
	if Oyun.kal() == 0: g.shadow_enabled = false


# --- Ekran geçişi ------------------------------------------------------------

func goster(ad: String) -> void:
	ekran = ad
	bosalt(arka)
	_imza = ""
	_pad_imza = ""
	_u = {}
	ust.visible = ad == "saha"
	if karakol3b != null: karakol3b.visible = ad == "karakol"
	if saha != null: saha.visible = ad == "saha"
	for w in karakol3b.find_children("*", "WorldEnvironment", true, false) if karakol3b else []: w.environment.background_energy_multiplier = 1.0
	match ad:
		"karakol": _karakol_ekrani()
		"sehir": _sehir_ekrani()
		"saha": _saha_ekrani()
	_rehber_ciz()

func _cuzdan() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var kap := func(c: Control, w: float):
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", A.kutu(Color("0d2747ee"), 11, Color("43709b"), 8))
		p.custom_minimum_size.x = w
		p.add_child(c)
		h.add_child(p)
		return p
	var r := A.kutudaki([A.baslik(Oyun.rutbe_adi(), 15, A.SOLUK), A.cubuk(Oyun.rutbe_orani(), A.ALTIN)])
	r.add_theme_constant_override("separation", 4)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.get_child(0).clip_text = true
	A.esnek(kap.call(r, 110 if dikey else 170))
	kap.call(A.baslik(Oyun.kasa(), 23, A.ALTIN), 0)
	var g: float = Oyun.k.guven
	var c := A.KIRMIZI if g < 40 else (A.ALTIN if g < 70 else Color("55e6b0"))
	var gk := A.kutudaki([A.baslik("Güven  %d" % roundi(g), 16, Color.WHITE if g >= 40 else A.KIRMIZI), A.cubuk(g / 100.0, c)])
	gk.add_theme_constant_override("separation", 4)
	kap.call(gk, 96)
	return h

func _cuzdan_yenile() -> void:
	if not _u.has("cuzdan") or not is_instance_valid(_u.cuzdan): return
	var im := "%d/%d/%d" % [Oyun.k.para, Oyun.k.xp, Oyun.k.guven]
	if _u.get("cimza") == im: return
	_u.cimza = im
	bosalt(_u.cuzdan)
	_u.cuzdan.add_child(A.esnek(_cuzdan()))

func _kenar(ic: Control, sol: float, ust_: float, sag: float, alt: float) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	var g := _pay()
	for x in [["margin_left", sol + g.x], ["margin_top", ust_ + g.y], ["margin_right", sag + g.z], ["margin_bottom", alt + g.w]]: m.add_theme_constant_override(x[0], int(x[1]))
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(ic)
	return m

func _karakol_ekrani() -> void:
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ad := A.kutudaki([A.baslik("MEYDAN 47", 15, A.ALTIN), A.baslik("Karakol", 30)])
	ad.add_theme_constant_override("separation", -6)
	bar.add_child(A.esnek(ad))
	var cz := HBoxContainer.new()
	_u.cuzdan = cz
	if not dikey: bar.add_child(cz)
	bar.add_child(A.dugme("Menü", _menu))
	var dis := A.kutudaki([bar])
	if dikey: dis.add_child(cz)
	dis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dis.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for l in ad.get_children():
		l.add_theme_color_override("font_outline_color", A.LACI)
		l.add_theme_constant_override("outline_size", 8)
	arka.add_child(_kenar(dis, 18, 14, 18, 14))
	_cuzdan_yenile()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", A.kutu(Color("12325a"), 20, Color("4a7aa5"), 0))
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	if dikey:
		p.anchor_top = .42
		p.offset_left = 10; p.offset_right = -10; p.offset_bottom = -10 - _pay().w
	else:
		p.anchor_left = .46 if telefon else .52
		p.offset_top = 66 if telefon else 86; p.offset_right = -22 - _pay().z; p.offset_bottom = -10 if telefon else -20
	arka.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var ser := PanelContainer.new()
	ser.add_theme_stylebox_override("panel", A.kutu(Color("0a2140"), 18, Color.TRANSPARENT, 6))
	var sk := HBoxContainer.new()
	sk.add_theme_constant_override("separation", 3)
	ser.add_child(sk)
	v.add_child(ser)
	# Açık sürümde bütün geliştirmeler tamamdır; o sekmenin yerini serbest oyun alır.
	for s in ([["serbest", "Serbest"]] + SEKME.filter(func(x): return x[0] != "gelistir")) if Oyun.acik else SEKME:
		var b := A.dugme(s[1], func():
			sekme = s[0]
			Ses.tik()
			goster("karakol"))
		b.add_theme_font_size_override("font_size", 16 if dikey else 19)
		var isim := s[0] as String
		A.boya(b, Color("2a5f96") if isim == sekme else Color("0a2140"), Color.WHITE if isim == sekme else Color("a9c8e2"))
		if (isim == "gelistir" and Oyun.veri.gelistirme.any(func(g): return Oyun.gelisir_mi(g.id))) or (isim == "op" and Oyun.adimlar_tamam() and not Oyun.k.op.has(Oyun.bolum().op)) or (isim == "gorev" and Oyun.adimlar_tamam() and Oyun.k.op.has(Oyun.bolum().op)):
			b.add_theme_color_override("font_color", A.ALTIN)
		for st in ["normal", "hover", "pressed"]:
			var x := b.get_theme_stylebox(st) as StyleBoxFlat
			x.set_border_width_all(0)
			x.content_margin_left = 6; x.content_margin_right = 6
		sk.add_child(A.esnek(b))
	var kay := ScrollContainer.new()
	kay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(kay)
	_dolap = VBoxContainer.new()
	_dolap.add_theme_constant_override("separation", 10)
	var mk := MarginContainer.new()
	for x in ["left", "right", "top", "bottom"]: mk.add_theme_constant_override("margin_" + x, 14)
	mk.add_child(_dolap)
	kay.add_child(A.esnek(mk))
	match sekme:
		"serbest": _s_serbest()
		"kampanya": _s_kampanya()
		"nobet": _s_nobet()
		"gorev": _s_gorev()
		"filo": _s_filo()
		"kadro": _s_kadro()
		"gelistir": _s_gelistir()
		"op": _s_op()

func _ek(c: Control) -> Control:
	_dolap.add_child(c)
	return c

func _kampanya_dugmesi() -> void:
	var n: int = Oyun.k.get("kampanya", {}).size()
	var q: Dictionary = Oyun.veri.ihbar[Oyun.KAMPANYA[Oyun.kampanya_sirada()]]
	_ek(A.ikili("Kampanya · %d/%d" % [n, Oyun.KAMPANYA.size()], "Sıradaki: %s" % q.name, func():
		sekme = "kampanya"
		Ses.tik()
		goster("karakol"), "ana"))

func _s_kampanya() -> void:
	_ek(A.baslik("Kampanya", 30))
	_ek(A.etiket("Önce açık vardiyayı bitir." if Oyun.v.acik else "Otuz görev sırayla açılır; her beşincisi planlı büyük operasyon. Araçları merkez verir, ödül ilk başarıda.", 15, A.SOLUK, true))
	var yildizlar: Dictionary = Oyun.k.get("kampanya", {})
	for n in Oyun.KAMPANYA.size():
		var q: Dictionary = Oyun.veri.ihbar[Oyun.KAMPANYA[n]]
		var y: int = yildizlar.get(n, 0)
		var ac := Oyun.kampanya_acik(n)
		var alt: String = ("★".repeat(y) + "☆".repeat(3 - y)) if y > 0 else ("Hazır" if ac else "Önceki görevle açılır")
		if (n + 1) % 5 == 0: alt = "Büyük operasyon · " + alt
		var b := A.ikili("%d. %s" % [n + 1, q.name], alt, func(): _kampanya_plan(n), "ana" if n == Oyun.kampanya_sirada() else "")
		b.disabled = Oyun.v.acik or not ac
		if b.disabled: b.modulate.a = .6
		_ek(b)

func _kampanya_plan(n: int) -> void:
	var q: Dictionary = Oyun.veri.ihbar[Oyun.KAMPANYA[n]]
	var baslik := "%d/%d · %s" % [n + 1, Oyun.KAMPANYA.size(), q.name]
	if q.has("karayel"):
		var d := []
		for adet in [4, 3, 2, 1]: d.append(["%d zırhlı · %d komando" % [adet, adet * Karayel.KOLTUK], func(): _kampanya_basla(n, adet), "ana" if adet == 4 else ""])
		d.append(["Vazgeç", kapat_pencere, ""])
		pencere(baslik, q.get("brief", "") + KARAYEL_IPUCU, d)
		return
	pencere(baslik, q.get("brief", ""), [["Başlat", func(): _kampanya_basla(n), "ana"], ["Vazgeç", kapat_pencere, ""]])

func _kampanya_basla(n: int, zirh := 0) -> void:
	var i: int = Oyun.KAMPANYA[n]
	var q: Dictionary = Oyun.veri.ihbar[i]
	var r := Oyun.yeni_satir(i)
	r.birim = q.fleet.duplicate() if zirh == 0 else range(zirh).map(func(_i): return Karayel.ARAC)
	r.serbest = true
	r.kampanya = n
	if q.kind == "fight": r.yontem = "calm" if not q.has("savun") else "baton"
	_saha_ac(r)

func _s_nobet() -> void:
	_kampanya_dugmesi()
	if Oyun.v.acik:
		var n: int = Oyun.v.satir.filter(func(r): return r.kapali == 0).size()
		_ek(A.baslik("%d. vardiya sürüyor" % Oyun.v.no, 17, Color("8fdcf0")))
		_ek(A.baslik("%d ihbar açık" % n, 36))
		_ek(A.etiket("Karakoldayken vardiya durur. Ödeneğini harcayıp geri dönebilirsin.", 15, A.SOLUK, true))
		var b := A.dugme("Vardiyaya dön", func(): goster("sehir"), "ana")
		b.custom_minimum_size.y = 58
		b.add_theme_font_size_override("font_size", 25)
		_ek(b)
		_ek(A.baslik("Vardiya görevleri"))
		for x in _gorev_satirlari(): _ek(x)
	else:
		_ek(A.baslik("İlk nöbetin" if Oyun.k.vardiya == 0 else "%d vardiya tamamlandı" % Oyun.k.vardiya, 17, Color("8fdcf0")))
		_ek(A.baslik("%d. vardiya" % (Oyun.k.vardiya + 1), 38))
		var t := 0
		for i in Oyun.k.filo: t += i
		_ek(A.etiket("%d araç ve %d amir hazır. İhbarlara zamanında ekip çıkar, gerekirse sahaya kendin in." % [t, Oyun.k.kadro.size()], 15, A.SOLUK, true))
		var b := A.dugme("Vardiyayı başlat", _vardiya_basla, "ana")
		b.custom_minimum_size.y = 58
		b.add_theme_font_size_override("font_size", 25)
		_ek(b)
	var q := Oyun.bolum()
	if not q.is_empty():
		var n := 0
		for i in q.steps.size(): if Oyun.adim(i) >= q.steps[i].n: n += 1
		_ek(A.ikili("%d. bölüm · %s" % [Oyun.k.bolum + 1, q.title], "Operasyon hazır" if n == q.steps.size() and not Oyun.k.op.has(q.op) else ("Bölüm ödülünü al" if n == q.steps.size() else _siradaki(q)), func():
			sekme = "gorev"
			goster("karakol")))
	if Oyun.k.guven < 35: _ek(A.etiket("Halk güveni düşük. Sıfıra inerse görevden uzaklaştırılırsın. İhbar kaçırma, kavgaları konuşarak çöz.", 15, Color("ffd9d3"), true))
	elif Oyun.k.vardiya > 0 and Oyun.itfaiye_sayisi() == 0 and Oyun.oneri() != 25:
		_ek(A.etiket("İtfaiye aracın yok, yangın ihbarı gelmiyor. Arazöz %s." % Oyun.lira(Oyun.arac_fiyati(25)), 15, A.SOLUK, true))
	elif Oyun.k.vardiya > 0 and Oyun.oneri() >= 0:
		var i := Oyun.oneri()
		_ek(A.ikili("Önerilen araç · " + Oyun.veri.arac[i], "%s · %s" % [Oyun.veri.rol[i], Oyun.lira(Oyun.arac_fiyati(i))], func(): pencere(Oyun.veri.arac[i] + " alınsın mı?", "%s\n\nFiyatı %s, kasada %s var." % [Oyun.veri.rol[i], Oyun.lira(Oyun.arac_fiyati(i)), Oyun.kasa()], [["Satın al", func():
			if Oyun.arac_al(i): Ses.para()
			kapat_pencere()
			_karakol_kur()
			goster("karakol"), "ana"], ["Vazgeç", kapat_pencere, ""]])))
	elif Oyun.k.para >= 300 and Oyun.k.vardiya > 0: _ek(A.etiket("Kasanda %s var. Filo veya Geliştir sekmesinde değerlendir." % Oyun.kasa(), 15, A.SOLUK, true))

## Bölümde bitmemiş ilk görev.
func _siradaki(q: Dictionary) -> String:
	for i in q.steps.size():
		if Oyun.adim(i) < q.steps[i].n: return "Sıradaki: %s · %d / %d" % [q.steps[i].t, Oyun.adim(i), q.steps[i].n]
	return ""

func _vardiya_basla() -> void:
	if Oyun.k.vardiya == 0 and not Oyun.k.mektup:
		var q := Oyun.bolum()
		Oyun.k.mektup = true
		return pencere("1. bölüm · " + q.title, "[b]%s[/b]\n%s" % [q.from, q.intro], [["Göreve başla", _vardiya_basla, "ana"]])
	Oyun.vardiya_baslat()
	if Oyun.k.rehber == 0: Oyun.k.rehber = 1
	Ses.siren()
	goster("sehir")

func _gorev_satirlari() -> Array:
	var a := []
	for m in Oyun.v.gorev:
		var t := Oyun.gorev(m.id)
		a.append(A.satir(t.t, "✓" if m.tamam else ("%d / %d" % [m.n, t.n] if t.n > 1 else Oyun.lira(Oyun.gorev_odulu()[0])), A.TURKUAZ if m.tamam else A.ALTIN))
	return a

func _s_gorev() -> void:
	var q := Oyun.bolum()
	if q.is_empty():
		_ek(A.baslik("Hikâye tamamlandı", 30))
		_ek(A.etiket("Kırlangıçlar dağıldı. Seferberlik operasyonları seni bekliyor.", 15, A.SOLUK, true))
		_ek(A.dugme("Final törenini izle", _final_ac, "ana"))
		_ek(A.dugme("%d. sezonu başlat" % (Oyun.k.sezon + 1), func(): pencere("%d. sezon başlasın mı?" % (Oyun.k.sezon + 1), "Hikâye ve operasyon yıldızları baştan başlar, kasan en çok 2.000 lira kalır. Rütben, filon, kadron, geliştirmelerin ve madalyaların durur. İhbarlar daha hızlı sıkışır, ödenek artar.", [["Vazgeç", kapat_pencere, ""], ["Başlat", func():
			Oyun.yeni_sezon()
			sekme = "nobet"
			_sonra(), "ana"]])))
	else:
		_ek(A.baslik("%d / %d. bölüm · %s" % [Oyun.k.bolum + 1, Oyun.veri.hikaye.size(), q.from], 16, Color("8fdcf0")))
		_ek(A.baslik(q.title, 34))
		_ek(A.etiket(q.intro, 15, Color("dbe9f7"), true))
		for i in q.steps.size():
			var t: bool = Oyun.adim(i) >= q.steps[i].n
			_ek(A.satir(q.steps[i].t, "✓" if t else "%d / %d" % [Oyun.adim(i), q.steps[i].n], A.TURKUAZ if t else A.ALTIN))
		var hazir := Oyun.adimlar_tamam()
		var bitti: bool = Oyun.k.op.has(q.op)
		_ek(A.satir("Bölüm operasyonu · " + Oyun.veri.operasyon[q.op].title, "✓" if bitti else ("Hazır" if hazir else "Kilitli"), A.TURKUAZ if bitti or hazir else Color("8fabc4"), Color.WHITE if hazir else Color("8fabc4")))
		if hazir:
			_ek(A.dugme("Bölümü kapat · " + Oyun.lira(q.money) if bitti else "Operasyona git", func():
				if not bitti:
					_op_plan(q.op)
					return
				Oyun.bolum_kapat()
				if Oyun.bolum().is_empty():
					_final_ac()
					return
				Ses.zafer()
				pencere(q.title + " · tamamlandı", "[b]%s[/b]\n%s\n\n%s ödenek · %d deneyim" % [q.from, q.outro, Oyun.lira(q.money), q.xp], [["Devam et", func(): _sonra(), "ana"]]), "ana"))
	if Oyun.acik and not q.is_empty(): _ek(A.dugme("Final törenini izle", _final_ac))
	_ek(A.baslik("Madalyalar · %d / %d" % [Oyun.k.madalya.size(), Oyun.veri.madalya.size()]))
	var g := GridContainer.new()
	g.columns = 2
	_ek(A.esnek(g))
	for i in Oyun.veri.madalya.size():
		var m: Array = Oyun.veri.madalya[i]
		var var_: bool = Oyun.k.madalya.has(i)
		var n: int = mini(m[3], Oyun.k.sayac.get(m[2], 0))
		var p := PanelContainer.new()
		if var_: p.add_theme_stylebox_override("panel", A.kutu(Color("5f4a18"), 13, Color("d8ab3d")))
		var v := A.kutudaki([A.baslik(m[0], 19), A.etiket(m[1], 13, A.SOLUK, true)])
		if var_: v.add_child(A.baslik("Kazanıldı", 15, A.ALTIN))
		else:
			v.add_child(A.cubuk(float(n) / m[3]))
			v.add_child(A.etiket("%d / %d · %s" % [n, m[3], Oyun.lira(m[4])], 13, A.SOLUK))
		v.add_theme_constant_override("separation", 3)
		p.add_child(v)
		g.add_child(A.esnek(p))

## Son bölüm kapanınca tören oynar. Görevler sekmesinden yeniden izlenebilir.
func _final_ac() -> void:
	kapat_pencere()
	Oyun.k.final = 1
	Oyun.kaydet()
	_karakol_kur()
	goster("karakol")
	for x in _avlu: x[0].visible = false
	for x in _yol: x[0].visible = false
	arka.visible = false
	ust.visible = false
	final = Final.new()
	add_child(final)
	final.bitti.connect(_final_kapat)
	final.kur(karakol3b, kam, dikey, _pay())

func _final_kapat(ne: String) -> void:
	final.queue_free()
	final = null
	arka.visible = true
	ust.visible = true
	if ne == "sezon": Oyun.yeni_sezon()
	sekme = "nobet" if ne == "sezon" else "gorev"
	_sonra()

func _sonra() -> void:
	_karakol_kur()
	goster("karakol")
	if Oyun.k.terfi > 0: return _terfi()
	if not Oyun.k.mektup and not Oyun.bolum().is_empty() and Oyun.k.vardiya > 0:
		var q := Oyun.bolum()
		Oyun.k.mektup = true
		Oyun.kaydet()
		pencere("%d. bölüm · %s" % [Oyun.k.bolum + 1, q.title], "[b]%s[/b]\n%s" % [q.from, q.intro], [["Anladım", func(): goster("karakol"), "ana"]])

func _terfi() -> void:
	var n: int = Oyun.k.terfi
	Oyun.k.terfi = 0
	Oyun.kaydet()
	Ses.zafer()
	var a: Array = Oyun.veri.sira.filter(func(i): return Oyun.veri.garaj[i][0] == n).map(func(i): return Oyun.veri.arac[i])
	var l: Array = Oyun.veri.amir.filter(func(x): return x[2] == n).map(func(x): return x[0])
	var t := "[center][color=#ffd257][font_size=34]%s[/font_size][/color]\nRütben yükseldi.[/center]\n" % "★".repeat(n)
	if not a.is_empty(): t += "\n[b]Yeni araçlar:[/b] " + ", ".join(a)
	if not l.is_empty(): t += "\n[b]Kadro adayları:[/b] " + ", ".join(l)
	pencere(Oyun.veri.rutbe[n - 1][0], t + "\nYeni ihbar türleri vardiyalara eklenecek.", [["Devam et", _sonra, "ana"]])

func _s_filo() -> void:
	_ek(A.etiket("Her türden en fazla %d araç. Garajı büyüterek sınırı artır." % (2 + Oyun.sv("garaj")), 15, A.SOLUK, true))
	var g := GridContainer.new()
	g.columns = 2 if dikey or telefon else 3
	_ek(A.esnek(g))
	var sonra := 0
	for i in Oyun.veri.sira:
		if Oyun.veri.garaj[i][0] > Oyun.rutbe() + 1:      # uzaktaki rütbelerin araçları listeyi doldurmasın
			sonra += 1
			continue
		var kilit: bool = Oyun.rutbe() < Oyun.veri.garaj[i][0]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", A.kutu(Color("0b2645") if kilit else A.KART, 13, Color("2f5a83"), 9))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		p.add_child(v)
		var r := _tablo(resim.get(i), Vector2(0, 72))
		if kilit: r.modulate = Color(.55, .6, .7, .8)
		v.add_child(r)
		var h := A.kutudaki([A.esnek(A.baslik(Oyun.veri.arac[i], 18)), A.baslik("" if kilit else "×%d" % Oyun.k.filo[i], 18, A.ALTIN)], false)
		v.add_child(h)
		h.get_child(0).clip_text = true
		v.add_child(A.etiket(Oyun.veri.rol[i], 12, A.SOLUK, true))
		if not kilit and Oyun.k.filo[i] > 0 and Oyun.veri.ekip[i] in Uniforma.DONANIMLI:
			var db := A.dugme(Saha.DONANIM[Oyun.donanim(i)][0] + "  ›", func(): _donanim_sec(Saha.DONANIM[Oyun.donanim(i)][0], Oyun.donanim(i), {}, func(d):
				Oyun.k.donanim[i] = d
				Oyun.kaydet()
				goster_koru()))
			db.add_theme_font_size_override("font_size", 16)
			db.clip_text = true
			v.add_child(db)
		var al := HBoxContainer.new()
		v.add_child(al)
		if kilit: al.add_child(_pasif("%d. rütbe" % Oyun.veri.garaj[i][0]))
		else:
			if Oyun.k.filo[i] > Oyun.veri.garaj[i][2]:
				al.add_child(A.dugme("Sat", func(): pencere(Oyun.veri.arac[i] + " satılsın mı?", "Kasaya %s girer." % Oyun.lira(Oyun.arac_fiyati(i) * .6), [["Vazgeç", kapat_pencere, "ana"], ["Sat", func():
					if not Oyun.arac_sat(i): _haber("Bu araç şu an görevde.")
					_karakol_kur()
					goster("karakol"), ""]])))
			if Oyun.k.filo[i] >= Oyun.filo_siniri(i): al.add_child(_pasif("Dolu"))
			elif Oyun.k.para < Oyun.arac_fiyati(i): al.add_child(_pasif(Oyun.lira(Oyun.arac_fiyati(i))))
			else: al.add_child(A.esnek(A.dugme(Oyun.lira(Oyun.arac_fiyati(i)), func():
				if Oyun.arac_al(i): Ses.para()
				_karakol_kur()
				goster_koru(), "iyi")))
		g.add_child(A.esnek(p))
	if sonra: _ek(A.etiket("%d araç daha ileri rütbelerde açılacak." % sonra, 15, A.SOLUK, true))

## Teçhizat seçimi. Karakolda araç, sahada ekip için açılır.
func _donanim_sec(ad: String, simdi: String, mermi: Dictionary, sec: Callable, kim := "") -> void:
	var kutu := VBoxContainer.new()
	for d in Saha.DONANIM:
		var x: Array = Saha.DONANIM[d]
		var n: int = mermi.get(x[4], Saha.CEPHANE.get(x[4], 0) if mermi.is_empty() else 0)
		kutu.add_child(A.ikili(x[0] + ("" if x[4] == "" else " · %d atış" % n), x[2], func(): sec.call(d), "secili" if d == simdi else ""))
	pencere("Teçhizat" + ("" if kim == "" else " · " + kim), "Ekip tek teçhizat taşır. Sahada değiştirmek birkaç saniye sürer ve ekip o sırada korumasız kalır.", [["Kapat", kapat_pencere, "ana"]], kutu)

## Teçhizatı değişebilen ekipler: seçili ekip varsa yalnız o, yoksa hepsi.
func _techizat_ekip() -> Array:
	var s := saha
	var e = s.secili_ekip()
	return s.ekipler.filter(func(o): return o.don != "" and not s.saglam(o).is_empty() and (is_same(o, e) if e != null else s.grup == "" or o in s.grup_ekip()))

func _techizat_var() -> bool: return not yerlesim and not bariyer_mod and saha.araba_secili == null and saha.gozalti.olur() and not _techizat_ekip().is_empty()

func _techizat() -> void:
	var s := saha
	var l := _techizat_ekip()
	if l.is_empty(): return
	var mermi := {}
	for x in Saha.CEPHANE: mermi[x] = l.reduce(func(t, o): return t + o.mermi.get(x, 0), 0)
	var ayni: bool = l.all(func(o): return o.don == l[0].don)
	_donanim_sec("", l[0].don if ayni else "", mermi, func(d):
		for o in l: s.donat(o, d)
		if l.size() > 1: s.soyle("%d ekip %s kuşanıyor." % [l.size(), Saha.DONANIM[d][0].to_lower()])
		kapat_pencere(), "%s ekibi" % s.harf(l[0]) if s.secili_ekip() != null else "Bütün ekipler")

## Satın almadan sonra kaydırma konumunu koruyarak yeniler.
func goster_koru() -> void:
	var s: ScrollContainer = _dolap.get_parent().get_parent()
	var y := s.scroll_vertical
	goster("karakol")
	await get_tree().process_frame
	if is_instance_valid(_dolap) and _dolap.is_inside_tree(): (_dolap.get_parent().get_parent() as ScrollContainer).scroll_vertical = y

func _pasif(t: String) -> Control:
	var b := A.dugme(t, func(): pass)
	b.disabled = true
	return A.esnek(b)

func _s_kadro() -> void:
	_ek(A.etiket("Her olaya bir amir bakar. Uzmanlığı uyan amir başarı şansını ve sahadaki etkini artırır. Yorgun amirin etkisi azalır.", 15, A.SOLUK, true))
	var sira := range(Oyun.veri.amir.size())
	sira.sort_custom(func(a, b): return int(not Oyun.k.kadro.has(a)) * 100 + a < int(not Oyun.k.kadro.has(b)) * 100 + b)
	for i in sira:
		var m: Array = Oyun.veri.amir[i]
		var c: Dictionary = Oyun.veri.sinif[m[1]]
		var var_: bool = Oyun.k.kadro.has(i)
		var p := PanelContainer.new()
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		var ad := m[0] as String
		if var_: ad += "  ·  %d. seviye" % Oyun.k.kadro[i].sv
		v.add_child(A.baslik(ad, 20))
		v.add_child(A.etiket(c.name + " · " + c.tip, 13, A.SOLUK, true))
		var h := A.kutudaki([_tablo(portre.get(i), Vector2(58, 58)), A.esnek(v)], false)
		p.add_child(h)
		if var_:
			var q: Dictionary = Oyun.k.kadro[i]
			var b := A.kutudaki([A.etiket("Deneyim", 12, A.SOLUK), A.esnek(A.cubuk(1.0 if q.sv >= 5 else q.xp / Oyun.amir_xp(q.sv))), A.etiket("Yorgunluk", 12, A.SOLUK), A.esnek(A.cubuk(q.yorgun / 100.0, Color("ff9d4d")))], false)
			for x in [1, 3]: b.get_child(x).size_flags_vertical = Control.SIZE_SHRINK_CENTER
			v.add_child(b)
			if q.yarali > 0: v.add_child(A.etiket("%d vardiya istirahatte" % q.yarali, 13, A.KIRMIZI))
			if q.sv < 5:
				var f := Oyun.egitim_fiyati(i)
				h.add_child(A.dugme("Eğit\n" + Oyun.lira(f), func():
					Oyun.amir_egit(i)
					Ses.para()
					goster_koru(), "iyi") if Oyun.k.para >= f else _kisik("Eğit\n" + Oyun.lira(f)))
		else:
			if Oyun.rutbe() < m[2]: h.add_child(_kisik("%d. rütbe" % m[2]))
			elif Oyun.k.para < m[3]: h.add_child(_kisik("İşe al\n" + Oyun.lira(m[3])))
			else: h.add_child(A.dugme("İşe al\n" + Oyun.lira(m[3]), func():
				Oyun.amir_al(i)
				Ses.para()
				goster_koru(), "iyi"))
		h.get_child(-1).custom_minimum_size.x = 88
		_ek(p)

func _kisik(t: String) -> Button:
	var b := A.dugme(t, func(): pass)
	b.disabled = true
	return b

func _s_gelistir() -> void:
	for g in Oyun.veri.gelistirme:
		var n := Oyun.sv(g.id)
		var dolu: bool = n >= g.cost.size()
		var t: String
		if not g.levels.is_empty(): t = g.levels[maxi(0, n - 1)] + (" Sonraki: " + g.levels[n] if n > 0 and not dolu else "")
		else: t = "%s %s%%%d%s." % [g.text, "şu an " if n > 0 else "seviye başına ", g.per * maxi(1, n), g.unit.substr(1)]
		var pip := HBoxContainer.new()
		for i in g.cost.size():
			var c := ColorRect.new()
			c.custom_minimum_size = Vector2(26, 5)
			c.color = A.ALTIN if i < n else Color(1, 1, 1, .15)
			pip.add_child(c)
		var kilit: bool = not dolu and Oyun.rutbe() < g.rank[n]
		_gel_kart(g.name, t, pip, "Tamam" if dolu else ("%d. rütbe" % g.rank[n] if kilit else Oyun.lira(g.cost[n])), Oyun.gelisir_mi(g.id), func(): Oyun.gelistir(g.id))
	_ek(A.baslik("Kent projeleri"))
	_ek(A.etiket("Kalıcı büyük yatırımlar. Tamamlananlar şehir haritasında görünür.", 15, A.SOLUK, true))
	for q in Oyun.veri.proje:
		var y := Oyun.yapildi(q.id)
		_gel_kart(q.name, q.text, null, "Tamam" if y else ("%d. rütbe" % q.rank if Oyun.rutbe() < q.rank else Oyun.lira(q.cost)), not y and Oyun.rutbe() >= q.rank and Oyun.k.para >= q.cost, func(): Oyun.proje_yap(q))

func _gel_kart(ad: String, t: String, pip, dugme: String, acik: bool, is_: Callable) -> void:
	var p := PanelContainer.new()
	var v := A.kutudaki([A.baslik(ad, 21), A.etiket(t, 14, A.SOLUK, true)])
	v.add_theme_constant_override("separation", 3)
	if pip != null: v.add_child(pip)
	var b := A.dugme(dugme, func():
		is_.call()
		Ses.zafer()
		_karakol_kur()
		goster_koru(), "iyi") if acik else _kisik(dugme)
	b.custom_minimum_size.x = 100
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(A.kutudaki([A.esnek(v), b], false))
	_ek(p)

func _s_op() -> void:
	_ek(A.baslik("Meydan operasyonları", 22))
	_ek(A.etiket("Operasyona çıkmadan önce vardiyayı bitir." if Oyun.v.acik else "Büyük kalabalık operasyonları. Önerilen filoyu il merkezi ödünç verir, kendi araçların da gelebilir.", 15, A.SOLUK, true))
	for i in Oyun.op_sirasi():
		var m: Dictionary = Oyun.veri.operasyon[i]
		var acik := Oyun.op_acik(i)
		var top := 0
		for w in m.waves: top += w
		var bol := -1
		for b in Oyun.veri.hikaye.size(): if Oyun.veri.hikaye[b].op == i: bol = b
		var alt: String = "%d kişi · %d dalga · %d ihbar · %s" % [top, m.waves.size(), m.jobs.size(), "★".repeat(Oyun.k.op[i]) + "☆".repeat(3 - Oyun.k.op[i]) if Oyun.k.op.has(i) else Oyun.lira(Oyun.op_odul(i)[0])] if acik else ("%d. bölümün görevleriyle açılır" % (bol + 1) if bol >= 0 else "Hikâye bitince açılır")
		var b := A.ikili(m.title, alt, func(): _op_plan(i))
		b.disabled = not acik or Oyun.v.acik
		if b.disabled: b.modulate.a = .6
		_ek(b)
	_ek(A.baslik("Yan görevler · JÖH", 22))
	_ek(A.etiket("Ana göreve ara ver: rehine kurtarma seferi. Keşfet, giriş yönünü seç, aynı anda gir. Araçları il merkezi verir.", 15, A.SOLUK, true))
	for i in Oyun.joh_sirasi():
		var m: Dictionary = Oyun.veri.ihbar[i]
		var ac := Oyun.joh_acik(i)
		var rh := 0
		for x in m.rehine: for y in x: rh += y
		var yl: int = Oyun.k.joh.get(i, 0)
		var b := A.ikili(m.name, "%d kat · %d rehine · %s" % [m.floors.size(), rh, "★".repeat(yl) + "☆".repeat(3 - yl) if yl else Oyun.lira(Oyun.joh_odul(i)[0])] if ac else "Önceki operasyonla açılır", func(): _joh_plan(i))
		b.disabled = not ac or Oyun.v.acik
		if b.disabled: b.modulate.a = .6
		_ek(b)

## Kişisel sürüm: bütün ihbarlar tek listede, istenen araçlarla, ödülsüz ve cezasız oynanır.
const TURLER := [["isyan", "Toplumsal"], ["guard", "Önlem"], ["armed", "Silahlı"], ["bina", "Rehine"], ["fire", "Yangın"], ["crash", "Kaza"], ["search", "Arama"], ["bomb", "Bomba"]]
var _tur := "isyan"

func _tur_adi(q: Dictionary) -> String:
	if q.has("rehine") or q.get("building", false): return "bina"
	return "isyan" if q.kind == "fight" else q.kind

func _s_serbest() -> void:
	_kampanya_dugmesi()
	_ek(A.baslik("Serbest oyun", 30))
	_ek(A.etiket("Önce açık vardiyayı bitir." if Oyun.v.acik else "Her şey açık. İstediğin olayı ve araçları seç. Ödül ve ceza yok, istediğin kadar tekrar et.", 15, A.SOLUK, true))
	var g := GridContainer.new()
	g.columns = 4
	for t in TURLER:
		var b := A.dugme(t[1], func():
			_tur = t[0]
			Ses.tik()
			goster("karakol"), "secili" if _tur == t[0] else "")
		b.add_theme_font_size_override("font_size", 16)
		g.add_child(A.esnek(b))
	_ek(A.esnek(g))
	var l := range(Oyun.veri.ihbar.size()).filter(func(i): return _tur_adi(Oyun.veri.ihbar[i]) == _tur and (Oyun.HAREKAT_ACIK or not Oyun.veri.ihbar[i].has("harekat")))
	if _tur == "fire": l = l.filter(func(i): return i >= 90) + l.filter(func(i): return i < 90)
	if _tur == "isyan": l = l.filter(func(i): return Oyun.veri.ihbar[i].has("savun")) + l.filter(func(i): return Oyun.veri.ihbar[i].has("sokak")) + l.filter(func(i): return not Oyun.veri.ihbar[i].has("sokak") and not Oyun.veri.ihbar[i].has("savun"))
	for i in l:
		var q: Dictionary = Oyun.veri.ihbar[i]
		var ek: String = "Sokak açma · " if q.has("sokak") else "Bina savunması · " if q.has("savun") else ""
		var b := A.ikili(q.name, ek + Oyun.veri.bolge[int(q.district)] + (" · Gece" if q.get("night", false) else ""), func(): _serbest_plan(i))
		b.disabled = Oyun.v.acik
		if b.disabled: b.modulate.a = .6
		_ek(b)

## Merdivenlinin işe yaradığı yangında, araç listede yoksa tek satır hatırlatır.
func _merdiven_ipucu(q: Dictionary, filo: Array) -> String:
	const M := Yangin.MERDIVENLI
	if q.kind != "fire" or not (q.get("orman", false) or M in q.fleet) or M in filo: return ""
	var t := "Merdivenli itfaiye bu görevde işe yarar: uzağa sıkar, evleri ve ağaçları ıslatır."
	if Oyun.k.filo[M] == 0:
		t += " Filonda yok: %s%s." % [Oyun.lira(Oyun.arac_fiyati(M)), "" if Oyun.rutbe() >= Oyun.veri.garaj[M][0] else ", daha yüksek rütbe ister"]
	return "\n[color=#ffd257]%s[/color]" % t

const KARAYEL_IPUCU := "\n[color=#ffd257]Kaç zırhlı gideceğini sen seç: her biri 4 komando taşır. Az araçla iş zorlaşır.[/color]"
const DAG_IPUCU := "\n[color=#ffd257]Kaç helikopter gideceğini sen seç: her biri 6 komando taşır.[/color]"

func _serbest_plan(i: int) -> void:
	var q: Dictionary = Oyun.veri.ihbar[i]
	var plan := {}
	# Serbest oyunda itfaiye aracın olmasa da yangın oynanır.
	var sinir := func(a): return maxi(Oyun.kapasite(a), q.fleet.count(a) if a in Oyun.ITFAIYE else 0)
	if q.has("dag"): sinir = func(a): return clampi(Oyun.kapasite(a), 2, Dag.HELI_EN_COK) if a == 14 else 0      # kampa yalnız askeri helikopter gider
	if q.has("karayel"): sinir = func(a): return Karayel.ARAC_EN_COK if a == Karayel.ARAC else 0
	for a in q.fleet: plan[a] = mini(sinir.call(a), plan.get(a, 0) + 1)
	var liste := func() -> Array:
		var f := []
		for a in plan: for j in plan[a]: f.append(a)
		return f
	var durum := A.etiket("", 15, A.TURKUAZ, true)
	var basla: Array = [null]
	var yaz := func():
		var f: Array = liste.call()
		var e := Oyun.eksik(Oyun.yeni_satir(i), f)
		durum.text = "Filo hazır." if e == "" else ("Uyarı: " + e if not f.is_empty() else e)
		var yok := []
		for x in q.fleet:
			if sinir.call(x) == 0 and not Oyun.veri.arac[x] in yok: yok.append(Oyun.veri.arac[x])
		if not yok.is_empty(): durum.text += " Filonda yok: %s." % ", ".join(yok)
		durum.add_theme_color_override("font_color", A.TURKUAZ if e == "" else Color("ffd257"))
		if basla[0] != null: basla[0].disabled = f.is_empty()
	var kutu := VBoxContainer.new()
	var secici: Array = [null]
	var kur := func():
		if secici[0] != null: secici[0].queue_free()
		secici[0] = _filo_secici(plan, sinir, yaz, q.get("hava", false), q.has("harekat"), q.fleet)
		kutu.add_child(secici[0])
		kutu.move_child(secici[0], 0)
	kur.call()
	var oto := A.dugme("Uygun filoyu otomatik kur" if dikey else "Otomatik kur", func():
		plan.clear()
		for a in q.fleet: plan[a] = mini(sinir.call(a), plan.get(a, 0) + 1)
		kur.call()
		yaz.call())
	durum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var alt: BoxContainer = VBoxContainer.new() if dikey else HBoxContainer.new()
	alt.add_child(durum)
	alt.add_child(oto)
	kutu.add_child(alt)
	pencere(q.name, q.get("brief", "") + _merdiven_ipucu(q, plan.keys()) + (DAG_IPUCU if q.has("dag") else KARAYEL_IPUCU if q.has("karayel") else ""), [["Başlat", func():
		var f: Array = liste.call()
		if f.is_empty(): return
		var r := Oyun.yeni_satir(i)
		r.birim = f
		r.serbest = true
		if q.kind == "fight": r.yontem = "calm" if not q.has("savun") else "baton"
		_saha_ac(r), "ana", func(b): basla[0] = b], ["Vazgeç", kapat_pencere, ""]], kutu)
	yaz.call()

func _serbest_sonu(s: Dictionary, r: Dictionary) -> void:
	var ev := func():
		_saha_kapat()
		sekme = "kampanya" if r.has("kampanya") else "serbest"
		_sonra()
	var tek := func():
		var y := Oyun.yeni_satir(r.id)
		if r.has("kampanya"): y.kampanya = r.kampanya
		y.birim = r.birim.duplicate()
		y.serbest = true
		y.yontem = r.yontem
		_saha_ac(y)
	var t: String = "Süre doldu, olay kapanmadı." + _bir_daha(s)
	if s.ok:
		t = _yildizlar(s.stars) + _madde(true, "Olay kapandı") + _madde(s.temiz, "Kimse yaralanmadı" if s.injuries == 0 and s.dead == 0 else "%d yaralı%s" % [s.injuries, " · %d ölü" % s.dead if s.dead else ""]) + _madde(s.hizli, "%d sn sürdü" % s.sure if saha.savunma == null else "Bina korundu, kapı %%%d" % ceili(saha.savunma.kapi)) + _ek_satirlar(s)
		Ses.zafer()
	else: Ses.arayuz("basarisiz")
	var secenek := [["Tekrar oyna", tek, "ana"], ["Başka olay seç", ev, ""]]
	if r.has("kampanya"):
		var n: int = r.kampanya
		secenek = [["Tekrar oyna", tek, "ana"], ["Kampanyaya dön", ev, ""]]
		if s.ok:
			var od := Oyun.kampanya_bitir(n, s.stars)
			if od[0] > 0: t += "\n\n[color=#ffd257]Ödül: %s · %d deneyim[/color]" % [Oyun.lira(od[0]), od[1]]
			if n + 1 < Oyun.KAMPANYA.size(): secenek.push_front(["Sıradaki görev", func():
				_saha_kapat()
				_kampanya_basla(n + 1), "ana"])
	pencere("Olay çözüldü" if s.ok else "Başarısız", t, secenek)

## Sonuç ekranında ek hedef, gözaltı ve görevde çıkan gelişmeler.
## Sonuç ekranının son satırı: oyuncunun peşinden koşacağı bir sonraki şey.
func _siradaki_hedef() -> String:
	var r := Oyun.rutbe()
	if r >= Oyun.veri.rutbe.size(): return ""
	return "\n\n[color=#8fd0ff]Sıradaki hedef:[/color] %s rütbesi, %d deneyim kaldı. Yeni araç ve olaylar açılır." % [Oyun.veri.rutbe[r][0], maxi(0, ceili(Oyun.veri.rutbe[r][1] - Oyun.k.xp))]

func _ek_satirlar(s: Dictionary) -> String:
	var t := ""
	if s.get("artci_kayip", false): t += _madde(false, "Artçı ekip kurtarılamadı: bir yıldız kırıldı")
	if s.get("ek_yazi", "") != "": t += _madde(s.ek, "Ek hedef: %s%s" % [s.ek_yazi, " · %15 fazla ödenek" if s.ek else ""])
	if s.get("karar_toplam", 0) > 0: t += _madde(s.karar_dogru == s.karar_toplam, "Saha kararları %d/%d doğru%s" % [s.karar_dogru, s.karar_toplam, " · %%%d fazla ödenek" % roundi(s.kapi_pay * 100) if s.karar_dogru > 0 else ""])
	if s.get("kapi_toplam", 0) > 0: t += _madde(s.kapi_dogru * 2 >= s.kapi_toplam, "Kapı kararları %d/%d doğru · %%%d fazla ödenek" % [s.kapi_dogru, s.kapi_toplam, roundi(s.kapi_pay * 100)])
	for o in s.get("olay", []): if o[0] != "İkinci yer": t += _madde(o[1], o[2] if o.size() > 2 and o[2] != "" else o[0])
	if s.get("kacan", 0) > 0: t += _madde(false, "%d şüpheli kaçtı" % s.kacan)
	if s.get("serbest", 0) > 0: t += _madde(false, "%d kişi araç yetmediği için bırakıldı" % s.serbest)
	if s.get("gozalti", 0) > 0: t += "\n%d kişi gözaltına alındı" % s.gozalti
	return t

func _yan_gorev(r) -> bool: return r != null and (r.get("joh", false) or r.get("serbest", false))

func _joh_plan(i: int) -> void:
	var m: Dictionary = Oyun.veri.ihbar[i]
	var v := VBoxContainer.new()
	for p in Joh.PAKET:
		var b := A.ikili(Joh.PAKET[p][0], Joh.PAKET[p][1], func():
			Oyun.k.joh_paket = p
			Ses.tik()
			_joh_plan(i), "secili" if Oyun.k.joh_paket == p else "")
		v.add_child(b)
	pencere(m.name, m.brief + "\n\n" + " + ".join(m.fleet.map(func(a): return Oyun.veri.arac[a])), [["Harekâtı başlat", func(): _joh_basla(i), "ana"], ["Vazgeç", kapat_pencere, ""]], v)

func _joh_basla(i: int) -> void:
	var r := Oyun.yeni_satir(i)
	r.birim = Oyun.veri.ihbar[i].fleet.duplicate()
	r.yontem = "calm"
	r.joh = true
	r.paket = Oyun.k.joh_paket
	_saha_ac(r)

func _joh_sonu(s: Dictionary, r: Dictionary) -> void:
	var g := Oyun.joh_bitir(r.id, s)
	var hdf: float = saha.hedef
	var sn: int = saha.joh.sinir()
	var ev := func():
		_saha_kapat()
		sekme = "op"
		_sonra()
	if not s.ok:
		Ses.ton(270, 75, .6)
		return pencere("Operasyon başarısız", (s.neden if s.neden != "" else "Süre doldu.") + "\n\nDaha çok tim götür, flaş bombasını açık tut. Girişten sonra bekleyen odalar tehlikededir.", [["Tekrar planla", func():
			_saha_kapat()
			sekme = "op"
			goster("karakol")
			_joh_plan(r.id), "ana"], ["Karakola dön", ev, ""]])
	Ses.zafer()
	var t := _yildizlar(s.stars) + _madde(true, "Rehineler kurtarıldı") + _madde(s.temiz, "Kimse yaralanmadı" if s.temiz else "%d görevli, %d rehine yaralandı" % [s.injuries, s.rehine]) + _madde(s.hizli, "Hedef %d sn · %d sn sürdü" % [hdf, s.sure])
	t += _ek_satirlar(s)
	t += "\nEn çok %d odaya aynı anda girildi%s" % [s.esgudum, " · timler fark edildi" if s.fark else " · baskın sürprizi korundu"]
	t += "\n[color=#ffd257]%s · %d deneyim · Güven %s[/color]" % [Oyun.lira(g.para), g.xp, Oyun.isaret(g.guven)]
	pencere("JÖH operasyonu tamam", t, [["Karakola dön", ev, "ana"]])

func _op_plan(i: int) -> void:
	var m: Dictionary = Oyun.veri.operasyon[i]
	Oyun.odunc = m.fleet.duplicate()
	var plan := {}
	for a in m.fleet: plan[a] = mini(Oyun.kapasite(a), plan.get(a, 0) + 1)
	var kutu := _filo_secici(plan, func(a): return Oyun.kapasite(a))
	pencere(m.title, m.desc, [["Sevk et ve git", func():
		var f := []
		for a in plan: for j in plan[a]: f.append(a)
		if f.is_empty(): return
		_saha_ac(null, i, f), "ana"], ["Vazgeç", func():
		Oyun.odunc = []
		kapat_pencere(), ""]], kutu)

func _filo_secici(plan: Dictionary, sinir: Callable, degisti := Callable(), yalniz_hava := false, harekat := false, uygun: Array = []) -> Control:
	var s := ScrollContainer.new()
	s.custom_minimum_size.y = 250.0 if dikey else clampf(size.y - 400, 150, 250)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var g := GridContainer.new()
	g.columns = 1 if dikey else 2
	s.add_child(A.esnek(g))
	var liste: Array = plan.keys() + Oyun.veri.sira.filter(func(a): return not plan.has(a) and (not a in Oyun.YANGIN_HAVA or Oyun.ITFAIYE.any(func(x): return plan.has(x))) and (harekat or not a in Oyun.ASKERI_HAVA))
	for a in liste:
		if sinir.call(a) <= 0 or yalniz_hava and not a in Oyun.YANGIN_HAVA: continue
		var say := A.baslik("", 20, A.ALTIN)
		say.custom_minimum_size.x = 48
		say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var yaz := func(): say.text = "%d / %d" % [plan.get(a, 0), sinir.call(a)]
		var et := func(n: int):
			plan[a] = clampi(plan.get(a, 0) + n, 0, sinir.call(a))
			yaz.call()
			Ses.tik()
			if degisti.is_valid(): degisti.call()
		yaz.call()
		var ad := A.kutudaki([A.baslik(("✓ " if a in uygun else "") + Oyun.veri.arac[a], 17, A.TURKUAZ if a in uygun else Color.WHITE), A.etiket(Oyun.veri.rol[a], 11, A.SOLUK)])
		ad.add_theme_constant_override("separation", -2)
		for x in ad.get_children(): x.clip_text = true
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", A.kutu(A.KART, 11, Color("2f5a83"), 6))
		p.add_child(A.kutudaki([_tablo(resim.get(a), Vector2(54, 38)), A.esnek(ad), A.dugme("−", func(): et.call(-1)), say, A.dugme("+", func(): et.call(1))], false))
		g.add_child(A.esnek(p))
	return s


# --- Şehir haritası ----------------------------------------------------------

func _sehir_ekrani() -> void:
	var z := ColorRect.new()
	z.color = Color("0a2038")
	z.set_anchors_preset(Control.PRESET_FULL_RECT)
	arka.add_child(z)
	var bar := HBoxContainer.new()
	var ad := A.kutudaki([A.baslik("%d. vardiya" % Oyun.v.no, 15, Color("76e5ec")), A.baslik("Şehir haritası", 28)])
	ad.add_theme_constant_override("separation", -6)
	bar.add_child(A.esnek(ad))
	var cz := HBoxContainer.new()
	_u.cuzdan = cz
	if not dikey: bar.add_child(cz)
	_u.hiz = A.dugme("%d×" % masa_hizi, func():
		masa_hizi = 2.0 if masa_hizi == 1 else (4.0 if masa_hizi == 2 else 1.0)
		_u.hiz.text = "%d×" % masa_hizi)
	bar.add_child(_u.hiz)
	if saha != null: bar.add_child(A.dugme("Sahaya dön", func(): goster("saha"), "iyi"))
	else: bar.add_child(A.dugme("Karakol", func():
		_karakol_kur()
		goster("karakol")))
	var h := SehirHaritasi.new()
	h.custom_minimum_size = Vector2(200, 290 if dikey else 200)
	h.secildi.connect(_ihbar_penceresi)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL if not dikey else Control.SIZE_FILL
	var yan := VBoxContainer.new()
	yan.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_u.sayi = A.baslik("", 22)
	_u.gorev = A.dugme("Görevler", func(): pencere("Vardiya görevleri", "Ödüller vardiya sonunda ödenir.", [["Kapat", kapat_pencere, "ana"]], A.kutudaki(_gorev_satirlari())))
	yan.add_child(A.kutudaki([A.esnek(_u.sayi), _u.gorev], false))
	var kay := ScrollContainer.new()
	kay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_u.liste = VBoxContainer.new()
	kay.add_child(A.esnek(_u.liste))
	yan.add_child(kay)
	_u.not = A.baslik("", 17, Color("d6ebf9"))
	_u.not.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_u.not.custom_minimum_size.y = 30
	yan.add_child(_u.not)
	var govde: BoxContainer = VBoxContainer.new() if dikey else HBoxContainer.new()
	govde.add_theme_constant_override("separation", 14)
	govde.size_flags_vertical = Control.SIZE_EXPAND_FILL
	govde.add_child(A.esnek(h))
	if not dikey: yan.custom_minimum_size.x = 390 if telefon else 420
	govde.add_child(yan)
	var v := A.kutudaki([bar])
	if dikey: v.add_child(cz)
	v.add_child(govde)
	arka.add_child(_kenar(v, 16, 12, 16, 12))
	_sehir_yenile()

func _durum(r: Dictionary) -> String:
	if is_same(r, Oyun.saha_ihbari): return "Komuta sende"
	if not Oyun.gitti(r): return "Kalan %d sn" % ceili(r.bekle)
	if r.gecen < Oyun.YOL_SURESI: return "Yolda"
	var k := ceili(Oyun.sabir(r) - r.dur)
	if not Oyun.yeterli(r): return "Takviye · %d sn" % k
	if Oyun.izin_ister(r): return "İzin istiyor · %d sn" % k
	if r.yontem == "wait": return "Bekliyor · %d sn" % k
	return "Çalışıyor · %d sn" % ceili((Oyun.sure(r) - r.gecen) / Oyun.hiz(r))

func _filo_yazi(a: Array) -> String:
	var g := []
	var y := PackedStringArray()
	for i in a:
		if i in g: continue
		g.append(i)
		y.append(("%d× " % a.count(i) if a.count(i) > 1 else "") + Oyun.veri.arac[i])
	return " + ".join(y)

func _sehir_yenile() -> void:
	var a := Oyun.satirlar()
	var im := ""
	for r in a: im += "%d:%d:%s:%s:%s:%d:%d:%s|" % [r.id, r.birim.size(), r.yontem, Oyun.izin_ister(r), r.gecen >= 7, r.amir, r.buyudu, "" if Oyun.gitti(r) else str(Oyun.filo_kur(r))]
	if im != _imza or _kart.is_empty() and not a.is_empty():
		_imza = im
		_kart = {}
		bosalt(_u.liste)
		for r in a: _u.liste.add_child(_ihbar_karti(r))
		if a.is_empty(): _u.liste.add_child(A.etiket("Şehir sakin. Sıradaki çağrı bekleniyor.", 16, A.SOLUK, true))
	for r in a:
		if not _kart.has(r.id): continue
		var c: Dictionary = _kart[r.id]
		c.durum.text = _durum(r)
		var gider: bool = Oyun.gitti(r)
		var bek: bool = gider and r.gecen >= 7 and (not Oyun.yeterli(r) or Oyun.emirsiz(r))
		c.cubuk.value = r.bekle / r.bekle_top if not gider else (1 - r.dur / Oyun.sabir(r) if bek else r.gecen / Oyun.sure(r))
		c.durum.modulate = A.KIRMIZI if (not gider and r.bekle < 20) or (bek and Oyun.sabir(r) - r.dur < 15) else Color.WHITE
	var gelecek: Array = Oyun.v.satir.filter(func(r): return r.gelis > 0)
	var en := 999.0
	for r in gelecek: en = minf(en, r.gelis)
	_u.sayi.text = "%d açık · %d bekleniyor" % [a.size(), gelecek.size()]
	_u.gorev.text = "Görevler %d/%d" % [Oyun.v.gorev.filter(func(m): return m.tamam).size(), Oyun.v.gorev.size()]
	_u.not.text = _not if _not_sn > 0 else ("Yeni çağrıya yaklaşık %d sn" % ceili(en) if not gelecek.is_empty() else "Bu vardiyanın son ihbarları.")

func _ihbar_karti(r: Dictionary) -> Control:
	var q := Oyun.ihbar(r)
	var gider := Oyun.gitti(r)
	var burada := is_same(r, Oyun.saha_ihbari)
	var zayif: bool = gider and r.gecen >= 7 and not Oyun.yeterli(r) and not burada
	var sorar: bool = not burada and (Oyun.izin_ister(r) or r.yontem == "wait")
	var c := Color("66ebff") if burada else (A.ALTIN if zayif or sorar else (Color("55f0c3") if gider else Color(Oyun.veri.kod[Oyun.kod_no(q)][1])))
	var filo := [] if gider else Oyun.filo_kur(r)
	var p := PanelContainer.new()
	var s := A.kutu(Color("153757"), 14, Color("325979"), 10)
	s.border_color = c.darkened(.25)
	s.border_width_left = 5
	p.add_theme_stylebox_override("panel", s)
	# Kart parmak kalkınca açılır; liste kaydırılırken ve kartın düğmesine basınca açılmaz.
	p.gui_input.connect(func(e):
		if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
		if e.pressed: p.set_meta("bas", e.global_position)
		elif p.has_meta("bas"):
			var kay: float = e.global_position.distance_to(p.get_meta("bas"))
			p.remove_meta("bas")
			if kay < 12: _ihbar_penceresi(r))
	var ek: String = " · Büyüdü" if r.buyudu else (" · " + Oyun.kosul(r).name if Oyun.kosul(r).has("name") else "")
	var ad := A.kutudaki([A.baslik(Oyun.veri.bolge[q.district] + ek, 15, A.SOLUK), A.baslik(q.name, 22)])
	ad.add_theme_constant_override("separation", -4)
	for x in ad.get_children(): x.clip_text = true
	var d := A.baslik("", 18, c)
	var ustu := A.kutudaki([A.esnek(ad), d], false)
	var f := A.baslik(_filo_yazi(r.birim) + (" · " + Oyun.veri.amir[r.amir][0] if r.amir >= 0 else "") if gider else ("%s · Başarı %%%d" % [_filo_yazi(filo), roundi(Oyun.ihtimal(r, filo) * 100)] if not filo.is_empty() else "Uygun ekip yok"), 16, Color("cef0ff"))
	f.clip_text = true
	f.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var alt := A.kutudaki([A.esnek(f)], false)
	if zayif or sorar: alt.add_child(A.dugme("Git", func(): _saha_ac(r)))
	var b: Button
	if burada: b = A.dugme("Sahaya dön", func(): goster("saha"), "iyi")
	elif zayif: b = A.dugme("Takviye", func(): _takviye(r), "ana")
	elif sorar: b = A.dugme("Emir ver", func(): _emir_penceresi(r), "ana")
	elif gider: b = A.dugme("Yönet", func(): _saha_ac(r), "iyi")
	elif filo.is_empty(): b = A.dugme("Çözüm bul", func(): _ihbar_penceresi(r))
	else: b = A.dugme("Ekip gönder", func():
		Oyun.ekip_gonder(r, Oyun.filo_kur(r))
		if Oyun.k.rehber == 1: Oyun.k.rehber = 2
		_rehber_ciz(), "iyi")
	b.custom_minimum_size.y = 38
	alt.add_child(b)
	for x in alt.get_children(): if x is Button: x.mouse_filter = Control.MOUSE_FILTER_STOP
	var cb := A.cubuk(1, c, 4)
	var v := A.kutudaki([ustu, alt, cb])
	v.add_theme_constant_override("separation", 6)
	for x in [ustu, ad, d, f]: x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	_kart[r.id] = {"durum": d, "cubuk": cb}
	return A.esnek(p)

func _takviye(r: Dictionary) -> void:
	var f := Oyun.filo_kur(r)
	if f.is_empty(): return _ihbar_penceresi(r)
	Oyun.ekip_gonder(r, f)
	_haber(_filo_yazi(f) + " takviyeye gidiyor.")

func _haber(t: String) -> void:
	_not = t
	_not_sn = 4.0

func _ihbar_penceresi(r: Dictionary) -> void:
	if r.kapali != 0: return
	var q := Oyun.ihbar(r)
	var kd: Array = Oyun.veri.kod[Oyun.kod_no(q)]
	var gider := Oyun.gitti(r)
	var filo := [] if gider else Oyun.filo_kur(r)
	var t := "[color=%s]%s[/color] · %s\n%s" % [kd[1], kd[0], Oyun.veri.bolge[q.district], q.brief]
	var m := Oyun.kosul(r)
	if m.has("name"): t += "\n[color=#ffd257]%s:[/color] %s" % [m.name, m.tip]
	t += "\nÖdenek yaklaşık %s. Sahada yönetirsen yüzde 60’a kadar fazla." % Oyun.lira(Oyun.tahmini_odul(r))
	if not gider and filo.is_empty(): t += "\n[color=#ffb3ad]%s[/color]" % ("Silahlı olay için PÖH veya zırhlı birlik gerekir." if q.kind == "armed" and not Oyun.SILAHLI.any(func(a): return Oyun.k.filo[a] > 0) else "Zirve yangını için yangın helikopteri ya da uçağı gerekir." if q.get("hava", false) else "Yangın için itfaiye aracı gerekir." if q.kind == "fire" and Oyun.ITFAIYE.all(func(a): return Oyun.bos(a) == 0) else "Şüpheli paket için bomba imha aracı gerekir. Filo sekmesinden al." if q.kind == "bomb" and Oyun.k.filo[35] == 0 else "Uygun araçların görevde. Dönmelerini bekle veya il merkezinden destek al.")
	if not gider: t += _merdiven_ipucu(q, filo)
	var sec := [Oyun.en_iyi_amir(r) if not gider else r.amir]
	var d := []
	if is_same(r, Oyun.saha_ihbari): d.append(["Sahaya dön", func(): goster("saha"), "ana"])
	elif gider:
		if Oyun.emir_ister(r) and r.gecen >= 7: d.append(["Emir ver", func(): _emir_penceresi(r), "ana"])
		d.append(["Olay yerine git", func(): _saha_ac(r), "yesil"])
		d.append(["Takviye seç", func(): _sevk_penceresi(r, sec[0]), ""])
	else:
		if not filo.is_empty():
			d.append(["Ekip gönder", func():
				if not Oyun.gitti(r): Oyun.ekip_gonder(r, filo, sec[0])
				kapat_pencere(), "ana"])
			d.append(["Ben de gideceğim", func():
				if (q.has("dag") or q.has("karayel")) and not Oyun.gitti(r):      # kaç araç gideceğini oyuncu seçer
					_sevk_penceresi(r, sec[0])
					return
				if not Oyun.gitti(r): Oyun.ekip_gonder(r, filo, sec[0])
				_saha_ac(r), "yesil"])
		else: d.append(["İl merkezinden destek · " + Oyun.lira(Oyun.destek_fiyati(r)), func():
			if Oyun.destek_al(r, sec[0]): kapat_pencere()
			else: Ses.hata(), "ana"])
		d.append(["Araç seç", func(): _sevk_penceresi(r, sec[0]), ""])
	d.append(["Kapat", kapat_pencere, ""])
	var g := GridContainer.new()
	g.columns = 3
	if not gider:
		var ciz := [Callable()]
		ciz[0] = func():
			bosalt(g)
			for i in Oyun.k.kadro:
				var hz := Oyun.amir_hazir(i)
				var b := A.dugme(Oyun.veri.amir[i][0].get_slice(" ", 0) + ("" if hz else " · dolu") + (" ✓" if Oyun.amir_uygun(i, r) and hz else ""), func():
					sec[0] = i
					ciz[0].call(), "secili" if sec[0] == i else "")
				b.disabled = not hz
				b.add_theme_font_size_override("font_size", 16)
				g.add_child(A.esnek(b))
		ciz[0].call()
	pencere(q.name, t, d, null if gider else A.kutudaki([A.baslik("Sorumlu amir", 16, A.SOLUK), g]))

func _sevk_penceresi(r: Dictionary, amir: int) -> void:
	var plan := {}
	for a in Oyun.filo_kur(r): plan[a] = plan.get(a, 0) + 1
	var l := A.baslik("", 17, A.TURKUAZ)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var dugmeler := []
	var liste := func() -> Array:
		var f := []
		for a in plan: for j in plan[a]: f.append(a)
		return f
	var yaz := func():
		var f: Array = liste.call()
		if Oyun.ihbar(r).has("dag"):
			l.text = "En az bir helikopter seç." if f.is_empty() else "%d helikopter · %d komando" % [f.size(), f.size() * 6]
			return
		if Oyun.ihbar(r).has("karayel"):
			l.text = "En az bir zırhlı seç." if f.is_empty() else "%d zırhlı · %d komando" % [f.size(), f.size() * Karayel.KOLTUK]
			for b in dugmeler: if is_instance_valid(b): b.disabled = f.is_empty()
			return
		var e := Oyun.eksik(r, f)
		l.text = "Araç eklemek için + düğmesine dokun." if f.is_empty() else ("%d araç · %s" % [f.size(), "Sevke hazır · ✓ önerilenler" if e == "" else "Uyarı: " + e])
		for b in dugmeler: if is_instance_valid(b): b.disabled = f.is_empty()
	var al := func(b): dugmeler.append(b)
	var d := [["Gönder", func():
		var f: Array = liste.call()
		if f.is_empty(): return
		Oyun.ekip_gonder(r, f, amir)
		kapat_pencere(), "ana", al], ["Geri", func(): _ihbar_penceresi(r), ""]]
	# Dağ operasyonunda helikopter sayısı seçilir, ardından doğrudan sahaya gidilir.
	if (Oyun.ihbar(r).has("dag") or Oyun.ihbar(r).has("karayel")) and not Oyun.gitti(r): d.push_front(["Ben de gideceğim", func():
		var f: Array = liste.call()
		if f.is_empty(): return
		Oyun.ekip_gonder(r, f, amir)
		_saha_ac(r), "yesil", al])
	pencere(Oyun.ihbar(r).name + " · Sevk", DAG_IPUCU.strip_edges() if Oyun.ihbar(r).has("dag") else KARAYEL_IPUCU.strip_edges() if Oyun.ihbar(r).has("karayel") else "", d, A.kutudaki([_filo_secici(plan, func(a):
		if Oyun.ihbar(r).has("karayel"): return mini(Oyun.bos(a), Karayel.ARAC_EN_COK) if a == Karayel.ARAC else 0
		return Oyun.bos(a) if not Oyun.ihbar(r).has("dag") else mini(Oyun.bos(a), Dag.HELI_EN_COK) if a == 14 else 0, yaz, Oyun.ihbar(r).get("hava", false), Oyun.ihbar(r).has("harekat"), Oyun.ihbar(r).fleet), l]))
	yaz.call()

func _emir_penceresi(r: Dictionary) -> void:
	var q := Oyun.ihbar(r)
	var kavga: bool = q.kind in ["fight", "guard"]
	var yerel := is_same(r, Oyun.saha_ihbari)
	var y := [["calm", "Ayır ve sakinleştir" if kavga else "Teslim çağrısı"]]
	if kavga:
		y.append(["baton", "Cop"])
		if r.birim.any(func(a): return Oyun.veri.ekip[a] in Uniforma.DONANIMLI): y.append(["plastic", "Plastik mermi"])
		if r.birim.any(func(a): return Oyun.veri.ekip[a] in ["rapid", "shield", "crisis"]): y.append(["gas", "Gaz"])
	if q.kind == "armed": y.append(["gun", "Silahlı müdahale"])
	y.append(["wait", "Bekle"])
	var k := VBoxContainer.new()
	for x in y:
		var m: String = x[0]
		var b: float = Oyun.guven_bedeli(r, m) * Oyun.kosul(r).get("trust", 1.0)
		var alt := "Başarı %%%d · %s" % [roundi(Oyun.basari(r, m) * 100), "Güven " + Oyun.isaret(b) if b != 0 else "Güven değişmez"]
		if m == "wait": alt = "Ekip müdahale etmez"
		elif yerel: alt = {"calm": "Yavaş ama gerginliği düşürür" if kavga else "Yavaş, teslim olmalarını bekler", "baton": "Hızlı, gerginliği artırır", "plastic": "Çevik ekip uzaktan ateş eder, yaralama riski var", "gas": "Çok hızlı, güven kaybettirir", "gun": "Ekip karşılık verir"}[m]
		k.add_child(A.ikili(x[1], alt, func(): _emir_ver(r, m), "secili" if r.yontem == m else ""))
	var d := []
	if not yerel: d.append(["Olay yerine git", func(): _saha_ac(r), "yesil"])
	d.append(["Sonra", kapat_pencere, ""])
	pencere(q.name, "“Şefim, nasıl müdahale edelim?”\n%s · %s" % [Oyun.veri.bolge[q.district], "Mevcut emir: " + Oyun.YONTEM[r.yontem] if r.yontem != "" else "Emir bekleniyor"], d, k)

func _emir_ver(r: Dictionary, m: String) -> void:
	if saha != null and is_same(r, Oyun.saha_ihbari): saha.emir(m)
	else: Oyun.emir_ver(r, m)
	if Oyun.k.rehber == 2: Oyun.k.rehber = 3
	Ses.telsiz()
	_haber(Oyun.ihbar(r).name + " · " + Oyun.YONTEM[m])
	kapat_pencere()
	_rehber_ciz()


# --- Saha --------------------------------------------------------------------

func _saha_ac(r, op := -1, filo := []) -> void:
	kapat_pencere()
	if saha != null and r != null and is_same(r, Oyun.saha_ihbari): return goster("saha")
	_dis_evre = false
	_saha_kapat()
	saha = Saha.new()
	add_child(saha)
	move_child(saha, 0)
	Oyun.saha_ihbari = r
	saha.bitti.connect(_saha_bitti)
	# Emir gerekince pencere açılmaz: alttaki düğmeler ve üstlerindeki satır zaten bunu sorar.
	saha.emir_gerek.connect(func(): Ses.telsiz())
	if r != null:
		saha.kur_ihbar(r)
		if saha.tur == "bina": saha.bina_kur()
		_son_op = -1
	else:
		saha.kur_op(op, filo)
		_son_op = op
	ust.saha = saha
	if saha.kapi != null: saha.kapi.sorulsun = true
	if saha.karar != null: saha.karar.sayan_arayuz = true
	saha.secimsiz = true
	saha.secili = -1
	ust.sag = 74 + _pay().z
	ust.sol = 18 + _pay().x
	hedef = Vector2(0, 8) if saha.sokak != null else Vector2(0, -6) if saha.savunma != null else Vector2(0, -6) if saha.tur == "guard" else (Vector2(0, -2.5) if saha.tur == "armed" else Vector2(0, 3) if saha.tur != "bina" else Vector2(0, -2))
	izle = true
	kam_aci = 0.0
	_yak = 1.0
	_yak_p = Vector2.ZERO
	uzaklik = (58.0 if dikey else 40.0) if saha.sokak != null else (96.0 if dikey else 66.0) if saha.savunma != null else 62.0 if saha.tur == "op" else ((84.0 if dikey else 54.0) if saha.tur == "guard" else (50.0 if dikey else 44.0))
	if saha.konvoy != null:
		hedef = saha.konvoy.odak_noktasi()
		uzaklik = (72.0 if saha.konvoy is Miting else 40.0 if saha.konvoy is Dag else 82.0) if dikey else 30.0 if saha.konvoy is Dag else 52.0
		if saha.konvoy.uzun: uzaklik = 58.0 if dikey else 40.0      # yolda yakın bakış; pusuda açılır
	# Birden çok bölgeli görevde kamera en kalabalık bölgeyle açılır, ötekiler kenarda okla görünür.
	if saha.tur in ["fight", "op"] and saha.sokak == null and saha.savunma == null and saha.noktalar.size() > 1:
		var en: Dictionary = saha.noktalar[0]
		for n in saha.noktalar: if n.n > en.n: en = n
		hedef = en.p * .9 + Vector2(0, 3 if dikey else 1)
		uzaklik = 62.0 if dikey else 50.0
	if saha.yangin != null:
		atis = ""
		if saha.yangin.orman:
			# Yatayda alevin geldiği sırt; dikeyde alev de güneydeki araçlar da panelin üstünde görünür.
			hedef = Vector2(0, -11 if dikey else -38)
			uzaklik = 230.0 if dikey else 122.0
		elif saha.yangin.fabrika:
			hedef = Vector2(0, -7)
			uzaklik = 82.0 if dikey else 58.0
	if saha.tarama != null:
		# Bütün arama alanları ilk karede görünür: oyuncu nereye ekip yollayacağını seçer.
		var k := Rect2(Vector2(0, 8), Vector2.ZERO)
		for h in saha.tarama.kayiplar(): k = k.merge(Rect2(h.alan, Vector2.ZERO).grow(h.r))
		hedef = k.get_center() + Vector2(0, 2)
		uzaklik = clampf(maxf(k.size.y * (.9 if dikey else 1.15), k.size.x * (1.85 if dikey else .75)), 50.0, 150.0)
	hiz = 1.0
	durdu = false
	yerlesim = false
	bariyer_mod = false
	_kalite()
	if Oyun.k.rehber == 3: Oyun.k.rehber = 4
	goster("saha")
	if saha.konvoy != null and saha.konvoy.uzun: return _duzen_penceresi(r, true)
	if Oyun.k.sinema == 1 and (r == null or not r.has("sinema")) and (saha.konvoy is Karayel or not saha.konvoy is Harekat): return _sinema_ac(r)
	_saha_hazir()

## Konvoy sırası: en üstteki en önde gider. Yola çıkmadan ve yolda değiştirilebilir.
func _duzen_penceresi(r, bas: bool) -> void:
	var k = saha.konvoy
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	for i in k._konvoy.size():
		var a: Dictionary = k._konvoy[i]
		var makam_: bool = is_same(a, k.makam)
		var sira: String = "%d" % (i + 1) + (" · en önde" if i == 0 else " · en arkada" if i == k._konvoy.size() - 1 else "")
		var ad := A.kutudaki([A.baslik("Makam aracı (konuk)" if makam_ else Oyun.veri.arac[a.tip], 17, A.ALTIN if makam_ else Color.WHITE), A.etiket(sira, 11, A.SOLUK)])
		ad.add_theme_constant_override("separation", -2)
		for x in ad.get_children(): x.clip_text = true
		var tasi := func(yon_: int):
			k.tasi(i, yon_)
			if bas: k.dizil()
			Ses.tik()
			_duzen_penceresi(r, bas)
		var one := A.dugme("Öne", func(): tasi.call(-1))
		var arka_ := A.dugme("Arkaya", func(): tasi.call(1))
		one.disabled = i == 0
		arka_.disabled = i == k._konvoy.size() - 1
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", A.kutu(A.KART, 11, Color("2f5a83"), 6))
		p.add_child(A.kutudaki([A.esnek(ad), one, arka_], false))
		v.add_child(p)
	var bitti := func():
		if not bas or saha == null: return
		kapat_pencere()
		if Oyun.k.sinema == 1 and (r == null or not r.has("sinema")): _sinema_ac(r)
		else: _saha_hazir()
	pencere("Konvoy düzeni", "Üstteki en önde gider. Öndeki araç pusuyu ilk karşılar; en arkadaki, yol açılınca geride kalıp kaçışı korur.", [["Yola çık" if bas else "Tamam", bitti, "ana"]], v)

## Açılış filmi: aynı olay türü daha önce görüldüyse kısa sürümü oynar.
func _sinema_ac(r) -> void:
	var ad := ("o%d" % saha.op) if r == null else saha.q.name as String
	var gordu: bool = Oyun.k.sinema_gor.has(ad)
	Oyun.k.sinema_gor[ad] = 1
	if r != null: r.sinema = 1
	arka.visible = false
	ust.visible = false
	# Otoban VIP görevi: varsayılan kısa sinematik giriş; "tam hikâye" eski uzun sahneleri oynatır.
	if saha.konvoy != null and saha.konvoy.uzun and saha.konvoy.harita == "otoban" and not Oyun.k.get("sinema_tam", false):
		sinema = KonvoyGiris.new()
		sinema.bakis_al = _komuta_bakisi
		add_child(sinema)
		sinema.bitti.connect(_sinema_kapat)
		saha.set_meta("kisa_giris", true)
		kam_aci = 0.0
		hedef = saha.konvoy.odak_noktasi()
		uzaklik = 62.0 if dikey else 44.0
		izle = true
		sinema.kur(saha, kam, dikey, false, _pay(), telefon)
		return
	sinema = KarayelSinema.new() if saha.konvoy is Karayel else Sinema.new()
	add_child(sinema)
	sinema.bitti.connect(_sinema_kapat)
	sinema.kur(saha, kam, dikey, gordu, _pay(), telefon)

## Ara sahne oyuna dönerken kameranın varacağı yer: saha kamerasıyla aynı hesap.
func _sinema_bakisi(c: Vector2) -> Array:
	var u := 36.0 if dikey else 26.0
	var geri: float = (4 if dikey else (5 if telefon else 2)) * clampf((u - 9.0) / 35.0, 0.0, 1.0)
	var h := Vector3(c.x, saha.yer_y(c), c.y) + Vector3(0, 0, geri).rotated(Vector3.UP, kam_aci)
	return [h + Vector3(0, .8, .6).rotated(Vector3.UP, kam_aci) * u, h]

## Kısa açılışın bittiği yer: komuta kamerasının o anki duruşu. Sıçrama olmasın diye hedef de buraya alınır.
func _komuta_bakisi() -> Array:
	hedef = saha.konvoy.odak_noktasi()
	var geri := 4.0 if dikey else (5.0 if telefon else 2.0)
	var h := Vector3(hedef.x, saha.yer_y(hedef), hedef.y) + Vector3(0, 0, geri)
	return [h + Vector3(0, .8, .6) * uzaklik, h]

## Konvoy pusuya yaklaşınca araç içi sinematik; bitince pusu başlar.
func _pusu_filmi() -> void:
	arka.visible = false
	ust.visible = false
	if saha.konvoy is Dag:
		sinema = DagSinema.new()
		sinema.bakis_al = _sinema_bakisi
	else: sinema = KonvoySinema.new()
	add_child(sinema)
	sinema.bitti.connect(_sinema_kapat)
	sinema.kur(saha, kam, dikey, false, _pay(), telefon)

func _gorev_guncellendi() -> void:
	saha.konvoy.bildir = false
	pencere("GÖREV GÜNCELLENDİ", "[center][b]PUSU[/b][/center]\n\nKonuğun güvenliğini sağla.\nKonvoydaki personeli koru.\nYolu açıp konuğu bölgeden güvenle çıkar.", [["Devam", kapat_pencere, "ana"]])

func _sinema_kapat() -> void:
	if sinema == null: return
	sinema.queue_free()
	sinema = null
	kam.fov = 38
	arka.visible = true
	ust.visible = ekran == "saha"
	if saha != null and ekran == "saha": _saha_hazir()

func _saha_hazir() -> void:
	if saha.konvoy != null and (saha.konvoy.uzun or saha.konvoy is Dag and not saha.konvoy is Karayel) and saha.konvoy.evre == "yol": saha.konvoy.film_iste = Oyun.k.sinema == 1 and not saha.has_meta("kisa_giris")
	# İlk vardiyada oyuncu önce oyunu tanır; sonrasında menüden kapatılabilir.
	if GorevPlani.buyuk(saha) and Oyun.k.get("plan", true) and Oyun.k.vardiya != 1 and not saha.has_meta("planlandi"):
		saha.set_meta("planlandi", true)
		# Aynı olay yeniden deneniyorsa brifing bir daha izletilmez; plan yine yapılır.
		var row = Oyun.saha_ihbari if saha.op < 0 else null
		if row != null and row.has("brif"): _plan_penceresi(0, "")
		else:
			if row != null: row.brif = 1
			_brifing(func(_x): _plan_penceresi(0, ""))
	if Oyun.k.yerlesim == 1 and saha.tur != "bina" and saha.sokak == null and saha.araclar.any(func(a): return not a.hava): _yerlesim_sira = true

## Görev planı: ekiple adım adım konuşulur, zaman bu sırada durur.
func _plan_penceresi(i: int, cevap: String) -> void:
	if saha == null: return
	var l := GorevPlani.adimlar(saha)
	var d := []
	var once := "" if cevap == "" else "[i]“%s”[/i]\n\n" % cevap
	if i >= l.size():
		return pencere("Plan hazır", once + "[b]%s:[/b] “Emrinizdeyiz şefim. Yapacaklarımız:”\n\n%s\n\n[color=#ffd257]%s[/color]" % [l[-1].kim, GorevPlani.liste(saha), ", ".join(saha.plan.get("ozet", []))], [["Operasyonu başlat", kapat_pencere, "ana"]])
	for x in l[i].secenek:
		d.append([x[0], func():
			if x[1] == "nisanci":
				# Nişancının izleyeceği oda haritadan seçilir.
				var odalar := []
				for k in saha.noktalar.size():
					var n: Dictionary = saha.noktalar[k]
					odalar.append({"p": n.p, "uzak": 1.0, "kroki": true, "ad": n.ad, "oda": k, "soz": "%s: %s. Nişancı burayı izlesin mi?" % [n.ad, "%d silahlı" % n.n if n.bilinen else "içi görünmüyor"]})
				_anlat_ac(odalar, func(durak):
					if durak.is_empty():
						_plan_penceresi(i, cevap)
						return
					GorevPlani.uygula(saha, "nisanci", durak.get("oda", -1))
					_plan_penceresi(i + 1, x[2]), "Nişancı burayı izlesin")
				return
			GorevPlani.uygula(saha, x[1])
			_plan_penceresi(i + 1, x[2]), ""])
	if i == 0: d.append(["Brifingi tekrar izle", func(): _brifing(func(_x): _plan_penceresi(0, "")), "yesil"])
	d.append(["Plansız gir", kapat_pencere, ""])
	pencere("%s · %d / %d" % [GorevPlani.baslik(saha), i + 1, l.size()], once + "[b]%s:[/b] “%s”" % [l[i].kim, l[i].soz], d)

## Harita üzerinde anlatım: kamera duraktan durağa gider, alttaki kutuda komutan anlatır.
## sec boş değilse her durakta o düğme çıkar (nişancı odası seçimi).
var _anlat: Control
var _anlat_geri := {}
var _anlat_don: Callable
var _anlat_son := []       # süren anlatımın durağı; ekran yeniden kurulursa oradan sürer
var _yerlesim_sira := false      # plan bitince açılacak araç yerleşimi
## Olaydan önce kamera sahayı dolaşır, ekip telsizden anlatır.
func _brifing(bitince: Callable) -> void:
	Ses.telsiz()
	_anlat_ac(GorevPlani.duraklar(saha), bitince, "", true)

func _anlat_ac(duraklar: Array, bitince: Callable, sec := "", kendi := false) -> void:
	kapat_pencere()
	if duraklar.is_empty(): return bitince.call({})
	_anlat_geri = {"hedef": hedef, "uzaklik": uzaklik, "izle": izle}
	_anlat_goster(duraklar, 0, bitince, sec, kendi)

func _anlat_kapat() -> void:
	if is_instance_valid(_anlat):
		if _anlat.get_parent() != null: _anlat.get_parent().remove_child(_anlat)
		_anlat.queue_free()
	_anlat = null
	if ust != null: ust.isaret = null

## kendi: sinematik brifing; sözler telsizden yazılır gibi akar ve durak kendiliğinden geçer.
func _anlat_goster(duraklar: Array, i: int, bitince: Callable, sec: String, kendi := false) -> void:
	_anlat_kapat()
	if saha == null: return
	var x: Dictionary = duraklar[i]
	izle = false
	hedef = (Vector2(0, -4) if x.has("kroki") else x.p) + Vector2(0, 3.0 if size.y > size.x else 1.0)
	uzaklik = maxf(22.0, _anlat_geri.uzaklik * x.uzak)
	ust.isaret = x
	var bitir := func(durak: Dictionary):
		_anlat_kapat()
		hedef = _anlat_geri.hedef
		uzaklik = _anlat_geri.uzaklik
		izle = _anlat_geri.izle
		_anlat_son = []
		bitince.call(durak)
	_anlat_don = bitir.bind({})
	# Arkadaki düğmeler anlatım sürerken basılmasın diye bütün ekran tutulur.
	var kok := Control.new()
	kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(A.etiket("%s · %d / %d" % [String(x.ad).replace("i", "İ").to_upper(), i + 1, duraklar.size()], 14, Color("ffd257")))
	var soz := A.etiket(x.soz, 17, Color.WHITE, true)
	v.add_child(soz)
	var harita_ := Kroki.new(saha, x)
	v.add_child(harita_)
	if sec != "": v.add_child(A.dugme(sec, func(): bitir.call(x), "yesil"))
	var sira := HBoxContainer.new()
	sira.add_theme_constant_override("separation", 6)
	var ileri_git := func():
		if kendi and i == duraklar.size() - 1: bitir.call({})
		else: _anlat_goster(duraklar, posmod(i + 1, duraklar.size()), bitince, sec, kendi)
	var dugmeler := [A.dugme("Sonraki", ileri_git), A.dugme("Brifingi atla", func(): bitir.call({}))] if kendi else [
		A.dugme("Önceki", func(): _anlat_goster(duraklar, posmod(i - 1, duraklar.size()), bitince, sec)),
		A.dugme("Sonraki", ileri_git), A.dugme("Vazgeç", func(): bitir.call({}))]
	for b in dugmeler:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 46
		sira.add_child(b)
	if kendi:
		soz.visible_ratio = 0.0
		var sure: float = x.soz.length() * .025
		soz.create_tween().tween_property(soz, "visible_ratio", 1.0, sure)
		var saat_ := Timer.new()
		saat_.one_shot = true
		saat_.wait_time = sure + 2.4
		saat_.autostart = true
		saat_.timeout.connect(ileri_git)
		kok.add_child(saat_)
		harita_.dokunuldu.connect(saat_.stop)      # haritaya bakan oyuncunun önünden sayfa kaçmasın
		# Sinema kuşakları: alt kuşağın üstüne konuşma kutusu biner.
		for alt in [false, true]:
			var bant := ColorRect.new()
			bant.color = Color(0, 0, 0, .88)
			bant.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bant.set_anchors_preset(Control.PRESET_BOTTOM_WIDE if alt else Control.PRESET_TOP_WIDE)
			if alt: bant.offset_top = -46
			else: bant.offset_bottom = 46
			kok.add_child(bant)
	v.add_child(sira)
	var p := PanelContainer.new()
	var st := A.kutu(Color(.04, .1, .19, .96), 14, Color("ffd257"), 12)
	st.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", st)
	p.add_child(v)
	kok.add_child(p)
	arka.add_child(kok)
	_anlat = kok
	_anlat_son = [duraklar, i, bitince, sec, kendi]
	var yerles := func():
		if not is_instance_valid(p): return
		var w := minf(520 if dikey else 660, arka.size.x - 20)      # yatayda harita geniş olsun
		p.size = Vector2(w, p.get_combined_minimum_size().y)
		p.position = Vector2((arka.size.x - w) * .5, arka.size.y - p.size.y - 8)
	p.minimum_size_changed.connect(yerles)
	yerles.call_deferred()

## Sonuç penceresinden önce üç saniyelik olay sonrası: düğmeler gizlenir, kamera timin üstüne iner.
func _saha_bitti(s: Dictionary) -> void:
	# Ekransız botlar, dağ ve yangın görevleri beklemeden sonuca geçer.
	if DisplayServer.get_name() == "headless" or saha.konvoy is Dag or saha.yangin != null or sinema != null or ekran != "saha":
		_kuyruk.append(func(): _saha_sonu(s))
		return
	_son = [3.2, s]
	izle = true
	arka.visible = false

func _son_bitir() -> void:
	if _son.is_empty(): return
	var s: Dictionary = _son[1]
	_son = []
	arka.visible = true
	_kuyruk.append(func(): _saha_sonu(s))

func _saha_kapat() -> void:
	if saha == null: return
	_kapi_paneli_sil()
	_anlat_kapat()
	_anlat_son = []
	_yerlesim_sira = false
	if is_instance_valid(_karar_kutu): _karar_kutu.queue_free()
	if is_instance_valid(_ders_kutu): _ders_kutu.queue_free()
	if not _son.is_empty():
		_son = []
		arka.visible = true
	if sinema != null: sinema.bitir()
	if saha.asama != "son":
		Olcum.birakildi(Oyun.k, saha.q.title if saha.op >= 0 else saha.q.name)
		saha.birak()
	saha.queue_free()
	saha = null
	ust.saha = null
	yerlesim = false
	ust.yerlesim = false
	_sahne_once = []
	Oyun.saha_ihbari = null

func _saha_ekrani() -> void:
	var ustu := HBoxContainer.new()
	ustu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sol := VBoxContainer.new()
	sol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_u.ad = A.baslik(saha.q.title if saha.op >= 0 else saha.q.name, 26)
	_u.durum = A.baslik("", 18, A.ALTIN)
	for l in [_u.ad, _u.durum]:
		l.add_theme_color_override("font_outline_color", A.LACI)
		l.add_theme_constant_override("outline_size", 8)
		l.clip_text = not dikey
		if dikey:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_constant_override("line_spacing", -3)
			l.add_theme_font_size_override("font_size", 22 if l == _u.ad else 18)
		sol.add_child(l)
	sol.add_theme_constant_override("separation", -2)
	ustu.add_child(A.esnek(sol))
	var cb := VBoxContainer.new()
	cb.custom_minimum_size.x = 128 if dikey else (190 if telefon else 260)
	cb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in ["sure", "isi"]:
		var p := A.cubuk(1, Color("24acff") if x == "sure" else Color("ff9d3d"), 24)
		p.add_theme_stylebox_override("background", A.kutu(Color("0d2747dd"), 8, Color("43709b"), 0))
		p.add_theme_stylebox_override("fill", A.kutu(Color("1f8df0") if x == "sure" else Color("f0772b"), 8, Color.TRANSPARENT, 0))
		var y := A.baslik("", 16)
		y.set_anchors_preset(Control.PRESET_FULL_RECT)
		y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(y)
		cb.add_child(p)
		_u[x] = p
		_u[x + "y"] = y
	_u.isi.visible = saha.gerginlik >= 0 or saha.joh != null
	ustu.add_child(cb)
	var sag := HBoxContainer.new()
	sag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Oyun.v.acik and saha.op < 0:
		_u.sehir = A.dugme("Şehir", func(): goster("sehir"))
		sag.add_child(_u.sehir)
	if not telefon and not dikey and saha.sokak == null and saha.konvoy == null and saha.tur != "bina" and not saha.q.get("hava", false): sag.add_child(A.dugme("Araç yerleşimi", func(): _yerlesim_ac(not yerlesim)))
	# Telsiz sağ üst köşededir: destek tek dokunuşla istenir.
	if saha.satir == null or not saha.satir.get("joh", false):
		_u.telsiz = A.dugme("Telsiz", _telsiz_penceresi, "yesil")
		if not dikey: sag.add_child(_u.telsiz)
	sag.add_child(A.dugme("Menü", _saha_menu))
	for b in sag.get_children(): b.custom_minimum_size.y = 46
	sag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if dikey and _u.has("telsiz"):      # dar ekranda köşedeki düğmelerin altına iner, başlığa yer kalır
		var kose := VBoxContainer.new()
		kose.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kose.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		kose.add_child(sag)
		_u.telsiz.custom_minimum_size.y = 42
		_u.telsiz.mouse_filter = Control.MOUSE_FILTER_STOP
		kose.add_child(_u.telsiz)
		ustu.add_child(kose)
	else: ustu.add_child(sag)
	ustu.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	arka.add_child(_kenar(ustu, 16, 12, 16, 0))
	var yan := VBoxContainer.new()
	yan.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	yan.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	yan.grow_vertical = Control.GROW_DIRECTION_BOTH
	yan.offset_right = -14 - _pay().z
	yan.offset_left = -14 - _pay().z
	if telefon and not dikey:
		yan.offset_top = -46
		yan.offset_bottom = -46
	_u.dur = A.dugme("Ⅱ", func(): durdu = not durdu)
	# Hız menüdedir. Olaya dönme düğmesi yalnız harita başka yere kaydırılmışken görünür.
	_u.odak = A.dugme("◎", _odakla)
	_u.odak.visible = false
	_u.soru = A.dugme("?", _ne_yapayim)
	var yanlar := [_u.dur, _u.soru, _u.odak]
	if not telefon: yanlar.append_array([A.dugme("+", func(): uzaklik = maxf(_en_yakin_bakis(), uzaklik * .8)), A.dugme("−", func(): uzaklik = minf(240, uzaklik * 1.25))])
	if saha.konvoy is Dag: yanlar.append(A.dugme("360°", func(): kam_aci = wrapf(kam_aci + PI / 4, -PI, PI)))
	for b in yanlar:
		b.custom_minimum_size = Vector2(46, 44)
		b.focus_mode = Control.FOCUS_NONE
		yan.add_child(b)
	arka.add_child(yan)
	# Zemin panosu yok: solda birlikler, sağda emirler durur, arası haritaya açıktır.
	var kn := 8.0 if dikey else (12.0 + _pay().x if telefon else 40.0)
	_u.mesaj = A.baslik("", 16)
	_u.mesaj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_u.kartlar = HBoxContainer.new()
	_u.kartkap = _u.kartlar
	_u.kartlar.visible = not yerlesim
	# Emirler en çok altı büyük düğme, üçerli iki sıra. Acil işler ayrı satırda, üstlerinde çıkar.
	_u.isler = GridContainer.new()
	_u.acil = HBoxContainer.new()
	for x in [_u.kartlar, _u.isler, _u.acil, yan, sag]:
		x.mouse_filter = Control.MOUSE_FILTER_STOP      # düğme aralarına dokunuş haritaya geçmesin
	for b in yan.get_children() + sag.get_children(): b.mouse_filter = Control.MOUSE_FILTER_STOP
	for x in ["h_separation", "v_separation"]: _u.isler.add_theme_constant_override(x, 5)
	for x in [_u.kartlar, _u.isler, _u.acil]:
		x.add_theme_constant_override("separation", 5)
		x.size_flags_vertical = Control.SIZE_SHRINK_END
	_u.satir = VBoxContainer.new() if dikey else HBoxContainer.new()
	_u.satir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_u.satir.add_theme_constant_override("separation", 5)
	_u.satir.add_child(_u.kartlar)
	if not dikey:
		var bos_ := A.esnek(Control.new())
		bos_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_u.satir.add_child(bos_)
	var emir := _u.satir as BoxContainer
	if not dikey:
		emir = VBoxContainer.new()
		emir.size_flags_vertical = Control.SIZE_SHRINK_END
		emir.mouse_filter = Control.MOUSE_FILTER_IGNORE
		emir.add_theme_constant_override("separation", 5)
		_u.satir.add_child(emir)
	emir.add_child(_u.acil)
	emir.add_child(_u.isler)
	if dikey: emir.move_child(_u.acil, 0)
	# Mesaj panelin içinde yer tutmaz, üstünde ince bir şerit olarak durur.
	_u.mesaj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_u.serit = PanelContainer.new()
	_u.serit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_u.serit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sk := A.kutu(Color("0a1c30b0"), 10, Color.TRANSPARENT, 3)
	sk.content_margin_left = 12
	sk.content_margin_right = 12
	_u.serit.add_theme_stylebox_override("panel", sk)
	_u.serit.add_child(_u.mesaj)
	var alt := A.kutudaki([_u.serit, _u.satir])
	alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alt.add_theme_constant_override("separation", 4)
	alt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	alt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	alt.offset_bottom = -8 - _pay().w if not telefon else -4 - _pay().w
	alt.offset_top = alt.offset_bottom
	alt.offset_left = kn
	alt.offset_right = -kn
	_u.pano = alt
	arka.add_child(alt)
	_hud_sn = 0.0
	_ipucu_son = ""
	_pad_yenile()

func _odakla() -> void:
	izle = true
	var e = saha.secili_ekip()
	var odak: Vector2 = saha.noktalar[clampi(saha.asama_no, 0, saha.noktalar.size() - 1)].p if not saha.noktalar.is_empty() and saha.savunma == null else Vector2.ZERO
	hedef = saha.araba_secili.p if saha.araba_secili != null else (e.p if e != null else odak)

## Araçları kullanıcı yerleştirir. Mod açıkken zaman durur.
func _yerlesim_ac(ac: bool) -> void:
	if saha.tur == "bina": return saha.soyle("Bina operasyonunda araçlar sabit yerde durur.")
	if saha.sokak != null: return saha.soyle("Sokakta araçlar hatla birlikte ilerler.")
	if ac and not yerlesim:
		_gorus = [hedef, uzaklik]
		hedef = Vector2(0, 18) if saha.savunma == null else Vector2(0, -2)
		uzaklik = (74.0 if dikey else 48.0) if saha.savunma == null else (118.0 if dikey else 82.0)
	elif not ac and yerlesim:
		hedef = _gorus[0]
		uzaklik = _gorus[1]
	yerlesim = ac
	_u.kartlar.visible = not ac
	bariyer_mod = false
	_tut = null
	ust.tutulan = null
	ust.yerlesim = ac
	_pad_imza = ""
	Ses.tik()

func _tutulani_dondur() -> void:
	if _tut == null: return
	var aci: float = _tut.ha + PI / 6
	if saha.yer_uygun(_tut.tip, _tut.hp, aci, _tut, false): saha.yerlestir(_tut, _tut.hp, aci)
	else:
		# Dar yerde ilk sığan açıya atlar.
		for i in 11:
			aci += PI / 6
			if saha.yer_uygun(_tut.tip, _tut.hp, aci, _tut, false):
				saha.yerlestir(_tut, _tut.hp, aci)
				return
		Ses.hata()

func _arac_altinda(p: Vector2):
	for a in saha.araclar: if not a.hava and Geometry2D.is_point_in_polygon(p, saha.iz(a, .6)): return a
	return null

func _saha_menu() -> void:
	var serbest: bool = saha.op < 0 and saha.satir.get("serbest", false)
	var d := [["Devam et", kapat_pencere, "ana"], ["Nasıl oynanır?", _yardim, ""], ["Oyun hızı · " + ("yarım" if hiz == .5 else "%d×" % hiz), func():
		hiz = 2.0 if hiz == 1 else (.5 if hiz == 2 else 1.0)
		_saha_menu(), ""]]
	if saha.tur != "bina" and saha.sokak == null and saha.konvoy == null and not saha.q.get("hava", false): d.append(["Araç yerleşimi", func(): _yerlesim_ac(true), ""])
	if saha.op < 0 and not _yan_gorev(saha.satir):
		d.append(["Komutayı merkeze devret", func():
			_saha_kapat()
			goster("sehir"), ""])
	else: d.append(["Olayı bırak" if serbest else "Operasyonu bırak", func():
		_saha_kapat()
		Oyun.odunc = []
		sekme = "kampanya" if saha.op < 0 and saha.satir.has("kampanya") else "serbest" if serbest else "op"
		goster("karakol"), "tehlike"])
	pencere(saha.q.title if saha.op >= 0 else saha.q.name, saha.q.get("desc", saha.q.get("brief", "")), d)

## Önce işe yarayan altı araç görünür, kalanı Bütün araçlar altında.
func _telsiz_penceresi(hepsi := false) -> void:
	var sinir := func(a): return Oyun.bos(a) if saha.op < 0 else maxi(0, Oyun.kapasite(a) - saha._oneri.count(a) - 0)
	var g := GridContainer.new()
	g.columns = 2 if dikey else 3
	var tur: String = saha.q.get("kind", "fight") if saha.op < 0 else "fight"
	var ilk: Array = ([1, 11, 4, 37, 39] if tur == "fight" else [9, 34, 15] if tur == "bina" else []) + Oyun.TERCIH.get(tur, [])
	var l := []
	var yalniz_hava: bool = saha.op < 0 and saha.q.get("hava", false) and not saha.yangin.yol_tehdidi()
	var harekat: bool = saha.op < 0 and saha.q.has("harekat")
	if harekat: ilk = Oyun.TERCIH.harekat
	if saha.op < 0 and saha.q.get("hava", false): ilk = Oyun.YANGIN_HAVA.duplicate() if yalniz_hava else [45, 25, 42, 43, 47]
	for a in ilk + Oyun.veri.sira: if (not yalniz_hava or a in Oyun.YANGIN_HAVA) and not a in l and a in Oyun.veri.sira and (tur == "fire" or not a in Oyun.YANGIN_HAVA) and (harekat or not a in Oyun.ASKERI_HAVA) and sinir.call(a) > 0: l.append(a)
	var fazla := l.size() > 6 and not hepsi
	for a in (l.slice(0, 6) if fazla else l):
		var b := A.ikili(Oyun.veri.arac[a], "%d hazır · %s" % [sinir.call(a), Oyun.veri.rol[a]], func():
			saha.destek_cagir(a)
			Ses.siren()
			kapat_pencere())
		b.custom_minimum_size.x = 150
		g.add_child(A.esnek(b))
	pencere("Merkez dinlemede", "Boştaki araçlardan destek seç." if g.get_child_count() else "Boşta araç kalmadı.", ([["Bütün araçlar", _telsiz_penceresi.bind(true), ""]] if fazla else []) + [["Kapat", kapat_pencere, "ana"]], g)

const KART := 46.0         # birlik kartının yüksekliği
const EMIR := 6            # aynı anda görünen en çok emir; fazlası Diğer penceresine geçer
const GERI := 9            # bu öncelikteki emir (barikat gibi) hep Diğer penceresindedir
var _emirler := []         # [yazı, simge, iş, tür, öncelik]
var _fazla := []
var _hud_sn := 0.0
var _ipucu_son := ""
var _ipucu_sn := 0.0

func _gaz_bas() -> void:
	if saha.ikmal.gerek(): saha.ikmal.iste()
	elif saha.ikmal.kalan() <= 0 and not saha.biber_acik(): saha.ikmal.neden()
	else: saha.biber_degis()

## Biber gazı: [yazı, renk, alt yazı]. Emirlerin arasında tek turuncu düğmedir, ikinci sıranın başında durur.
func _gaz_hali() -> Array:
	var s := saha
	var hazirlik: bool = s.tur == "guard" and s.hazirlik > 0 or s.savunma != null and s.savunma.hazirlik > 0
	if yerlesim or hazirlik or not s.tur in ["fight", "op", "guard", "street", "savun"] or not s.gozalti.kalabalik() or s.gazcilar().is_empty(): return []
	var kal: int = s.ikmal.kalan()
	if s.ikmal.gerek(): return ["İkmal iste", "tehlike", "Gaz bitiyor" if kal > 0 else "Gaz bitti"]
	if kal <= 0: return ["Gaz bitti", "gri", "Kamyon yolda" if s.ikmal.yolda() else "Kamyon yok"]
	return ["Gazı kes" if s.biber_acik() else "Biber gazı", "yesil" if s.biber_acik() else "turuncu", "%d sıkım" % kal if kal <= 90 else ""]

func _gaz_ekle() -> void:
	var g := _gaz_hali()
	if not g.is_empty(): _emirler.append([g[0], "gaz", _gaz_bas, g[1], 2, g[2]])

func _pad_yenile() -> void:
	# Basılı düğme yenilenirse dokunuş kaybolur; parmak kalkana kadar beklenir.
	for b in _u.isler.get_children() + _u.kartlar.get_children() + _u.acil.get_children(): if b is Button and b.button_pressed: return
	var s := saha
	var im := s.grup + str(s.kutu if s.grup == "kutu" else []) + str(s.havaya.acil(), ceili(s.havaya.bekle), s.havaya.olur()) + "%d/%s/%d/%s/%s/%s/%s/" % [s.secili, s.araba_secili.no if s.araba_secili else "-", ceili(s.anons), s.asama, s.ambulans != null, s.yarali, Oyun.saha_ihbari.yontem if Oyun.saha_ihbari else ""]
	for e in s.ekipler: im += "%d%d%d%s%d%s%s%s%s," % [s.saglam(e).size(), e.nokta, ceili(e.gaz) if e.don == "ses" and (e.no == s.secili or s.secili < 0) else 0, e.mod, e.kapi, e.don, e.ates, ceili(e.degis) if e.no == s.secili or s.secili < 0 else 0, e.mermi if e.no == s.secili or s.secili < 0 and e.don in ["plastik", "gazatar", "ses"] else ""]
	if s.savunma != null: im += str(s.savunma.hazirlik > 0)
	im += "%s%s%s%d%s" % [yerlesim, bariyer_mod, _tut.sira if _tut != null else "-", s.bariyer_hak, s.hazirlik > 0]
	for a in s.araclar: if s.kumandali(a): im += "%s%s%s%d%d%s;" % [a.tip, a.su, a.destek, ceili(a.gaz), int(a.get("depo", 100.0) / 5), a.get("dolum", false)]
	im += "%d%s" % [s.flas_hak, _vurgu()]
	if s.satir != null: im += "%s%s" % [s.satir.yontem, s.asama]
	im += str(s.gozalti.kalabalik(), s.bicak.durum, s.bicak.namlular().size(), Taktik.tek_sira)
	for e in s.ekipler: im += "g" if e.get("goz", false) else "-"
	if s.kusatma != null: im += str(s.kusatma.dis, s.kusatma.tutulan())
	if s.baskin != null: im += str(s.baskin.oto)
	im += str(s.gozalti.hep, s.gozalti.gerek(), _gaz_hali())
	if s.joh != null: im += "%s%d%d%s%s%s" % [s.joh.nis_sec, s.joh.patlayici, s.joh.muzakere, s.alarm < 0, s.joh.nisanci_var(), s.ekipler.map(func(e): return s.joh.giris(e))]
	if s.sokak != null:
		if bariyer_mod and not s.sokak.bariyer_olur(): bariyer_mod = false
		im += str(s.sokak.bariyer_olur())
		im += str(s.sokak.ilerle, s.sokak.dayandi(), s.ekipler.map(func(e): return e.get("sok", false)))
		if s.sokak.koc_araci() != null: im += str(ceili(s.sokak.koc_araci().get("koc_bek", 0.0)), s.sokak.koc_araci().get("koc", -1.0) >= 0)
		for e in s.ekipler: im += str(e.get("hatta", true))
		for a in s.sokak.tomalar(): im += "%d%s" % [int(a.get("depo", 100.0) / 5), a.get("ariza", 0.0) > 0]
	for j in s.isler: im += "%s%s%s" % [j.bas >= 0, j.tamam, j.arac == null and j.ekip == null]
	if s.yangin != null: im += s.yangin.imza() + atis
	if s.konvoy != null: im += s.konvoy.imza()
	if im == _pad_imza: return
	_pad_imza = im
	_pad_doldur()

func _ikon_koy(b: Button, ad: String, renk := Color.WHITE) -> void:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(Ikon.new(ad, renk, 24))
	b.add_child(c)

## Birlik listesi: [başlık, alt yazı, seçme işi, seçili mi, tür]
func _birlikler(toplu := false) -> Array:
	var s := saha
	var l := []
	# Aynı türden iki ve daha çok ekip tek kartta toplanır; tek tek seçim Hepsi listesinde ve haritadadır.
	var gr := {}
	if s.grup == "kutu":
		var ku: Array = s.grup_ekip()
		l.append(["Seçili · %d" % ku.reduce(func(t, e): return t + s.saglam(e).size(), 0), "%d ekip" % ku.size(), func(): _sec(-1), true, "ekip"])
	if toplu or s.grup != "":
		for g in ["cevik", "polis"]:
			var u: Array = s.ekipler.filter(func(e): return s.grubu(e) == g and not s.saglam(e).is_empty())
			if u.size() < 2: continue
			gr[g] = true
			l.append(["%s · %d" % [{"cevik": "Çevik", "polis": "Jandarma" if s.q.get("district", 0) == 2 else "Polis"}[g], u.reduce(func(t, e): return t + s.saglam(e).size(), 0)], "%d ekip birlikte" % u.size() if not toplu else "%d ekip" % u.size(), func():
				_sec(-1, null, "" if s.grup == g else g), s.grup == g, "ekip"])
	for e in s.ekipler:
		if toplu and gr.has(s.grubu(e)) and e.no != s.secili: continue
		var alt: String = s.ekip_adi(e)
		if e.nokta >= 0 and s.noktalar.size() > 1: alt = s.noktalar[e.nokta].ad if s.savunma == null else "%s sokağı" % s.noktalar[e.nokta].ad.left(1)
		if e.kapi >= 0: alt = s.noktalar[e.kapi].ad + (" duvarı" if s.joh != null and s.joh.giris(e) == "duvar" else " kapısı")
		l.append(["%s · %d" % [s.harf(e), s.saglam(e).size()], alt, func():
			_sec(-1 if s.secili == e.no and s.araba_secili == null else e.no), s.secili == e.no and s.araba_secili == null, "ekip"])
	for a in s.araclar:
		if not s.kumandali(a): continue
		l.append([("Dron %d" if a.tip == 30 else ("Heli %d" if a.hava else ("TOMA %d" if a.tip == 1 else Oyun.veri.arac[a.tip] + " %d"))) % (s.araclar.filter(func(o): return o.tip == a.tip or (a.hava and o.hava)).find(a) + 1), ("İzliyor" if a.destek else "Havada") if a.hava else _taret_yazi(a) if a.tip != 1 else (("Onarımda" if a.get("ariza", 0.0) > 0 else "%s · %%%d" % ["Su açık" if a.su else "Su", int(a.get("depo", 100.0) / 5) * 5]) if s.sokak != null else "Su açık" if a.su else "Su kapalı"), func():
			_sec(-1, null if is_same(s.araba_secili, a) else a), is_same(s.araba_secili, a), "arac"])
	for j in s.isler:
		if j.bas < 0 or j.tamam: continue
		l.append([j.yer, Oyun.veri.hizmet[j.tur][0], func(): _is_penceresi(j), false, "acil" if j.arac == null and j.ekip == null else "is"])
	return l

## Birim seçer. İkisi de boşsa hiçbir birim seçili kalmaz, haritaya dokunmak kimseyi yürütmez.
func _sec(no: int, arac = null, grup := "") -> void:
	saha.grup = grup
	saha.secili = no
	saha.araba_secili = arac
	Ses.tik()

func _secili_var() -> bool: return saha.grup != "" or saha.araba_secili != null or saha.secili_ekip() != null

## Bariyer kurarken seçim bırakılır; dokunuş yalnız bariyer koyar.
func _bariyer_ac(ac: bool) -> void:
	bariyer_mod = ac
	if ac and not yerlesim: _sec(-1)

const KART_EN := 76.0
func _kart_yap(x: Array) -> Button:
	var b := A.ikili(x[0], x[1], x[2], "secili" if x[3] else "tehlike" if x[4] == "acil" else "yesil" if x[4] == "is" else "")
	b.mouse_filter = Control.MOUSE_FILTER_STOP       # sızan dokunuş seçili birimi düğmenin altındaki yere yürütüyordu
	b.custom_minimum_size = Vector2(KART_EN, 40.0 if dikey else KART)
	b.focus_mode = Control.FOCUS_NONE
	var l := b.find_children("*", "Label", true, false)
	for i in l.size():
		l[i].add_theme_font_size_override("font_size", [16, 11][mini(i, 1)])
		l[i].clip_text = true
		l[i].text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l[0].get_parent().add_theme_constant_override("separation", -4)
	return b

## Sığan birlikler görünür. Seçili birlik, bekleyen iş ve en az bir araç her zaman yer bulur; kalanı listede.
func _birak_dugmesi() -> Button:
	var x := _kart_yap(["", "Bırak", func(): _sec(-1), false, ""])
	x.custom_minimum_size.x = 50
	var ik := Ikon.new("carpi", Color.WHITE, 17)
	ik.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var v := x.get_child(0)
	v.get_child(0).visible = false
	v.add_child(ik)
	v.move_child(ik, 0)
	return x

func _kartlari_diz(yer: float) -> void:
	var l := _birlikler(true)
	var hepsi := _birlikler().size()
	if _secili_var():
		_u.kartlar.add_child(_birak_dugmesi())
		yer -= 55
	var n := clampi(int((yer + 5) / (KART_EN + 5)), 2, 4)      # en çok dört kart; gerisi Hepsi altında
	var sec := range(l.size())
	if l.size() > n or hepsi > l.size() and l.size() >= n:
		sec = []
		var al := func(f: Callable, en: int):
			for i in l.size():
				if sec.size() >= n - 1 or en <= 0: return
				if not i in sec and f.call(l[i]):
					sec.append(i)
					en -= 1
		al.call(func(x): return x[3], 1)
		al.call(func(x): return x[4] == "acil", 1)
		al.call(func(x): return x[4] == "arac", 1)
		al.call(func(x): return x[4] == "ekip", 99)
		al.call(func(_x): return true, 99)
		sec.sort()
	for i in sec: _u.kartlar.add_child(_kart_yap(l[i]))
	if sec.size() < l.size() or hepsi > l.size():
		var b := _kart_yap(["+%d" % maxi(1, hepsi - sec.size()) if hepsi <= l.size() else "Tek tek", "Hepsi", _birlik_penceresi, false, ""])
		b.custom_minimum_size.x = 54
		_u.kartlar.add_child(b)

func _birlik_penceresi() -> void:
	var g := GridContainer.new()
	g.columns = 2 if dikey else 3
	var l := _birlikler()
	if saha.grup == "": l = _birlikler(true).filter(func(x): return x[4] == "ekip" and x[1].left(1).is_valid_int()) + l
	l.push_front(["Bütün ekipler", "Emir hepsine gider", func(): _sec(-1), not _secili_var(), "ekip"])
	for x in l:
		var b := A.ikili(x[0], x[1], func():
			var once := pencere_kat.get_child(0)
			x[2].call()
			if is_instance_valid(once) and once.get_parent() == pencere_kat: kapat_pencere(), "secili" if x[3] else "tehlike" if x[4] == "acil" else "")
		b.custom_minimum_size.x = 140
		g.add_child(A.esnek(b))
	pencere("Ekip seç", "", [["Kapat", kapat_pencere, "ana"]], g)

func _emir_dugmesi(x: Array, acil := false) -> Button:
	var b := A.dugme("", x[2], x[3])
	if x[3] in RENK: A.boya(b, RENK[x[3]])
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.custom_minimum_size = Vector2(0 if dikey else 142, (38 if acil else 44) if dikey else (46 if acil else 54))
	var renk := Color("17263a") if x[3] == "ana" else Color.WHITE
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 7)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ik := Ikon.new("arac" if x[0] == "İkmal iste" else x[1], renk, 22 if dikey else 27)
	ik.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ik)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := [A.baslik(x[0], 16 if dikey else 17 if acil else 15, renk)]
	if x.size() > 5 and x[5] != "": l.append(A.baslik(x[5], 12, renk))
	for y in l:
		y.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(y)
	h.add_child(v)
	b.add_child(h)
	if x[1] == _vurgu() and x[1] != "":      # sıradaki doğru düğme yavaşça parlar
		var tw := b.create_tween().set_loops()
		tw.tween_property(b, "modulate", Color(1.45, 1.4, 1.15), .55)
		tw.tween_property(b, "modulate", Color.WHITE, .55)
	b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, h.get_combined_minimum_size().x + 10)
	return A.esnek(b)

const RENK := {"": Color("1d4066e8"), "turuncu": Color("e0701a"), "gri": Color("4a5866")}
## Kavgada düğmelerin yeri sabittir: üstte Müdahale, Sakinleştir, Gözaltı; altta gaz, havaya ateş ve su ya da teçhizat.
const YER := {"cop": 1, "konus": 2, "kelepce": 3, "gaz": 4, "havaya": 5, "hedef": 6, "su": 7, "kask": 8, "megafon": 9}
func _acil_mi(x: Array) -> bool: return x[1] in ["yardim", "tabanca"] or x[1] == "arac" and x[3] == "tehlike"

func _pad_doldur() -> void:
	for x in ["kartlar", "isler", "acil"]: bosalt(_u[x])
	_emirler = []
	_emirleri_topla()
	if _techizat_var(): _emirler.append(["Teçhizat", "kask", _techizat, "", 5])
	# Önem sırasına göre ilk altısı görünür. Parlayan düğme hiçbir zaman Diğer penceresinde kalmaz.
	var vur := _vurgu()
	if vur != "": for x in _emirler: if x[1] == vur: x[4] = mini(x[4], 0)
	var acil := _emirler.filter(_acil_mi)
	var sira := range(_emirler.size()).filter(func(i): return not _acil_mi(_emirler[i]))
	sira.sort_custom(func(a, b): return _emirler[a][4] < _emirler[b][4] or _emirler[a][4] == _emirler[b][4] and a < b)
	var gor := sira.filter(func(i): return _emirler[i][4] < GERI).slice(0, EMIR)
	_fazla = []
	for i in sira: if not i in gor: _fazla.append(_emirler[i])
	var kavga: bool = saha.tur in ["fight", "op", "guard", "street", "savun"] and not yerlesim
	var yeri := func(i: int) -> int: return YER.get(_emirler[i][1], 0) if kavga else 0
	gor.sort_custom(func(a, b): return yeri.call(a) < yeri.call(b) or yeri.call(a) == yeri.call(b) and a < b)
	var oneri: bool = vur != "" and _emirler.any(func(x): return x[1] == vur)
	_u.gaz = null
	_u.isler.columns = 2 if gor.size() == 4 and not kavga else clampi(gor.size(), 1, 3)
	for x in acil + gor.map(func(i): return _emirler[i]):
		# Önerilen düğme sarıdır; aynı anda yalnız biri sarı olur.
		if oneri: x[3] = "ana" if x[1] == vur and x[3] in ["", "ana"] else "" if x[3] == "ana" else x[3]
		var a: bool = x in acil
		var b := _emir_dugmesi(x, a)
		(_u.acil if a else _u.isler).add_child(b)
		if x[1] == "gaz": _u.gaz = b
	_u.acil.visible = not acil.is_empty()
	if yerlesim: return
	var en: float = _u.isler.get_combined_minimum_size().x
	var diger := not _diger_liste().is_empty()
	var yer: float = size.x + _u.pano.offset_right - _u.pano.offset_left - (0.0 if dikey else en + 14) - (87.0 if diger else 0.0)
	# Tek tek ekip yönetilen görevlerde kartlar durur; kavga ve önlemde tek Ekipler düğmesi yeter.
	if saha.konvoy != null: return
	if saha.tur in ["bina", "op", "savun"]: _kartlari_diz(yer)
	else: _ekipler_dugmesi()
	if diger:
		var b := _kart_yap(["Diğer", "%d seçenek" % _diger_liste().size(), _diger, false, ""])
		b.custom_minimum_size.x = 82
		_u.kartlar.add_child(A.esnek(b) if dikey and not saha.tur in ["bina", "op", "savun"] else b)

func _ekipler_dugmesi() -> void:
	var l := _birlikler()
	if l.is_empty(): return
	var se := l.filter(func(x): return x[3])
	var b := _kart_yap(["Bütün ekipler" if se.is_empty() else se[0][0], "Birini seç" if se.is_empty() else "Seçili", _birlik_penceresi, not se.is_empty(), ""])
	b.custom_minimum_size.x = 130
	_u.kartlar.add_child(A.esnek(b) if dikey else b)
	if _secili_var(): _u.kartlar.add_child(_birak_dugmesi())
	for x in l: if x[4] in ["acil", "is"]: _u.kartlar.add_child(_kart_yap(x))

func _emirleri_topla() -> void:
	var s := saha
	var ek := func(t_: String, ikon: String, f: Callable, tur := "", onc := 5): _emirler.append([t_, ikon, f, tur, onc])
	var bar := func(ad: String, onc: int): ek.call("%s · %d" % [ad, s.bariyer_hak], "bariyer", func(): _bariyer_ac(not bariyer_mod), "yesil" if bariyer_mod else "", onc)
	if yerlesim:
		ek.call("Tamam", "tamam", func(): _yerlesim_ac(false), "ana")
		ek.call("Döndür", "dondur", _tutulani_dondur)
		ek.call("Otomatik", "arac", s.otomatik_yerles)
		if s.tur in ["guard", "savun"]: bar.call("Bariyer" if s.tur == "guard" else "Barikat", 5)
		return
	var anons := func(onc: int): if s.tur in ["fight", "op", "guard", "street", "savun"]: ek.call("Anons %d" % ceili(s.anons) if s.anons > 0 else "Anons", "megafon", s.anons_yap, "", onc)
	if bariyer_mod:
		ek.call("Bitti · %d" % s.bariyer_hak, "tamam", func(): _bariyer_ac(false), "ana", 0)
		anons.call(1)
		return
	if s.konvoy != null:
		_emirler.append_array(s.konvoy.dugmeler())
		return
	if s.yangin != null:
		# Yangında düğmeler hiç yer değiştirmez; araç seçilince de aynı kalır.
		if s.ambulans == null and s.yarali > 0: ek.call("Ambulans", "yardim", s.ambulans_cagir, "tehlike", 0)
		if s.ekipler.is_empty() and s.araclar.any(func(a): return not a.hava): ek.call("Araçlar", "arac", func(): _yerlesim_ac(true), "", 3)
		_emirler.append_array(s.yangin.dugmeler(atis, _atis_ac))
		return
	if s.araba_secili != null:
		var a: Dictionary = s.araba_secili
		if a.hava: ek.call("Beklet" if a.destek else "İzle", "goz", s.hava_modu, "yesil", 0)
		elif a.tip == 37: ek.call("Biberi kes" if a.su else "Biber sık", "gaz", s.su_ac, "tehlike", 0)
		elif a.tip in Araclar.SILAHLI: ek.call("Atışı kes" if a.su else "Boya topu", "hedef", s.su_ac, "tehlike", 0)
		elif a.tip == 39: ek.call("Yayını kes" if a.su else "Ses yayını", "megafon", s.su_ac, "yesil", 0)
		else: ek.call("Suyu kapat" if a.su else "Su sık", "su", s.su_ac, "yesil", 0)
		if s.sokak != null and not a.hava: ek.call("Geri çek" if s.sokak.hatta(a) else "Hatta al", "geri" if s.sokak.hatta(a) else "ileri", func(): s.sokak.hat_degis(a), "", 1)
		anons.call(2)
		_gaz_ekle()
		return
	var e = s.secili_ekip()
	if s.ambulans == null and s.yarali > 0 and s.tur != "crash": ek.call("Ambulans", "yardim", s.ambulans_cagir, "tehlike", 0)
	if s.bicak.aktif():
		var bd: Array = s.bicak.dugme()
		ek.call(bd[0], "tabanca", s.bicak.bas, "tehlike" if bd[1] else "", -1)
	var hazirlik: bool = s.tur == "guard" and s.hazirlik > 0 or s.savunma != null and s.savunma.hazirlik > 0
	var yerlesir: bool = s.tur != "bina" and s.sokak == null and s.araclar.any(func(a): return not a.hava)
	if hazirlik: ek.call("Hazırım", "tamam", s.maci_bitir if s.tur == "guard" else s.savunma.hazirim, "ana", 0)
	if s.kusatma != null and s.kusatma.dis:
		if s.baskin.oto: ek.call(s.baskin.yazi() + (" · %d/4" % s.kusatma.tutulan() if s.baskin.oto else ""), "kapi", s.baskin.bas, "yesil", 0)
	elif s.tur == "bina" and s.baskin.oto: ek.call(s.baskin.yazi(), "geri", s.baskin.bas, "", 0)
	if s.tur == "bina":
		if s.baskin.oto:
			for x in Baskin.GIRIS: if x[0] == s.baskin.giris: ek.call({"teslim": "Çağrılı giriş", "flas": "Flaşlı · %d" % maxi(0, s.flas_hak), "sessiz": "Sessiz giriş"}[x[0]], x[2], _giris_penceresi, "", 1)
		else:
			# Nasıl girileceği burada seçilir; seçince baskın başlar.
			for x in Baskin.GIRIS: if x[0] != "flas" or s.flas_hak > 0: ek.call(x[1], x[2], s.baskin.sec_giris.bind(x[0]), "yesil" if x[0] == "flas" else "", 0)
		if s.joh != null: ek.call("Taktik", "goz", _taktik, "", 6)
	elif s.sokak != null:
		ek.call("Dur" if s.sokak.ilerle else "İlerle", "dur" if s.sokak.ilerle else "ileri", s.mudahale, "" if s.sokak.ilerle else "yesil", 0)
		var tm: Array = s.sokak.tomalar()
		if not tm.is_empty(): ek.call("Suyu kes" if tm[0].su else "Su sık", "su", func():
			var ac: bool = not tm[0].su
			for t_ in tm: t_.su = ac, "yesil" if tm[0].su else "", 1)
		if e != null and not e.get("hatta", true): ek.call("Hatta dön", "hat", func(): s.sokak.hatta_don(e), "ana", 1)
		if s.sokak.dayandi():
			var ko = s.sokak.koc_araci()
			var tel: bool = s.sokak.aktif() != null and s.sokak.aktif().tur == "tel"
			if ko != null and not tel: ek.call("%d sn" % ceili(ko.koc_bek) if ko.get("koc_bek", 0.0) > 0 else ("Vuruyor" if ko.get("koc", -1.0) >= 0 else "Koçla"), "koc", s.sokak.kocla, "" if ko.get("koc_bek", 0.0) > 0 else "tehlike", 1)
			if e == null and (tel or ko == null):
				var sk: bool = s.ekipler.any(func(o): return o.get("sok", false))
				ek.call("Sökme" if sk else "Sök", "bariyer", func():
					for o in s.ekipler: if o.get("sok", false) == sk and not s.saglam(o).is_empty() and o.get("hatta", true): s.sokak.sok_degis(o), "yesil" if sk else "", 1)
			if e != null and (tel or ko == null): ek.call("Sökme" if e.get("sok", false) else "Sök", "bariyer", func(): s.sokak.sok_degis(e), "yesil" if e.get("sok", false) else "", 1)
		if s.sokak.bariyer_olur() and s.sokak.aralar.any(func(a): return a.durum == 1): bar.call("Bariyer", GERI)
	elif s.savunma != null or s.op >= 0:
		var isb = s.bekleyen_is() if s.op >= 0 else null
		if isb != null: ek.call(Oyun.veri.hizmet[isb.tur][0], "hedef", s.ise_gonder.bind(isb), "", 1)
		ek.call("Hattı kur", "hat", s.savunma.hat_kur if s.savunma != null else s.hat_kur, "yesil", 0)
		if s.bariyer_hak > 0: bar.call("Barikat" if s.savunma != null else "Bariyer", GERI)
	elif s.tur == "guard":
		if s.bariyer_hak > 0: bar.call("Bariyer", GERI)
	elif s.tur == "crash":
		if s.ambulans == null: ek.call("Ambulans", "yardim", s.ambulans_cagir, "tehlike", 0)
		elif s.saglik.ikinci_olur(): ek.call("2. ambulans", "yardim", s.saglik.ikinci, "", 1)
		if s.kurtarma.cagirilir(): ek.call("İtfaiye" if s.kurtarma.bostaki() >= 0 else "İtfaiye " + Oyun.lira(Oyun.itfaiye_ucreti(s.q)), "kurtar", s.kurtarma.cagir, "tehlike", 0)
	elif s.tarama != null:
		var ar: Arama = s.tarama
		ek.call("Seslen" if ar.ses_bek <= 0 else "Seslen %d" % ceili(ar.ses_bek), "megafon", ar.seslen, "yesil" if ar.ses_bek <= 0 else "gri", 0)
		for h in s.araclar:
			if h.hava and h.indi:
				var secili: bool = is_same(s.araba_secili, h)
				ek.call(Oyun.veri.arac[h.tip], "heli", _sec.bind(-1, null if secili else h), "yesil" if secili else "", 1)
				break
	elif not s.tur in ["fight", "armed", "crash"]: ek.call("Müdahale", "kalkan", s.mudahale, "yesil", 0)
	if s.tur == "crash": ek.call("Müdahale", "kalkan", s.mudahale, "yesil", 1)
	if yerlesir and (hazirlik or s.ekipler.is_empty()): ek.call("Araçlar", "arac", func(): _yerlesim_ac(true), "", 1)
	var r = Oyun.saha_ihbari
	var kalabalik: bool = s.gozalti.kalabalik()
	if r != null and s.op < 0 and (s.tur == "fight" or s.tur in ["guard", "street"] and kalabalik):
		ek.call("Müdahale et", "cop", _yontem.bind("baton"), "yesil" if r.yontem == "baton" and not (s.gozalti.hep and s.sokak == null) else "", 2)
		if s.sokak == null: ek.call("Sakinleştir", "konus", _yontem.bind("calm"), "yesil" if r.yontem == "calm" and not s.gozalti.hep else "", 2)
	elif r != null and s.tur == "armed":
		for x in [["gun", "Silahla gir", "hedef"], ["calm", "Teslim çağrısı", "konus"]]:
			var on: bool = r.yontem == x[0]
			ek.call("Geri çekil" if on and s.asama == "sahada" else x[1], "geri" if on and s.asama == "sahada" else x[2], _yontem.bind(x[0]), "yesil" if on else "", 0)
		if s.araclar.any(func(a): return a.tip in Taktik.SIPER): ek.call("Araçla git" if Taktik.tek_sira else "Tek sıra", "arac" if Taktik.tek_sira else "kol", s.taktik.yuruyus, "", 1)
	if not hazirlik and s.gozalti.olur() and (kalabalik or s.gozalti.hep): ek.call("Durdur" if s.gozalti.hep else "Gözaltı", "kelepce", s.gozalti.hepsi, "yesil" if s.gozalti.hep else "", 3)
	if s.tur in ["fight", "op", "guard", "street", "savun"] and kalabalik and not hazirlik:
		# Seçim yoksa düğme aynı silahı taşıyan bütün ekiplere işler.
		_gaz_ekle()
		var sl := _techizat_ekip().filter(func(o): return o.don in ["plastik", "ses"])
		if not sl.is_empty():
			var o1: Dictionary = sl[0]
			sl = sl.filter(func(o): return o.don == o1.don)
			var x: Array = Saha.DONANIM[o1.don]
			var ates: bool = sl.any(func(o): return o.ates)
			var yazi: String = ({"ses": "Atışı kes"}.get(o1.don, "Ateşi kes") if ates else x[1]) + " · %d" % sl.reduce(func(t, o): return t + o.mermi[x[4]], 0)
			if sl.all(func(o): return o.degis > 0): yazi = "Kuşanıyor"
			ek.call(yazi, "hedef", func():
				for o in sl: if o.ates == ates: s.silah_kullan(o), "tehlike", 1)
	if s.gozalti.gerek(): ek.call(s.gozalti.istenen()[1], "arac", s.gozalti.iste, "tehlike", 0)
	if s.havaya.olur() and kalabalik and not hazirlik:
		# Polise saldırı varsa öne çıkar ve parlar; yoksa sıradan bir düğmedir.
		var ac: bool = s.havaya.acil()
		ek.call(s.havaya.yazi(), "havaya", s.havaya.bas, "tehlike" if ac else "", -1 if ac else 3)
	elif s.tur in ["fight", "guard"] and kalabalik and not hazirlik:      # yeri boş kalmasın, diğer düğmeler kaymasın
		ek.call("Havaya ateş", "havaya", func(): s.soyle("Önce bıçaklı kişiyi durdur." if s.bicak.aktif() else "Ekipler varınca kullanabilirsin."), "gri", 3)
	# Bütün TOMA'ların suyu tek düğmede; araç seçmek gerekmez.
	var tm_: Array = s.araclar.filter(func(a): return a.tip == 1 and a.get("indi", false))
	if s.sokak == null and not hazirlik and s.tur in ["fight", "op", "guard", "savun"] and not tm_.is_empty():
		var acik: bool = tm_.any(func(a): return a.su)
		ek.call("Suyu kes" if acik else "Su sık", "su", func():
			for a in tm_: a.su = not acik
			_pad_imza = "", "yesil" if acik else "", 4)
	if not hazirlik: anons.call(3 if s.savunma != null or s.op >= 0 else 6)      # kavgada Sakinleştir anonsu kendisi yapar

## Bütün ekiplere tek dokunuşla emir. Aynı düğmeye yeniden basmak durdurur.
## Helikopter ya da uçak için yer seçme kipi: düğmeye bas, sonra haritaya dokun.
var atis := ""
func _atis_ac(x: String) -> void:
	var b: int = saha.yangin.bekleme(saha.yangin.heliler() if x == "heli" else saha.yangin.ucaklar())
	if atis == x: atis = ""
	elif b > 0 and x != "heli": return saha.soyle("%d saniye sonra hazır." % b)
	else:
		atis = x
		if x == "heli": saha.yangin.el_sn = Yangin.EL_SN      # sen nişan alırken kendi gitmesin
		saha.soyle("Suyun düşeceği yere dokun." if x == "heli" else "Alevin önüne dokun. Karışım rüzgâra dik bir şerit olur, altında ekip kalmasın.", 4)
	_pad_imza = ""

func _yontem(m: String) -> void:
	var r = Oyun.saha_ihbari
	if r == null: return
	# Kavgada gözaltı sürerken verilen emir onun yerine geçer.
	if saha.gozalti.hep and saha.duzen.kip() != "": saha.gozalti.kapa()
	elif r.yontem == m and saha.asama == "sahada": m = "wait"
	_emir_ver(r, m)
	saha.soyle({"calm": "Teslim çağrısı yapılacak. Tim yaklaşıyor." if saha.tur == "armed" else "Ekipler araya giriyor, tarafları ayırıyor.", "baton": "Ekipler kalabalığın içine giriyor.", "gun": "Ekipler silahla giriyor.", "wait": "Tim geri çekiliyor." if saha.tur == "armed" else "Ekipler duruyor."}[m], 4)

## Yalnız açık sürümde: sahadaki hileler.
func _hile() -> void:
	var g := GridContainer.new()
	g.columns = 2
	for x in [["zirh", "Ölümsüz ekip", "Personel yaralanmaz"], ["cephane", "Sınırsız cephane", "Mermi ve su bitmez"], ["gaz", "Sınırsız gaz ve su", "Biber gazı ve itfaiye suyu bitmez"]]:
		var on: bool = Oyun.hile(x[0])
		g.add_child(A.esnek(A.ikili(x[1] + (" · açık" if on else " · kapalı"), x[2], func():
			Oyun.k.hile[x[0]] = not on
			Oyun.kaydet()
			_hile(), "secili" if on else "")))
	g.add_child(A.esnek(A.ikili("Görevi kazan", "Görevi hemen başarıyla bitirir", func():
		kapat_pencere()
		saha.hemen_kazan())))
	pencere("Hileler", "Para, rütbe, araçlar ve bütün görevler zaten açık.", [["Kapat", kapat_pencere, "ana"]], g)

const ACIKLAMA := {"kask": "Kalkan, cop, tüfek", "megafon": "Gerginliği düşürür", "gaz": "Hızlı dağıtır, güven götürür", "kelepce": "Alıp araca bindirirler", "bariyer": "Sonra yere dokun", "cop": "Hızlı ve sert", "konus": "Yavaş ve güvenli", "su": "TOMA suyu", "arac": "Araçları sürükle", "geri": "Ekipler çekilir"}
## Seyrek kullanılan emirler ana ekranı doldurmasın diye burada durur.
func _diger_liste() -> Array:
	var s := saha
	var e = s.secili_ekip()
	var l := []
	for x in _fazla: l.append([x[0], ACIKLAMA.get(x[1], "Şimdi uygula"), func():
		x[2].call()
		kapat_pencere()])
	if Oyun.acik: l.append(["Hile", "Ölümsüz ekip, görevi kazan", _hile])
	if s.yangin != null and not s.yangin.heliler().is_empty():
		var oto: bool = s.yangin.heli_oto()
		l.append(["Helikopter: " + ("otomatik" if oto else "elle"), "Dokun: yalnız senin emrinle uçsun" if oto else "Dokun: kendisi müdahale etsin", func():
			Oyun.k.heli_oto = not oto
			Oyun.kaydet()
			_pad_imza = ""
			kapat_pencere()])
	if s.tur == "bina": return l
	if s.sokak != null:
		l.append(["Hatta girecek araçlar", "Barikata yürüyen araçlar", _hat_araclari])
		l.append(["Sakinleştir", "Konuşarak, yavaş ve güvenli", _yontem.bind("calm")])
		if e != null and s.sokak.dayandi() and not _emirler.any(func(x): return x[0].begins_with("Sök")): l.append(["Barikatı elle sök", "%s ekibi söker" % s.harf(e), func():
			s.sokak.sok_degis(e)
			kapat_pencere()])
		if s.sokak.bariyer_olur() and not _emirler.any(func(x): return x[1] == "bariyer" and x[0].begins_with("Bariyer")): l.append(["Bariyer · %d" % s.bariyer_hak, "Ara sokağı kapat", func():
			_bariyer_ac(true)
			kapat_pencere()])
	if e != null and s.sokak == null:
		l.append(["Ekibi beklet", "%s ekibi olduğu yerde kalır" % s.harf(e), func():
			s.bekle()
			kapat_pencere()])
	if s.tur in ["fight", "guard"] and s.noktalar.size() > 1: l.append(["Dağıt", "Boş ekipleri paylaştır", func():
		s.dagit()
		kapat_pencere()])
	if Oyun.saha_ihbari != null and (Oyun.emir_ister(Oyun.saha_ihbari) or s.tur == "guard" and s.kavga_say > 0): l.append(["Bütün emirler", "Plastik mermi, sürekli gaz", func(): _emir_penceresi(Oyun.saha_ihbari)])
	if s.sokak == null and s.konvoy == null and s.araclar.any(func(a): return not a.hava): l.append(["Araç yerleşimi", "Durdur, araçları sürükle", func():
		kapat_pencere()
		_yerlesim_ac(true)])
	return l

func _diger() -> void:
	var g := GridContainer.new()
	g.columns = 2
	for x in _diger_liste(): g.add_child(A.esnek(A.ikili(x[0], x[1], x[2])))
	pencere("Diğer emirler", "", [["Kapat", kapat_pencere, "ana"]], g)

## Baskında isteğe bağlı ayarlar; hiçbirine dokunmadan da görev tamamlanır.
func _taktik() -> void:
	var s := saha
	var g := GridContainer.new()
	g.columns = 2
	var koy := func(ad: String, alt: String, f: Callable, on := false): g.add_child(A.esnek(A.ikili(ad, alt, f, "secili" if on else "")))
	if s.joh != null:
		var e = s.secili_ekip()
		if e != null and (s.joh.patlayici > 0 or s.joh.giris(e) == "duvar"): koy.call("%s timi · %s" % [s.harf(e), "duvardan" if s.joh.giris(e) == "duvar" else "kapıdan"], "Patlayıcı: %d. Değiştirmek için dokun" % s.joh.patlayici, func():
			s.joh.giris_degis()
			_taktik(), s.joh.giris(e) == "duvar")
		if s.joh.nisanci_var(): koy.call("Nişancı", "Bas, sonra izleyeceği odaya dokun", func():
			s.joh.nis_sec = true
			kapat_pencere()
			s.soyle("Nişancının izleyeceği odaya dokun.", 5), s.joh.nis_sec)
		if s.joh.muzakere > 0 and s.alarm < 0: koy.call("Müzakere · %d" % s.joh.muzakere, "Oyalar, rehine bırakabilirler", func():
			s.joh.konus()
			kapat_pencere())
	pencere("Taktik", "Bunlar isteğe bağlı. Baskın bunlarsız da yürür.", [["Tamam", kapat_pencere, "ana"]], g)

## Kapıdaki süreli karar: ipucu, geri sayım ve üç giriş biçimi. Saha bu sırada ağır çekimdedir.
var _kapi_kutu: Control
var _kapi_no: Dictionary = {}
func _kapi_paneli_yenile() -> void:
	var q = saha.kapi.acik if saha != null and saha.kapi != null and saha.asama != "son" else null
	if q == null or pencere_acik():
		_kapi_paneli_sil()
		return
	if _kapi_kutu != null and is_same(_kapi_no, q) and _kapi_kutu.get_meta("dinlendi") == q.dinlendi:
		(_kapi_kutu.get_meta("cubuk") as ProgressBar).value = q.sure
		_kapi_yerles()
		return
	_kapi_paneli_sil()
	_kapi_no = q
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(A.etiket("KAPI · " + String(q.ad).replace("i", "İ").to_upper(), 14, Color("ffd257")))
	v.add_child(A.etiket(q.ipucu, 17, Color.WHITE, true))
	var c := ProgressBar.new()
	c.max_value = KapiKarari.SURE
	c.value = q.sure
	c.show_percentage = false
	c.custom_minimum_size.y = 8
	v.add_child(c)
	var sira := HBoxContainer.new()
	sira.add_theme_constant_override("separation", 6)
	for x in KapiKarari.SECIM:
		var kod: String = x[0]
		var b := A.dugme(x[1] + (" · %d" % maxi(0, saha.flas_hak) if kod == "flas" else ""), func(): saha.kapi.sec(kod), "yesil")
		b.disabled = kod == "flas" and saha.flas_hak <= 0
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 58 if size.y > size.x else 46
		sira.add_child(b)
	v.add_child(sira)
	var alt := HBoxContainer.new()
	alt.add_theme_constant_override("separation", 6)
	var d := A.dugme("Dinle (süre gider)", func(): saha.kapi.dinle())
	d.disabled = q.dinlendi
	var o := A.dugme("Timlere bırak", func():
		saha.kapi.sorulsun = false
		saha.kapi.sec(""))
	for b in [d, o]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		alt.add_child(b)
	v.add_child(alt)
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(.04, .1, .19, .96)
	st.set_corner_radius_all(14)
	st.set_content_margin_all(12)
	st.border_color = Color("ffd257")
	st.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", st)
	p.add_child(v)
	p.set_meta("cubuk", c)
	p.set_meta("dinlendi", q.dinlendi)
	arka.add_child(p)
	_kapi_kutu = p
	_kapi_yerles()

## Koruma, bomba ve kazadaki süreli karar: durum, geri sayım ve üç seçenek.
var _karar_kutu: Control
var _karar_no: Dictionary = {}
func _karar_paneli_yenile() -> void:
	var q = saha.karar.acik if saha != null and saha.karar != null and saha.asama != "son" else null
	if q == null or pencere_acik():
		if is_instance_valid(_karar_kutu): _karar_kutu.queue_free()
		_karar_kutu = null
		return
	if _karar_kutu == null or not is_same(_karar_no, q):
		if is_instance_valid(_karar_kutu): _karar_kutu.queue_free()
		_karar_no = q
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		v.add_child(A.etiket("KARAR · " + String(q.ad).replace("i", "İ").to_upper(), 14, Color("ffd257")))
		v.add_child(A.etiket(q.ipucu, 17, Color.WHITE, true))
		var c := ProgressBar.new()
		c.max_value = SahaKarari.SURE
		c.show_percentage = false
		c.custom_minimum_size.y = 8
		v.add_child(c)
		var sira: BoxContainer = VBoxContainer.new() if size.y > size.x else HBoxContainer.new()
		sira.add_theme_constant_override("separation", 6)
		for i in q.secim.size():
			var b := A.dugme(q.secim[i], func(): saha.karar.sec(i), "yesil")
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.y = 46
			sira.add_child(b)
		v.add_child(sira)
		var p := PanelContainer.new()
		var st := A.kutu(Color(.04, .1, .19, .96), 14, Color("ffd257"), 12)
		st.set_border_width_all(2)
		p.add_theme_stylebox_override("panel", st)
		p.add_child(v)
		p.set_meta("cubuk", c)
		arka.add_child(p)
		_karar_kutu = p
	(_karar_kutu.get_meta("cubuk") as ProgressBar).value = q.sure
	var w := minf(520, arka.size.x - 20)
	_karar_kutu.size = Vector2(w, _karar_kutu.get_combined_minimum_size().y)
	_karar_kutu.position = Vector2((arka.size.x - w) * .5, ust.bilgi_alt + 8)      # üstte: emir düğmeleri açık kalır

## Satırlara bölünen yazının boyu ancak genişlik verildikten sonra belli olur: her karede yeniden oturtulur.
func _kapi_yerles() -> void:
	var p := _kapi_kutu
	var w := minf(520, arka.size.x - 20)
	p.size = Vector2(w, p.get_combined_minimum_size().y)
	p.position = Vector2((arka.size.x - w) * .5, arka.size.y - p.size.y - 8)

func _kapi_paneli_sil() -> void:
	if _kapi_kutu == null: return
	if is_instance_valid(_kapi_kutu): _kapi_kutu.queue_free()
	_kapi_kutu = null

## Baskın sürerken giriş biçimini değiştirir.
func _giris_penceresi() -> void:
	var g := VBoxContainer.new()
	for x in Baskin.GIRIS:
		if x[0] == "flas" and saha.flas_hak <= 0: continue
		g.add_child(A.ikili(x[1] + (" · %d" % maxi(0, saha.flas_hak) if x[0] == "flas" else ""), x[3], func():
			saha.baskin.sec_giris(x[0])
			kapat_pencere(), "secili" if saha.baskin.giris == x[0] else ""))
	pencere("Odalara nasıl girilsin?", "", [["Kapat", kapat_pencere, "ana"]], g)

## Barikat hattına girecek araçları kullanıcı seçer.
func _hat_araclari() -> void:
	var g := GridContainer.new()
	g.columns = 2
	for a in saha.araclar:
		if a.hava: continue
		var on: bool = saha.sokak.hatta(a)
		g.add_child(A.esnek(A.ikili(Oyun.veri.arac[a.tip], "Hatta" if on else "Geride bekliyor", func():
			saha.sokak.hat_degis(a)
			_hat_araclari(), "secili" if on else "")))
	pencere("Hatta girecek araçlar", "Yalnız seçtiklerin barikata ilerler, en öndeki iki araç iter. Gerisi arkada bekler, gözaltına alınanları taşır.", [["Tamam", kapat_pencere, "ana"]], g)

func _taret_yazi(a: Dictionary) -> String:
	if a.tip == 37: return ("Doluyor" if a.get("dolum", false) else "Biber") + " · %%%d" % (int(a.get("depo", 100.0) / 5) * 5)
	if a.tip == 39: return "Yayında" if a.su else "Ses kapalı"
	if a.tip in Araclar.SILAHLI: return "Kule atışta" if a.su else "Kule kapalı"
	return ""

func _saha_yenile() -> void:
	var s := saha
	if s.op >= 0:
		_u.sure.value = s.kontrol / 100.0
		_u.surey.text = "Kontrol %%%d" % s.kontrol
		_u.durum.text = "Dalga %d / %d · %s" % [maxi(1, s.dalga + 1), s.q.waves.size(), "%d sn sonra" % ceili(s.ara) if s.ara > 0 else "%d kişi" % s.kisiler.size()]
	else:
		_u.sure.value = 1 - s.saat / s.limit
		_u.surey.text = "Yıldız süresi %d" % s.hedef if s.asama == "yol" else ("Yıldıza %d sn" % ceili(s.hedef - s.saat) if s.saat < s.hedef else "Kalan %d sn" % ceili(s.limit - s.saat))
		if s.yangin != null: _u.durum.text = s.yangin.durum()
		elif s.konvoy != null: _u.durum.text = s.konvoy.durum()
		elif s.tur in ["search", "crash"]: _u.durum.text = "%s · %d / %d" % [s.q.goal, s.isaretler.filter(func(x): return x.tamam).size(), s.isaretler.size()]
		elif s.tur == "bomb": _u.durum.text = "%s · %d / %d" % [s.q.goal, s.isaretler.filter(func(x): return x.tamam).size(), s.isaretler.size()]
		elif s.tur == "guard":
			var o := 1.0
			for i in [1, 2, 3]: o *= 1 - s.risk(i)
			if s.hazirlik > 0:
				_u.sure.value = s.hazirlik / s.q.get("hazirlik", 45)
				_u.surey.text = ("Maç bitimine %d sn" if s.q.has("mac") else "Dağılışa %d sn") % ceili(s.hazirlik)
				_u.durum.text = "Kavga ihtimali %%%d" % roundi((1 - o) * 100)
			else: _u.durum.text = "%s%d kişi yolda · %s" % [s.skor + " · " if s.skor != "" and not dikey else "", s.taraftar.size(), "%d kişi kavgada" % s.kisiler.size() if not s.kisiler.is_empty() else ("%d kavga çıktı" % s.kavga_say if s.kavga_say else "olay yok")]
		elif s.kusatma != null and s.kusatma.dis: _u.durum.text = "Çevre %d / 4 · %d misafir çıktı" % [s.kusatma.tutulan(), s.kusatma.tahliye]
		elif s.tur == "bina": _u.durum.text = "%d. kat · %d rehine kurtuldu%s" % [s.asama_no + 1, s.isaretler.filter(func(x): return x.tamam).size(), " · Alarm %d sn" % maxi(0, ceili(s.q.alarm + s.plan.get("sure", 0.0) - s.alarm)) if s.alarm >= 0 and s.q.has("alarm") and not s.kisiler.is_empty() else ""]
		elif s.savunma != null:
			var sv: Savunma = s.savunma
			_u.sure.value = sv.hazirlik / sv.o.get("hazirlik", 45) if sv.hazirlik > 0 else sv.kapi / 100.0
			_u.surey.text = "Hazırlık %d sn" % ceili(sv.hazirlik) if sv.hazirlik > 0 else "Bina %%%d" % ceili(sv.kapi)
			_u.durum.text = sv.durum()
		elif s.sokak != null: _u.durum.text = "Barikat %d / %d · %d kişi" % [s.sokak.kirilan(), s.sokak.barikatlar.size(), s.kisiler.size()]
		else: _u.durum.text = "%s · %d kişi kaldı" % [s.q.goal, s.kisiler.size()]
		if s.gozalti.alinan > 0 and s.gozalti.olur(): _u.durum.text += " · %d gözaltı" % s.gozalti.alinan
		if s.gelisme.ek != "":
			var ed: int = s.gelisme.ek_durum()
			_u.durum.text += "\nEk: %s%s" % [s.gelisme.ek_yazi(), " ✓" if ed == 1 else (" ×" if ed < 0 else "")]
		if s.joh != null:
			_u.isi.value = 1.0 if s.alarm >= 0 else s.joh.suphe / 100.0
			_u.isiy.text = "Alarm verildi" if s.alarm >= 0 else "Müzakere %d sn" % ceili(s.joh.konusma) if s.joh.konusma > 0 else "Şüphe %d" % s.joh.suphe
		else: _u.isi.value = s.gerginlik / 100.0
		if s.joh == null: _u.isiy.text = "Gerginlik %d" % s.gerginlik
		_u.isi.self_modulate = Color(1, .6, .6) if s.gerginlik > 70 and fmod(s.saat, .8) < .4 else Color.WHITE
	ust.bilgi_alt = _u.durum.get_global_rect().end.y - ust.global_position.y
	_u.dur.text = "▶" if durdu else "Ⅱ"
	_u.soru.visible = not yerlesim and not bariyer_mod
	_u.odak.visible = not izle
	if _u.has("telsiz"): _u.telsiz.self_modulate = Color(1.7, 1.7, .9) if _vurgu() == "telsiz" and fmod(Time.get_ticks_msec() / 1000.0, 1.0) < .5 else Color.WHITE
	_u.mesaj.text = (("Ara sokağın girişine dokun." if s.sokak != null else "Sokağa dokun, barikat boydan boya kurulur." if s.savunma != null else ("Yan bulvara koy, en çok orada işe yarar. Koyduğuna dokununca döner." if s.op >= 0 else "Bariyeri koyacağın yere dokun. Koyduğuna dokununca döner.")) if bariyer_mod else "Aracı sürükle. Seçip Döndür’e dokun. Kırmızı yer uygun değil.") if yerlesim or bariyer_mod else _adim()[0] if s._zaman - _soru_an < 12.0 and s._zaman >= _soru_an and not _adim().is_empty() else "Zaman durdu. Emir verip ▶ ile devam et." if durdu else (s.mesaj if s._mesaj_sn > 0 and not s.bicak.aktif() else _ipucu_goster())
	# Uzun mesaj dar ekranda ikinci satıra iner, kısa olan yazısı kadar yer kaplar.
	var mw: float = _u.mesaj.get_theme_font("font").get_string_size(_u.mesaj.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _u.mesaj.get_theme_font_size("font_size")).x + 8
	var men: float = minf(size.x + _u.pano.offset_right - _u.pano.offset_left - 26, 620)
	_u.mesaj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if mw > men else TextServer.AUTOWRAP_OFF
	_u.mesaj.custom_minimum_size.x = men if mw > men else 0.0
	_u.serit.visible = _u.mesaj.text != ""
	if _u.has("sehir"):
		var n: int = Oyun.satirlar().filter(func(r): return r.birim.is_empty() or Oyun.izin_ister(r)).size()
		_u.sehir.text = "Şehir · %d" % n if n else "Şehir"
		_u.sehir.self_modulate = Color(2.0, 1.5, .5) if n else Color.WHITE
	_pad_yenile()

## Bir olay türü ilk iki kez oynanırken ne yapılacağı sürekli yazar, basılacak düğme parlar: [yazı, simge].
## İlk görevlerde hep, sonrasında yalnız oyuncu duraksarsa ya da "?" düğmesine basarsa görünür. Acil işler beklemez.
const DURAKSA := 6.0
var _adim_an := 0.0
var _adim_ad := ""
var _soru_an := -99.0
func _adim() -> Array:
	var a := _adim_tam()
	if saha == null: return a
	var z: float = saha._zaman
	var ad: String = "" if a.is_empty() else a[1]
	if ad != _adim_ad or z < _adim_an:
		_adim_ad = ad
		_adim_an = z
	if a.is_empty() or _acemi() or saha.bicak.aktif() or saha.gozalti.gerek() or ad in ["yardim", "havaya"]: return a
	if z - _soru_an < 12.0 and z >= _soru_an: return a
	return a if ad != "" and z - _adim_an >= DURAKSA else []

func _acemi() -> bool:
	var o: Dictionary = Oyun.k.get("ogren", {})
	return o.get(saha.tur, 0) < 1 or o.values().reduce(func(t, x): return t + x, 0) < 3

## "?" düğmesi: şu an ne yapılacağını yazar, basılacak düğmeyi parlatır.
func _ne_yapayim() -> void:
	Ses.tik()
	_soru_an = saha._zaman
	_hud_sn = 0.0
	if _adim_tam().is_empty():
		var y := _ipucu()
		saha.soyle("Şu an basman gereken bir düğme yok." + (" " + y if y != "" else ""), 5)

func _adim_tam() -> Array:
	var s := saha
	if s == null or s.asama == "son" or yerlesim or bariyer_mod: return []
	if s.bicak.aktif(): return s.bicak.yonlendir()
	if s.havaya.acil(): return s.havaya.yonlendir()
	var emirsiz: bool = Oyun.saha_ihbari != null and Oyun.saha_ihbari.yontem in ["", "wait"] and s.tur in ["fight", "armed"]
	if s.konvoy != null: return s.konvoy.ipucu()
	# Yerde yaralı varken olay kapanmaz: ambulans her zaman ilk iştir.
	if not emirsiz and s.ambulans == null and s.tur != "crash" and s.ekipler.any(func(e): return e.u.any(func(u): return u.yere)): return ["Yaralı var. Ambulans’a bas, yoksa olay kapanmaz.", "yardim"]
	if s.gozalti.gerek(): return ["Araçlar doldu, %d kişi bekliyor. %s’ye bas." % [s.gozalti.acikta(), s.gozalti.istenen()[1]], "arac"]
	var isb = s.bekleyen_is() if s.op >= 0 else null
	if isb != null: return ["%s yardım istiyor. %s düğmesine bas." % [isb.yer, Oyun.veri.hizmet[isb.tur][0]], "hedef"]
	if s.sokak != null and not s.sokak.ilerle and not s.ekipler.is_empty() and s.araba_secili == null: return ["İlerle’ye bas, hat barikata yürüsün.", "ileri"]
	if s.araba_secili != null and s.yangin != null and s.araba_secili.tip == Yangin.MERDIVENLI: return ["Aleve dokun: merdiven oraya döner. Uzağa dokun: araç gider.", ""]
	if s.araba_secili != null: return ["Aracın gideceği yere dokun ya da aracın düğmesine bas.", ""]
	if s.savunma != null and s.savunma.hazirlik > 0: return ["Hattı kur’a bas, ekipler sokakları tutsun.", "hat"] if s.hat_gerek() else ["Ekipler sokakları tutuyor. Hazırsan Hazırım’a bas.", "tamam"]
	if s.tur == "guard" and s.hazirlik > 0: return ["Soldan ekip seç, bir noktanın adına dokun. Bitince Hazırım.", "tamam"]
	if s.ekipler.is_empty(): return ["Ekip yolda, birazdan inecek.", ""]
	if s.op >= 0 and s.dalga + 1 >= s.q.waves.size() and s.kisiler.is_empty(): return ["Meydan güvende. Yardım ekipleri işini bitirince operasyon kapanır.", ""]
	if s.savunma != null or s.op >= 0:
		if s.hat_gerek(): return ["Hattı kur’a bas: ekipler gelen kalabalığın önüne dizilir. Her dalgada yeniden bas.", "hat"]
		if s.gozalti.kalabalik():
			if s.araclar.any(func(a): return a.tip in [1, 37] and a.get("indi", true) and not a.su): return ["Kalabalık geldi. Su sık’a bas, TOMA geri itsin.", "su"]
			if s.anons <= 0: return ["Anons’a bas, kalabalığın bir kısmı vazgeçer.", "megafon"]
		return []
	var y: String = Oyun.saha_ihbari.yontem if Oyun.saha_ihbari != null else ""
	var bos_: bool = y in ["", "wait"]
	match s.tur:
		"bina": return ["Nasıl girileceğini seç. Gerisini timler yapar.", "hedef" if s.flas_hak > 0 else "kapi"] if not s.baskin.oto else ["Timler yürüyor. Yaralı artarsa Geri çekil.", ""]
		"armed": return ["Teslim çağrısı güvenli ama yavaş. Silahla gir hızlı ama tehlikeli.", "konus"] if bos_ else ["Tim yaklaşıyor. Yaralı artarsa Geri çekil.", ""]
		"street":
			var b = s.sokak.aktif()
			var tm: Array = s.sokak.tomalar()
			var ko = s.sokak.koc_araci()
			if not s.sokak.ilerle: return ["İlerle’ye bas, hat barikata yürüsün.", "ileri"]
			if b == null:
				if bos_ and s.gozalti.kalabalik(): return ["Barikatlar açıldı. Kalanları dağıtmak için Müdahale et’e bas.", "cop"]
				return ["Kalanları almak için Gözaltı’na bas.", "kelepce"] if s.gozalti.kalabalik() and not s.gozalti.hep else []
			if b.ates > 0 and not tm.is_empty() and s.sokak.hat < b.p.y + 14 and not tm.any(func(a): return a.su): return ["Barikat yanıyor. Su sık’a bas, sönünce açılır.", "su"]
			if not s.sokak.dayandi(): return []
			if ko != null and ko.get("koc_bek", 0.0) <= 0 and ko.get("koc", -1.0) < 0: return ["Hat barikata dayandı. Koçla’ya bas, araç yıksın.", "koc"]
			return ["Hat barikata dayandı. Sök’e bas, ekipler elle açsın.", "bariyer"] if ko == null and not s.ekipler.any(func(e): return e.get("sok", false)) else []
		"crash": return ["Yaralı var: Ambulans’a bas.", "yardim"] if s.ambulans == null else ["Araçta sıkışan var: İtfaiye’ye bas.", "kurtar"] if s.kurtarma.cagirilir() else ["Müdahale’ye bas, ekipler yaralıların yanına gitsin.", "kalkan"] if s.asama == "yol" else []
		"konvoy": return s.konvoy.ipucu()
		"fire":
			if atis != "": return ["Suyun düşeceği yere dokun." if atis == "heli" else "Karışım için alevin önüne dokun. Altında ekip kalmasın.", atis]
			if s.araba_secili != null: return ["Suyun düşeceği yere dokun." if s.araba_secili.hava else "Aracın gideceği yere dokun. Su topu 19 metreye ulaşır.", ""]
			return s.yangin.adim_yazisi()
		"search":
			if s.araba_secili != null: return ["Helikopterin arayacağı yere dokun.", "heli"]
			return ["Sarı alana dokun, ekip gidip arasın. Seslen’e bas, cevabın yönünü dinle.", "megafon"] if s.tarama.kayiplar().size() > 0 else []
		"bomb":
			if s.asama == "yol": return ["Müdahale’ye bas, ekipler işe başlasın.", "kalkan"]
			return []
		"fight", "guard":
			if not s.gozalti.kalabalik(): return []
			if s.gozalti.hep: return ["Ekipler yanındakini kelepçeliyor.", ""]
			if bos_: return ["Sakinleştir güven kazandırır. Müdahale et hızlıdır ama güven düşürür." if Oyun.guven_bedeli(Oyun.saha_ihbari, "baton") < 0 else "Müdahale et hızlı ve sert. Sakinleştir yavaş ve güvenli. Birini seç.", "konus" if s.q.get("count", 0) < 30 else "cop"]
			return ["Ekipler içeride. Kalabalığı almak için Gözaltı’na bas.", "kelepce"]
	return []

func _vurgu() -> String:
	var a := _adim()
	return "" if a.is_empty() else a[1]

## İpucu değişince 7 saniye görünür, sonra ekranı boş bırakır.
func _ipucu_goster() -> String:
	var ad := _adim()
	if not ad.is_empty(): return ad[0]
	var y := _ipucu()
	if y != _ipucu_son:
		_ipucu_son = y
		_ipucu_sn = 7.0
	return y if _ipucu_sn > 0 else ""

func _ipucu() -> String:
	var s := saha
	if s.araba_secili != null: return "Gideceği yere dokun."
	if s.ekipler.is_empty(): return "Ekip yolda. Beklerken araçları yerleştirebilirsin." if s.sokak == null and s.tur != "bina" and s.araclar.any(func(a): return not a.hava) else "Ekip yolda."
	match s.tur:
		"fight" when s.mizac != "": return s.giris_metni()
		"fight": return "Bir bölge adına dokunarak ekip gönder." if s.noktalar.size() > 1 else "Ekibi yönlendirmek için yola dokun. Anonsla destekle."
		"crash": return "Yaralılar için ambulans çağır." if s.ambulans == null else "İtfaiye sıkışanı çıkarır. Yaralının yanında iki polis durursa müdahale hızlanır."
		"search": return "Kayıp yalnız yakından fark edilir. Arama kurtarma ve köpek daha uzaktan bulur. İz bulunursa alan daralır."
		"fire": return "Aleve dokun, ekip oraya gitsin." + ("" if s.yangin.orman else " Polis çevreyi tutarsa yangın yavaş yayılır.")
		"armed": return s.silahli_ipucu()
		"konvoy" when s.konvoy is Karayel: return "Araçlarla ilerle’ye bas, tim zırhlıların yanında yürür. Temasta tim siper alır; düşmana dokunursan ateş ona toplanır. Kamp ağzından sonra Kampa yürü, temizlenince Araçlara bin."
		"konvoy" when s.konvoy is Dag: return "Kampa ilerle’ye bas, tim kendi yürür. Düşmana dokunursan ateş ona toplanır, yere dokunursan tim oraya gider."
		"konvoy": return "Time dokun, sonra yere: siperin arkasına ya da yandan sarmaya yolla. Sarılan düşmanın siperi korumaz. Düşmana dokunursan ateş ona toplanır. Hat temizlenince İlerle, sonra biçimini seç: zırhlı arkasında, kanatlardan ya da sıçramalı." if s.konvoy is Harekat else "Saldırgana dokun, ateş ona toplansın. Ön temizlenince Yolu aç."
		"guard": return "Riski düşürmek için noktalara ekip ve bariyer dağıt. Kapıdaki ekip arama yapar." if s.hazirlik > 0 else "Noktaları tut. Kavga çıkarsa en yakın ekibi gönder."
		"bomb": return "Uzman çalışırken diğer ekipler pakete 6 metreden fazla yaklaşmasın."
		"street":
			var b = s.sokak.aktif()
			if b != null and b.ates > 0 and s.sokak.tomalar().size() and s.sokak.hat < b.p.y + 14: return "Barikat yanıyor. Su sık, sönünce daha hızlı açılır."
			if s.sokak.aralar.any(func(a): return a.durum == 1 and a.get("tut", 0) < 3): return "Bariyer’e basıp ara sokağa dokun ya da ekip yolla. En az üç görevli tutsun."
			return ("TOMA önde, ekipler yanında ilerliyor." if not s.sokak.tomalar().is_empty() else "Zırhlı önde, ekipler yanında ilerliyor." if s.sokak._oncu() != null else "Ekipler yan yana ilerliyor.") if s.sokak.ilerle else "Hat duruyor. Hazır olunca İlerle."
		"bina": return s.baskin.ipucu()
		"savun": return "Araçları sokaklara yerleştir, önlerine barikat kur. Ekibi seçip sokak adına dokun." if s.savunma.hazirlik > 0 else "Zayıf kalan sokağa ekip ve TOMA kaydır. Kapıya kimse ulaşmasın."
	return "Mavi çizgiyi koru. İhbar etiketine dokunup yardım gönder."

func _saha_sonu(s: Dictionary) -> void:
	if saha == null: return
	Olcum.gorev_bitti(Oyun.k, s.ok)
	if DERS.has(saha.tur) and saha.op < 0: _ders_bitir(saha.tur)
	if is_instance_valid(_ders_kutu): _ders_kutu.queue_free()
	if s.ok:
		if not Oyun.k.has("ogren"): Oyun.k.ogren = {}
		Oyun.k.ogren[saha.tur] = Oyun.k.ogren.get(saha.tur, 0) + 1
	if saha.op >= 0: return _op_sonu(s)
	var r: Dictionary = Oyun.saha_ihbari
	if r.get("joh", false): return _joh_sonu(s, r)
	if r.get("serbest", false): return _serbest_sonu(s, r)
	var geri := func():
		_saha_kapat()
		if Oyun.v.acik: goster("sehir")
		if Oyun.k.terfi > 0: _terfi_sehir()
	if not s.ok:
		Ses.ton(260, 95, .4)
		if r.buyudu > 0:
			s.trust = -minf(40, s.dead * 6)
			var g := Oyun.kapat(r, s)
			if not Oyun.v.acik: return
			return pencere("Olay kontrolden çıktı", "İkinci denemede de sonuç alınamadı. Bölgeyi il merkezi devraldı.\n\nGüven " + Oyun.isaret(g.guven), [["Şehir haritası", geri, "ana"]])
		r.buyudu = 1
		r.dur = 0.0
		r.gecen = Oyun.YOL_SURESI
		Oyun.kazan(0, 0, -2.5)
		return pencere("Süre doldu" if s.get("neden", "") == "" else "Operasyon başarısız", (s.neden + "\n\n" if s.get("neden", "") != "" else "") + "Olay büyüdü. Bir kez daha deneyebilir ya da merkeze bırakabilirsin." + _bir_daha(s) + "\n\nGüven −2,5", [["Tekrar dene", func():
			var x: Dictionary = r
			saha.queue_free()
			saha = null
			_saha_ac(x), "ana"], ["Merkeze bırak", func():
			saha.queue_free()
			saha = null
			Oyun.saha_ihbari = null
			goster("sehir"), ""]])
	if s.dead > 0 and saha.tur in ["fight", "guard", "street", "savun"]: r.ceza = 300 + s.dead * 60
	var pay := saha.pay()
	var hdf := saha.hedef
	var g := Oyun.kapat(r, s)
	if not Oyun.v.acik: return
	if Oyun.k.rehber == 4: Oyun.k.rehber = 5
	var t := _yildizlar(s.stars) + _madde(true, "Olay kapandı") + _madde(s.temiz, "Kimse yaralanmadı" if s.injuries == 0 and s.dead == 0 else "%d yaralı%s%s" % [s.injuries, " · sınır %d" % pay if pay else "", " · %d ölü" % s.dead if s.dead else ""]) + _madde(s.hizli, ("Hiç kavga çıkmadı" if s.kavga == 0 else "%d kavga çıktı" % s.kavga) if saha.tur == "guard" else "Bina korundu, kapı %%%d" % ceili(saha.savunma.kapi) if saha.savunma != null else "Hedef %d sn · %d sn sürdü" % [hdf, s.sure])
	t += _ek_satirlar(s)
	if s.rehine > 0: t += "\n[color=#ffb3ad]%d rehine yaralandı[/color]" % s.rehine
	if s.sivil > 0: t += "\n[color=#ffb3ad]Plastik mermiyle %d ağır yaralı[/color]" % s.sivil
	if r.ceza > 0: t += "\nSoruşturma cezası " + Oyun.lira(r.ceza)
	if s.get("itfaiye_ek", 0) > 0: t += "\n[color=#ffd257]İtfaiye ödeneği +%s[/color]" % Oyun.lira(s.itfaiye_ek)
	if saha.kurtarma != null and saha.kurtarma.odenen > 0: t += "\nBelediye itfaiyesine %s ödendi" % Oyun.lira(saha.kurtarma.odenen)
	if s.get("hava", 0) > 0: t += "\n%d kez havaya ateş" % s.hava
	if s.gas > 0: t += "\n%d gaz kullanımı" % s.gas
	if Oyun.k.get("temiz_seri", 0) > 1: t += "\n[color=#ffd257]Temiz seri %d · ödenek +%%%d[/color]" % [Oyun.k.temiz_seri, roundi(Oyun.seri_payi() * 100)]
	elif s.stars < 3 and saha.tur != "bina": t += "\nÜç yıldız art arda gelirse ödenek artar."
	if g.guven < 0 and r.yontem in ["baton", "plastic", "gas"]: t += "\nZor kullanmak güveni düşürdü. Sakinleştir artırır."
	t += "\n[color=#ffd257]%s · %d deneyim · Güven %s[/color]" % [Oyun.lira(g.para), g.xp, Oyun.isaret(g.guven)]
	if saha.plan.has("ozet"): t += "\n[color=#8fd0ff]Plan:[/color] " + ", ".join(saha.plan.ozet)
	t += _siradaki_hedef()
	Ses.zafer()
	var metin := "Meydan 47 · %s %s · %d sn" % [saha.q.name, "★".repeat(s.stars) + "☆".repeat(maxi(0, 3 - s.stars)), s.sure]
	if saha.plan.has("ozet"): metin += " · Plan: " + ", ".join(saha.plan.ozet)
	pencere("Olay çözüldü", t, [["Şehir haritası", geri, "ana"], ["Sonucu paylaş", func(): _paylas(metin), ""]])

func _bir_daha(s: Dictionary) -> String: return "\n\n[color=#ffd257]Bir dahaki sefere:[/color] " + s.ipucu if s.get("ipucu", "") != "" else ""

func _terfi_sehir() -> void: pass # Terfi haberi vardiya raporundan sonra gösterilir.

func _yildizlar(n: int) -> String: return "[center][color=#ffd257][font_size=42]%s[/font_size][/color][/center]\n" % ("★".repeat(n) + "☆".repeat(3 - n))
func _madde(ok: bool, t: String) -> String: return "[color=%s]%s[/color] %s\n" % ["#ffd257" if ok else "#8fabc4", "★" if ok else "☆", t]

func _op_sonu(s: Dictionary) -> void:
	var g := Oyun.op_bitir(s.op, s.ok, s.stars, s.dead)
	var ev := func():
		_saha_kapat()
		Oyun.odunc = []
		sekme = "gorev" if s.ok and Oyun.bolum().get("op", -1) == s.op else "op"
		_sonra()
	if not s.ok:
		Ses.ton(270, 75, .6)
		return pencere("Kontrol kaybedildi", "Kalabalık mavi çizgiyi geçti. Her dalgadan önce Hattı kur’a bas, yan bulvarlar boş kalmasın. Anonsu ve su sıkmayı ihmal etme.", [["Tekrar planla", func():
			_saha_kapat()
			sekme = "op"
			goster("karakol")
			_op_plan(s.op), "ana"], ["Karakola dön", ev, ""]])
	Ses.zafer()
	pencere("Operasyon tamamlandı", _yildizlar(s.stars) + _madde(true, "Operasyon tamamlandı") + _madde(s.gecis == 0, "Mavi çizgiyi kimse geçmedi" if s.gecis == 0 else "%d kişi çizgiyi geçti" % s.gecis) + _madde(s.zamaninda == s.is, "Zamanında yardım %d / %d" % [s.zamaninda, s.is]) + "\n[color=#ffd257]%s · %d deneyim · Güven %s[/color]" % [Oyun.lira(g.para), g.xp, Oyun.isaret(g.guven)], [["Karakola dön", ev, "ana"]])


# --- Rapor ve pencereler -----------------------------------------------------

func _rapor(r: Dictionary) -> void:
	_saha_kapat()
	_karakol_kur()
	sekme = "nobet"
	goster("karakol")
	Ses.zafer()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.add_child(A.satir("Çözülen olay", "%d / %d" % [r.cozulen, r.toplam]))
	if r.kacan: v.add_child(A.satir("Yanıtsız kalan", str(r.kacan), A.KIRMIZI))
	if r.basarisiz: v.add_child(A.satir("Başarısız", str(r.basarisiz), A.KIRMIZI))
	var para := func(ad: String, n: int, renk := Color.WHITE): v.add_child(A.satir(ad, Oyun.lira(n), A.SOLUK, renk))
	if not Oyun.acik: para.call("Vardiya başı kasa", r.bas)
	v.add_child(A.baslik("Gelir", 16, A.TURKUAZ))
	para.call("Olay ödenekleri", r.olaylar)
	para.call("Vardiya ödeneği", r.taban)
	if r.prim: para.call("Kusursuz vardiya", r.prim)
	for m in r.gorev: v.add_child(A.satir(Oyun.gorev(m.id).t, Oyun.lira(r.gorev_para) if m.tamam else "—", A.TURKUAZ if m.tamam else Color("8fabc4"), Color.WHITE if m.tamam else Color("8fabc4")))
	if r.diger: para.call("Madalya ve terfi", r.diger)
	v.add_child(A.baslik("Gider", 16, A.KIRMIZI))
	if r.harcama: para.call("Destek ve karar harcamaları", -r.harcama)
	if r.alim: para.call("Araç ve geliştirme alım satımı", r.alim)
	if r.ceza:
		para.call("Kesilen ceza", -r.ceza_odenen, A.KIRMIZI)
		if r.ceza_odenen < r.ceza: v.add_child(A.etiket("Yazılan ceza %s; kasada olmayan kısmı alınmadı." % Oyun.lira(r.ceza), 13, A.SOLUK, true))
	para.call("Maaşlar", -r.maas)
	para.call("Filo bakımı", -r.bakim)
	if r.odenen < r.maas + r.bakim and not Oyun.acik: v.add_child(A.etiket("Kasa yetmedi, %s ödenebildi." % Oyun.lira(r.odenen), 13, A.SOLUK, true))
	if not Oyun.acik: para.call("Vardiya sonu kasa", r.son, A.ALTIN)
	v.add_child(A.satir("Halk güveni", "%d → %d" % [roundi(r.g0), roundi(r.g1)], A.TURKUAZ if r.g1 >= r.g0 else A.KIRMIZI))
	pencere("%d. vardiya raporu  ·  %s" % [r.no, r.harf], "", [["Karakola dön", func():
		Oyun.k.rehber = 9
		_sonra(), "ana"]], v)

func _uzaklastirma(c: int, x: int) -> void:
	_saha_kapat()
	_karakol_kur()
	goster("karakol")
	Ses.ton(240, 60, .9)
	pencere("Görevden uzaklaştırıldın", "Halk güveni sıfırlandı ve vardiya yarıda kesildi. Müfettişler dosyanı kapattı, ikinci bir şans verdiler.\n\n−%s · −%d deneyim · Güven 38" % [Oyun.lira(c), x], [["Karakola dön", func(): goster("karakol"), "ana"]])

func _karar(q: Array) -> void:
	var k := VBoxContainer.new()
	for s in q[2]:
		k.add_child(A.ikili(s[0], Oyun.karar_ozeti(s[1]), func():
			if s[1].get("money", 0) < 0 and Oyun.k.para < -s[1].money:
				Ses.hata()
				return
			_haber(Oyun.karar_uygula(s))
			kapat_pencere()))
	pencere(q[0], q[1], [], k)

## Yardım kısa sayfalara bölünür; tek uzun metin telefonda okunmuyor.
const KISAYOL := "\n\n[b]Kısayollar.[/b] Boşluk anons, P durdur, Y araç yerleşimi, R döndür, Esc kapat. Tekerlek veya iki parmak yakınlaştırır."

## Kurallar oynanırken öğretilir; burada yalnız dokunma biçimi durur.
func _yardim() -> void:
	pencere("Nasıl oynanır", "[b]Takılınca ?[/b] düğmesine bas: ne yapacağını yazar, basılacak düğmeyi parlatır.\n\n[b]Ekip seç, yere dokun:[/b] oraya gider. Basılı tutup kaydırırsan kareyle seçersin.\n\n[b]Üç yıldız:[/b] yaralı verme, hedef süreyi aşma, sorulan kararları doğru ver." + ("" if telefon else KISAYOL), [["İpuçlarını yeniden aç", func():
		Oyun.k.ders = {}
		Oyun.k.ogren = {}
		Oyun.kaydet()
		kapat_pencere(), ""], ["Anladım", kapat_pencere, "ana"]])

func _gizlilik() -> void:
	pencere("Gizlilik", "Meydan 47 hesap istemez, internete veri göndermez, reklam ya da izleyici içermez. Kaydın yalnız bu cihazda durur.\n\nOyunu geliştirmek için cihazında adsız bir oyun kaydı tutulur:\n\n" + Olcum.ozet(Oyun.k), [["Bu kaydı sil", func():
		Oyun.k.erase("olcum")
		Oyun.kaydet()
		_gizlilik(), ""], ["Kapat", kapat_pencere, "ana"]])

func _menu() -> void:
	pencere("Meydan 47", "", [["Nasıl oynanır?", _yardim, ""], ["Gizlilik", _gizlilik, ""], ["Büyük olay planı · " + ("Açık" if Oyun.k.get("plan", true) else "Kapalı"), func():
		Oyun.k.plan = not Oyun.k.get("plan", true)
		Oyun.kaydet()
		_menu(), ""], ["Zorluk · " + Oyun.veri.zorluk[Oyun.k.zorluk][0], func():
		Oyun.k.zorluk = (Oyun.k.zorluk + 1) % 3
		Oyun.kaydet()
		_menu(), ""], ["Ses · " + ("Açık" if Oyun.k.ses else "Kapalı"), func():
		Oyun.k.ses = not Oyun.k.ses
		Oyun.kaydet()
		_menu(), ""], ["Müzik · " + ("Açık" if Oyun.k.get("muzik", true) else "Kapalı"), func():
		Oyun.k.muzik = not Oyun.k.get("muzik", true)
		Oyun.kaydet()
		_menu(), ""], ["Araç yerleşimi · " + ["Otomatik", "Ben seçerim"][Oyun.k.yerlesim], func():
		Oyun.k.yerlesim = 1 - Oyun.k.yerlesim
		Oyun.kaydet()
		_menu(), ""], ["İhbar sinematiği · " + ("Kapalı" if Oyun.k.sinema != 1 else "Tam hikâye" if Oyun.k.get("sinema_tam", false) else "Sinematik giriş"), func():
		# Sinematik giriş → tam hikâye → kapalı
		if Oyun.k.sinema != 1:
			Oyun.k.sinema = 1
			Oyun.k.sinema_tam = false
		elif not Oyun.k.get("sinema_tam", false): Oyun.k.sinema_tam = true
		else: Oyun.k.sinema = 0
		Oyun.kaydet()
		_menu(), ""], ["Görüntü · " + ["Hızlı", "Dengeli", "Yüksek"][Oyun.k.kalite], func():
		Oyun.k.kalite = (Oyun.k.kalite + 1) % 3
		Oyun.kaydet()
		_kademe = 0
		Oyun.kal_tavan = 2
		_inis = 0
		_kilit = false
		_cikti = false
		_kalite()
		_menu(), ""], ["FPS göstergesi · " + ("Açık" if Oyun.k.fps == 1 else "Kapalı"), func():
		Oyun.k.fps = 1 - Oyun.k.fps
		Oyun.kaydet()
		_menu(), ""], ["Kaydı taşı", _kayit_penceresi, ""], ["Kariyeri sıfırla", func(): pencere("Kariyer silinsin mi?", "Rütbe, filo, kadro, görevler ve operasyon yıldızları silinir. Geri alınamaz.", [["Vazgeç", _menu, "ana"], ["Sil ve baştan başla", func():
		Oyun.sifirla()
		_karakol_kur()
		sekme = "nobet"
		goster("karakol"), "tehlike"]]), ""], ["Kapat", kapat_pencere, "ana"]])

func _kayit_penceresi() -> void:
	var t := TextEdit.new()
	t.custom_minimum_size.y = 120
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.text = Oyun.kayit_kodu()
	var l := A.etiket("", 14, Color("ffd9d3"), true)
	var sonra := func():
		_saha_kapat()
		_karakol_kur()
		sekme = "nobet"
		goster("karakol")
	var d := [["Kopyala", func(): DisplayServer.clipboard_set(t.text), "ana"], ["Bu kodu yükle", func():
		if Oyun.kod_yukle(t.text):
			sonra.call()
			kapat_pencere()
		else: l.text = "Kod okunamadı, kaydın değişmedi. Tamamını yapıştırdığından emin ol.", ""]]
	if Oyun.onceki_var(): d.append(["Yüklemeden öncekine dön", func():
		if Oyun.oncekine_don(): sonra.call(), ""])
	d.append(["Geri", _menu, ""])
	pencere("Kaydı taşı", "Kod kariyeri ve açık vardiyayı taşır. O an sahada yönettiğin olay aktarılmaz, karşı cihazda masadan devam eder. Kodu kopyala, öbür cihazda bu kutuya yapıştır.", d, A.kutudaki([t, l]))

func pencere_acik() -> bool: return pencere_kat.get_child_count() > 0

func kapat_pencere() -> void: bosalt(pencere_kat)

## dugmeler: [yazı, iş, tür]. "ek" gövdeye eklenen serbest içeriktir.
func pencere(ad: String, metin: String, dugmeler: Array, ek: Control = null) -> void:
	bosalt(pencere_kat)
	_esc = Callable()
	var z := ColorRect.new()
	z.color = Color(.05, .12, .22, .62)
	z.set_anchors_preset(Control.PRESET_FULL_RECT)
	pencere_kat.add_child(z)
	var o := CenterContainer.new()
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	pencere_kat.add_child(o)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", A.kutu(Color("1a4270"), 20, Color("5b8ab6"), 20))
	var gen := minf(700 if ek is ScrollContainer or (ek != null and ek.get_child_count() > 0 and ek.get_child(0) is ScrollContainer) else 460, size.x - 24)
	p.custom_minimum_size.x = gen
	o.add_child(p)
	var v := VBoxContainer.new()
	var b := A.baslik(ad, 31)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	if metin != "":
		var t := RichTextLabel.new()
		t.bbcode_enabled = true
		t.fit_content = true
		t.text = metin.replace("[b]", "[color=#ffd257]").replace("[/b]", "[/color]")
		t.scroll_active = false
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_theme_constant_override("line_separation", 4)
		v.add_child(t)
	if ek != null: v.add_child(ek)
	# Az düğmeli pencerede düğmeler kaydırılan alanın altında sabit durur, uzun metinde de görünür.
	var alt := VBoxContainer.new()
	var cok := dugmeler.size() > 3
	var sabit: bool = dugmeler.size() > 0 and (not cok or dugmeler[-1][0] in ["Kapat", "Vazgeç", "Geri"])
	var izgara := GridContainer.new()
	izgara.columns = 2 if not dikey and dugmeler.size() > 5 else 1
	v.add_child(izgara)
	for d in dugmeler:
		var x := A.dugme(d[0], func():
			var once := pencere_kat.get_child(0) if pencere_acik() else null
			d[1].call()
			if once != null and is_instance_valid(once) and once.get_parent() == pencere_kat and not d[0] in ["Bu kodu yükle", "Kopyala", "Sonucu paylaş", "Gönder", "Sevk et ve git"] and not d[0].begins_with("İl merkezinden"): kapat_pencere(), d[2])
		x.custom_minimum_size.y = 46
		if d.size() > 3: d[3].call(x)
		# Yalnız vazgeçme düğmeleri Esc ile çalışır; karar isteyen pencereler kapanmaz.
		if d[0] in ["Kapat", "Vazgeç", "Geri", "Sonra", "Devam et", "Anladım"]: _esc = x.pressed.emit
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(alt if sabit and (not cok or is_same(d, dugmeler[-1])) else izgara).add_child(x)
	var kay := ScrollContainer.new()
	kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kay.add_child(A.esnek(v))
	var dis := VBoxContainer.new()
	dis.add_theme_constant_override("separation", 10 if sabit else 0)
	dis.add_child(kay)
	dis.add_child(alt)
	p.add_child(dis)
	var olc := func(): if is_instance_valid(kay) and is_instance_valid(v): kay.custom_minimum_size.y = minf(v.get_combined_minimum_size().y, size.y - 80 - (alt.get_combined_minimum_size().y + 10 if sabit else 0.0))
	v.minimum_size_changed.connect(olc)
	olc.call_deferred()


# --- Öğretici ----------------------------------------------------------------

func _ders_bitir(tur: String) -> void:
	var d: Dictionary = Oyun.k.get("ders", {})
	d[tur] = true
	Oyun.k.ders = d
	Oyun.kaydet()

func _ders_yenile() -> void:
	var goster_: bool = saha != null and saha.asama != "son" and saha.op < 0 and DERS.has(saha.tur) and not Oyun.k.get("ders", {}).get(saha.tur, false) and not pencere_acik() and not is_instance_valid(_anlat) and sinema == null and _u.has("durum") and not (saha.karar != null and saha.karar.acik != null)
	var yazi := ""
	if goster_:
		var a := _adim_tam()
		yazi = a[0] if not a.is_empty() else _ipucu()
		goster_ = yazi != ""
	if not goster_:
		if is_instance_valid(_ders_kutu): _ders_kutu.visible = false
		return
	if not is_instance_valid(_ders_kutu):
		var tur: String = saha.tur
		_ders_kutu = PanelContainer.new()
		_ders_kutu.add_theme_stylebox_override("panel", A.kutu(Color.WHITE, 13, Color.TRANSPARENT, 10))
		var l := A.etiket("", 16, Color("102340"), true)
		var b := A.dugme("Geç", func():
			_ders_bitir(tur)
			_ders_kutu.queue_free())
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_ders_kutu.add_child(A.kutudaki([A.etiket(DERS[tur], 13, Color("c2410c")), l, b], false))
		_ders_kutu.set_meta("yazi", l)
		arka.add_child(_ders_kutu)
	_ders_kutu.visible = true
	(_ders_kutu.get_meta("yazi") as Label).text = yazi
	var w := minf(360, arka.size.x - 100)
	_ders_kutu.size = Vector2(w, _ders_kutu.get_combined_minimum_size().y)
	_ders_kutu.position = Vector2(10, ust.bilgi_alt + 8)
	_u.mesaj.text = "" if _u.mesaj.text == yazi else _u.mesaj.text      # aynı cümle iki yerde durmaz


func _rehber_ciz() -> void:
	if _rehber_kutu != null and is_instance_valid(_rehber_kutu): _rehber_kutu.queue_free()
	_rehber_kutu = null
	var n: int = Oyun.k.rehber
	if n >= REHBER.size() or (Oyun.k.vardiya > 1 and n == 0): return
	var uygun: bool = n != 4 and ekran == ("karakol" if n == 0 else "sehir")      # sahada _adim anlatır
	if not uygun: return
	_rehber_kutu = PanelContainer.new()
	_rehber_kutu.add_theme_stylebox_override("panel", A.kutu(Color.WHITE, 13, Color.TRANSPARENT, 12))
	var b := A.dugme("Tamam" if n == REHBER.size() - 1 else "Geç", func():
		Oyun.k.rehber = 99
		_rehber_ciz())
	_rehber_kutu.add_child(A.kutudaki([A.etiket(REHBER[n], 16, Color("102340"), true), b], false))
	_rehber_kutu.set_anchors_preset(Control.PRESET_CENTER_BOTTOM if ekran != "saha" else Control.PRESET_CENTER_TOP)
	_rehber_kutu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rehber_kutu.grow_vertical = Control.GROW_DIRECTION_BEGIN if ekran != "saha" else Control.GROW_DIRECTION_END
	_rehber_kutu.custom_minimum_size.x = minf(430, size.x - 30)
	arka.add_child(_rehber_kutu)
	_rehber_kutu.offset_top = -30 if ekran != "saha" else 96
	_rehber_kutu.offset_bottom = -30 if ekran != "saha" else 96
	# Alttaki haber satırı ve sağdaki panel açık kalır.
	if ekran == "sehir" and dikey:
		_rehber_kutu.offset_top = -52 - _pay().w
		_rehber_kutu.offset_bottom = _rehber_kutu.offset_top
	if ekran != "saha" and not dikey:
		_rehber_kutu.custom_minimum_size.x = minf(430, size.x * .4)
		_rehber_kutu.anchor_left = 0
		_rehber_kutu.anchor_right = 0
		_rehber_kutu.grow_horizontal = Control.GROW_DIRECTION_END
		_rehber_kutu.offset_left = 28 + _pay().x
		_rehber_kutu.offset_right = 28 + _pay().x


# --- Döngü ve girdi ----------------------------------------------------------

## Menüde menü müziği; çatışmalı görevlerde operasyon müziği. Sinematikte ve öteki olaylarda saha sesleri yeter.
func _muzik_sec() -> void:
	var ad := "menu"
	if sinema != null: ad = ""
	elif ekran == "saha" and saha != null:
		var catisma: bool = saha.konvoy.evre == "pusu" if saha.konvoy != null else saha.tur in ["op", "bina"]
		ad = "operasyon" if catisma and not durdu else ""
	Ses.muzik(ad)


func _process(dt: float) -> void:
	dt = minf(dt, .1)
	Olcum.gecti(Oyun.k, dt)
	_not_sn -= dt
	if final != null:
		final.ilerle(dt)
		Ses.kalabalik(.35)
		return
	if sinema != null:
		saha.canlandir(dt)
		sinema.ilerle(dt)
		saha.ciz()
		Ses.kalabalik(clampf(saha.kisiler.size() / 90.0, .08, .8) if not saha.kisiler.is_empty() and saha.tur in ["fight", "op", "guard", "street", "savun"] else 0.0)
		return
	_hiz_bekcisi()
	if not _son.is_empty() and saha != null:
		saha.canlandir(dt)
		_son[0] -= dt
		if _son[0] <= 0: _son_bitir()
	if not _kuyruk.is_empty() and not pencere_acik(): _kuyruk.pop_front().call()
	var acik := pencere_acik() or not _anlat_son.is_empty()      # harita anlatımında zaman durur
	match ekran:
		"karakol":
			var t := Time.get_ticks_msec() / 1000.0
			var a := -.3 + sin(t * .16) * .12
			var u := 52.0 if not dikey else 66.0
			var y := .3
			var m := Vector3(0, 3.2, 0)
			kam.near = .5
			kam.look_at_from_position(m + Vector3(sin(a) * u * cos(y), sin(y) * u, cos(a) * u * cos(y)), m)
			kam.h_offset = 11.5 if not dikey else 0.0
			kam.v_offset = 0.0 if not dikey else -11.0
			for x in _yol: x[0].position.x = wrapf(x[0].position.x + x[1] * dt, -80.0, 80.0)
			for x in _avlu:
				if x[1] == "":
					x[0].position.y = 14.5 + sin(t * 1.3) * .3
					x[0].get_node("Govde/Ic/Pervane").rotation.y = t * 31.0
					x[0].get_node("Govde/Ic/KuyrukModel").rotation.x = t * 43.0
				else:
					x[0].multimesh.set_instance_custom_data(0, Modeller.ozel_birim(Modeller.DUR, t * 1.7 + x[2] * 2.3, Uniforma.BIRIM[x[1]][3], Uniforma.fark(x[2])))
			_cuzdan_yenile()
		"sehir":
			if not acik: Oyun.vardiya_adimi(dt * masa_hizi, true)
			if ekran == "sehir" and Oyun.v.acik:
				_cuzdan_yenile()
				_sehir_yenile()
		"saha":
			if saha == null: return
			if not acik and not durdu and not yerlesim:
				saha.ilerlet(dt * hiz * (.15 if saha.kapi != null and saha.kapi.acik != null else .25 if saha.karar != null and saha.karar.acik != null else 1.0))
				if saha.kapi != null: saha.kapi.say(dt)
				if saha.karar != null: saha.karar.say(dt)
				if saha.op < 0: Oyun.vardiya_adimi(dt * hiz * .25, false)
				if saha.konvoy != null and saha.konvoy.film_bekle: return _pusu_filmi()
				if saha.konvoy != null and saha.konvoy.bildir and saha.konvoy.evre == "pusu": _gorev_guncellendi()
			if saha == null: return
			saha.ciz()
			_kapi_paneli_yenile()
			_karar_paneli_yenile()
			# Ekran döndü ya da şehre gidilip dönüldü: brifing kaldığı duraktan sürer.
			if not _anlat_son.is_empty() and not (is_instance_valid(_anlat) and _anlat.is_inside_tree()) and not pencere_acik():
				_anlat_goster.callv(_anlat_son)
			if _yerlesim_sira and _anlat_son.is_empty() and not pencere_acik():
				_yerlesim_sira = false
				_yerlesim_ac(true)
			_ders_yenile()
			if saha.kusatma != null and _dis_evre != saha.kusatma.dis:
				_dis_evre = saha.kusatma.dis
				izle = true
				hedef = Vector2(3.5 if dikey and _dis_evre else 0.0, 1 if _dis_evre else (-2 if dikey else -7))      # yatayda üst odalar yıldız çubuğunun altında kalmasın
				uzaklik = (80.0 if dikey else 58.0) if _dis_evre else (50.0 if dikey else 44.0)
			if saha.sokak != null and izle: hedef = hedef.lerp(Vector2(0, saha.sokak.hat - 6), minf(1, dt * 2.5))
			if saha.konvoy is Harekat and saha.konvoy.kamera_atla:
				saha.konvoy.kamera_atla = false
				izle = true
				hedef = saha.konvoy.odak_noktasi()
				uzaklik = 36.0 if dikey else 26.0      # komandolar zeminde seçilecek yakınlık
			# Dağ operasyonunun kısa sahneleri: kamera alçalıp yaklaşır, bitince oyuncunun bakışına döner.
			var sahne_: Dictionary = saha.konvoy.tim.kamera() if saha.konvoy is Dag else {}
			if saha.konvoy != null and izle and sahne_.is_empty(): hedef = hedef.lerp(saha.konvoy.odak_noktasi(), minf(1, dt * 2.0))
			if not sahne_.is_empty():
				if _sahne_once.is_empty(): _sahne_once = [hedef, uzaklik, -1]
				if _sahne_once[2] != sahne_.no:      # kesme: yeni plana atlanır, sonra yavaşça yaklaşılır
					_sahne_once[2] = sahne_.no
					hedef = sahne_.p
					uzaklik = sahne_.uz * (1.6 if dikey else 1.15)
				hedef = hedef.lerp(sahne_.p, minf(1, dt * 3.0))
				uzaklik = lerpf(uzaklik, sahne_.uz * (1.35 if dikey else 1.0), minf(1, dt * .9))
			elif not _sahne_once.is_empty():
				hedef = _sahne_once[0] if not izle else saha.konvoy.odak_noktasi() if saha.konvoy != null else hedef
				uzaklik = _sahne_once[1]
				_sahne_once = []
			if saha.konvoy != null and saha.konvoy.uzun:
				if saha.konvoy.kamera_iste:
					saha.konvoy.kamera_iste = false
					izle = true
					uzaklik = 82.0 if dikey else 52.0
				if saha.konvoy.duzen_iste and not pencere_acik():
					saha.konvoy.duzen_iste = false
					_duzen_penceresi(Oyun.saha_ihbari, false)
			# Savunmada kamera tehdit altındaki sokağın ağzını gösterir; oyuncu haritayı kaydırırsa bırakır.
			if saha.savunma != null and izle and not yerlesim and not bariyer_mod:
				var th: Array = saha.savunma.tehdit()
				if not th.is_empty():
					var ag := Vector2.ZERO
					for h in th: ag += saha.savunma.SOKAK[h].agiz
					ag /= th.size()
					hedef = hedef.lerp(Vector2(ag.x * .8, ag.y - 2 if ag.y < -20 else ag.y - 4), minf(1, dt * 1.6))
			# Araç ekranın kenarına sürüklenince harita o yana kayar.
			if yerlesim and _surukle and not _tut_ilk.is_empty():
				var fp := get_viewport().get_mouse_position()
				var it := Vector2(int(fp.x > size.x - 44) - int(fp.x < 44), int(fp.y > size.y - 90) - int(fp.y < 80))
				if it != Vector2.ZERO:
					_gezdir(Vector2.ZERO, Vector2.ZERO)
					hedef = _sinir_hedef(hedef + it * dt * uzaklik * .45)
					_tut.hp += it * dt * uzaklik * .45
			kam.h_offset = 0
			# Savunmada alttaki düğme sıraları park eden araçların üstüne gelmesin: görüntü biraz yukarı alınır.
			kam.v_offset = -7.0 if saha.savunma != null and dikey else 0.0
			var geri_: float = 4 if dikey else (5 if telefon else 2)
			if saha.konvoy is Dag: geri_ *= clampf((uzaklik - 9.0) / 35.0, 0.0, 1.0)      # yakın bakışta dokunulan yer ortada kalır
			var h := Vector3(hedef.x, saha.yer_y(hedef), hedef.y) + Vector3(0, 0, geri_).rotated(Vector3.UP, kam_aci)
			var u := uzaklik
			if sahne_.is_empty():
				_olay_kamerasi(dt)
				u *= _yak
				h += Vector3(_yak_p.x, 0, _yak_p.y)
				if saha.sars > 0:
					saha.sars = maxf(0, saha.sars - dt * 2.6)
					var z := Time.get_ticks_msec() * .001
					h += Vector3(sin(z * 61.0), 0, cos(z * 47.0)) * saha.sars * saha.sars * u * .009
			kam.near = clampf(u * .12, .5, 8.0)
			kam.far = 420.0 if saha.yangin == null else 900.0      # uzaktan gelen uçak kesilmez
			Isik.golge(saha.gunes, uzaklik)
			saha.cakar_isigi(hedef)
			if sahne_.is_empty(): kam.look_at_from_position(h + Vector3(0, .8, .6).rotated(Vector3.UP, kam_aci) * u, h)
			else:
				var goz := h + Vector3(0, sahne_.egim, 1.0 - sahne_.egim * .5).normalized().rotated(Vector3.UP, kam_aci + sahne_.don) * uzaklik
				goz.y = maxf(goz.y, saha.yer_y(Vector2(goz.x, goz.z)) + 2.0)
				kam.look_at_from_position(goz, h + Vector3(0, .9, 0))
			# Yazı ve düğmeler saniyede 12 kez yenilenir; her karede yeniden dizmek telefonu yoruyordu.
			_kare_bak()
			_kare_ipucu()
			_hud_sn -= dt
			_ipucu_sn -= dt
			if _hud_sn <= 0:
				_hud_sn = .08
				_saha_yenile()
	_muzik_sec()
	if ekran == "saha" and saha != null and not durdu and saha.konvoy == null:
		var orman: bool = saha.yangin != null and saha.yangin.orman
		Ses.motor("o:orman" if orman else "o:gece" if saha._gece else "o:sehir_gunduz", .14)
	Ses.kalabalik(clampf((saha.kisiler.size() + saha.taraftar.size() * .6) / 120.0 + maxf(0, saha.gerginlik) / 300.0, .05, 1) if ekran == "saha" and saha != null and not acik and not durdu and not yerlesim and saha.tur in ["fight", "op", "guard", "street"] and saha.kisiler.size() + saha.taraftar.size() > 0 else 0.0)

## Çatışma sürerken kamera olaya yaklaşır ve ortasına bakar; dövüş bitince ya da oyuncu haritayı
## kaydırınca kendi görünümüne döner. Uzaklık ayarı değişmez, üstüne çarpan uygulanır.
func _olay_kamerasi(dt: float) -> void:
	var l := PackedVector2Array()
	var en := .55
	if not _son.is_empty():
		en = .6
		var pl := []
		# Baskını yapan tim; konvoyda korumalar.
		var ekip: Array = saha.taktik.timler() if saha.taktik != null else saha.ekipler.filter(func(e): return saha.kusatma == null or not e.get("cevre", false))
		if saha.konvoy != null: for x in saha.konvoy.korumalar(): pl.append(x.p)
		else: for e in ekip: for x in saha.saglam(e): if not x.get("ic", false): pl.append(x.p)
		if not pl.is_empty():
			pl.sort_custom(func(a, b): return a.y < b.y)
			var orta_: Vector2 = pl[pl.size() / 2]
			for p in pl: if p.distance_to(orta_) < 7.0: l.append(p)
	elif izle and not yerlesim and not bariyer_mod:
		var t = saha.taktik
		if t != null and saha.asama == "sahada" and t.faz in ["ilerle", "ates"]:
			# Geride kalan tek tük polis kadrajı açık tutmasın: timin ortasındakiler alınır.
			var pl := []
			for e in t.timler(): for x in saha.saglam(e): if not x.get("ic", false): pl.append(x.p)
			if not pl.is_empty():
				pl.sort_custom(func(a, b): return a.y < b.y)
				var orta_: Vector2 = pl[pl.size() / 2]
				for p in pl: if p.distance_to(orta_) < 6.0: l.append(p)
			for a in saha.kisiler: if a.git <= 0 and a.can > 0: l.append(a.p)
		elif saha.konvoy != null and not saha.konvoy is Harekat and saha.konvoy.get("evre") == "pusu":
			en = .66
			for x in saha.konvoy.korumalar(): l.append(x.p)
			for d in saha.konvoy.onde(): l.append(d.p)
		elif saha.kusatma != null and not saha.kusatma.dis and saha.baskin.oto: en = .86
	var k := 1.0 if l.is_empty() and en == .55 else en
	var kay := Vector2.ZERO
	if not l.is_empty():
		var kutu := Rect2(l[0], Vector2.ZERO)
		for p in l: kutu = kutu.expand(p)
		var gerek := maxf(kutu.size.x * (3.1 if dikey else .9), kutu.size.y * 1.25) + (15.0 if dikey else 7.0)
		k = clampf(gerek / uzaklik, en, 1.0)
		kay = (kutu.get_center() - hedef + Vector2(0, -uzaklik * .05)) * clampf((1.0 - k) * 2.6 + (1.0 if dikey else 0.0), 0.0, 1.0)      # üstteki yazılar olayı örtmesin; dar ekranda tam ortalanır
	_yak = lerpf(_yak, k, minf(1, dt * 1.3))
	_yak_p = _yak_p.lerp(kay, minf(1, dt * 1.3))

var _dis_evre := false
func _yer(p: Vector2) -> Vector2:
	var o := kam.project_ray_origin(p)
	var y := kam.project_ray_normal(p)
	if y.y > -.01: return hedef
	var v := o + y * (-o.y / y.y)
	if saha != null and saha.yukseltili():
		# Yükseltili arazide parmağın değdiği ilk yer aranır.
		var t := 0.0
		for i in 600:
			t += .6
			var q := o + y * t
			if q.y <= saha.yer_y(Vector2(q.x, q.z)): return Vector2(q.x, q.z)
	return Vector2(v.x, v.z)

var _ilk := Vector2.ZERO

## Sahnede başlayan parmak burada izlenir. Düğmenin üstünden geçse de, bu sırada pencere açılsa da izi kaybolmaz.
## iPhone her dokunuşa yeni numara verir; kalkışı kaçan parmak bir daha silinmez ve kaydırmayı kilitler.
func _input(e: InputEvent) -> void:
	if not _son.is_empty() and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		_son_bitir()
		get_viewport().set_input_as_handled()
		return
	# Ekrana dokunmak saha içi sahneyi geçer.
	if saha != null and saha.konvoy is Dag and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed: saha.konvoy.tim.gec()
	if e is InputEventScreenTouch and not e.pressed:
		_parmak.erase(e.index)
		_kistir = 0.0
		_burgu = 100.0
	elif e is InputEventScreenDrag and _parmak.has(e.index):
		var eski: Vector2 = _parmak[e.index]
		_parmak[e.index] = e.position
		if ekran != "saha" or saha == null or sinema != null or pencere_acik() or not _tut_ilk.is_empty(): return
		if _parmak.size() == 1:
			if _kare_bas != null: return _kare_cek(e.position)
			if not _surukle and e.position.distance_to(_ilk) <= 9: return
			if not _surukle: eski = _ilk
			_surukle = true
			_gezdir(eski, e.position)
		else:
			# İki parmak: ortası gezdirir, arası yakınlaştırır.
			_kare_birak(false)
			_surukle = true
			var v := _parmak.values()
			var d: float = v[0].distance_to(v[1])
			if d > 5 and _kistir > 5: uzaklik = clampf(uzaklik * _kistir / d, _en_yakin_bakis(), 240)
			_kistir = d
			var burgu: float = (v[1] - v[0]).angle()
			if saha.konvoy is Dag and _burgu < 10.0: kam_aci = wrapf(kam_aci + angle_difference(_burgu, burgu), -PI, PI)
			_burgu = burgu
			_gezdir(e.position - (e.position - eski) * .5, e.position)

func _unhandled_input(e: InputEvent) -> void:
	if final != null:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]: final.geri()
		return
	if sinema != null:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]: sinema.bitir()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE and ekran == "saha" and saha != null and not pencere_acik() and (bariyer_mod or _secili_var()) and not yerlesim:
			bariyer_mod = false
			return _sec(-1)
		if e.keycode == KEY_ESCAPE and pencere_acik():
			if _esc.is_valid(): _esc.call()
			return
		if ekran == "saha" and saha != null and not pencere_acik():
			match e.keycode:
				KEY_SPACE: saha.anons_yap()
				KEY_P: durdu = not durdu
				KEY_Y: _yerlesim_ac(not yerlesim)
				KEY_R: if yerlesim: _tutulani_dondur()
				KEY_ESCAPE: _saha_menu()
				_:
					var n: int = e.keycode - KEY_1
					if n >= 0 and n < 9 and n < saha.ekipler.size():
						_sec(-1 if saha.secili == n and saha.araba_secili == null else n)
		return
	if ekran != "saha" or saha == null or pencere_acik(): return
	if e is InputEventScreenTouch:
		if e.pressed:
			if _parmak.is_empty(): _ilk = e.position
			_parmak[e.index] = e.position
			_kistir = 0.0
	elif e is InputEventMagnifyGesture: uzaklik = clampf(uzaklik / e.factor, _en_yakin_bakis(), 240)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: uzaklik = maxf(_en_yakin_bakis(), uzaklik * .92)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: uzaklik = minf(240, uzaklik * 1.08)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				# Dokunuştan üretilen basış yalnız ilk parmakta gelir: geride unutulmuş parmak varsa silinir.
				if e.device == InputEvent.DEVICE_ID_EMULATION: _parmak.clear()
				_bas = e.position
				_bas_an = Time.get_ticks_msec()
				_kare_birak(false)
				_surukle = false
				if yerlesim and not bariyer_mod and _parmak.size() < 2:
					var a = _arac_altinda(_yer(e.position))
					_tut_ilk = []
					if a != null:
						_tut = a
						ust.tutulan = a
						_tut_ilk = [a.hp, a.ha]
						_tut_fark = a.hp - _yer(e.position)
			elif _bas != null:
				if not _tut_ilk.is_empty() and _tut != null:
					if _surukle:
						if saha.savunma != null:
							# Şehir haritasında araç sokağa kendisi döner ve en yakın boş yere oturur.
							var yr: Array = saha.savunma.birakilan(_tut.tip, _tut.hp, _tut)
							if not yr.is_empty():
								_tut.hp = yr[0]
								_tut.ha = yr[1]
						if saha.yer_uygun(_tut.tip, _tut.hp, _tut.ha, _tut, false): saha.yerlestir(_tut, _tut.hp, _tut.ha)
						else:
							_tut.hp = _tut_ilk[0]
							Ses.hata()
							saha.soyle("Araç oraya sığmıyor.")
					_tut_ilk = []
				elif _kare_bas != null and ust.kare != null: _kare_birak(true)
				elif not _surukle: _dokun(e.position)
				_kare_birak(false)
				_bas = null
	elif e is InputEventMouseMotion and _bas != null and (_parmak.is_empty() or _parmak.size() < 2 and not _tut_ilk.is_empty()):
		if _kare_bas != null: return _kare_cek(e.position)
		if e.position.distance_to(_bas) > 9: _surukle = true
		if _surukle and not _tut_ilk.is_empty(): _tut.hp = _yer(e.position) + _tut_fark
		elif _surukle:
			_gezdir(e.position - e.relative, e.position)

## Basılı tutup kaydırınca kare açılır, içindeki birlikler seçilir. Hemen kaydırmak haritayı gezdirir.
const BASILI := 280             # ms
var _bas_an := 0
var _kare_bas = null
func _kare_bak() -> void:
	if _bas == null or _surukle or _kare_bas != null or yerlesim or bariyer_mod or _parmak.size() > 1 or saha.tur == "bina" or Time.get_ticks_msec() - _bas_an < BASILI: return
	if not saha.ekipler.any(func(e): return saha.secilir(e)): return
	_kare_bas = _bas
	Input.vibrate_handheld(18)
	Ses.tik()

## Kareyi hiç kullanmamış oyuncuya, ortada birkaç ekip varken en çok üç olayda bir kez hatırlatılır.
var _kare_soy = null
func _kare_ipucu() -> void:
	if _acemi() or Oyun.k.get("kare_gor", 0) or saha.saat < 7 or _kare_soy == saha or saha.tur in ["bina", "armed"] or yerlesim: return
	if saha.ekipler.filter(func(e): return saha.secilir(e)).size() < 3: return
	_kare_soy = saha
	if Oyun.k.get("kare_soy", 0) >= 3: return
	Oyun.k.kare_soy = Oyun.k.get("kare_soy", 0) + 1
	saha.soyle("Haritaya basılı tutup kaydır: birlikleri kareyle seçersin.", 6)

func _kare_cek(p: Vector2) -> void:
	if ust.kare == null and p.distance_to(_kare_bas) < 9: return
	ust.kare = Rect2(_kare_bas, Vector2.ZERO).expand(p)
	ust.kare_ekip = _karedekiler(ust.kare)

## Görevlilerinin en az üçte biri karede kalan ekip seçilir.
func _karedekiler(r: Rect2) -> Array:
	var l := []
	for i in saha.ekipler.size():
		var e: Dictionary = saha.ekipler[i]
		if not saha.secilir(e): continue
		var g: Array = saha.saglam(e)
		if g.filter(func(u): return r.has_point(ust.nok(u.p, .8))).size() * 3 >= g.size(): l.append(i)
	return l

func _kare_birak(sec: bool) -> void:
	var r = ust.kare
	ust.kare = null
	ust.kare_ekip = []
	_kare_bas = null
	if not sec or r == null: return
	var l := _karedekiler(r)
	if l.size() > 1:
		saha.kutu = l
		_sec(-1, null, "kutu")
		saha.soyle("%d ekip seçildi. Gidecekleri yere dokun." % l.size(), 3)
	elif l.size() == 1: _sec(saha.ekipler[l[0]].no)
	else:
		var a: Array = saha.araclar.filter(func(x): return saha.kumandali(x) and r.has_point(ust.nok(x.p, 1.0)))
		_sec(-1, null if a.is_empty() else a[0])
	Oyun.k.kare_gor = 1

func _gezdir(eski: Vector2, yeni: Vector2) -> void:
	izle = false
	hedef = _sinir_hedef(hedef + _yer(eski) - _yer(yeni))

func _dokun(p: Vector2) -> void:
	if bariyer_mod:
		var b := _yer(p)
		if saha.savunma != null:
			if not saha.savunma.bariyer_kur(b): return Ses.hata()
			bariyer_mod = saha.bariyer_hak > 0
			return Ses.tik()
		if saha.sokak == null:
			for d in saha.duvarlar:
				if d.can > 0 and d.p.distance_to(b) < 1.8:
					saha.bariyer_cevir(d)
					return Ses.tik()
		else:
			if not saha.sokak.bariyer_kur(b): return Ses.hata()
			bariyer_mod = saha.sokak.bariyer_olur()
			return Ses.tik()
		if saha.bariyer_hak <= 0 or saha.yola_cek(b).distance_to(b) > .5: return Ses.hata()
		saha.bariyer_hak -= 1
		saha.bariyer_koy(b, 0.0)
		if saha.bariyer_hak == 0: bariyer_mod = false
		return Ses.tik()
	if saha.savunma != null and (yerlesim or saha.araba_secili != null):
		# Seçili araç, sokak adına dokununca o sokaktaki hattın arkasına geçer.
		for x in ust.nokta_yer:
			if x[0].grow(6).has_point(p):
				var ar = _tut if yerlesim else saha.araba_secili
				if ar == null: return saha.soyle("Önce bir araca dokun.")
				saha.savunma.arac_yolla(ar, x[1])
				return Ses.tik()
	if yerlesim: return
	if saha.konvoy != null:
		if saha.konvoy.dokun(p, ust.nok): Ses.tik()
		return
	if saha.yangin != null:
		if atis != "":
			if atis == "heli": saha.yangin.heli_at(_yer(p))
			else: saha.yangin.ucak_at(_yer(p))
			atis = ""
			_pad_imza = ""
			return Ses.tik()
	for x in ust.is_yer: if x[0].has_point(p): return _is_penceresi(x[1])
	for x in ust.ekip_yer:
		if x[0].grow(5).has_point(p):
			return _sec(-1 if saha.secili == x[1] and saha.araba_secili == null else x[1])
	if saha.yangin != null and saha.araba_secili == null and saha.yangin.dokun(p, ust.nok): return Ses.tik()
	if saha.yangin != null and saha.araba_secili != null and saha.yangin.nisan_al(saha.araba_secili, p, ust.nok): return Ses.tik()
	for x in ust.nokta_yer:
		if x[0].grow(4).has_point(p):
			var e = saha.secili_ekip()
			if x[1] >= 100:
				if e != null: saha.kusatma.yolla(e, x[1] - 100)
				else: saha.soyle("Birim göndermek için önce soldan seç.")
				return Ses.tik()
			if saha.tur == "bina":
				if e == null and not saha.kusatma.dis and not (saha.joh != null and saha.joh.nis_sec): saha.soyle("Önce soldan bir tim seç.")
				return saha.odaya(x[1])
			if saha.grup != "": for o in saha.grup_ekip(): saha.bolgeye(o, x[1])
			elif e != null: saha.bolgeye(e, x[1])
			else: saha.soyle("Birim göndermek için önce soldan seç.")
			# Ad ekran kenarındaysa kamera da oraya döner.
			if saha.sokak == null:
				var np: Vector2 = saha.noktalar[x[1]].p
				if not Rect2(Vector2.ZERO, size).grow(-12).has_point(ust.nok(np)):
					izle = false
					hedef = np * .9 + Vector2(0, 3 if dikey else 1)
			return Ses.tik()
	var y := _yer(p)
	for a in saha.araclar:
		if saha.kumandali(a) and ust.nok(a.p, 1.4 + a.yuk).distance_to(p) < 30:
			return _sec(-1, null if is_same(saha.araba_secili, a) else a)
	if saha.araba_secili != null: saha.arac_yuru(y)
	elif saha.tur == "bina" and not saha.kusatma.dis and saha.oda_no(y) >= 0: saha.odaya(saha.oda_no(y))
	else:
		# Kalabalığın üstüne dokunmak ekibi o kalabalığa yollar; adını aramak gerekmez.
		var kn: int = saha.kalabaligi(y)
		if kn >= 0 and not saha.secililer().is_empty():
			for o in saha.secililer(): saha.bolgeye(o, kn)
			return Ses.tik()
		if saha.grup != "":
			if saha.yangin != null: for o in saha.grup_ekip(): o.elle = true
			saha.grup_yuru(y)
			return Ses.tik()
		var e = saha.secili_ekip()
		if e == null:
			if saha.tarama != null and saha.tarama.yolla(y): Ses.tik()
			return
		if e.has("cev"): e.cev = -1
		e.elle = true
		saha.ekip_yuru(e, y)
	Ses.tik()

func _is_penceresi(j: Dictionary) -> void:
	var t: Array = Oyun.veri.hizmet[j.tur]
	pencere(j.yer + " · " + t[0], {"med": "Ambulans ulaşınca ilk yardım başlar.", "fire": "İtfaiye ulaşınca söndürme başlar.", "bus": "Seçili ekip otobüse eşlik eder, en az iki kişi gerekir.", "post": "Seçili ekip geçişi korur, en az iki kişi gerekir.", "air": "Helikopter alanın üzerinde arama yapar."}[j.tur] + "\nKalan süre %d sn. Tamamlanınca kontrol 10 artar." % maxi(0, ceili(j.limit - (saha.saat - j.bas))), [[t[1], func(): saha.ise_gonder(j), "ana"], ["Konuma bak", func(): hedef = j.p, ""], ["Kapat", kapat_pencere, ""]])

func _notification(w: int) -> void:
	if w in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]: _parmak.clear()
	if w in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST]: Oyun.kaydet()
	if w == NOTIFICATION_APPLICATION_PAUSED and ekran == "saha": durdu = true
	if w == NOTIFICATION_WM_GO_BACK_REQUEST: _geri()

## Android geri tuşu: önce pencere, sonra ekran kapanır.
func _geri() -> void:
	if final != null: final.geri()
	elif sinema != null: sinema.bitir()
	elif pencere_acik():
		if _esc.is_valid(): _esc.call()
	elif is_instance_valid(_anlat): _anlat_don.call()
	elif yerlesim: _yerlesim_ac(false)
	elif ekran == "saha": _saha_menu()
	elif ekran == "sehir":
		_karakol_kur()
		goster("karakol")
	else: pencere("Oyundan çık", "Kariyerin kaydedildi.", [["Vazgeç", kapat_pencere, "ana"], ["Çık", func(): get_tree().quit(), ""]])
