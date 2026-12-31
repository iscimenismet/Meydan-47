class_name Sinema
extends Control
## İhbar açılışı: olay yerinden kısa film. Önce genel görünüş, sonra kalabalığın yanı, sonra yoldaki konvoy.
## Saha simülasyonu bu sırada ilerlemez, yalnız görüntü oynar. Dokununca geçilir.

signal bitti

const A = preload("res://betik/arayuz.gd")
const KARARMA := .22

var s                      # Saha
var kam: Camera3D
var dikey := false
var planlar := []          # {sn, k0, k1, b0, b1, fov, konvoy}
var no := 0
var t := 0.0
var toplam := 0.0
var _kaydir := []          # [araç, gerçek yeri]
var _yon := []             # [kişi, gerçek yönü]
var _ust: ColorRect
var _alt: ColorRect
var _kara: ColorRect
var _metin: Label
var _kutu: VBoxContainer
var _yol: Label
var _harf := 0.0
var _bitti := false

func kur(saha, kamera: Camera3D, dik: bool, kisa: bool, pay: Vector4, telefon: bool) -> void:
	s = saha
	kam = kamera
	dikey = dik
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_planla(kisa)
	# Kalabalık filmde kameraya, yani polisin geleceği yöne döner.
	if s.tur in ["fight", "street"]:
		for a in s.kisiler:
			_yon.append([a, a.yon])
			a.yon = PI + sin(a.p.x * 7.0 + a.p.y * 3.0) * .55
	_kara = _bant(Color.BLACK)
	_kara.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ust = _bant(Color("05090f"))
	_ust.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_alt = _bant(Color("05090f"))
	_alt.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_ust.offset_bottom = 54 + pay.y
	_alt.offset_top = -54 - pay.w
	_kutu = VBoxContainer.new()
	_kutu.add_theme_constant_override("separation", 0)
	_kutu.mouse_filter = MOUSE_FILTER_IGNORE
	_kutu.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_kutu.grow_vertical = GROW_DIRECTION_BEGIN
	_kutu.offset_left = (22 if dikey else 40) + pay.x
	_kutu.offset_bottom = -68 - pay.w
	_kutu.offset_top = -68 - pay.w
	add_child(_kutu)
	var gece: bool = s.q.get("night", false)
	var yer: String = s.q.zone if s.op >= 0 else Oyun.veri.bolge[int(s.q.get("district", 0))]
	var ust: String = ("HAREKÂT" if s.op >= 0 or s.joh != null else "İHBAR") + " · " + yer.replace("i", "İ").to_upper() + (" · GECE" if gece else "")
	_kutu.add_child(_golge(A.baslik(ust, 17 if dikey else 19, A.ALTIN)))
	var ad := _golge(A.baslik(s.q.title if s.op >= 0 else s.q.name, 34 if dikey else 46))
	ad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_kutu.add_child(ad)
	var brif: String = s.q.get("brief", s.q.get("desc", ""))
	if s.konvoy != null and s.konvoy.uzun: brif = "Sayın Başkan konuttan ayrılıyor. Diğer konuta kadar güvenliği sizde. Yolda pusu bekleniyor ama yeri bilinmiyor."
	_metin = _golge(A.etiket(brif, 16 if dikey else 19, Color.WHITE, true))
	_metin.visible_characters = 0
	_kutu.add_child(_metin)
	_yol = _golge(A.baslik(_konvoy_adi(), 20 if dikey else 24, A.TURKUAZ))
	_yol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_yol.visible = false
	_kutu.add_child(_yol)
	var g := A.dugme("Geç", bitir)
	g.focus_mode = FOCUS_NONE
	g.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	g.grow_horizontal = GROW_DIRECTION_BEGIN
	g.custom_minimum_size = Vector2(92 if telefon else 78, 40)
	g.offset_right = -18 - pay.z
	g.offset_left = -18 - pay.z
	g.offset_top = 7 + pay.y
	add_child(g)
	_boyutla()
	get_viewport().size_changed.connect(_boyutla)
	_basla_plan()
	Ses.telsiz()

func _boyutla() -> void: _kutu.custom_minimum_size.x = minf(720, get_viewport_rect().size.x - _kutu.offset_left - 24)

