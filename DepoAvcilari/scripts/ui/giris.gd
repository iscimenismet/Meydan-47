extends Ekran
## Açılış: 08.00, kepenk kalkar, Kemal Usta arar.

var _satirlar := ["kemal_01", "kemal_02", "kemal_03"]
var _i := -1
var _alt: Label
var _kalan := 2.6
var _kepenk: Array = []

func kur() -> void:
	var d := DukkanSahnesi.new()
	dunya.add_child(d)
	d.kur([], int(Oyun.d.ayarlar.grafik), true)
	kamera_kur(Vector3(0.6, 1.9, 7.4), Vector3(0, 1.55, -1.0), 54)
	for i in 14:
		var k := Node3D.new()
		k.position = Vector3(0, 0.1 + i * 0.2, 0.12)
		dunya.add_child(k)
		Modeller.kutu(k, Vector3(4.9, 0.19, 0.04), Modeller.mat("#6b7c86", 0.4, 0.55, "pas", 1.2), Vector3.ZERO)
		_kepenk.append(k)
	Ses.cal("kepenk")
	var t := create_tween()
	t.tween_method(_kaldir, 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(kamera, "position", Vector3(-0.6, 1.75, 6.2), 9.0).set_trans(Tween.TRANS_SINE)
	var ust := bolge(false)
	var p := Tema.panel(ust, Color(0, 0, 0, 0.45))
	Tema.yazi(p, "SABAH 08.00", 56, Tema.VURGU, true)
	Tema.yazi(p, Oyun.d.dukkan_ad, 38, Tema.METIN, true)
	var alt := bolge(true)
	var q := Tema.panel(alt)
	Tema.yazi(q, "Kemal Usta arıyor…", 30, Tema.SOLUK, true)
	_alt = Tema.yazi(q, "", 40, Tema.METIN, true)
	Tema.dugme(alt, "Geç", _bitir)

func _kaldir(v: float) -> void:
	for i in _kepenk.size():
		var y := 0.1 + i * 0.2 + v * 2.85
		_kepenk[i].position.y = y
		_kepenk[i].visible = y < 2.85

func _process(dt: float) -> void:
	_kalan -= dt
	if _kalan > 0.0:
		return
	_i += 1
	if _i >= _satirlar.size():
		_kalan = 999.0
		_bitir()
		return
	Ses.soyle(_satirlar[_i])
	_alt.text = "“%s”" % Veri.replik(_satirlar[_i])
	_kalan = [4.0, 3.1, 3.8][_i]

func _bitir() -> void:
	ana.git("ilanlar")
