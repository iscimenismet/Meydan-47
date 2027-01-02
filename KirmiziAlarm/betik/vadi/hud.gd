extends CanvasLayer
## Maç arayüzü. Düğmeler elle çizilir: bir parmak yürürken diğeri ateş edebilsin.

const Mac := preload("res://betik/vadi/mac.gd")

var oyun: Node3D
var _c: Control
var _panel: PanelContainer
var _ic: VBoxContainer
var _panel_ad := ""
var _yazi := ""
var _yazi_t := 0.0
var _dugmeler: Array = []        # {r, kod, yazi, tut, renk}
var _parmak := {}                # parmak -> {tur, kod, bas, son}
var _hasar_t := 0.0
var _hasar_yon := Vector3.ZERO
var _joy_bas := Vector2.ZERO
var _joy_var := false

func _ready() -> void:
	_c = Control.new()
	_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_ciz)
	add_child(_c)
	_panel = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.08, 0.09, 0.95)
	st.set_corner_radius_all(10)
	st.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", st)
	_ic = VBoxContainer.new()
	_ic.custom_minimum_size.x = 380
	_panel.add_child(_ic)
	_panel.hide()
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(orta)
	orta.add_child(_panel)

func soyle(metin: String, sure := 3.5) -> void:
	_yazi = metin
	_yazi_t = sure

func hasar_goster(kaynak: Vector3) -> void:
	_hasar_t = 0.8
	_hasar_yon = kaynak

func guncelle(dt: float) -> void:
	_yazi_t -= dt
	_hasar_t -= dt
	if oyun.oyuncu.dustu and not oyun.bitti and _panel_ad == "":
		_dusme_paneli()
	elif _panel_ad == "dusme" and not oyun.oyuncu.dustu:
		_kapat()
	_dugmeleri_kur()
	_c.queue_redraw()

# --- düğmeler ---

func _ekle(r: Rect2, kod: String, yazi: String, tut := false, renk := Color(0.10, 0.17, 0.19, 0.82)) -> void:
	_dugmeler.append({"r": r, "kod": kod, "yazi": yazi, "tut": tut, "renk": renk})

func _dugmeleri_kur() -> void:
	_dugmeler = []
	var e := _c.size
	if _panel.visible or oyun.bitti:
		return
	if oyun.giris_t > 0.0:
		_ekle(Rect2(e.x - 130, e.y - 70, 110, 50), "gec", "GEÇ")
		return
	var sag := e.x - 20.0
	var alt := e.y - 14.0
	_ekle(Rect2(e.x - 56, 112, 40, 36), "durdur", "II")
	if oyun.komut:
		_ekle(Rect2(sag - 104, alt - 52, 104, 52), "komut", "SAHAYA DÖN")
		var x := sag - 214.0
		if oyun.onizleme >= 0:
			_ekle(Rect2(x, alt - 52, 100, 52), "kur", "SİLAH KUR", false, Color(0.15, 0.4, 0.2, 0.9))
			_ekle(Rect2(x - 88, alt - 52, 80, 52), "iptal", "İPTAL")
		elif oyun.secili != "":
			var l := [["yardim", "YARDIM"], ["kaide", "SİLAHA"], ["git", "KONUMA"], ["takip", "TAKİP"], ["toplan", "GERİ ÇAĞIR"]]
			for i in l.size():
				var secik: bool = oyun.bekleyen_emir == l[i][0]
				_ekle(Rect2(sag - 104 - 84 * (i + 1), alt - 52, 80, 52), l[i][0], l[i][1], false,
					Color(0.5, 0.38, 0.1, 0.95) if secik else Color(0.10, 0.17, 0.19, 0.82))
		elif oyun.mac.s.stage == "break" and oyun.mac.s.hp < 100 and oyun.mac.s.repairs > 0:
			_ekle(Rect2(x, alt - 52, 100, 52), "onar", "RÖLE ONAR (%d)" % oyun.mac.s.repairs)
		var i := 0
		for id in oyun.dostlar:
			var a: Node3D = oyun.dostlar[id]
			if a == oyun.oyuncu:
				continue
			_ekle(Rect2(16 + (i % 2) * 118, 118 + (i / 2) * 38, 114, 34), "sec:" + id, a.ad, false,
				Color(0.5, 0.38, 0.1, 0.95) if id == oyun.secili else Color(0.10, 0.17, 0.19, 0.75))
			i += 1
	else:
		var et: Array = oyun.etkilesim()
		_ekle(Rect2(sag - 78, alt - 78, 78, 78), "ates", "ATEŞ", true, Color(0.45, 0.12, 0.1, 0.85))
		if not et.is_empty():
			_ekle(Rect2(sag - 78 - 138, alt - 56, 130, 56), "eylem", et[1], et[0] in ["kaldir", "yedek"], Color(0.14, 0.32, 0.4, 0.92))
		if oyun.surulen:
			_ekle(Rect2(sag - 78, alt - 142, 78, 56), "fren", "FREN", true)
		elif oyun.kaidede < 0:
			_ekle(Rect2(sag - 78, alt - 138, 78, 52), "comel", "KALK" if oyun.comel else "ÇÖMEL")
		_ekle(Rect2(sag - 78 - 88, alt - 120, 80, 56), "komut", "KOMUT")
		_ekle(Rect2(sag - 78 - 176, alt - 120, 80, 56), "telsiz",
			"TELSİZ" if not oyun.mac.s.called else ("%d sn" % int(ceil(oyun.mac.s.eta)) if oyun.mac.s.eta != null else "KULLANILDI"))

