extends Node
## Ekran yöneticisi: aynı anda tek ekran (3D dünya + arayüz) yaşar.

const EKRANLAR := {
	"menu": "menu", "giris": "giris", "ilanlar": "ilanlar", "muzayede": "muzayede_ekrani", "depo": "depo_ekrani",
	"dukkan": "dukkan_ekrani", "envanter": "envanter", "telefon": "telefon", "gelisim": "gelisim", "sonuc": "sonuc"}

var ekran: Ekran
var ekran_adi := ""
var _bildirimler := VBoxContainer.new()

func _ready() -> void:
	var k := CanvasLayer.new()
	k.layer = 10
	add_child(k)
	_bildirimler.anchor_right = 1.0
	_bildirimler.offset_top = 520
	_bildirimler.offset_left = 90
	_bildirimler.offset_right = -90
	_bildirimler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.add_child(_bildirimler)
	Oyun.bildirim.connect(bildir)
	Oyun.yukle()
	grafik()
	git("menu")

func grafik() -> void:
	Ortam.grafik_uygula(get_viewport(), int(Oyun.d.ayarlar.grafik))

func git(ad: String, arg = null) -> void:
	if ekran:
		ekran.queue_free()
		remove_child(ekran)
	Ses.sus()
	for c in _bildirimler.get_children():
		c.queue_free()
	ekran_adi = ad
	ekran = load("res://scripts/ui/%s.gd" % EKRANLAR[ad]).new()
	ekran.ana = self
	ekran.set_meta("arg", arg)
	add_child(ekran)

## Kaldığı yerden devam: yarım artırma ya da boşaltma varsa oraya döner.
func devam() -> void:
	if not Oyun.d.aktif.is_empty():
		git("muzayede" if Oyun.d.aktif.asama == "muzayede" else "depo")
	else:
		git("dukkan")

func bildir(metin: String, tur: String = "bilgi") -> void:
	if _bildirimler.get_child_count() >= 3:
		_bildirimler.get_child(0).free()
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var renk: Color = Tema.iyi() if tur == "iyi" else (Tema.kotu() if tur == "kotu" else Tema.BILGI)
	p.add_theme_stylebox_override("panel", Tema.kutu(Color(Tema.PANEL, 0.97), 22, 20, renk))
	var l := Tema.yazi(p, metin, 32, Tema.METIN, true)
	l.custom_minimum_size.x = 800
	_bildirimler.add_child(p)
	var t := p.create_tween()
	t.tween_interval(2.8)
	t.tween_property(p, "modulate:a", 0.0, 0.4)
	t.tween_callback(p.queue_free)
