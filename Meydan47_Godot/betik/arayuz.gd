class_name Arayuz
## Ortak görünüm: tema, düğme, etiket ve kart yardımcıları.

const LACI := Color("0b2140")
const KART := Color("0f3154")
const PANEL := Color("16395f")
const CIZGI := Color("3f6c96")
const SOLUK := Color("bcd6ec")
const TURKUAZ := Color("53e6cc")
const ALTIN := Color("ffd257")
const KIRMIZI := Color("ff8078")

static var baslik_font: Font
static var metin_font: Font

static func kutu(renk: Color, r := 12, kenar := Color.TRANSPARENT, bosluk := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = renk
	s.set_corner_radius_all(r)
	s.set_content_margin_all(bosluk)
	if kenar.a > 0:
		s.border_color = kenar
		s.set_border_width_all(1)
	return s

static func tema() -> Theme:
	var b := FontVariation.new()
	b.base_font = load("res://font/BarlowCondensed.ttf")
	b.variation_opentype = {"wght": 700}
	# Web ve bazı telefonlarda sistem yazı tipi yoktur; ₺ ve simgeler buradan gelir.
	var sm: Font = load("res://font/Simge.ttf")
	b.fallbacks = [sm]
	baslik_font = b
	var m := FontVariation.new()
	m.base_font = load("res://font/Inter.ttf")
	m.variation_opentype = {"wght": 600}
	m.fallbacks = [sm]
	b.fallbacks = [sm, m]
	metin_font = m
	var t := Theme.new()
	t.default_font = metin_font
	t.default_font_size = 15
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_font("font", "Button", baslik_font)
	t.set_font_size("font_size", "Button", 19)
	for d in [["normal", Color("1d4066")], ["hover", Color("265180")], ["pressed", Color("163353")], ["disabled", Color("142c49")]]:
		var s := kutu(d[1], 11, CIZGI if d[0] != "disabled" else Color("27496d"), 8)
		s.content_margin_left = 14
		s.content_margin_right = 14
		t.set_stylebox(d[0], "Button", s)
	var o := kutu(Color.TRANSPARENT, 11, Color.WHITE, 8)
	o.set_border_width_all(2)
	t.set_stylebox("focus", "Button", o)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: t.set_color(c, "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("86a3bd"))
	t.set_stylebox("panel", "PanelContainer", kutu(KART, 14, Color("2f5a83")))
	t.set_stylebox("background", "ProgressBar", kutu(Color(1, 1, 1, .14), 3, Color.TRANSPARENT, 0))
	t.set_stylebox("fill", "ProgressBar", kutu(TURKUAZ, 3, Color.TRANSPARENT, 0))
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_font("normal_font", "RichTextLabel", metin_font)
	t.set_font("bold_font", "RichTextLabel", metin_font)
	t.set_font_size("normal_font_size", "RichTextLabel", 15)
	t.set_font_size("bold_font_size", "RichTextLabel", 15)
	t.set_stylebox("normal", "TextEdit", kutu(Color("081b35"), 10, CIZGI))
	return t

static func boya(b: Button, zemin: Color, yazi := Color.WHITE) -> Button:
	for d in [["normal", zemin], ["hover", zemin.lightened(.12)], ["pressed", zemin.darkened(.15)]]:
		var s := kutu(d[1], 11, zemin.lightened(.35), 8)
		s.content_margin_left = 14
		s.content_margin_right = 14
		b.add_theme_stylebox_override(d[0], s)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, yazi)
	return b

static func dugme(yazi: String, is_: Callable, tur := "") -> Button:
	var b := Button.new()
	b.text = yazi
	b.custom_minimum_size.y = 42
	b.pressed.connect(is_)
	b.mouse_filter = Control.MOUSE_FILTER_PASS      # listede düğmenin üstünden tutunca liste kaysın
	match tur:
		"ana": boya(b, Color("ffc42e"), Color("17263a"))
		"iyi": boya(b, TURKUAZ, Color("062637"))
		"yesil": boya(b, Color("0b8474"))
		"tehlike": boya(b, Color("a83a40"))
		"secili": boya(b, Color("0f7f79"))
	return b

## Alt satırında açıklama taşıyan geniş düğme.
static func ikili(yazi: String, alt: String, is_: Callable, tur := "") -> Button:
	var b := dugme("", is_, tur)
	b.custom_minimum_size.y = 56
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var koyu := tur in ["ana", "iyi"]
	for x in [baslik(yazi, 20, Color("17263a") if koyu else Color.WHITE), etiket(alt, 13, Color("3a4a5c") if koyu else SOLUK)]:
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(x)
	b.add_child(v)
	return b

static func etiket(yazi: String, boy := 15, renk := Color.WHITE, sar := false) -> Label:
	var l := Label.new()
	l.text = yazi
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", renk)
	if sar:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 60
	return l

static func baslik(yazi: String, boy := 22, renk := Color.WHITE) -> Label:
	var l := etiket(yazi, boy, renk)
	l.add_theme_font_override("font", baslik_font)
	return l

static func cubuk(oran: float, renk := TURKUAZ, boy := 5) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = 1
	p.step = 0
	p.value = oran
	p.custom_minimum_size = Vector2(40, boy)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("fill", kutu(renk, 3, Color.TRANSPARENT, 0))
	return p

static func satir(sol: String, sag: String, renk := ALTIN, sol_renk := Color.WHITE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", kutu(Color("0c2949"), 6, Color.TRANSPARENT, 8))
	var h := HBoxContainer.new()
	var l := baslik(sol, 18, sol_renk)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(baslik(sag, 18, renk))
	p.add_child(h)
	return p

static func esnek(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

static func kutudaki(ekle: Array, dikey := true) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if dikey else HBoxContainer.new()
	for x in ekle: b.add_child(x)
	return b