func _bas(kod: String) -> void:
	if kod.begins_with("sec:"):
		oyun.sec(kod.substr(4))
		return
	match kod:
		"gec": oyun.gec()
		"durdur": oyun.duraklat()
		"komut": oyun.komut_degistir()
		"telsiz": oyun.takviye_iste()
		"eylem": oyun.eylem_basili = true; oyun.eylem()
		"ates": oyun.ates_basili = true
		"fren": oyun.fren_basili = true
		"comel": oyun.comel = not oyun.comel
		"kur": oyun.kurulum_onayla()
		"iptal": oyun.iptal_onizleme()
		"onar": oyun.onar()
		"toplan", "takip", "yardim":
			oyun.bekleyen_emir = ""
			oyun.emir_ver(oyun.secili, kod)
		"git", "kaide":
			oyun.bekleyen_emir = kod
			soyle("Haritada bir %s dokun." % ("noktaya" if kod == "git" else "kurulu silaha"))

func _birak(kod: String) -> void:
	match kod:
		"eylem": oyun.eylem_basili = false
		"ates": oyun.ates_basili = false
		"fren": oyun.fren_basili = false

func _input(o: InputEvent) -> void:
	if _panel.visible:
		return
	if o is InputEventScreenTouch:
		if o.pressed:
			for d in _dugmeler:
				if d.r.grow(3).has_point(o.position):
					_parmak[o.index] = {"tur": "dugme", "kod": d.kod}
					_bas(d.kod)
					return
			var yuruyor: bool = _parmak.values().any(func(p): return p.tur == "joy")
			if not oyun.komut and not yuruyor and o.position.x < _c.size.x * 0.4:
				_parmak[o.index] = {"tur": "joy"}
				_joy_bas = o.position
				_joy_var = true
			else:
				_parmak[o.index] = {"tur": "bak", "bas": o.position}
		else:
			var p = _parmak.get(o.index)
			_parmak.erase(o.index)
			if p == null:
				return
			if p.tur == "dugme":
				_birak(p.kod)
			elif p.tur == "joy":
				oyun.joy = Vector2.ZERO
				_joy_var = false
			elif oyun.komut and o.position.distance_to(p.bas) < 12.0:
				var q: Vector2 = oyun.yere_izdus(o.position)
				if q != Vector2.INF:
					oyun.yere_dokun(q)
	elif o is InputEventScreenDrag:
		var p = _parmak.get(o.index)
		if p == null:
			return
		if p.tur == "joy":
			oyun.joy = ((o.position - _joy_bas) / 55.0).limit_length(1.0)
		elif p.tur == "bak":
			oyun.kaydir(o.relative)

# --- çizim ---

func _metin(p: Vector2, s: String, boy := 14, renk := Color.WHITE, hiza := HORIZONTAL_ALIGNMENT_LEFT, en := -1.0) -> void:
	var f := _c.get_theme_default_font()
	_c.draw_string_outline(f, p, s, hiza, en, boy, 5, Color(0, 0, 0, 0.75))
	_c.draw_string(f, p, s, hiza, en, boy, renk)

