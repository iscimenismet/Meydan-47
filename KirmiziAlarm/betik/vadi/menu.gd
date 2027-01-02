extends Control
## Açılış ekranı: tek dokunuşla maça gir.

const Ayar := preload("res://betik/vadi/ayar.gd")
const KAYIT := "user://vadi.json"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var zemin := ColorRect.new()
	zemin.color = Color(0.05, 0.09, 0.10)
	zemin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(zemin)
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(orta)
	var k := VBoxContainer.new()
	k.add_theme_constant_override("separation", 10)
	orta.add_child(k)
	_yazi(k, "KIRMIZI ALARM • VADİ 47", 28)
	_yazi(k, "Röleyi üç dalga boyunca ayakta tut.", 14)
	if FileAccess.file_exists(KAYIT):
		_dugme(k, "DEVAM ET", func(): _mac(true))
	_dugme(k, "MAÇA BAŞLA", func(): _mac(false))
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	k.add_child(alt)
	_dugme(alt, "ÜS YÖNETİMİ (V2)", func(): get_tree().change_scene_to_file("res://ana.tscn"), 180)
	var g := _dugme(alt, "", Callable(), 180)
	var yaz := func(): g.text = "DÜŞÜK GÜÇ: %s" % ("AÇIK" if Ayar.oku().get("dusuk", false) else "KAPALI")
	yaz.call()
	g.pressed.connect(func(): Ayar.yaz("dusuk", not Ayar.oku().get("dusuk", false)); yaz.call())

func _mac(devam: bool) -> void:
	Ayar.devam = devam
	if not devam and FileAccess.file_exists(KAYIT):
		DirAccess.remove_absolute(KAYIT)
	get_tree().change_scene_to_file("res://vadi.tscn")

func _yazi(ust: Node, metin: String, boy: int) -> void:
	var l := Label.new()
	l.text = metin
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", boy)
	ust.add_child(l)

func _dugme(ust: Node, metin: String, is_: Callable, en := 320) -> Button:
	var b := Button.new()
	b.text = metin
	b.custom_minimum_size = Vector2(en, 50)
	b.focus_mode = Control.FOCUS_NONE
	if is_.is_valid():
		b.pressed.connect(is_)
	ust.add_child(b)
	return b