func _bant(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(r)
	return r

func _golge(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color("05090fcc"))
	l.add_theme_constant_override("outline_size", 9)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l

## Yoldaki araçların adı: aynı türler sayıyla toplanır.
func _konvoy_adi() -> String:
	var say := {}
	for a in s.araclar: if not a.has("pusu_arac"): say[a.tip] = say.get(a.tip, 0) + 1
	var d := []
	for k in say: d.append((str(say[k]) + " " if say[k] > 1 else "") + Oyun.veri.arac[k])
	return "Yolda: " + ", ".join(d.slice(0, 4)) + (" ve %d araç daha" % (d.size() - 4) if d.size() > 4 else "")

## Olayın görüneceği nokta. Arama görevinde aranan kişinin yeri belli edilmez.
func _odak() -> Vector2:
	if s.tur == "search": return Vector2(0, -6)
	if s.sokak != null: return s.sokak.barikatlar[0].p
	if s.savunma != null: return Vector2(0, -6)
	if s.tur == "bina" or s.op >= 0: return Vector2(0, -2)
	return s.noktalar[0].p if not s.noktalar.is_empty() else Vector2(0, -3)

## VIP uğurlaması: konuk konuttan çıkar, koruma kapıyı açar, biner; konvoy yola koyulur. Pusu gösterilmez.
func _ugurlama() -> void:
	var m: Vector2 = s.konvoy.makam.p
	var e := Vector3(m.x, 0, m.y)
	var fov := 46.0 * (1.2 if dikey else 1.0)
	var kx: float = s.konvoy.konut_x - m.x      # konut kapısı makamın bu kadar sağında
	planlar = [
		# kapı ağzı: korumalar çıkar, çevreye bakar, konuk görünür
		{"sn": 5.6, "k0": e + Vector3(kx - 9.0, 3.4, 8.5), "k1": e + Vector3(kx - 7.5, 2.4, 6.0), "b0": e + Vector3(kx - 1.0, 1.2, .4), "b1": e + Vector3(kx - 4.0, 1.2, .5), "fov": fov},
		# aracın yanı: yürüyüş, kapı, biniş
		{"sn": 7.6, "k0": e + Vector3(7.0, 2.4, 6.4), "k1": e + Vector3(5.2, 2.0, 4.6), "b0": e + Vector3(5.0, 1.1, .5), "b1": e + Vector3(1.3, 1.0, .2), "fov": fov},
		{"sn": 2.2, "k0": e + Vector3(-9.0, 4.5, 8.0), "k1": e + Vector3(-11.0, 8.0, 11.0), "b0": e + Vector3(3.0, 1.0, 0), "b1": e + Vector3(3.0, 1.0, -2.0), "fov": fov},
		{"sn": 3.4, "k0": e + Vector3(-5.0, 2.4, -19.0), "k1": e + Vector3(-4.0, 6.5, -15.0), "b0": e + Vector3(0, 1.0, -2.0), "b1": e + Vector3(0, 1.0, -12.0), "fov": fov, "kalkis": true}]
	for a in s.konvoy._konvoy: _kaydir.append([a, a.p])
	s.konvoy.toren.basla()

## VIP koruma filmi: makam aracının yanında, konvoyun önünde, pusuda bekleyenlerin yanında.
func _konvoy_filmi(kisa: bool) -> void:
	if s.konvoy.uzun: return _ugurlama()
	var m: Vector2 = s.konvoy.makam.p
	var y: float = s.konvoy.yan
	var e := Vector3(m.x, 0, m.y)
	var u := 1.25 if dikey else 1.0
	var fov := 44.0 * (1.2 if dikey else 1.0)
	planlar = [
		{"sn": 3.0, "k0": e + Vector3(3.8, 1.3, -9.5), "k1": e + Vector3(3.2, 2.4, -7.0), "b0": e + Vector3(0, 1.2, 0), "b1": e + Vector3(0, 1.1, -1.0), "fov": fov, "konvoy": true, "takip": true},
		{"sn": 3.0, "k0": e + Vector3(-3.0, 9.0, -22.0) * u, "k1": e + Vector3(-1.0, 16.0, -16.0) * u, "b0": e + Vector3(0, 1, 6), "b1": e + Vector3(0, 1, 2), "fov": fov, "konvoy": true, "takip": true},
		{"sn": 3.4, "k0": Vector3(y * 2.0, 4.8, -5.0), "k1": Vector3(y * 4.0, 3.2, -8.0), "b0": Vector3(y * 10.5, .8, -13), "b1": Vector3(y * 10.5, .9, -11), "fov": fov, "konvoy": true} if y != 0 else {"sn": 3.4, "k0": Vector3(4.0, 5.0, -3.0), "k1": Vector3(1.5, 3.2, -7.0), "b0": Vector3(-2.0, .8, -20), "b1": Vector3(0, .9, -19), "fov": fov, "konvoy": true}]
	if kisa: planlar = [planlar[0], planlar[2]]
	for a in s.araclar: if not a.yol.is_empty() and not a.indi: _kaydir.append([a, a.p])
	_kon_yeri(30.0)

func _planla(kisa: bool) -> void:
	if s.konvoy != null and not s.konvoy is Miting: return _konvoy_filmi(kisa)
	var o := _odak()
	var m := Vector3(o.x, 0, o.y)
	var u := 1.3 if dikey else 1.0
	var genis := {"sn": 2.4 if kisa else 3.3, "k0": m + Vector3(4, 21, 30) * u, "k1": m + Vector3(1.5, 12.5, 20) * u, "b0": m + Vector3(0, 1, 0), "b1": m + Vector3(0, 1, 0), "fov": 40.0}
	planlar = [genis]
	if not kisa:
		if s.kusatma != null:
			# Dışarıdan: önce cephe boyunca, sonra arka çıkışın üstünden.
			if dikey:
				# Dikey ekranda geri gitmek kamerayı komşu çatıların arkasına sokar: yakında ve yüksekte kalıp açı genişletilir.
				planlar[0] = {"sn": 3.4, "k0": Vector3(8, 17, 27), "k1": Vector3(3, 11, 23), "b0": Vector3(0, 4, -3), "b1": Vector3(0, 4, -3), "fov": 62.0}
				planlar.append({"sn": 3.0, "k0": Vector3(2, 21, -41), "k1": Vector3(-1, 17, -37), "b0": Vector3(0, 3, -12), "b1": Vector3(0, 3, -12), "fov": 56.0})
			else:
				planlar[0] = {"sn": 3.4, "k0": Vector3(16, 13, 34), "k1": Vector3(7, 7, 24), "b0": Vector3(0, 4, -4), "b1": Vector3(0, 4, -4), "fov": 44.0}
				planlar.append({"sn": 3.0, "k0": Vector3(-26, 11, -31), "k1": Vector3(-14, 9, -33), "b0": Vector3(0, 2, -11), "b1": Vector3(0, 2, -11), "fov": 42.0})
		elif s.savunma != null:
			# Önce binanın önü, sonra sokağın başında toplanan kalabalık.
			var sk: Dictionary = Savunma.SOKAK[s.savunma.o.dalga[0].yol[0]]
			var c := Vector3(sk.yol[0].x, 0, sk.yol[0].y)
			var y := Vector3(sk.yon.x, 0, sk.yon.y)
			var q := Vector3(-y.z, 0, y.x)
			planlar[0] = {"sn": 3.6, "k0": Vector3(22, 30, 46) * u, "k1": Vector3(5, 13, 25) * u, "b0": Vector3(0, 2, -14), "b1": Vector3(0, 3.5, -16), "fov": 44.0}
			planlar.append({"sn": 3.6, "k0": c - y * 11 + q * 3.4 + Vector3(0, 2.0, 0), "k1": c - y * 8 - q * 2.6 + Vector3(0, 2.6, 0), "b0": c + y * 4 + Vector3(0, 1.4, 0), "b1": c + y * 4 + Vector3(0, 1.4, 0), "fov": 44.0 * (1.25 if dikey else 1.0)})
		elif s.tur == "bina" or s.tur == "search": planlar.append({"sn": 3.0, "k0": m + Vector3(-9, 9, 13) * u, "k1": m + Vector3(7, 8, 13) * u, "b0": m, "b1": m, "fov": 38.0})
		elif s.op >= 0: planlar.append({"sn": 3.0, "k0": Vector3(-7, 1.9, -3), "k1": Vector3(5, 2.1, -4), "b0": Vector3(-2, 1.2, 5), "b1": Vector3(2, 1.2, 5), "fov": 40.0 * (1.25 if dikey else 1.0)})
		else:
			var y := 7.4 if s.sokak != null else 9.5
			var h := 3.1 if s.sokak != null else 1.75
			planlar.append({"sn": 3.4, "k0": m + Vector3(-3.6, h, y), "k1": m + Vector3(3.2, h + .2, y - 1.2), "b0": m + Vector3(-.8, 1.35, -1.5), "b1": m + Vector3(.6, 1.35, -1.5), "fov": 42.0 * (1.25 if dikey else 1.0)})
	var kon: Array = s.araclar.filter(func(a): return not a.yol.is_empty() and not a.indi and not a.hava)
	if kon.is_empty(): return
	var bas: Dictionary = kon[0]
	for a in kon: if a.p.y < bas.p.y: bas = a
	var e := Vector3(bas.p.x, 0, bas.p.y)
	var yan := 1.0 if bas.p.x <= 0 else -1.0
	planlar.append({"sn": 2.6 if kisa else 3.2, "k0": e + Vector3(yan * 5.2, 1.15, -9.5), "k1": e + Vector3(yan * 4.6, 1.5, -8.0), "b0": e + Vector3(0, 1.5, 9), "b1": e + Vector3(0, 1.5, 1), "fov": 44.0 * (1.25 if dikey else 1.0), "konvoy": true})
	for a in s.araclar: if not a.yol.is_empty() and not a.indi: _kaydir.append([a, a.p])
	_kon_yeri(120.0)

## Araçlar gerçek yerlerinin gerisinden gelir, planın sonuna doğru yavaşlayıp tam yerlerinde durur.
func _kon_yeri(geri: float) -> void:
	for x in _kaydir: x[0].p = x[1] + Vector2(0, geri)

func _geri(sn: float) -> float: return 30.0 * pow(maxf(0.0, 1.0 - t / (sn * .78)), 1.5)

func _basla_plan() -> void:
	t = 0.0
	if planlar[no].has("konvoy"):
		_kon_yeri(_geri(planlar[no].sn))
		s.konvoy_tasi()
		_metin.visible = planlar[no].has("takip")      # konvoy filminde brifing ilk planlarda okunur
		_yol.visible = not _metin.visible
		Ses.siren()

func ilerle(dt: float) -> void:
	if _bitti: return
	t += dt
	toplam += dt
	var p: Dictionary = planlar[no]
	if t >= p.sn:
		no += 1
		if no >= planlar.size(): return bitir()
		_basla_plan()
		p = planlar[no]
	if p.has("konvoy"): _kon_yeri(_geri(p.sn))
	if s.konvoy != null and s.konvoy.uzun and s.konvoy.toren != null:
		s.konvoy.toren.ilerle(toplam)
		if p.has("kalkis"):      # konvoy ağır ağır hızlanır
			for x in _kaydir: x[0].p = x[1] + Vector2(0, -1.3 * t * t)
			_yol.visible = true
			_metin.visible = false
	var k := t / float(p.sn)
	var y := lerpf(k, smoothstep(0.0, 1.0, k), .6)
	kam.fov = p.fov
	kam.near = .4
	kam.h_offset = 0
	kam.v_offset = 0
	# Takip planında kamera yoldan gelen aracı izler.
	var kay := Vector3(0, 0, _geri(p.sn)) if p.has("takip") else Vector3.ZERO
	kam.look_at_from_position(p.k0.lerp(p.k1, y) + kay, p.b0.lerp(p.b1, y) + kay)
	_kara.color.a = maxf(1.0 - t / KARARMA, 1.0 - (p.sn - t) / KARARMA) if t < KARARMA or p.sn - t < KARARMA else 0.0
	if toplam > .5: _harf += dt * 52
	_metin.visible_characters = int(_harf)

func bitir() -> void:
	if _bitti: return
	_bitti = true
	for x in _kaydir: x[0].p = x[1]
	for x in _yon: x[0].yon = x[1]
	if s.konvoy != null and s.konvoy.toren != null: s.konvoy.toren.bitir()
	s.konvoy_tasi()
	bitti.emit()

func _gui_input(e: InputEvent) -> void:
	if toplam > .5 and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		bitir()
