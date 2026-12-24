class_name SehirHaritasi
extends Control
## Şehir haritası: yollar, dağlar, deniz, ihbar noktaları ve yoldaki ekipler.

signal secildi(r: Dictionary)
const BOY := Vector2(780, 540)
const YOLLAR := [[[0, 206], [515, 206], [569, 260], [755, 260]], [[0, 297], [275, 297], [275, 396], [490, 396], [490, 312], [714, 312]], [[0, 396], [275, 396]], [[154, 545], [154, 206]],
	[[390, 545], [390, 208], [351, 169], [351, 92]], [[490, 396], [562, 470], [770, 470]], [[0, 470], [515, 470]], [[610, 312], [610, 169], [710, 70]], [[275, 297], [490, 297]], [[490, 200], [490, 312]], [[64, 555], [64, 341], [115, 290], [115, 176]]]
var _olcek := 1.0
var _kay := Vector2.ZERO
var _t := 0.0

func _ready() -> void:
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_t += dt
	queue_redraw()

func _nok(a) -> Vector2: return Vector2(a[0], a[1]) * _olcek + _kay
func _cok(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for x in a: p.append(_nok(x))
	return p
func rota(r: Dictionary) -> Array: return Oyun.veri.yol[Oyun.ihbar(r).district][clampi(r.yer, 0, 3)]

func renk(r: Dictionary) -> Color:
	if is_same(r, Oyun.saha_ihbari): return Color("66ebff")
	if Oyun.gitti(r):
		if Oyun.izin_ister(r) or r.yontem == "wait" or (r.gecen >= 7 and not Oyun.yeterli(r)): return Color("ffd464")
		return Color("55f0c3")
	return Color(Oyun.veri.kod[Oyun.kod_no(Oyun.ihbar(r))][1])

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for r in Oyun.satirlar():
			if _nok(rota(r)[-1]).distance_to(e.position) < 26:
				secildi.emit(r)
				accept_event()
				return

func _draw() -> void:
	_olcek = minf(size.x / BOY.x, size.y / BOY.y)
	_kay = (size - BOY * _olcek) / 2
	draw_rect(Rect2(Vector2.ZERO, size), Color("102e48"))
	draw_rect(Rect2(_kay, BOY * _olcek), Color("426989"))
	_mahalle()
	draw_colored_polygon(_cok([[0, 199], [130, 151], [290, 181], [390, 138], [525, 178], [644, 109], [780, 143], [780, 0], [0, 0]]), Color("174d50"))
	for d in [[177, 126, 58], [260, 111, 90], [494, 124, 53], [418, 114, 85]]:
		var s: float = d[2] / 100.0
		var f := func(a: Array) -> PackedVector2Array: return _cok(a.map(func(p): return [d[0] + p[0] * s, d[1] + p[1] * s]))
		draw_colored_polygon(f.call([[-92, 0], [0, -100], [95, 0]]), Color("50728d"))
		draw_colored_polygon(f.call([[0, -100], [95, 0], [-14, 0], [8, -55]]), Color("2a4a65"))
		draw_colored_polygon(f.call([[-43, -53], [0, -100], [39, -58], [15, -61], [6, -48], [-15, -64]]), Color("daeff8"))
	for j in 110:
		var x := (j * 151) % 777
		var y := (j * 37) % 160
		if x > 170 and x < 526 and y < 138: continue
		if x > 640 and y > 60: continue
		draw_colored_polygon(_cok([[x, y], [x - 8, y + 20], [x + 8, y + 20]]), Color("378e7c") if j % 3 else Color("54b598"))
	var deniz := _cok([[780, 0], [740, 0], [660, 119], [660, 195], [705, 195], [705, 264], [655, 264], [655, 337], [596, 337], [546, 388], [645, 540], [780, 540]])
	draw_colored_polygon(deniz, Color("086488"))
	draw_polyline(deniz, Color("53b7cd"), 4 * _olcek)
	for i in 12: draw_line(_nok([690 + (i * 37) % 60, 350 + i * 15]), _nok([704 + (i * 37) % 60, 350 + i * 15]), Color(.35, .84, .93, .3), 1.5 * _olcek)
	draw_polyline(_cok([[-20, 510], [110, 462], [230, 448], [377, 490], [480, 500], [588, 415]]), Color("116f95"), 19 * _olcek)
	for y in YOLLAR: draw_polyline(_cok(y), Color("152d49"), 12 * _olcek, true)
	for y in YOLLAR: draw_polyline(_cok(y), Color("8ba3b3"), 6.8 * _olcek, true)
	for y in YOLLAR:
		var c := _cok(y)
		for i in c.size() - 1: draw_dashed_line(c[i], c[i + 1], Color("dbe6ec", .55), 1.0 * _olcek, 6 * _olcek)
	_ayrinti()
	draw_rect(Rect2(_nok([22, 215]), Vector2(100, 56) * _olcek), Color("92b8c5"))
	draw_rect(Rect2(_nok([32, 223]), Vector2(80, 40) * _olcek), Color("287168"))
	draw_line(_nok([72, 223]), _nok([72, 263]), Color("b2dcce"), 1.5)
	for q in Oyun.veri.proje:
		if not Oyun.yapildi(q.id): continue
		var p := _nok(q.at)
		draw_circle(p, 15 * _olcek, LACI_)
		draw_circle(p, 12 * _olcek, Arayuz.ALTIN)
		draw_string(Arayuz.baslik_font, p + Vector2(-60, 28 * _olcek), q.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 14)
	var acik := Oyun.satirlar()
	for r in acik:
		var c := renk(r)
		var y := _cok(rota(r))
		if Oyun.gitti(r): draw_polyline(y, c, 5 * _olcek, true)
		else:
			c.a = .45
			for i in y.size() - 1: draw_dashed_line(y[i], y[i + 1], c, 5 * _olcek, 10 * _olcek)
	var k := _nok([390, 396])
	draw_circle(k, 19 * _olcek, LACI_)
	draw_circle(k, 15 * _olcek, Color("1379fa"))
	_yildiz(k, 9 * _olcek)
	draw_string_outline(Arayuz.baslik_font, k + Vector2(-60, 36 * _olcek), "Karakol", HORIZONTAL_ALIGNMENT_CENTER, 120, 17, 6, LACI_)
	draw_string(Arayuz.baslik_font, k + Vector2(-60, 36 * _olcek), "Karakol", HORIZONTAL_ALIGNMENT_CENTER, 120, 17)
	for r in acik:
		var p := _nok(rota(r)[-1])
		var c := renk(r)
		if not Oyun.gitti(r): draw_circle(p, (21 + 5 * absf(sin(_t * 3))) * _olcek, Color(c, .28))
		draw_circle(p, 19 * _olcek, c)
		draw_circle(p, 16 * _olcek, Color("0a223c"))
		var qi := Oyun.ihbar(r)
		simge(self, p, 9 * _olcek, "sokak" if qi.has("sokak") else "rehine" if qi.get("building", false) else qi.kind, c)
		if Oyun.gitti(r) and r.gecen < 7 and not is_same(r, Oyun.saha_ihbari): _tasit(rota(r), r.gecen / 7.0)

const LACI_ := Color("0b2140")
const CATI := ["8a5a4c", "6f7f8c", "9a7a55", "5f7f7a", "7d6a80", "a0654a", "66788a", "8b8468"]

func _kare(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(_nok([x, y]), Vector2(w, h) * _olcek), c)

## Yapı adaları: gölgeli çatılar, avlular, parklar. Yoğunluk merkeze doğru artar.
func _mahalle() -> void:
	for x in range(-7, 780, 54):
		for y in range(186, 560, 42):
			var n := absi(x * 133 + y * 17) % 31
			if n < 4:
				_kare(x, y, 47, 35, Color("2c6b52"))
				_kare(x + 3, y + 15, 41, 3, Color("7f8f6a"))
				for i in 6: draw_circle(_nok([x + 7 + i * 7, y + (8 if i % 2 else 27)]), 3.6 * _olcek, Color("3f8f62") if i % 3 else Color("5aa86f"))
				continue
			_kare(x, y, 47, 35, Color("2a4560"))
			var merkez := Vector2(x, y).distance_to(Vector2(330, 360)) < 230
			var i := 0
			for q in ([[3, 3, 12, 13], [17, 3, 9, 9], [28, 3, 16, 13], [3, 19, 10, 13], [15, 16, 12, 16], [29, 19, 15, 13]] if merkez else [[4, 4, 14, 11], [26, 6, 15, 10], [6, 20, 11, 11], [25, 21, 17, 10]]):
				var c := Color(CATI[(n + i * 3) % 8]).darkened(.18)
				var h: float = 2.0 + (n + i) % 3 if merkez else 1.4
				_kare(x + q[0] + h, y + q[1] + h, q[2], q[3], Color("16293d"))
				_kare(x + q[0], y + q[1], q[2], q[3], c)
				_kare(x + q[0], y + q[1], q[2], q[3] * .5, c.lightened(.1))
				if (n + i) % 4 == 0: _kare(x + q[0] + 3, y + q[1] + 3, 3, 3, Color("ffd99e"))
				i += 1

## Liman, köprüler ve semt adları.
func _ayrinti() -> void:
	for i in 4:
		_kare(662 + (i % 2) * 22, 196 + i * 15, 18, 8, [Color("c2503f"), Color("2f7fb0"), Color("d09a34"), Color("3c9a80")][i])
		_kare(612 + i * 10, 322, 8, 11, [Color("2f7fb0"), Color("d09a34"), Color("c2503f"), Color("3c9a80")][i])
	for g in [[700, 352, 34], [716, 226, 26], [640, 452, 20]]:
		var p := _nok([g[0], g[1]])
		var l: float = g[2] * _olcek
		draw_colored_polygon(PackedVector2Array([p + Vector2(-l * .5, -l * .13), p + Vector2(l * .36, -l * .13), p + Vector2(l * .55, 0), p + Vector2(l * .36, l * .13), p + Vector2(-l * .5, l * .13)]), Color("d5dde2"))
		draw_rect(Rect2(p + Vector2(-l * .4, -l * .08), Vector2(l * .24, l * .16)), Color("b5483f"))
	for k in [[154, 459, 0], [390, 492, 0]]:
		for s in [-1, 1]: draw_line(_nok([k[0] + s * 5.5, k[1] - 13]), _nok([k[0] + s * 5.5, k[1] + 13]), Color("d5dde2"), 1.8 * _olcek)
	for a in [["KEMER ÇARŞISI", 214, 350], ["KUZEY LİMANI", 640, 392], ["DORUK GEÇİDİ", 356, 62], ["STADYUM", 72, 287], ["BAĞLAR", 210, 520], ["YENİ MAHALLE", 470, 250]]:
		var b := maxi(9, int(12 * _olcek))
		var p := _nok([a[1], a[2]]) - Vector2(100, 0)
		draw_string_outline(Arayuz.baslik_font, p, a[0], HORIZONTAL_ALIGNMENT_CENTER, 200, b, 5, Color("0b2140", .75))
		draw_string(Arayuz.baslik_font, p, a[0], HORIZONTAL_ALIGNMENT_CENTER, 200, b, Color("c9dcea", .9))

func _yildiz(m: Vector2, r: float) -> void:
	var p := PackedVector2Array()
	for i in 10: p.append(m + Vector2.from_angle(-PI / 2 + i * PI / 5) * (r if i % 2 == 0 else r * .45))
	draw_colored_polygon(p, Color("ffdf4a"))

func _tasit(y: Array, t: float) -> void:
	var top := 0.0
	for i in y.size() - 1: top += Vector2(y[i][0], y[i][1]).distance_to(Vector2(y[i + 1][0], y[i + 1][1]))
	var d := t * top
	for i in y.size() - 1:
		var a := Vector2(y[i][0], y[i][1])
		var b := Vector2(y[i + 1][0], y[i + 1][1])
		var l := a.distance_to(b)
		if d > l:
			d -= l
			continue
		draw_set_transform(_nok([a.lerp(b, d / l).x, a.lerp(b, d / l).y]), (b - a).angle(), Vector2.ONE * _olcek)
		draw_rect(Rect2(-17, -10, 34, 20), LACI_)
		draw_rect(Rect2(-14, -7, 28, 14), Color.WHITE)
		draw_rect(Rect2(-3, -7, 6, 7), Color("de324f"))
		draw_rect(Rect2(-3, 0, 6, 7), Color("2076ff"))
		draw_set_transform(Vector2.ZERO)
		return

static func simge(c: CanvasItem, p: Vector2, r: float, tur: String, renk_: Color) -> void:
	match tur:
		"fight":
			for s in [-1, 1]:
				c.draw_circle(p + Vector2(s * r * .55, -r * .45), r * .38, renk_)
				c.draw_rect(Rect2(p + Vector2(s * r * .55 - r * .42, r * .05), Vector2(r * .84, r * .75)), renk_)
		"crash":
			c.draw_rect(Rect2(p - Vector2(r * .28, r * .9), Vector2(r * .56, r * 1.8)), renk_)
			c.draw_rect(Rect2(p - Vector2(r * .9, r * .28), Vector2(r * 1.8, r * .56)), renk_)
		"fire":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(r * .1, -r * 1.05), p + Vector2(r * .75, r * .1), p + Vector2(r * .5, r * .8), p + Vector2(-r * .5, r * .8), p + Vector2(-r * .8, r * .1), p + Vector2(-r * .35, -r * .3)]), renk_)
			c.draw_circle(p + Vector2(0, r * .45), r * .26, Color("0a223c"))
		"sokak":
			for i in 2:
				c.draw_line(p + Vector2(-r * .9, r * (.15 - i * .55)), p + Vector2(r * .9, r * (.15 - i * .55)), renk_, r * .34)
				for j in 3: c.draw_line(p + Vector2(r * (-.55 + j * .5), r * (.32 - i * .55)), p + Vector2(r * (-.35 + j * .5), r * (-.02 - i * .55)), Color("0a223c"), r * .16)
			for s in [-1, 1]: c.draw_line(p + Vector2(s * r * .6, -r * .5), p + Vector2(s * r * .75, r * .85), renk_, r * .2)
		"rehine":
			c.draw_rect(Rect2(p + Vector2(-r * .75, -r * .9), Vector2(r * 1.5, r * 1.8)), renk_)
			c.draw_rect(Rect2(p + Vector2(-r * .28, r * .05), Vector2(r * .56, r * .85)), Color("0a223c"))
			for s in [-1, 1]: c.draw_rect(Rect2(p + Vector2(s * r * .38 - r * .16, -r * .62), Vector2(r * .32, r * .36)), Color("0a223c"))
		"guard":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * .85, -r * .65), p + Vector2(r * .75, r * .25), p + Vector2(0, r), p + Vector2(-r * .75, r * .25), p + Vector2(-r * .85, -r * .65)]), renk_)
			c.draw_circle(p + Vector2(0, -r * .1), r * .28, Color("0a223c"))
		"bomb":
			c.draw_circle(p + Vector2(-r * .1, r * .2), r * .72, renk_)
			c.draw_line(p + Vector2(r * .35, -r * .3), p + Vector2(r * .8, -r * .9), renk_, r * .24, true)
			c.draw_circle(p + Vector2(r * .85, -r * .95), r * .2, Color.WHITE)
		"search":
			c.draw_arc(p - Vector2(r * .2, r * .2), r * .6, 0, TAU, 20, renk_, r * .25, true)
			c.draw_line(p + Vector2(r * .25, r * .25), p + Vector2(r * .9, r * .9), renk_, r * .32, true)
		_:
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 1.05, r * .85), p + Vector2(-r * 1.05, r * .85)]), renk_)
			c.draw_rect(Rect2(p + Vector2(-r * .12, -r * .4), Vector2(r * .24, r * .65)), Color("0a223c"))
			c.draw_rect(Rect2(p + Vector2(-r * .12, r * .42), Vector2(r * .24, r * .22)), Color("0a223c"))