func _ciz() -> void:
	var e := _c.size
	var s: Dictionary = oyun.mac.s
	if oyun.alarm_t > 0.0 and int(oyun.alarm_t * 3) % 2 == 0:
		_c.draw_rect(Rect2(Vector2.ZERO, e), Color(1, 0.1, 0.05, 0.9), false, 8.0)
	if _hasar_t > 0.0:
		var yon: Vector3 = oyun.kamera.global_transform.affine_inverse() * _hasar_yon
		var aci := atan2(yon.x, -yon.z)
		_c.draw_arc(e / 2, 90, aci - PI / 2 - 0.35, aci - PI / 2 + 0.35, 16, Color(1, 0.15, 0.1, _hasar_t), 10.0)
		_c.draw_rect(Rect2(Vector2.ZERO, e), Color(1, 0, 0, 0.18 * _hasar_t))
	if oyun.giris_t <= 0.0:
		# durum: dalga, röle, takım, takviye
		var asama: String = {"prepare": "HAZIRLIK", "break": "ARA", "wave": "DALGA", "won": "KAZANDIN", "lost": "KAYBETTİN"}[s.stage]
		var ust := "%s %d sn" % [asama, int(ceil(s.left))] if s.stage in ["prepare", "break"] else \
			"%s %d/3 • %d rakip" % [asama, s.wave, s.live.size() + Mac.AYAR.waves[maxi(0, s.wave - 1)].count - s.sent]
		_metin(Vector2(16, 26), ust, 19, Color(1.0, 0.85, 0.45))
		_metin(Vector2(16, 46), "Kalan dalga: %d" % (3 - s.wave + (1 if s.stage == "wave" else 0)), 13)
		_c.draw_rect(Rect2(16, 54, 200, 14), Color(0, 0, 0, 0.6))
		var renk := Color(0.3, 0.85, 0.45) if s.hp > 55 else (Color(0.95, 0.7, 0.2) if s.hp > 25 else Color(0.95, 0.25, 0.2))
		_c.draw_rect(Rect2(16, 54, 2.0 * s.hp, 14), renk)
		_metin(Vector2(22, 66), "RÖLE %%%d   onarım %d" % [s.hp, s.repairs], 12)
		var x := 16.0
		for id in oyun.dostlar:
			if id == "K":
				continue
			var a: Node3D = oyun.dostlar[id]
			_c.draw_circle(Vector2(x + 6, 82), 5.5, Color(0.9, 0.25, 0.2) if a.dustu else Color(0.4, 1.0, 0.6).darkened(1.0 - clampf(a.can / 100.0, 0.35, 1.0)))
			x += 15
		var takviye: String = "takviye hazır" if not s.called else ("takviye %d sn" % int(ceil(s.eta)) if s.eta != null else "takviye geldi")
		_metin(Vector2(16, 104), takviye, 12, Color(0.75, 0.85, 0.9))
		_harita(Rect2(e.x - 146, 10, 130, 96))
		if s.wave == 3 and s.stage == "wave":
			_c.draw_rect(Rect2(e.x / 2 - 80, 40, 160, 7), Color(0, 0, 0, 0.6))
			_c.draw_rect(Rect2(e.x / 2 - 80, 40, 160 * oyun.baglanti, 7), Color(0.35, 0.7, 1.0))
			_metin(Vector2(e.x / 2 - 80, 60), "TELSİZ BAĞLANTISI", 10)
		if oyun.enerji.kesik:
			_metin(Vector2(0, 28), "ENERJİ KESİK  %d%%" % int(oyun.enerji.yedek / 3.0 * 100), 15, Color(1, 0.5, 0.3), HORIZONTAL_ALIGNMENT_CENTER, e.x)
		if not oyun.komut and not oyun.oyuncu.dustu:
			_c.draw_rect(Rect2(e.x / 2 - 50, e.y - 12, 100, 6), Color(0, 0, 0, 0.6))
			_c.draw_rect(Rect2(e.x / 2 - 50, e.y - 12, oyun.oyuncu.can, 6), Color(0.9, 0.9, 0.9))
			if oyun.ates_basili:
				_c.draw_arc(e / 2 + Vector2(0, -20), 7, 0, TAU, 20, Color(1, 1, 1, 0.8), 1.5)
		if oyun.komut:
			_platformlar()
		if oyun.mac.s.eta != null:
			_isaretci(Vector3(0, 2, 40) if oyun.takviye_arac == null or not oyun.takviye_arac.visible else oyun.takviye_arac.position + Vector3(0, 4, 0),
				"TAKVİYE %d sn" % int(ceil(oyun.mac.s.eta)))
		if oyun.egitim >= 0 and oyun.egitim < oyun.EGITIM.size():
			_metin(Vector2(0, 26.0 if oyun.komut else 112.0), "İPUCU: " + oyun.EGITIM[oyun.egitim], 14, Color(0.6, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, e.x)
	if _yazi_t > 0.0:
		var y := e.y - 30.0 if oyun.giris_t > 0.0 else (46.0 if oyun.komut else 90.0)
		_metin(Vector2(230 if oyun.giris_t <= 0.0 else 20.0, y), _yazi, 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, e.x - (400 if oyun.giris_t <= 0.0 else 180))
	if _joy_var:
		_c.draw_arc(_joy_bas, 55, 0, TAU, 40, Color(1, 1, 1, 0.45), 2.0)
		_c.draw_circle(_joy_bas + oyun.joy * 55, 22, Color(1, 1, 1, 0.5))
	for d in _dugmeler:
		var basili: bool = _parmak.values().any(func(p): return p.tur == "dugme" and p.kod == d.kod)
		_c.draw_rect(d.r, d.renk.lightened(0.25) if basili else d.renk)
		_c.draw_rect(d.r, Color(1, 1, 1, 0.25), false, 1.0)
		var boy := 13 if d.yazi.length() < 12 else 11
		_metin(Vector2(d.r.position.x, d.r.get_center().y + boy * 0.35), d.yazi, boy, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, d.r.size.x)

func _isaretci(yer: Vector3, yazi: String) -> void:
	var e := _c.size
	var k: Camera3D = oyun.kamera
	var p := k.unproject_position(yer)
	if k.is_position_behind(yer):
		p = Vector2(e.x - p.x, e.y)
	p = p.clamp(Vector2(90, 130), e - Vector2(90, 150))
	_c.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -10), p + Vector2(8, -10), p + Vector2(0, 2)]), Color(0.4, 0.8, 1.0))
	_metin(p + Vector2(-50, -16), yazi, 12, Color(0.6, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 100)

func _platformlar() -> void:
	var k: Camera3D = oyun.kamera
	for i in 4:
		var q: Vector3 = oyun.pad_yeri(i)
		if k.is_position_behind(q):
			continue
		var p := k.unproject_position(q)
		var durum: String = oyun.pad_durumu(i)
		var renk: Color = {"bos": Color(0.35, 1.0, 0.45) if oyun.kurulabilir(i) else Color(0.6, 0.6, 0.6),
			"yolda": Color(1.0, 0.8, 0.3), "insa": Color(1.0, 0.8, 0.3), "hazir": Color(0.4, 0.8, 1.0)}[durum]
		_c.draw_arc(p, 20, 0, TAU, 32, renk, 2.5)
		if durum == "insa":
			_c.draw_arc(p, 26, -PI / 2, -PI / 2 + TAU * (1.0 - oyun.mac.s.pads[i].timer / Mac.AYAR.install), 32, renk, 5.0)
		var yazi: String = {"bos": "BOŞ", "yolda": "asker yolda (iptal: dokun)", "insa": "kuruluyor", "hazir": "SİLAH"}[durum]
		if durum == "hazir" and oyun.mac.s.pads[i].operator == null and oyun.kaidede != i:
			yazi = "SİLAH BOŞ"
		_metin(p + Vector2(-80, 38), yazi, 11, renk, HORIZONTAL_ALIGNMENT_CENTER, 160)
	for a in oyun.dusmanlar.values():
		if not a.dustu and not k.is_position_behind(a.position):
			var p := k.unproject_position(a.position)
			_c.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -8), p + Vector2(6, -8), p + Vector2(0, 3)]), Color(1.0, 0.25, 0.2))
	for a in oyun.dostlar.values():
		if not k.is_position_behind(a.position):
			var p := k.unproject_position(a.position)
			_c.draw_circle(p, 4.5, Color(0, 0, 0, 0.7))
			_c.draw_circle(p, 3.2, Color.WHITE if a == oyun.oyuncu else (Color(0.95, 0.25, 0.2) if a.dustu else (Color(1.0, 0.8, 0.2) if a.id == oyun.secili else Color(0.2, 0.9, 0.5))))
	for id in oyun.dostlar:
		var a: Node3D = oyun.dostlar[id]
		if a != oyun.oyuncu and id == oyun.secili:
			var p := k.unproject_position(a.position + Vector3(0, 2.6, 0))
			_metin(p + Vector2(-90, -14), "%s • %d can • %s" % [a.ad, int(a.can), a.gorev], 12, Color(1, 0.9, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 180)

func _harita(r: Rect2) -> void:
	_c.draw_rect(r, Color(0.03, 0.06, 0.07, 0.75))
	var n := func(p: Vector2) -> Vector2: return r.get_center() + Vector2(clampf(p.x, -50, 50) * r.size.x / 100.0, clampf(p.y, -50, 50) * r.size.y / 100.0)
	_c.draw_rect(Rect2(n.call(Vector2(-42, -36)), n.call(Vector2(42, 36)) - n.call(Vector2(-42, -36))), Color(0.6, 0.65, 0.6, 0.7), false, 1.0)
	var role: Array = Mac.AYAR.relay
	_c.draw_rect(Rect2(n.call(Vector2(role[0], role[1])) - Vector2(3, 3), Vector2(6, 6)), Color(1.0, 0.85, 0.3))
	for i in 4:
		if oyun.mac.s.pads[i] != null:
			var q: Array = Mac.AYAR.pads[i]
			_c.draw_arc(n.call(Vector2(q[0], q[1])), 4, 0, TAU, 12, Color(0.4, 0.8, 1.0), 1.5)
	for a in oyun.dostlar.values():
		_c.draw_circle(n.call(a.nokta()), 2.6, Color(0.9, 0.3, 0.25) if a.dustu else Color(0.4, 1.0, 0.6))
	for d in oyun.dusmanlar.values():
		if not d.dustu:
			var p: Vector2 = n.call(d.nokta())
			_c.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, -2), p + Vector2(3, -2), p + Vector2(0, 3.5)]), Color(1.0, 0.35, 0.25))
	var o: Vector2 = n.call(oyun.oyuncu.nokta())
	_c.draw_arc(o, 4.5, 0, TAU, 12, Color.WHITE, 1.5)

