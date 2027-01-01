extends Ekran

var _v: VBoxContainer
var _sekme := "Mesajlar"

func kur() -> void:
	var s := sayfa("Telefon", func(): ana.git("dukkan"), 170, 1.0)
	alt_menu("telefon")
	var h := Tema.satir(s, 8)
	for ad in ["Mesajlar", "Haberler", "Banka", "Piyasa"]:
		var b := Tema.dugme(h, ad, func():
			_sekme = ad
			_doldur(), false, 30, 96)
		b.name = ad
	_v = Tema.sutun(s, 14)
	_doldur()

func _doldur() -> void:
	for c in _v.get_children():
		_v.remove_child(c)
		c.queue_free()
	match _sekme:
		"Mesajlar":
			for m in Oyun.d.mesajlar:
				var p := Tema.panel(_v)
				Tema.yazi(p, "%s  •  Gün %d" % [m[1], m[0]], 28, Tema.VURGU)
				Tema.yazi(p, m[2], 34)
		"Haberler":
			for n in Oyun.d.haberler:
				var p := Tema.panel(_v)
				Tema.yazi(p, "Gün %d" % n[0], 28, Tema.VURGU)
				Tema.yazi(p, n[1], 34)
		"Banka":
			Tema.yazi(_v, "Bakiye: " + Veri.tl(Oyun.d.para), 48, Tema.VURGU)
			for i in Oyun.d.islemler:
				var h := Tema.satir(Tema.panel(_v))
				Tema.yazi(h, "G%d  %s" % [i[0], i[1]], 28, Tema.SOLUK)
				var l := Tema.yazi(h, ("+" if i[2] > 0 else "") + Veri.tl(i[2]), 32, Tema.iyi() if i[2] > 0 else Tema.kotu())
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				l.size_flags_stretch_ratio = 0.5
		"Piyasa":
			Tema.yazi(_v, "Kategori talebi (100 = normal). Yüksekken sat, düşükken bekle.", 30, Tema.SOLUK)
			for k in Veri.depolar().kategoriler:
				var t: float = Oyun.d.talep.get(k, 1.0)
				var h := Tema.satir(Tema.panel(_v))
				Tema.yazi(h, Veri.kat_ad(k), 34)
				Tema.yazi(h, "%d" % int(t * 100), 36, Tema.iyi() if t > 1.03 else (Tema.kotu() if t < 0.97 else Tema.SOLUK)).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _v.get_child_count() == 0:
		Tema.yazi(_v, "Henüz kayıt yok.", 34, Tema.SOLUK, true)
