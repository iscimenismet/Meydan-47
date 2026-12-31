class_name Kroki
extends Control
## Brifing haritası: telefondaki harita uygulaması gibi açık zemin, caddeler, binalar, nehir, işaret iğnesi.
## Sahadaki gerçek geometriden çizilir; sürüklenir, iki parmakla ya da +/- ile yakınlaşır.
## Güneş alttadır: oyuncunun araçları altta, hedef yukarıdadır (oyun kamerasıyla aynı yön).

signal dokunuldu          # oyuncu haritayı elledi: brifing kendiliğinden geçmesin

const ZEMIN := Color("f2efe9")
const BINA := Color("e3dfd6")
const BINA_CIZGI := Color("c6c0b4")
const YESIL := Color("c3e6b0")
const SU := Color("9cd0f5")
const KASA := Color("d3d0c8")         # yol kenarı
const YAZI := Color("5f6368")
const MAVI := Color("1a73e8")
const KIRMIZI := Color("ea4335")

var s                      # Saha
var durak: Dictionary      # anlatılan durak
var _tur := ""
var _merkez := Vector2.ZERO
var _k := 4.0              # piksel / metre
var _ilk := true
var _parmak := {}          # dokunan parmaklar: no -> yer
var _binalar := []         # [dört köşe]
var _rota := []

func _init(saha, x: Dictionary) -> void:
	s = saha
	durak = x
	_tur = GorevPlani.tur(s)
	var ekran: Vector2 = Engine.get_main_loop().root.get_visible_rect().size
	custom_minimum_size.y = clampf(ekran.y * (.34 if ekran.y > ekran.x else .36), 130, 340)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_merkez = Vector2(0, -4) if x.has("kroki") else x.p
	for ad in s.engel._kutular:
		for b in s.engel._kutular[ad]:
			var boy: Vector2 = b[1]
			# Küçük eşya, ağaç ve park etmiş araç haritada görünmez; bina ve uzun duvar görünür.
			if boy.x * boy.y < 14.0 and maxf(boy.x, boy.y) < 4.5 or maxf(boy.x, boy.y) > 90: continue
			var k := PackedVector2Array()
			for c in [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(.5, .5), Vector2(-.5, .5)]: k.append(b[0] + (boy * c).rotated(b[2]))
			_binalar.append(k)
	# Ekiplerin hedefe gideceği yol, gezinme uygulamasındaki gibi mavi çizilir.
	var arac: Array = s.araclar.filter(func(a): return not a.hava)
	if not arac.is_empty() and _tur != "bina" and s.konvoy == null and not (s.yangin != null and s.yangin.orman):
		var m := Vector2.ZERO
		for a in arac: m += a.p
		m /= arac.size()
		var hedef: Vector2 = s.noktalar[0].p if not s.noktalar.is_empty() else x.p
		if m.distance_to(hedef) > 4: _rota = [m] + s.yol(m, hedef)

func _ekrana(p: Vector2) -> Vector2: return size * .5 + (p - _merkez) * _k

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed: _parmak[e.index] = e.position
		else: _parmak.erase(e.index)
	elif e is InputEventScreenDrag and _parmak.size() >= 2:
		var once := _aralik()
		_parmak[e.index] = e.position
		if once > 1: yakinlas(_aralik() / once)
	elif e is InputEventScreenDrag and _parmak.has(e.index): _parmak[e.index] = e.position
	elif e is InputEventMagnifyGesture: yakinlas(e.factor)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		yakinlas(1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.15)
	elif e is InputEventMouseButton and e.pressed:
		if e.position.x > size.x - 44 and e.position.y > size.y - 82: yakinlas(1.35 if e.position.y < size.y - 44 else 1 / 1.35)
		else: dokunuldu.emit()
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and _parmak.size() < 2:
		_merkez -= e.relative / _k
		dokunuldu.emit()
		queue_redraw()
	accept_event()

func _aralik() -> float:
	var l := _parmak.values()
	return (l[0] as Vector2).distance_to(l[1])

func yakinlas(kat: float) -> void:
	_k = clampf(_k * kat, 1.2, 22.0)
	dokunuldu.emit()
	queue_redraw()

