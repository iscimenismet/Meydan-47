class_name Ekran
extends Node
## Bütün ekranların tabanı: 3D dünya, güvenli alana oturan arayüz ve ortak pencereler.

var ana: Node
var dunya := Node3D.new()
var kok := Control.new()
var icerik: Control  # güvenli alan içi
var kamera: Camera3D
var _katman := CanvasLayer.new()

func _ready() -> void:
	add_child(dunya)
	add_child(_katman)
	kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.theme = Tema.tema()
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_katman.add_child(kok)
	icerik = Control.new()
	icerik.set_anchors_preset(Control.PRESET_FULL_RECT)
	icerik.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(icerik)
	_guvenli_alan()
	kur()

func kur() -> void:
	pass

func _guvenli_alan() -> void:
	if not OS.has_feature("mobile"):
		return
	var ekran := Vector2(DisplayServer.screen_get_size())
	var alan := DisplayServer.get_display_safe_area()
	var k := kok.get_viewport_rect().size.y / maxf(1.0, ekran.y)
	icerik.offset_top = alan.position.y * k
	icerik.offset_bottom = -maxf(0.0, ekran.y - alan.end.y) * k

func kamera_kur(poz: Vector3, hedef: Vector3, fov: float = 50.0) -> void:
	kamera = Camera3D.new()
	kamera.keep_aspect = Camera3D.KEEP_WIDTH
	kamera.fov = fov
	dunya.add_child(kamera)
	kamera.position = poz
	kamera.look_at(hedef)
	kamera.current = true

## Ekranın bir kenarına oturan dikey kap. alt = true ise alttan yukarı büyür.
func bolge(alt: bool, kenar: int = 24) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icerik.add_child(v)
	v.anchor_right = 1.0
	v.offset_left = kenar
	v.offset_right = -kenar
	if alt:
		v.anchor_top = 1.0
		v.anchor_bottom = 1.0
		v.grow_vertical = Control.GROW_DIRECTION_BEGIN
		v.offset_bottom = -kenar
		v.offset_top = -kenar
	else:
		v.offset_top = kenar
	return v

## Kaydırılabilir tam sayfa. Dönen kaba satırlar eklenir.
func sayfa(baslik: String, geri: Callable = Callable(), alt_bosluk: int = 24, karart: float = 0.97) -> VBoxContainer:
	var arka := ColorRect.new()
	arka.color = Color(Tema.ARKA, karart)
	arka.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.add_child(arka)
	kok.move_child(arka, 0)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 30
	v.offset_right = -30
	v.offset_top = 30
	v.offset_bottom = -alt_bosluk
	v.add_theme_constant_override("separation", 18)
	icerik.add_child(v)
	var ust := Tema.satir(v)
	if geri.is_valid():
		var b := Tema.dugme(ust, "‹ Geri", geri, false, 34, 96)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size.x = 190
	var l := Tema.yazi(ust, baslik, 50, Tema.VURGU)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = 24
	v.add_child(s)
	return Tema.sutun(s, 18)

## Ortada modal pencere. Dönen kaba içerik eklenir; kapatmak için kapat(kap).
func pencere(baslik: String) -> VBoxContainer:
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.62)
	perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.add_child(perde)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	perde.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(960, 0)
	c.add_child(p)
	var v := Tema.sutun(p, 18)
	v.set_meta("perde", perde)
	if baslik != "":
		Tema.yazi(v, baslik, 46, Tema.VURGU, true)
	return v

func kapat(v: Control) -> void:
	if is_instance_valid(v) and v.has_meta("perde"):
		v.get_meta("perde").queue_free()

func onayla(soru: String, evet: Callable, evet_yazi: String = "Evet") -> void:
	var v := pencere("")
	Tema.yazi(v, soru, 38, Tema.METIN, true)
	var h := Tema.satir(v)
	Tema.dugme(h, "Vazgeç", func(): kapat(v))
	Tema.dugme(h, evet_yazi, func():
		kapat(v)
		evet.call(), true)

func alt_menu(secili: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.kutu(Color(Tema.PANEL, 0.98), 0, 12))
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.anchor_right = 1.0
	p.offset_top = -150
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	icerik.add_child(p)
	var h := Tema.satir(p, 8)
	for s in [["dukkan", "Dükkân"], ["ilanlar", "Artırma"], ["envanter", "Envanter"], ["telefon", "Telefon"], ["gelisim", "Gelişim"]]:
		var b := Tema.dugme(h, s[1], func(): ana.git(s[0]), s[0] == secili, 31, 118)
		b.name = "nav_" + s[0]

## Bakiye, gün ve seviye şeridi.
func bilgi_seridi(ust: Node, ek: String = "") -> void:
	var v := Tema.panel(ust, Color(Tema.PANEL, 0.88))
	var h := Tema.satir(v)
	var p := Tema.yazi(h, Veri.tl(Oyun.d.para), 48, Tema.iyi() if Oyun.d.para > 0 else Tema.kotu())
	p.name = "bakiye"
	var l := Tema.yazi(h, ek if ek != "" else "Gün %d  •  Seviye %d" % [Oyun.d.gun, Oyun.seviye()], 32, Tema.SOLUK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