# --- paneller ---

func _ac(ad: String, satirlar: Array, dugmeler: Array) -> void:
	_panel_ad = ad
	_parmak = {}
	oyun.joy = Vector2.ZERO
	oyun.ates_basili = false
	oyun.eylem_basili = false
	oyun.fren_basili = false
	_joy_var = false
	for x in _ic.get_children():
		_ic.remove_child(x)
		x.queue_free()
	for i in satirlar.size():
		var l := Label.new()
		l.text = satirlar[i]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 22 if i == 0 else 14)
		_ic.add_child(l)
	for d in dugmeler:
		var b := Button.new()
		b.text = d[0]
		b.custom_minimum_size.y = 46
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(d[1])
		_ic.add_child(b)
	_panel.reset_size()
	_panel.show()

func _kapat() -> void:
	_panel_ad = ""
	_panel.hide()

func duraklat_goster() -> void:
	_ac("durak", ["DURAKLATILDI", "Süre işlemiyor. Maç kaydedildi."], [
		["DEVAM", func(): _kapat(); oyun.surdur()],
		["ANA MENÜ", oyun.menuye]])

func _dusme_paneli() -> void:
	var l: Array = []
	var aday: Node3D = null
	for a in oyun.dostlar.values():
		if a != oyun.oyuncu and not a.dustu and (aday == null or a.nokta().distance_to(oyun.oyuncu.nokta()) < aday.nokta().distance_to(oyun.oyuncu.nokta())):
			aday = a
	if aday:
		l.append(["%s OLARAK DEVAM ET" % aday.ad.to_upper(), func(): oyun.dusunce_gec(aday.id); _kapat()])
	l.append(["KURTARILMAYI BEKLE", func(): oyun.dusunce_bekle(); _panel.hide()])
	_ac("dusme", ["YERE DÜŞTÜN", "Maç sürüyor. Seçmezsen birkaç saniyede ayağa kaldırılırsın."], l)

func sonuc_goster(r: Dictionary) -> void:
	var takviye := "kullanılmadı" if r.takviye < 0 else "%d:%02d anında istendi" % [int(r.takviye) / 60, int(r.takviye) % 60]
	_ac("sonuc", ["RÖLE AYAKTA — KAZANDIN" if r.kazandi else "RÖLE DÜŞTÜ",
		"Röle: %%%d    Tamamlanan dalga: %d/3" % [r.role, r.dalga],
		"Takım: %d/%d ayakta" % [r.ayakta, r.toplam], "Takviye: " + takviye], [
		["YENİDEN DENE", oyun.yeniden], ["ANA MENÜ", oyun.menuye]])