func _yol_ciz(l: Array, en: float, renk := Color.WHITE, kasa := KASA) -> void:
	var p := PackedVector2Array()
	for q in l: p.append(_ekrana(q))
	if p.size() < 2: return
	draw_polyline(p, kasa, en * _k + 2.0, true)
	draw_polyline(p, renk, en * _k, true)

func _yazi(p: Vector2, t: String, boy := 12, renk := YAZI, aci := 0.0) -> void:
	var f := Arayuz.baslik_font
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	draw_set_transform(p, aci, Vector2.ONE)
	draw_string_outline(f, Vector2(-w * .5, boy * .35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 4, Color(1, 1, 1, .95))
	draw_string(f, Vector2(-w * .5, boy * .35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _draw() -> void:
	var orman: bool = s.yangin != null and s.yangin.orman
	if _ilk:
		_ilk = false
		# Açılışta hedef ve çevresi sığar.
		_k = size.x / (26.0 if _tur == "bina" else 130.0 if orman else 80.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color("d8ecc8") if orman else Color("e8e6da") if s._yolda() else ZEMIN)
	var sehir: bool = not orman and (s.konvoy == null or s.konvoy is Miting) and s.sokak == null and s.savunma == null and _tur != "bina"
	if orman: _orman()
	elif s.savunma != null:
		for r in Savunma.YOLLAR: draw_rect(Rect2(_ekrana(r.position), r.size * _k), Color.WHITE)
	elif s.konvoy is Dag: _arazi()
	elif s._yolda():
		if not s.konvoy is Harekat: _otoyol()
	elif sehir or s.sokak != null: _sehir()
	if _tur != "bina":
		for k in _binalar:
			var p := PackedVector2Array()
			for q in k: p.append(_ekrana(q))
			if Geometry2D.triangulate_polygon(p).is_empty(): continue
			draw_colored_polygon(p, BINA)
			p.append(p[0])
			draw_polyline(p, BINA_CIZGI, 1.0)
	else: _bina()
	if _rota.size() > 1: _yol_ciz(_rota, maxf(4.0 / _k, .7), MAVI, Color("1558b0"))
	if _tur != "bina":
		for i in mini(4, s.noktalar.size()):
			var n: Dictionary = s.noktalar[i]
			var q := _ekrana(n.p)
			draw_circle(q, 6, Color.WHITE)
			draw_circle(q, 4, Color("f9ab00"))
			if n.p.distance_to(durak.p) > 2: _yazi(q + Vector2(0, 14), n.ad)
	if s.yangin != null:
		for c in s.yangin.yanan(): draw_circle(_ekrana(c.yer), maxf(5.0, 4.2 * _k), Color(.95, .3, .1, .28))
		for c in s.yangin.yanan(): draw_circle(_ekrana(c.yer), maxf(2.5, 1.3 * _k), Color("f4511e"))
	# Araçlarımız: beyaz halkalı mavi nokta.
	for a in s.araclar:
		if a.hava: continue
		var q := _ekrana(a.p)
		draw_circle(q, 13, Color(MAVI, .18))
		draw_circle(q, 7, Color.WHITE)
		draw_circle(q, 5, MAVI)
	if not durak.has("kroki") or _tur != "bina": _igne(_ekrana(durak.p), durak.ad)
	else: _igne(_ekrana(durak.p), "")
	_cerceve()

## Caddeler sahadaki ızgarayla aynıdır; adalar arasında beyaz yollar, parklar yeşil.
func _sehir() -> void:
	for xi in Saha.CADDE.size() - 1:
		for z in range(-8, 7):
			var x0: float = Saha.CADDE[xi]
			var m := Vector2((x0 + Saha.CADDE[xi + 1]) * .5, z * 18 + 9)
			var c := (xi * 7 + z * 5 + 40) % 7
			var doku := Mekan.ada(s.mekan, m)
			if doku == "park" or doku == "" and (c == 3 or c == 6):
				draw_rect(Rect2(_ekrana(m - Vector2(10, 4.5)), Vector2(20, 9) * _k), YESIL)
	if Mekan.deniz(s.mekan): draw_rect(Rect2(_ekrana(Vector2(-200, -220)), Vector2(400, 190) * _k), SU)
	for x in Saha.CADDE: _yol_ciz([Vector2(x, -144), Vector2(x, 126)], 9.0 if x == 0.0 else 7.0, Color("fde293") if x == 0.0 else Color.WHITE, Color("f2c14e") if x == 0.0 else KASA)
	for z in range(-8, 8): _yol_ciz([Vector2(-118, z * 18), Vector2(118, z * 18)], 6.0)
	if _k > 2.4:
		for x in [-31.75, 0.0, 31.75]: _yazi(_ekrana(Vector2(x, _merkez.y + 14)), "Meydan Caddesi" if x == 0.0 else ("Çarşı Sokak" if x < 0 else "Liman Sokak"), 11, YAZI, -PI / 2)
		for z in [-18.0, 18.0]: _yazi(_ekrana(Vector2(_merkez.x - 16, z)), "47. Cadde" if z < 0 else "Karakol Caddesi", 11)

func _orman() -> void:
	var y = s.yangin
	# Ağaç kümeleri: yeşilin koyu benekleri.
	var rs := RandomNumberGenerator.new()
	rs.seed = 47
	for i in 260:
		var p := Vector2(rs.randf_range(-90, 90), rs.randf_range(-100, -2))
		draw_circle(_ekrana(p), rs.randf_range(1.6, 3.8) * _k, Color("b7dca2"))
	var su := []
	for i in 70:
		var z := 34.0 - i * 2.5
		su.append(Vector2(y.dere_x(z) if y.dereli() else y.nehir_x(z), z))
	_yol_ciz(su, 4.4 if y.dereli() else 7.0, SU, Color("7fbbe8"))
	var l: Array = y.yollar()
	for i in l.size(): _yol_ciz(l[i], 5.0 if i == 0 else 3.0, Color("fde293") if i == 0 else Color.WHITE, Color("f2c14e") if i == 0 else Color("b9b59f"))
	if _k > 2.0:
		_yazi(_ekrana(su[14]), "Dere" if y.dereli() else "Nehir", 12, Color("2f6fa8"), -PI / 2)
		_yazi(_ekrana(Vector2(-26, 4)), "Orman Yolu", 11)
		_yazi(_ekrana(Vector2(-30, -30)), "47. Bölge Ormanı", 13, Color("3c7a34"))

## Konvoy yolu: kuzeye giden geniş sarı şerit.
func _otoyol() -> void:
	var sol := _ekrana(Vector2(-7, _merkez.y)).x
	draw_rect(Rect2(sol - 2, 0, 14.0 * _k + 4, size.y), Color("f2c14e"))
	draw_rect(Rect2(sol, 0, 14.0 * _k, size.y), Color("fde293"))
	var x := _ekrana(Vector2(0, 0)).x
	draw_dashed_line(Vector2(x, 0), Vector2(x, size.y), Color.WHITE, 2.0, 10.0)
	_yazi(Vector2(x + 3.5 * _k, size.y * .3), "D-47 Karayolu", 12, YAZI, -PI / 2)

## Dağlık arazi: yükseldikçe kahverengileşen zemin ve gölgeli yamaçlar.
func _arazi() -> void:
	var adim := 7.0
	var n := Vector2i((size / adim).ceil())
	for i in n.x:
		for j in n.y:
			var p := _merkez + (Vector2(i, j) * adim + Vector2(adim, adim) * .5 - size * .5) / _k
			var h := DagHarita.yer(p)
			var c := Color("cfe4b8").lerp(Color("e6dcc0"), clampf(h / 8.0, 0, 1)).lerp(Color("cdbb9a"), clampf((h - 8.0) / 10.0, 0, 1))
			var egim := DagHarita.yer(p + Vector2(2.5, 2.5)) - h
			draw_rect(Rect2(Vector2(i, j) * adim, Vector2(adim, adim)), c.darkened(clampf(egim * .09, 0, .22)).lightened(clampf(-egim * .09, 0, .25)))
	_yazi(Vector2(size.x * .28, size.y * .2), "Kartalkaya", 13, Color("6b5b3e"))

## Bina içi: dış duvar, odalar ve giriş kapısı.
func _bina() -> void:
	var dis := Rect2(s.noktalar[0].p, Vector2.ZERO)
	for i in mini(4, s.noktalar.size()): dis = dis.expand(s.noktalar[i].p)
	dis = dis.grow(4.6)
	dis = dis.expand(Vector2(0, 4))
	var d := Rect2(_ekrana(dis.position), dis.size * _k)
	draw_rect(d, BINA)
	draw_rect(d, Color("9e978a"), false, 3.0)
	for i in mini(4, s.noktalar.size()):
		var n: Dictionary = s.noktalar[i]
		var r := Rect2(_ekrana(n.p) - Vector2(3.0, 2.6) * _k, Vector2(6.0, 5.2) * _k)
		draw_rect(r, Color("fbfaf7"))
		draw_rect(r, BINA_CIZGI, false, 2.0)
		_yazi(r.get_center() + Vector2(0, -8), n.ad, 13, Color("3c4043"))
		_yazi(r.get_center() + Vector2(0, 9), "%d silahlı · %d rehine" % [n.n, n.rehine] if n.bilinen else "bilinmiyor", 11, Color("b3261e") if n.bilinen else YAZI)
		if s.plan.get("nis", -1) == i: draw_arc(r.get_center(), r.size.y * .42, 0, TAU, 28, KIRMIZI, 2.5)
	var g := _ekrana(Vector2(0, dis.end.y))
	draw_rect(Rect2(g - Vector2(1.4 * _k, 3), Vector2(2.8 * _k, 6)), Color("34a853"))
	_yazi(g + Vector2(0, 13), "Giriş", 12, Color("1e7e34"))

## Kırmızı damla iğne ve ad balonu.
func _igne(q: Vector2, ad: String) -> void:
	var u := q + Vector2(0, -22)
	draw_circle(q, 4, Color(0, 0, 0, .22))
	draw_colored_polygon(PackedVector2Array([u + Vector2(-9.5, 4), q, u + Vector2(9.5, 4)]), KIRMIZI)
	draw_circle(u, 11, KIRMIZI)
	draw_circle(u, 4, Color("8c1d18"))
	if ad != "": _yazi(u + Vector2(0, -21), ad, 14, Color("202124"))

func _cerceve() -> void:
	var f := Arayuz.baslik_font
	# Kuzey oku; yangında rüzgâr da gösterilir.
	var c := Vector2(size.x - 22, 22)
	draw_circle(c, 15, Color.WHITE)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11), c + Vector2(5, 1), c + Vector2(-5, 1)]), KIRMIZI)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, 11), c + Vector2(5, 1), c + Vector2(-5, 1)]), Color("9aa0a6"))
	if s.yangin != null:
		var r: Vector2 = s.yangin.ruzgar.normalized()
		var a := Vector2(26, 26)
		draw_circle(a, 19, Color.WHITE)
		draw_line(a - r * 11, a + r * 6, MAVI, 3.0, true)
		draw_colored_polygon(PackedVector2Array([a + r * 15, a + r * 3 + r.orthogonal() * 7, a + r * 3 - r.orthogonal() * 7]), MAVI)
		_yazi(a + Vector2(2, 29), "Rüzgâr", 11)
	for i in 2:
		var r := Rect2(size.x - 40, size.y - 80 + i * 37, 34, 34)
		draw_rect(r, Color.WHITE)
		draw_rect(r, KASA, false, 1.0)
		var o := r.get_center()
		draw_line(o - Vector2(8, 0), o + Vector2(8, 0), YAZI, 3.0)
		if i == 0: draw_line(o - Vector2(0, 8), o + Vector2(0, 8), YAZI, 3.0)
	var m: float = [10.0, 20.0, 50.0][0 if _k > 6 else 1 if _k > 2.6 else 2]
	var b := Vector2(10, size.y - 10)
	draw_line(b, b + Vector2(m * _k, 0), Color("202124"), 2.0)
	for x in [0.0, m * _k]: draw_line(b + Vector2(x, -5), b + Vector2(x, 1), Color("202124"), 2.0)
	draw_string_outline(f, b + Vector2(3, -6), "%d m" % m, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color.WHITE)
	draw_string(f, b + Vector2(3, -6), "%d m" % m, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("202124"))
