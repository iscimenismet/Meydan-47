class_name Tema
## Renk paleti ve arayüz yapı taşları.

const ARKA := Color("#15191f")
const PANEL := Color("#242a32")
const VURGU := Color("#f5a623")
const METIN := Color("#f5f5f5")
const SOLUK := Color("#a9b1bc")
const BILGI := Color("#4c9aff")

static func iyi() -> Color:
	return Color("#4c9aff") if Oyun.d.ayarlar.renk_korlugu else Color("#38c978")

static func kotu() -> Color:
	return Color("#f5a623") if Oyun.d.ayarlar.renk_korlugu else Color("#e65353")

static func boy(n: int) -> int:
	return int(n * float(Oyun.d.ayarlar.yazi))

static func kutu(renk: Color, r: int = 22, ic: int = 22, kenar: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = renk
	s.set_corner_radius_all(r)
	s.set_content_margin_all(ic)
	if kenar.a > 0:
		s.border_color = kenar
		s.set_border_width_all(3)
	return s

static func tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = boy(36)
	t.set_color("font_color", "Label", METIN)
	for tip in ["Button", "OptionButton"]:
		t.set_stylebox("normal", tip, kutu(Color("#323a45"), 22, 18))
		t.set_stylebox("hover", tip, kutu(Color("#3b4552"), 22, 18))
		t.set_stylebox("pressed", tip, kutu(Color("#1d232b"), 22, 18, VURGU))
		t.set_stylebox("disabled", tip, kutu(Color(0.16, 0.18, 0.21, 0.8), 22, 18))
		t.set_stylebox("focus", tip, StyleBoxEmpty.new())
		t.set_color("font_color", tip, METIN)
		t.set_color("font_disabled_color", tip, Color(1, 1, 1, 0.3))
	t.set_stylebox("panel", "PanelContainer", kutu(Color(PANEL, 0.95), 28, 26))
	t.set_stylebox("normal", "LineEdit", kutu(Color("#101317"), 16, 20, Color("#3b4552")))
	t.set_stylebox("background", "ProgressBar", kutu(Color("#101317"), 10, 0))
	t.set_stylebox("fill", "ProgressBar", kutu(VURGU, 10, 0))
	return t

static func yazi(ust: Node, metin: String, boyut: int = 36, renk: Color = METIN, orta: bool = false) -> Label:
	var l := Label.new()
	l.text = metin
	l.add_theme_font_size_override("font_size", boy(boyut))
	l.add_theme_color_override("font_color", renk)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if orta:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ust.add_child(l)
	return l

static func dugme(ust: Node, metin: String, islem: Callable, vurgulu: bool = false, boyut: int = 36, yuk: int = 112) -> Button:
	var b := Button.new()
	b.text = metin
	b.custom_minimum_size = Vector2(0, yuk)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", boy(boyut))
	b.clip_text = true
	# Listeleri parmakla kaydırırken düğmeye takılmasın.
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	if vurgulu:
		b.add_theme_stylebox_override("normal", kutu(VURGU, 22, 18))
		b.add_theme_stylebox_override("hover", kutu(VURGU.lightened(0.1), 22, 18))
		b.add_theme_stylebox_override("pressed", kutu(VURGU.darkened(0.2), 22, 18))
		for r in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(r, ARKA)
	b.pressed.connect(func():
		Ses.cal("tik")
		islem.call())
	ust.add_child(b)
	return b

static func satir(ust: Node, ara: int = 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", ara)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	ust.add_child(h)
	return h

static func sutun(ust: Node, ara: int = 16) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", ara)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	ust.add_child(v)
	return v

static func panel(ust: Node, renk: Color = Color(PANEL, 0.95), kenar: Color = Color.TRANSPARENT) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", kutu(renk, 28, 26, kenar))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	ust.add_child(p)
	return sutun(p, 12)
