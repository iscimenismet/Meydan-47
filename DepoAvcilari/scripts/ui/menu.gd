extends Ekran

var _t := 0.0
var _liste: VBoxContainer

func kur() -> void:
	var d := DukkanSahnesi.new()
	dunya.add_child(d)
	d.kur(Oyun.d.envanter, int(Oyun.d.ayarlar.grafik), true)
	kamera_kur(Vector3(0.8, 2.0, 7.6), Vector3(0, 1.4, -0.8), 54)
	_ana_menu()

func _process(dt: float) -> void:
	_t += dt
	if kamera and not Oyun.d.ayarlar.az_animasyon:
		kamera.position.x = sin(_t * 0.16) * 1.5
		kamera.look_at(Vector3(0, 1.4, -0.8))

func _temizle() -> void:
	for c in icerik.get_children():
		c.queue_free()
	for c in kok.get_children():
		if c != icerik:
			c.queue_free()

func _ana_menu() -> void:
	_temizle()
	var ust := bolge(false, 40)
	var logo := TextureRect.new()
	logo.texture = load("res://depo_v1/marka/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 520)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ust.add_child(logo)
	var v := bolge(true, 60)
	if Oyun.d.basladi:
		var b := Tema.dugme(v, "Devam Et", func(): ana.devam(), true, 44, 130)
		b.name = "devam"
	var y := Tema.dugme(v, "Yeni Oyun", _yeni, not Oyun.d.basladi, 40, 120)
	y.name = "yeni"
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(g)
	for s in [["Günlük Görevler", _gorevler], ["Başarımlar", _basarimlar], ["Koleksiyon", _koleksiyon],
			["İstatistikler", _istatistik], ["Ayarlar", _ayarlar], ["Kayıt Yönetimi", _kayit]]:
		var b := Tema.dugme(g, s[0], s[1], false, 34, 108)
		b.name = s[0]

func _yeni() -> void:
	_temizle()
	var v := sayfa("Yeni Oyun", _ana_menu)
	Tema.yazi(v, "Adın", 34, Tema.SOLUK)
	var ad := LineEdit.new()
	ad.placeholder_text = "Avcı"
	ad.max_length = 18
	v.add_child(ad)
	Tema.yazi(v, "Dükkânının adı", 34, Tema.SOLUK)
	var dk := LineEdit.new()
	dk.placeholder_text = "Bereket Eskicilik"
	dk.max_length = 22
	v.add_child(dk)
	Tema.yazi(v, "Dükkân rengi", 34, Tema.SOLUK)
	var sec := OptionButton.new()
	for s in ["Küf yeşili", "Tarçın", "Gök mavisi", "Gül kurusu"]:
		sec.add_item(s)
	sec.custom_minimum_size.y = 110
	v.add_child(sec)
	var basla := func():
		Oyun.yeni_oyun(ad.text, dk.text, sec.selected)
		ana.git("giris")
	var b := Tema.dugme(v, "Başla", func():
		if Oyun.kayit_var():
			onayla("Mevcut kaydın üzerine yazılacak. İlerlemen silinecek. Emin misin?", basla, "Sil ve başla")
		else:
			basla.call(), true, 42, 130)
	b.name = "basla"

func _gorevler() -> void:
	_temizle()
	var v := sayfa("Günlük Görevler", _ana_menu)
	if Oyun.d.gorevler.is_empty():
		Tema.yazi(v, "Görevler yeni oyunla birlikte gelir.", 36, Tema.SOLUK)
	for g in Oyun.d.gorevler:
		var t: Array = Oyun.GOREVLER[g.id]
		var p := Tema.panel(v)
		Tema.yazi(p, t[0] + ("  (tamam)" if g.bitti else ""), 40, Tema.iyi() if g.bitti else Tema.METIN)
		Tema.yazi(p, "%d / %d   •   Ödül: %s" % [mini(g.sayi, t[1]), t[1], Veri.tl(t[2])], 32, Tema.SOLUK)

func _basarimlar() -> void:
	_temizle()
	var v := sayfa("Başarımlar (%d/%d)" % [Oyun.d.basarim.size(), Oyun.BASARIMLAR.size()], _ana_menu)
	for id in Oyun.BASARIMLAR:
		var var_mi: bool = Oyun.d.basarim.has(id)
		var p := Tema.panel(v)
		Tema.yazi(p, Oyun.BASARIMLAR[id][0] + ("  (kazanıldı)" if var_mi else ""), 40, Tema.VURGU if var_mi else Tema.SOLUK)
		Tema.yazi(p, Oyun.BASARIMLAR[id][1], 30, Tema.SOLUK)

func _koleksiyon() -> void:
	_temizle()
	var v := sayfa("Koleksiyon (%d)" % Oyun.d.koleksiyon.size(), _ana_menu)
	if Oyun.d.koleksiyon.is_empty():
		Tema.yazi(v, "Henüz parça yok. Envanterde bir eşyayı açıp “Koleksiyona ekle” de.", 36, Tema.SOLUK)
	for o in Oyun.d.koleksiyon:
		var e := Veri.esya(o.tip)
		var p := Tema.panel(v)
		Tema.yazi(p, e.ad, 40, Color(Veri.denge().nadirlik_renk[int(e.nadir)]))
		Tema.yazi(p, "%s  •  %s" % [Veri.kat_ad(e.kat), Ekonomi.kondisyon_ad(o.kon)], 30, Tema.SOLUK)

func _istatistik() -> void:
	_temizle()
	var v := sayfa("İstatistikler", _ana_menu)
	var i: Dictionary = Oyun.d.istat
	for s in [["Gün", Oyun.d.gun], ["Seviye", Oyun.seviye()], ["İtibar", Oyun.d.itibar], ["Satın alınan depo", i.depo], ["Açılan kutu", i.kutu],
			["Satılan eşya", i.satis], ["Toplam satış", Veri.tl(i.gelir)], ["En yüksek depo kârı", Veri.tl(i.en_kar)],
			["En büyük depo zararı", Veri.tl(-i.en_zarar)], ["İlk depo", i.ilk_depo if i.ilk_depo != "" else "-"],
			["En değerli buluntu", "%s (%s)" % [i.en_degerli, Veri.tl(i.en_degerli_tl)] if i.en_degerli != "" else "-"]]:
		var h := Tema.satir(Tema.panel(v))
		Tema.yazi(h, s[0], 34, Tema.SOLUK)
		Tema.yazi(h, str(s[1]), 34).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _ayarlar() -> void:
	_temizle()
	var v := sayfa("Ayarlar", _ana_menu)
	var a: Dictionary = Oyun.d.ayarlar
	var degis := func(k: String, deger):
		a[k] = deger
		Oyun.kaydet()
		ana.grafik()
		kok.theme = Tema.tema()
		_ayarlar()
	var adlar := ["Düşük", "Orta", "Yüksek", "Ultra"]
	Tema.dugme(v, "Grafik: " + adlar[a.grafik], func(): degis.call("grafik", (int(a.grafik) + 1) % 4))
	Tema.dugme(v, "Konuşma sesi: %%%d" % int(a.ses * 100), func(): degis.call("ses", fmod(snappedf(a.ses, 0.25) + 0.25, 1.25)))
	Tema.dugme(v, "Efekt sesi: %%%d" % int(a.efekt * 100), func(): degis.call("efekt", fmod(snappedf(a.efekt, 0.25) + 0.25, 1.25)))
	Tema.dugme(v, "Yazı boyutu: " + ("Normal" if a.yazi <= 1.0 else "Büyük"), func(): degis.call("yazi", 1.15 if a.yazi <= 1.0 else 1.0))
	Tema.dugme(v, "Animasyonu azalt: " + ("Açık" if a.az_animasyon else "Kapalı"), func(): degis.call("az_animasyon", not a.az_animasyon))
	Tema.dugme(v, "Renk körlüğü görünümü: " + ("Açık" if a.renk_korlugu else "Kapalı"), func(): degis.call("renk_korlugu", not a.renk_korlugu))
	Tema.dugme(v, "Kemal Usta ipuçları: " + ("Açık" if Oyun.d.egitim else "Kapalı"), func():
		Oyun.d.egitim = not Oyun.d.egitim
		Oyun.kaydet()
		_ayarlar())

func _kayit() -> void:
	_temizle()
	var v := sayfa("Kayıt Yönetimi", _ana_menu)
	Tema.yazi(v, "Oyun her önemli işlemde kendiliğinden kaydedilir. Bir de yedek tutulur.", 34, Tema.SOLUK)
	Tema.dugme(v, "Şimdi kaydet", func(): ana.bildir("Kaydedildi." if Oyun.kaydet() else "Kaydedilecek oyun yok.", "bilgi"), true)
	Tema.dugme(v, "Kaydı sil", func(): onayla("Kayıt ve yedeği kalıcı olarak silinecek.", func():
		Oyun.sil()
		_ana_menu(), "Sil"))
